class_name LanLobby
extends Node
## Step 1 of playing together: a lobby. One player hosts a game on their network (or a server, started with
## `-- --server`); others find it in the list of games on their network, or type its address, and join.
## Everyone in the lobby sees who is there and can talk. Driving together is not built yet: what each rig,
## its ground and its diggings would send is the next step (see the multiplayer page's note).
##
## Hosting listens on `port` (ENet, UDP) and calls out on port + 1 once a second so the game shows in the
## LAN list of others; a player looking for games listens on port + 1.

signal changed          # someone came or went, a line was said, or the lobby opened or closed
signal found_changed    # the list of games heard on the network changed

const MOST_PLAYERS := 8
const CALL_EVERY := 1.0     # seconds between calls on the network while hosting
const FORGET_AFTER := 4.0   # seconds after its last call that a game heard on the network is dropped from the list
const GAME := "RustRig"
const TALKS := 1            # how the lobby talks: a game that talks another way is turned away when it joins

var player_name := "Driver"
var port := 24670
var players := {}            # peer id: name, everyone in the lobby (the host is 1)
var said := PackedStringArray()   # the lobby's talk, oldest first
var found := {}              # "address:port": { name, players, heard (s), address, port }
var hosting := false
var server_only := false     # a server with no player of its own
var _peer: ENetMultiplayerPeer
var _caller: PacketPeerUDP
var _listener: PacketPeerUDP
var _call_in := 0.0
var _clock := 0.0


func _ready() -> void:
	multiplayer.peer_connected.connect(func(_id: int) -> void: pass)
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(func() -> void:
		_tell_name.rpc_id(1, player_name, TALKS)
		_say_here("Joined"))
	multiplayer.connection_failed.connect(func() -> void:
		_say_here("Could not reach that game")
		leave())
	multiplayer.server_disconnected.connect(func() -> void:
		_say_here("The host closed the game")
		leave())


## Host a game on this computer. Gives "" or what went wrong.
func host(as_server := false) -> String:
	leave()
	_peer = ENetMultiplayerPeer.new()
	var error := _peer.create_server(port, MOST_PLAYERS)
	if error != OK:
		_peer = null
		return "Could not open port %d (error %d): is another game using it?" % [port, error]
	multiplayer.multiplayer_peer = _peer
	hosting = true
	server_only = as_server
	players = {} if as_server else { 1: player_name }
	_caller = PacketPeerUDP.new()
	_caller.set_broadcast_enabled(true)
	_caller.set_dest_address("255.255.255.255", port + 1)
	_say_here("Hosting on port %d. Others on your network see this game in their list; from further away they need your address and the port open." % port)
	return ""


## Join a game at an address (a name or numbers, with :port or not). Gives "" or what went wrong.
func join(address: String) -> String:
	leave()
	address = address.strip_edges()
	var at_port := port
	if address.contains(":"):
		at_port = int(address.get_slice(":", 1))
		address = address.get_slice(":", 0)
	if address == "":
		return "Type the address of the game to join"
	_peer = ENetMultiplayerPeer.new()
	var error := _peer.create_client(address, at_port)
	if error != OK:
		_peer = null
		return "Could not reach %s:%d (error %d)" % [address, at_port, error]
	multiplayer.multiplayer_peer = _peer
	_say_here("Calling %s:%d..." % [address, at_port])
	return ""


func leave() -> void:
	if _peer != null:
		_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = null
	hosting = false
	server_only = false
	players = {}
	_caller = null
	changed.emit()


func in_a_game() -> bool:
	return _peer != null and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


## Listen for games on the network (the LAN list), or stop.
func look_for_games(on: bool) -> void:
	if not on:
		if _listener != null:
			_listener.close()
		_listener = null
		return
	if _listener != null:
		return
	_listener = PacketPeerUDP.new()
	if _listener.bind(port + 1) != OK:
		_listener = null


## Say a line to everyone in the lobby.
func say(line: String) -> void:
	line = line.strip_edges().left(200)
	if line == "" or not in_a_game():
		return
	if multiplayer.is_server():
		_heard.rpc(player_name, line)
	else:
		_ask_to_say.rpc_id(1, line)


func _process(delta: float) -> void:
	_clock += delta
	if hosting and _caller != null:
		_call_in -= delta
		if _call_in <= 0.0:
			_call_in = CALL_EVERY
			_caller.put_packet(JSON.stringify({ "game": GAME, "name": (player_name + "'s game") if not server_only else "%s server" % player_name,
					"players": players.size(), "port": port }).to_utf8_buffer())
	if _listener != null:
		var heard_any := false
		while _listener.get_available_packet_count() > 0:
			var packet := _listener.get_packet()
			var data: Variant = JSON.parse_string(packet.get_string_from_utf8())
			if data is Dictionary and data.get("game") == GAME:
				var key := "%s:%d" % [_listener.get_packet_ip(), int(data.get("port", port))]
				found[key] = { "name": String(data.get("name", "A game")).left(60), "players": int(data.get("players", 0)), "heard": _clock,
						"address": _listener.get_packet_ip(), "port": int(data.get("port", port)) }
				heard_any = true
		for key: String in found.keys():
			if _clock - float(found[key]["heard"]) > FORGET_AFTER:
				found.erase(key)
				heard_any = true
		if heard_any:
			found_changed.emit()


func _gone(id: int) -> void:
	if players.has(id):
		var who: String = players[id]
		players.erase(id)
		if multiplayer.is_server():
			_heard.rpc("", "%s left" % who)
			_everyone.rpc(players)
	changed.emit()


func _say_here(line: String) -> void:
	said.append(line)
	changed.emit()


@rpc("any_peer", "reliable")
func _tell_name(who: String, talks := 0) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if talks != TALKS:   # another version of the game: told why, then let go
		_turned_away.rpc_id(id, "That game is a different version of RustRig. Both of you need the same build to play together.")
		_say_here("A different version of RustRig tried to join and was turned away.")
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if multiplayer.multiplayer_peer != null:
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	players[id] = who.strip_edges().left(30) if who.strip_edges() != "" else "Driver %d" % id
	_heard.rpc("", "%s joined" % players[id])
	_everyone.rpc(players)
	changed.emit()


@rpc("authority", "reliable")
func _turned_away(why: String) -> void:
	_say_here(why)


@rpc("authority", "reliable")
func _everyone(all: Dictionary) -> void:
	players = all
	changed.emit()


@rpc("any_peer", "reliable")
func _ask_to_say(line: String) -> void:
	if multiplayer.is_server():
		_heard.rpc(players.get(multiplayer.get_remote_sender_id(), "?"), line.left(200))


@rpc("authority", "call_local", "reliable")
func _heard(who: String, line: String) -> void:
	said.append(line if who == "" else "%s: %s" % [who, line])
	if said.size() > 200:
		said = said.slice(said.size() - 200)
	changed.emit()
