class_name RemoteCommands
extends Node
## A helper program that tests the game tells it what to do, one thing at a time, through a small file, and
## reads back how it went (the pedals have a file of their own: see RemoteDrive). Commands are only taken in
## the helper's own game (the game started with `-- --helper`), which keeps its own trip, rig, money and
## reports: the player's are never changed by a helper. HELP is the whole of it.

const COMMAND_FILE := "user://remote_command.json"
const RESULT_FILE := "user://remote_result.json"
const HELP_FILE := "user://remote_command_README.txt"
const LOOK_EVERY := 0.25    # seconds between looks at the command file
const STATE_EVERY := 0.5    # seconds between writings of the state while no drive is on
const HELP := """RustRig: telling the game what to do from another program
=======================================================

All the commands are taken in the helper's own game. Start it with the file "Play as helper.bat" beside
RustRig-New.exe (it runs: RustRig-New.exe -- --helper). That game keeps its own trip, rig, money, panels
and reports in the folder "helper" here, so nothing of the player's own game is changed.
In the player's own game ("helper_game": false in the state) a helper may only look and drive: "state",
"drive" (set off along the route the player laid), "cruise", "stop", "map" (end the drive), and the pedals
(remote_drive_README.txt). There a cruise only drives: it mends nothing, sends for no fuel, saves no report
and carries the rig past nothing; it ends "stuck" or "out of fuel" instead.
While the helper's own game is open, the player's game leaves these files and the pedals' file alone: with
both games open, every command and the pedals go to the helper's game and only that game answers.

Write   remote_command.json   one JSON object, with "id" (a number, different for every command) and "do".
Read    remote_result.json    { "id": the same, "ok": true or false, "said": what happened in words, ... }
The game looks 4 times a second. A command with the same id as the last is not run again. Run one game at a
time: the player's game and the helper's read the same files.
remote_state.json has "screen": "map", "garage" or "drive", and on a drive all that remote_drive_README.txt lists,
and "towing": for each rig towed, in its row, { "name", "towbar", "on_drive", "hitched", "towing" (pulled
along), "gap_m", "ball_kg" (what its coupling bears down on the ball; - lifts it), "pull_n", "strain" (share
of what tears the hitch off), "torn", "at_m", "pitch_deg" }.

"do":
  "state"           Nothing is done: the result tells where the game stands.
  "route"           Lay a route on the map screen in place of the one there. "points": [[lon, lat], ...] (two
                    or more, on land). Optional: "pack" (the continent: one of the result's "packs"),
                    "scale" (game metres to a real km, 20 to 1000), "heights" (0.2 to 2), "water" (-1 drought to 1 flood).
                    The result has the km on the map and to drive, and "can_drive" ("" or why not).
  "drive"           Set off along the route from where the rig stands (the map's Drive button).
  "proving_ground"  Drive the proving ground instead.
  "map"             End the drive (or leave the garage) and go back to the map. The place is kept.
  "place"           On a drive: set the rig down at "km" (real km along the route) or "m" (game metres).
  "rig"             On the map: take another rig. "name": one kept on the helper's shelf (helper/rigs) or, failing
                    that, on the player's (read only); or "data": a whole rig file's contents, to try a build of your
                    own. Optional "keep": true puts it on the helper's shelf under its name. The result has its
                    weight, length, tank and "problems" (what is not held, what it cannot do).
  "rigs"            The names on the two shelves.
  "rig_file"        The result's "data" is the helper's rig as it stands, as a whole rig file: change it and send
                    it back with "rig" to try a build. Places are metres in the rig's own frame, x toward the
                    nose, y up. A station's "arm_pivot" and "shock_top" are a node's name or [x, y].
  "parts"           What is on the shelves to build with: the result's "parts", "tyres", "rims", "coilovers" and
                    "axles" give each one's id, name, what it is for, and its size and weight where it has them.
  "report"          Save a report (picture, page, rig) in helper/reports. Optional "words": what you saw.
                    The result has its "folder".
  "mend"            On a drive: mend all that the rig's own spares and tools can mend (the day pays the minutes).
                    The result's "lines" say what was done and what could not be.
  "cruise"          On a drive: the game drives for you, with nothing to keep fresh. "kmh" (30), "careful_kmh"
                    (8: its speed at obstacles, which it sees coming and brakes for; tall or deep ones it
                    takes slower still), and how far: "to_km" (real km along the route), "for_m" (game
                    metres from here), or neither for the end of the route. It boards barges, sends for fuel
                    when dry, pulls up and mends when something breaks (what it cannot mend it drives on with,
                    at the careful speed), and where it gets nowhere tries what a driver would (mend, low range, lowest
                    range, back up and take a run, stand the rig up). A place it cannot pass is noted, a
                    report is saved, and the rig is set down 30 m on ("carry_on": false ends the cruise there
                    instead; "reports": false saves none). The answer comes at once; watch remote_state.json
                    "cruise": { "on", "ended" ("arrived", "stopped", "player", "stuck", "broken down"),
                    "given_up", "last" (what it last did, in words) }. A drive key pressed by the player ends it.
  "stop"            End a cruise, a script or roaming: the rig pulls up (for at most 6 s, then it is let go).
  "get_in"          On a drive: the driver, out of the seat (stepped out, or thrown out by a jolt), is put back
                    in it and the engine started, once the rig stands still. "mend" and "cruise" do this too.
  "tow"             On the map: what the helper's rig tows. "ready": one of the ready-made trailers
                    (box_trailer, offroad_camper, tandem_flatdeck), or "name": a rig on a shelf (towed on its own
                    wheels), or "data": a rig file; or "none": true to tow nothing. Optional "hitch": a tow hitch
                    part id (rear_bar, hitch_swivel, pintle_hook) put on the rig's tail if it has none, and
                    "towbar": a towbar part id (towbar, towbar_heavy) pinned to the towed rig's nose, as near
                    level with the ball as its frame allows. The result has "ball_kg" (the weight on the ball
                    standing level; - lifts it), "towed_kg", "tow_kg" (what the hitch is made for), "towbar",
                    "bar_rise_m" (how far the bar runs up from the ball), "needs_towbar" (a vehicle with no
                    coupling or towbar), "over_rating" and "long_m" (end to end). The next drive takes it
                    along. "hitch" replaces any hitch already on the rig. A rig taken from a shelf comes
                    without any trailer it tows itself ("its_row": true brings that along too). Heavier than
                    1.5 times what the hitch or towbar is made for is refused unless "anyway": true.
                    Every result has "tows": the names of the rigs the helper's rig tows, in their row.
  "hitch"           On a drive: C, as the driver presses it. With every rig towed on its hitch, the last one is
                    let off (the rig must stand still); else one let off whose coupling is within 0.35 m of
                    its ball is hitched again. "which": n (1 for the one on the rig's hitch, 2 the next...)
                    lets that one off, or hitches it. The result's "towing" is as remote_state.json's.
  "script"          "steps": a list of commands (each as above, without "id"), run in order. A step after a
                    "cruise" waits for the cruise to end. { "do": "wait", "seconds": n } waits. A step that is
                    refused ends the script, unless it has "go_on": true. remote_state.json "script" tells how
                    far it has got; every answer goes in helper/play_log.txt.
  "roam"            Continuous play, until "stop" or the player takes the pedals: the game lays a route from
                    where the rig stands to a place "km_each" (40) real km off in a direction of its own
                    choosing, drives it on cruise, and lays the next from there, on and on. Optional "kmh",
                    "careful_kmh", "scale", "heights", "water", "pack", "hours" (real hours to play for), and
                    "rigs": names from the shelves, taken in turn, one for each route. A rig that breaks down
                    for good is taken to the workshop (put right) and starts again somewhere else.
                    remote_state.json "roam" counts the routes and km done; helper/play_log.txt is the diary.
  "mods"            What is in the mods folder (helper/mods): the result's "mods" (each with its id, name, author,
                    version, and the names of its "rigs", "obstacles" and "settings" files), "turned_away" (what
                    the game would not read, and why), "folder" (where mods go), "maker" (the name things are
                    shared under), "own_obstacles" (the obstacles in the helper's list: name, id, in use) and
                    "own_settings_put_by" (true while a mod's settings are in use).
                    A mod is a folder there: mod.json { "format": 1, "id": "maker.name" (lower-case letters, digits
                    and _), "name", "author", "version" }, with rigs/<any>.json (rig files), obstacles.json
                    { "kinds": [ ... ] } and settings/<a settings file>.json. Write one by hand to try a broken one.
  "share"           Make a mod of something of the helper's. "what": "rig" (the rig as it stands), "obstacle"
                    (with "name": one of own_obstacles), "collection" (all own obstacles in use, with "name":
                    what to call it) or "settings" (with "name": what to call them).
                    Optional "maker": the name to share under, kept from then on. The result has the mod's "mod" id.
  "mod_rig"         On the map: take a rig that came in a mod. "name", and "mod" (its id) if two mods have
                    rigs of that name. The result is as for "rig", with "left_off" (parts this game has not got).
  "mod_obstacle"    Take an obstacle from a mod into the helper's own list, in use. "name", optional "mod".
                    The result has its "name" there and its "obstacle_id".
  "mod_settings"    On the map: use the settings a mod holds. "mod": its id. The helper's own are put by first.
                    The result's "files" are the settings files taken, and "soils" what every soil's values are now.
  "own_settings"    On the map: put the helper's own settings back as they were. The result has "soils" too.
  "collection"      Which obstacles are laid on the road (as ticked in the F3 panel): "mod": a mod's id with
                    "on": true or false to use its obstacles as a collection, and/or "mine": true or false
                    for the helper's own. The result is as for "mods", with "collections_on" and "mine_on".
  "mod_on"          Turn a mod on or off, as on the Mods and sharing screen. "mod": its id, "on": true or false.
                    The result is as for "mods". A mod's parts.json { "tyres" | "coilovers" | "parts": { key:
                    { "like": a part id, "name", numbers to change } } } adds parts as "<mod id>/<key>"; they
                    go on the shelves when the game starts (and when mods are looked at), and stay until it
                    is started again. "mods" lists them under each mod's "parts".
  "mod_order"       Move a mod in the load order (the one higher up wins a clash). "mod": its id, "by": -1 up, 1 down.
  "rig_code"        With no "code": the helper's rig as a rig code ("code" in the answer). With "code": build that
                    rig, on the map, as "rig" does.
  "obstacles"       The helper's own obstacle kinds, whole, each with its "steepest_deg"; "placed": every one put
                    down by hand (its kind's "name", "size", "flipped", "place", and "at_m" on this drive's ground);
                    "all": the multipliers over every obstacle { "often", "severe" (times as tall and deep), "stretch"
                    (times as long) }, which put down ones obey too; and the "soils", "surfaces" and "packs" a kind
                    may name. Optional "all": { ... } sets the multipliers first (1, 1, 1 is as drawn).
  "obstacle"        Make a kind of the helper's own, live: "kind": { "name", "shape" (a list of 2 to 1000 heights
                    from -1 to 1, shares of "tall", spaced evenly from end to end; it is read across to 49 points,
                    and its first and last are made 0), "length" (m at size 1, 1 to 60), "tall" (m, 0.1 to 4),
                    "size" [least, most] (0.25 to 3), "on" (true: laid by chance about every "every_m" metres
                    too; false, as left out: only where put), "every_m" (20 to 20000; 0: never by chance, only where put),
                    "scatter" (false: never laid by chance, only where put, even while a collection in use turns it
                    on), "flips", "not_on" (surface
                    ids it keeps off by chance; "track" is the proving ground), "not_in" (packs), "soil" (a soil id,
                    "" the ground's own), "soil_m" (how deep that soil is let into the ground, 0 to 2) and
                    "holds_water" (true: its hollow fills with water to the lower of its lips, a wading trough) }. What
                    is left out takes its default. A kind of that name already there is changed instead: it
                    keeps every one of it put down, which take the new shape. "remove": true with "name" takes the
                    kind off the list, and every one of it put down. On a drive the ground is laid again at once
                    (the rig stands still where it is).
  "put_obstacle"    On a drive: put a kind down at exact metres. "name" (one of the helper's own, or of a
                    collection in use), and "at_m" (its middle) or "from_m" (its start), in game metres along this
                    drive. Optional "size" (the middle of the kind's sizes), "flipped", "count" (to 200) and
                    "apart_m" (start to start; it and the default are the length laid, so they lie end to end).
                    Its length laid is length x size x stretch. Each lies at that place on the map (on the proving
                    ground, at those metres) on every drive after, until taken away. Nothing is put down if any
                    one would lie over water, where two surfaces meet, at the start of the proving ground, off the
                    ground laid or over another put down; the refusal says why, and where the nearest fits.
                    The result's "put" has each one's "from_m" and "to_m", and "high_m" its top above the ground.
  "take_obstacles"  Take away those put down by hand: on a drive, "from_m" and "to_m" (their middles between
                    them, on this ground), or "all": true for every one anywhere. Optional "name": only that kind.
  "quit"            Save and close the game.

helper/play_log.txt has every command's answer and all that the game's own driving did, with the time of each.
"""
const LOG_FILE := "play_log.txt"
const ALIVE_FILE := "user://helper/alive.txt"   # the helper's own game writes this again every ALIVE_EVERY seconds while it runs
const ALIVE_EVERY := 1.0
const ALIVE_FOR := 30.0     # seconds since it was last written within which the helper's own game is taken to be open (it writes nothing while it loads a map or lays a long route, which can take many seconds)
const OWN_GAME: Array[String] = ["drive", "map", "cruise", "stop"]   # what a helper may do in the player's own game, besides look
const OVER_RATING := 1.5   # a tow by command heavier than this many times what its hitch or towbar is made for is refused, unless "anyway"
const PUT_MOST := 200      # obstacles put down by one command at most
const ROAM_TRIES := 40      # directions tried for a route to roam before another place to start from is found

var _main: Node
var _helper_game := false
var _alive_in := 0.0
var _last_id: Variant = null
var _look_in := 0.0
var _state_in := 0.0
var _steps: Array = []      # the script being run,
var _step := 0              # the step it has got to,
var _wait := 0.0            # and the seconds it is still waiting
var _roam := {}             # roaming: what was asked for, and "routes", "km", "began" (ticks), "rig" (the rig file it began with)


static var heard := false      # a helper has sent this game a command since it was started: the drive tells it the state
static var _own := false       # this game is the helper's own
static var _up := false        # the helper's own game is open beside this one, as last looked,
static var _up_looked := -1e12  # and when that was (ticks, ms)


## True in the player's own game while the helper's own game is open beside it. Both games keep the command
## file and the pedals' file in the one folder, and they are then the helper's game's: this game runs nothing
## from them and writes no answer or state over that game's. Looked for once a second.
static func helpers_game_up(look_now: bool = false) -> bool:
	if _own:
		return false
	var now := float(Time.get_ticks_msec())
	if look_now or now - _up_looked >= 1000.0:
		_up_looked = now
		_up = FileAccess.file_exists(ALIVE_FILE) and Time.get_unix_time_from_system() - float(FileAccess.get_modified_time(ALIVE_FILE)) < ALIVE_FOR
	return _up


func _init(main: Node, helper_game: bool) -> void:
	_main = main
	_helper_game = helper_game
	_own = helper_game
	process_mode = Node.PROCESS_MODE_ALWAYS
	var has := FileAccess.get_file_as_string(HELP_FILE) if FileAccess.file_exists(HELP_FILE) else ""
	if has != HELP:
		var file := FileAccess.open(HELP_FILE, FileAccess.WRITE)
		if file != null:
			file.store_string(HELP)
	var waiting: Variant = _read()
	if waiting is Dictionary:
		_last_id = waiting.get("id")   # a command left from another day is not run


func _exit_tree() -> void:
	if _helper_game:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ALIVE_FILE))


func _process(delta: float) -> void:
	if _helper_game:
		_alive_in -= delta
		if _alive_in <= 0.0:
			_alive_in = ALIVE_EVERY
			var alive := FileAccess.open(ALIVE_FILE, FileAccess.WRITE)
			if alive != null:
				alive.store_string(str(Time.get_unix_time_from_system()))
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		var order: Variant = _read()
		if order is Dictionary and order.has("id") and order["id"] != _last_id:
			_last_id = order["id"]
			if not helpers_game_up():   # (a command that came while the helper's own game was open is that game's, and is not run here later either)
				heard = true
				var result := _run(order)
				result["id"] = _last_id
				result.merge(where())
				_log("%s: %s" % [order.get("do", "?"), result.get("said", "")])
				RemoteDrive.write_whole(RESULT_FILE, JSON.stringify(result))
	_play_on(delta)
	_state_in -= delta
	if _state_in <= 0.0:
		_state_in = STATE_EVERY
		if _main.driving != null:
			_main.driving.also_told["script"] = _script_told()
			_main.driving.also_told["roam"] = _roam_told()
		if _main.driving == null and not helpers_game_up() and (FileAccess.file_exists(COMMAND_FILE) or FileAccess.file_exists(RemoteDrive.DRIVE_FILE)):
			var state := where()
			state["control"] = "none"
			RemoteDrive.write_whole(RemoteDrive.STATE_FILE, JSON.stringify(state))


## Where the game stands, for a result and for the state while no drive is on.
func where() -> Dictionary:
	var trip: Trip = _main.trip
	var route_km := trip.route.length_km() if trip.route.legs() > 0 else 0.0
	return {
		"screen": "drive" if _main.driving != null else "garage" if _main.garage_layer.visible else "map",
		"helper_game": _helper_game, "pack": _main.map.pack, "packs": Array(_main.packs),
		"route_km": snappedf(route_km, 0.01), "at_km": snappedf(trip.at_km, 0.0001), "scale": _main.rules.game_m_per_real_km,
		"heights": _main.rules.height_scale, "water": _main.rules.water, "rig": _main.rig.name, "money": _main.book.money, "script": _script_told(), "roam": _roam_told(),
		"tows": RigHitch.files(_main.rig).map(func(one: Dictionary) -> String: return String(one.get("name", ""))),
	}


func _read() -> Variant:
	if not FileAccess.file_exists(COMMAND_FILE):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(COMMAND_FILE))


func _run(order: Dictionary) -> Dictionary:
	var what := String(order.get("do", ""))
	if what == "state":
		return _done("As it stands.")
	if _helper_game and _main.menu.visible:   # the title page the game opens on, or Esc's menu: out of the way, or it covers the pictures
		_main.menu.put_away()
	if not _helper_game and (what not in OWN_GAME or (what == "map" and _main.driving == null)):
		return _failed("This is the player's own game. Here a helper may look (state), set off along the route the player laid (drive), drive it (cruise, stop, or the pedals) and end the drive (map). For the rest start the game with \"Play as helper.bat\".")
	match what:
		"route":
			return _route(order)
		"drive":
			if _main.driving != null:
				return _done("Already on a drive.")
			if _main.garage_layer.visible:
				return _failed("In the garage: send map first.")
			var why_not: String = _main.planner.why_no_drive()
			if why_not != "":
				return _failed(why_not)
			_main.drive_route()
			return _done("Driving the route from km %s." % snappedf(_main.trip.at_km, 0.01))
		"proving_ground":
			if _main.driving != null or _main.garage_layer.visible:
				return _failed("Send map first.")
			_main.drive_track()
			return _done("On the proving ground.")
		"map":
			if _main.driving != null:
				_main.back_to_map()
			elif _main.garage_layer.visible:
				_main.close_garage()
			return _done("On the map.")
		"place":
			return _place(order)
		"rig":
			return _rig(order)
		"rigs":
			var out := _done("The rigs kept.")
			out["helper_rigs"] = Array(_main.garage.shelf.names())
			out["player_rigs"] = Array(RigShelf.new(_main.players_rigs_folder()).names())
			return out
		"rig_file":
			var out := _done("The rig as it stands.")
			out["data"] = _main.rig.to_data(true)
			return out
		"parts":
			var out := _done("What is on the shelves.")
			var catalog: PartsCatalog = _main.catalog
			for shelf: String in ["parts", "tyres", "rims", "coilovers", "axles"]:
				var on_it := {}
				for id in catalog.ids(shelf):
					var entry := catalog.entry(shelf, id)
					var told := { "name": entry.get("name", id), "about": entry.get("about", "") }
					for key: String in ["size", "mass", "radius", "width"]:
						if entry.has(key):
							told[key] = entry[key]
					on_it[id] = told
				out[shelf] = on_it
			return out
		"report":
			var folder: String = _main.report.take(String(order.get("words", "")))
			if folder == "":
				return _failed("The report could not be written.")
			var out := _done("Report saved.")
			out["folder"] = ProjectSettings.globalize_path(folder)
			return out
		"mend":
			if _main.driving == null:
				return _failed("Not on a drive.")
			var out := _done("Mended what could be.")
			out["lines"] = Array(_main.driving.mend_all())
			if _main.driving.on_foot.out and _main.driving.back_in_seat():
				out["said"] = "Mended what could be, and the driver is back in the seat."
			return out
		"get_in":
			if _main.driving == null:
				return _failed("Not on a drive.")
			if not _main.driving.back_in_seat():
				return _failed("The rig is still moving.")
			return _done("The driver is in the seat.")
		"hitch":
			return _hitch(order)
		"tow":
			return _tow(order)
		"cruise":
			return _cruise(order)
		"stop":
			_steps = []
			_roam = {}
			if _main.driving != null:
				_main.driving.remote.cruise.end("stopped")
			return _done("Stopped.")
		"script":
			if not (order.get("steps") is Array) or order["steps"].is_empty():
				return _failed("\"steps\" is a list of commands.")
			for step: Variant in order["steps"]:
				if not (step is Dictionary and step.get("do") is String) or step["do"] in ["script", "quit"]:
					return _failed("Each step is a command with its \"do\" (not a script or quit).")
			_steps = order["steps"]
			_step = 0
			_wait = 0.0
			_roam = {}
			return _done("Script of %d steps begun." % _steps.size())
		"roam":
			if _main.garage_layer.visible:
				return _failed("In the garage: send map first.")
			if order.has("pack") and String(order["pack"]) not in _main.packs:
				return _failed("No continent \"%s\". There are: %s." % [order["pack"], ", ".join(_main.packs)])
			_steps = []
			_roam = order.duplicate()
			_roam["routes"] = 0
			_roam["km"] = 0.0
			_roam["began"] = Time.get_ticks_msec()
			_roam["rig"] = _main.rig.to_data(true)
			if _main.driving != null:
				_main.driving.remote.cruise.end("stopped")
			return _done("Roaming: routes of about %d km, one after another, until stop." % roundi(_number(order, "km_each", 40.0)))
		"mods":
			return _mods_told(_done("The mods as they are."))
		"collection":
			var all := Obstacles.shared()
			if order.has("mine"):
				all.mine_on = bool(order["mine"])
				all.touch()
			if order.has("mod"):
				var id := String(order["mod"])
				if Mods.look().mod(id).get("obstacles", []).is_empty():
					return _failed("No mod \"%s\" with obstacles. Send mods for what is there." % id)
				all.use_collection(id, bool(order.get("on", true)), Mods.look())
			if _main.driving != null:
				_main.driving.relay_ground()
			return _mods_told(_done("Laid on the road: %s." % ", ".join((PackedStringArray(["own obstacles"]) if all.mine_on else PackedStringArray()) + all.collections_on)))
		"mod_on":
			var id := String(order.get("mod", ""))
			if Mods.look().mod(id).is_empty():
				return _failed("No mod \"%s\". Send mods for what is there." % id)
			Mods.turn(id, bool(order.get("on", true)))
			return _mods_told(_done("%s is %s." % [id, "on" if bool(order.get("on", true)) else "off"]))
		"mod_order":
			var id := String(order.get("mod", ""))
			var mods := Mods.look()
			if mods.mod(id).is_empty():
				return _failed("No mod \"%s\". Send mods for what is there." % id)
			Mods.move(id, int(order.get("by", -1)), PackedStringArray(mods.listed.map(func(one: Dictionary) -> String: return one["id"])))
			return _mods_told(_done("%s moved %s." % [id, "up" if int(order.get("by", -1)) < 0 else "down"]))
		"rig_code":
			if not order.has("code"):
				var out := _done("The rig code of the helper's rig.")
				out["code"] = RigCode.make(_main.rig.as_built().to_data(true))
				return out
			if _main.driving != null or _main.garage_layer.visible:
				return _failed("Send map first: a rig is taken on the map screen.")
			var got := RigCode.read(String(order["code"]), _main.catalog)
			if not got["ok"]:
				return _failed(got["said"])
			var built := _rig({ "data": got["data"] })
			built["left_off"] = got["left_off"]
			return built
		"share":
			return _share(order)
		"mod_rig":
			return _mod_rig(order)
		"mod_obstacle":
			for one in Mods.look().obstacles():
				if one["name"] == String(order.get("name", "")) and String(order.get("mod", one["mod"])) == one["mod"]:
					var kind := Obstacles.shared().take_in(one["kind"])
					Obstacles.shared().touch()
					if _main.driving != null:
						_main.driving.relay_ground()
					var out := _done("\"%s\" by %s is now one of the helper's own obstacles, in use." % [kind["name"], one["by"]])
					out["name"] = kind["name"]
					out["obstacle_id"] = kind["id"]
					return out
			return _failed("No obstacle \"%s\" in the mods. Send mods for what is there." % String(order.get("name", "")))
		"mod_settings":
			var one := Mods.look().mod(String(order.get("mod", "")))
			if one.is_empty() or one["settings"].is_empty():
				return _failed("No mod \"%s\" with settings. Send mods for what is there." % String(order.get("mod", "")))
			if _main.driving != null or _main.garage_layer.visible:
				return _failed("Send map first: settings are changed on the map screen.")
			var out := _done(_main.use_settings(one["settings"], "%s, by %s" % [one["name"], one["author"]]))
			out["files"] = one["settings"].keys()
			out["soils"] = _soils_now()
			return out
		"own_settings":
			if _main.driving != null or _main.garage_layer.visible:
				return _failed("Send map first: settings are changed on the map screen.")
			var out := _done(_main.put_own_settings_back())
			out["soils"] = _soils_now()
			return out
		"obstacles":
			return _obstacles(order)
		"obstacle":
			return _obstacle(order)
		"put_obstacle":
			return _put_obstacle(order)
		"take_obstacles":
			return _take_obstacles(order)
		"quit":
			_main.call_deferred("_quit")
			return _done("Closing.")
	return _failed("No such command: \"%s\". See remote_command_README.txt." % what)


# The helper's own obstacles, the multipliers over all of them, and every one put down by hand (with where it
# lies on this drive's ground). "all" { often, severe, stretch } sets the multipliers first.
func _obstacles(order: Dictionary) -> Dictionary:
	var all := Obstacles.shared()
	if order.get("all") is Dictionary:
		var whole: Dictionary = order["all"]
		all.often = clampf(_number(whole, "often", all.often), Obstacles.OFTEN.x, Obstacles.OFTEN.y)
		all.severe = clampf(_number(whole, "severe", all.severe), Obstacles.SEVERE.x, Obstacles.SEVERE.y)
		all.stretch = clampf(_number(whole, "stretch", all.stretch), Obstacles.STRETCH.x, Obstacles.STRETCH.y)
		_obstacles_changed()
	var out := _done("The helper's own obstacles, and those put down by hand.")
	out["all"] = { "often": all.often, "severe": all.severe, "stretch": all.stretch }
	out["kinds"] = all.kinds.map(_kind_told)
	out["from_collections"] = all.from_mods.map(func(kind: Dictionary) -> String: return "%s (%s)" % [kind["name"], kind["from"]])
	var placed := []
	for one in all.placed:
		var kind := all.kind_of(one["kind"])
		var row := { "name": kind.get("name", "(a kind no longer there)"), "size": one["size"], "flipped": one["flipped"], "place": one["place"] }
		if _main.driving != null:
			var x: float = _main.driving.ground.x_of(one["place"])
			if not is_nan(x):
				row["at_m"] = snappedf(x, 0.01)
		placed.append(row)
	out["placed"] = placed
	out["soils"] = Array(_main.soils.ids)
	out["surfaces"] = Obstacles.SURFACES.map(func(one: Array) -> String: return one[0]) + [Obstacles.TRACK]
	out["packs"] = Array(_main.packs)
	return out


# Make a kind of the helper's own from a whole kind object, live, or change the one of that name (it keeps its
# id, so every one of it put down stays and takes the new shape); or take one off the list ("remove": true).
func _obstacle(order: Dictionary) -> Dictionary:
	var all := Obstacles.shared()
	if order.get("remove") == true:
		var gone := _own_kind(String(order.get("name", "")))
		if gone.is_empty():
			return _failed("No obstacle \"%s\" of the helper's own. Send obstacles for the list." % String(order.get("name", "")))
		all.remove(gone)
		_obstacles_changed()
		return _done("\"%s\" is off the list, and every one of it that was put down." % gone["name"])
	var row: Variant = order.get("kind")
	var why := Obstacles.fault(row)
	if why != "":
		return _failed("No kind made: %s. \"kind\" is { name, shape (heights -1 to 1, shares of tall, evenly along length), length, tall, every_m, size [least, most], on, scatter, flips, not_on, not_in, soil, soil_m, holds_water }." % why)
	var whole := Obstacles.as_shared(row)
	var kind := _own_kind(String(row["name"]).strip_edges())
	var said := "changed"
	if kind.is_empty():
		whole["name"] = String(row["name"]).strip_edges()
		kind = all.take_in(whole)
		said = "made"
	for key: String in whole:
		kind[key] = whole[key]
	_obstacles_changed()
	var out := _done("\"%s\" %s: %s m long, %s m tall at size 1, %s." % [kind["name"], said, kind["length"], kind["tall"],
			"laid by chance about every %d m as well as where put" % roundi(kind["every_m"]) if kind["on"] and kind["scatter"] else "laid only where put"])
	out["name"] = kind["name"]
	out["obstacle_id"] = kind["id"]
	out["kind"] = _kind_told(kind)
	return out


# Put one or more of a kind down on this drive's ground at exact metres: they stay at that place on the map (on
# the proving ground, at those metres along it) for every drive after, until taken away.
func _put_obstacle(order: Dictionary) -> Dictionary:
	var driving: Driving = _main.driving
	if driving == null:
		return _failed("Not on a drive.")
	var all := Obstacles.shared()
	var kind := _own_kind(String(order.get("name", "")))
	if kind.is_empty():
		for one in all.from_mods:
			if one["name"] == String(order.get("name", "")):
				kind = one
	if kind.is_empty():
		return _failed("No obstacle \"%s\" of the helper's own or in a collection in use. Send obstacles for the list." % String(order.get("name", "")))
	var size := clampf(_number(order, "size", 0.5 * (kind["size"][0] + kind["size"][1])), Obstacles.SIZES.x, Obstacles.SIZES.y)
	var long: float = kind["length"] * size * all.stretch
	var first := NAN
	if order.has("from_m"):
		first = _number(order, "from_m", NAN)
	elif order.has("at_m"):
		first = _number(order, "at_m", NAN) - 0.5 * long
	if is_nan(first):
		return _failed("Give \"at_m\" (its middle) or \"from_m\" (its start), in game metres along this drive.")
	var count := clampi(int(_number(order, "count", 1)), 1, PUT_MOST)
	var apart := maxf(_number(order, "apart_m", long), long)
	var spans := []
	for n in count:
		var from := first + n * apart
		var to := from + long
		if driving.ground.obstacle_fits(from, to) == "":
			return _failed("Nothing put down: number %d (%.2f to %.2f m) does not fit there (water, two surfaces meeting, the start of the proving ground or off the ground laid).%s" % [n + 1, from, to, _fits_near(from, long)])
		for other in driving.ground.obstacles_between(from, to):
			if other["placed"] and other["to"] > from + 0.01 and other["from"] < to - 0.01:
				return _failed("Nothing put down: number %d (%.2f to %.2f m) would lie over a %s put down from %.2f to %.2f m. Send take_obstacles first." % [n + 1, from, to, other["kind"]["name"], other["from"], other["to"]])
		spans.append([from, to])
	for span: Array in spans:
		all.put(kind, driving.ground.place_of(0.5 * (span[0] + span[1])), size, order.get("flipped") == true)
	_obstacles_changed()
	var out := _done("Put down %d %s, %.2f times the size drawn, from %.2f to %.2f m." % [count, kind["name"], size, spans[0][0], spans[count - 1][1]])
	out["put"] = spans.map(func(span: Array) -> Dictionary: return { "from_m": snappedf(span[0], 0.01), "to_m": snappedf(span[1], 0.01) })
	out["size"] = size
	out["high_m"] = snappedf(all.severe * size * kind["tall"] * Array(kind["shape"]).reduce(func(most: float, high: float) -> float: return maxf(most, high), 0.0), 0.001)
	return out


# Take away what was put down by hand: on this drive's ground between "from_m" and "to_m", or "all": true
# everywhere; "name" takes only those of that kind.
func _take_obstacles(order: Dictionary) -> Dictionary:
	var all := Obstacles.shared()
	var name := String(order.get("name", ""))
	var before := all.placed.size()
	if order.get("all") == true:
		all.placed = all.placed.filter(func(one: Dictionary) -> bool: return name != "" and all.kind_of(one["kind"]).get("name", "") != name)
	else:
		var driving: Driving = _main.driving
		if driving == null or not (order.has("from_m") and order.has("to_m")):
			return _failed("On a drive give \"from_m\" and \"to_m\", or give \"all\": true.")
		var from := _number(order, "from_m", 0.0)
		var to := _number(order, "to_m", 0.0)
		all.placed = all.placed.filter(func(one: Dictionary) -> bool:
			var x: float = driving.ground.x_of(one["place"])
			return is_nan(x) or x < from or x > to or (name != "" and all.kind_of(one["kind"]).get("name", "") != name))
	var taken := before - all.placed.size()
	if taken > 0:
		_obstacles_changed()
	var out := _done("Took away %d." % taken)
	out["taken"] = taken
	return out



func _own_kind(name: String) -> Dictionary:
	for kind in Obstacles.shared().kinds:
		if kind["name"] == name:
			return kind
	return {}


static func _kind_told(kind: Dictionary) -> Dictionary:
	var told := kind.duplicate()
	told["shape"] = Array(kind["shape"]).map(func(high: float) -> float: return snappedf(high, 0.001))
	told["steepest_deg"] = snappedf(Obstacles.steepest_deg(kind), 0.1)
	return told


# Where near `from` one `long` would fit, in words for a refusal ("" if nowhere within 100 m).
func _fits_near(from: float, long: float) -> String:
	for step in range(1, 101):
		for x: float in [from + step, from - step]:
			if _main.driving.ground.obstacle_fits(x, x + long) != "":
				return " The nearest start that fits is %.0f m." % x
	return " Nothing fits within 100 m."


# The obstacles have changed: keep the file, and lay this drive's ground again (the rig stands still where it is).
func _obstacles_changed() -> void:
	Obstacles.shared().touch()
	if _main.driving != null:
		_main.driving.relay_ground()


# The mods folder as the game reads it now, added to an answer.
func _mods_told(out: Dictionary) -> Dictionary:
	var mods := Mods.look()
	var rows := []
	for one in mods.found:
		rows.append({ "id": one["id"], "name": one["name"], "author": one["author"], "version": one["version"], "holds": Mods.holds(one),
				"status": Mods.status(one), "covered": one["covered"], "from_format": one["from_format"], "bytes": one["bytes"],
				"rigs": one["rigs"].map(func(rig: Dictionary) -> String: return rig["name"]),
				"obstacles": one["obstacles"].map(func(kind: Dictionary) -> String: return kind["name"]), "settings": one["settings"].keys(),
				"parts": one["parts"].map(func(part: Dictionary) -> Dictionary: return { "shelf": part["shelf"], "id": part["id"], "name": part["name"] }) })
	out["mods"] = rows
	out["off"] = mods.off.map(func(one: Dictionary) -> String: return one["id"])
	out["order"] = mods.listed.map(func(one: Dictionary) -> String: return one["id"])
	out["turned_away"] = mods.refused.map(func(row: Dictionary) -> Dictionary: return { "what": ProjectSettings.globalize_path(row["what"]), "why": row["why"] })
	out["folder"] = ProjectSettings.globalize_path(Mods.home.get("folder", ""))
	out["maker"] = Mods.maker()
	out["collections_on"] = Array(Obstacles.shared().collections_on)
	out["mine_on"] = Obstacles.shared().mine_on
	out["laid_from_collections"] = Obstacles.shared().from_mods.map(func(kind: Dictionary) -> String: return "%s (%s)" % [kind["name"], kind["from"]])
	out["own_obstacles"] = Obstacles.shared().kinds.map(func(kind: Dictionary) -> Dictionary: return { "name": kind["name"], "id": kind["id"], "on": kind["on"] })
	out["own_settings_put_by"] = DirAccess.dir_exists_absolute(_main._beside_game(_main.SETTINGS_PUT_BY))
	return out


func _share(order: Dictionary) -> Dictionary:
	if order.get("maker") is String:
		Mods.keep_maker(order["maker"])
	var folder: String = Mods.home.get("folder", "")
	var build: String = Mods.home.get("build", "")
	var made := {}
	match String(order.get("what", "")):
		"rig":
			made = Mods.share_rig(_main.rig, Mods.maker(), folder, null, build)
		"obstacle":
			var kinds := Obstacles.shared().kinds.filter(func(kind: Dictionary) -> bool: return kind["name"] == String(order.get("name", "")))
			if kinds.is_empty():
				return _failed("No obstacle \"%s\" in the helper's list. Send mods for own_obstacles." % String(order.get("name", "")))
			made = Mods.share_obstacles([kinds[0]], kinds[0]["name"], Mods.maker(), folder, build)
		"collection":
			var mine := Obstacles.shared().kinds.filter(func(kind: Dictionary) -> bool: return kind["on"])
			if mine.is_empty():
				return _failed("None of the helper's own obstacles is in use.")
			made = Mods.share_obstacles(mine, String(order.get("name", "")), Mods.maker(), folder, build)
		"settings":
			made = Mods.share_settings(_main.own_settings(), String(order.get("name", "")), Mods.maker(), folder, build)
		_:
			return _failed("Give \"what\": \"rig\", \"obstacle\", \"collection\" or \"settings\".")
	var out := _done(made["said"]) if made["ok"] else _failed(made["said"])
	if made["ok"]:
		out["mod"] = made["id"]
	return out


func _mod_rig(order: Dictionary) -> Dictionary:
	if _main.driving != null or _main.garage_layer.visible:
		return _failed("Send map first: a rig is taken on the map screen.")
	for one in Mods.look().rigs():
		if one["name"] == String(order.get("name", "")) and String(order.get("mod", one["mod"])) == one["mod"]:
			var data: Variant = Mods.take_rig(one["file"], _main.catalog)
			if data == null:
				return _failed("That rig's file is no longer one the game reads.")
			var out := _rig({ "data": data })
			out["left_off"] = one["left_off"]
			return out
	return _failed("No rig \"%s\" in the mods. Send mods for what is there." % String(order.get("name", "")))


# What every soil's tuned values are now, by soil and by the tuning panel's keys.
func _soils_now() -> Dictionary:
	var out := {}
	var soils: SoilTable = _main.soils
	for soil in soils.ids.size():
		var values := {}
		for spec: Dictionary in TuningPanel.SLIDERS:
			if not (spec.get("rock", true) == false and soils.is_rock(soil)):
				values[spec["key"]] = snappedf(soils.value(soil, spec["key"]), 0.001)
		out[soils.ids[soil]] = values
	return out


func _route(order: Dictionary) -> Dictionary:
	if _main.driving != null or _main.garage_layer.visible:
		return _failed("Send map first: a route is laid on the map screen.")
	if order.has("pack"):
		var pack := String(order["pack"])
		if pack not in _main.packs:
			return _failed("No continent \"%s\". There are: %s." % [pack, ", ".join(_main.packs)])
		_main.change_pack(pack)
	var planner: RoutePlanner = _main.planner
	planner.scale_to(_number(order, "scale", _main.rules.game_m_per_real_km), _number(order, "heights", _main.rules.height_scale), _number(order, "water", _main.rules.water))
	var points: Variant = order.get("points")
	if not (points is Array) or points.size() < 2:
		return _failed("\"points\" must be two or more [lon, lat] pairs.")
	var why_not := planner.lay_route(points)
	if why_not != "":
		return _failed(why_not)
	_main.trip.save(_main._trip_path())
	var out := _done("Route laid: %.1f km on the map, %.1f km to drive." % [_main.trip.route.length_km(), _main.trip.route.length_km() * _main.rules.game_m_per_real_km / 1000.0])
	out["drive_km"] = snappedf(_main.trip.route.length_km() * _main.rules.game_m_per_real_km / 1000.0, 0.01)
	out["can_drive"] = planner.why_no_drive()
	return out


func _cruise(order: Dictionary) -> Dictionary:
	var driving: Driving = _main.driving
	if driving == null:
		return _failed("Not on a drive: send drive first.")
	if driving.on_foot.out and not driving.back_in_seat():
		return _failed("The driver is out of the seat and the rig is still moving.")
	var x := driving.position_x()
	var to := INF
	if order.has("for_m"):
		to = x + _number(order, "for_m", 0.0)
	elif order.has("to_km") and driving.ground is RouteGround:
		to = (driving.ground as RouteGround).x_at(_number(order, "to_km", 0.0))
	elif driving.ground.end_x < INF:
		to = driving.ground.end_x
	elif driving.ground.far_x() < INF:
		to = driving.ground.far_x() - 10.0
	if driving.ground.end_x < INF:
		to = minf(to, driving.ground.end_x)   # the route's end is where it arrives, however far it was told to go
	if to <= x:
		return _failed("That is behind the rig, or where it stands: it is at %.1f game m." % x)
	var cruise := driving.remote.cruise
	cruise.carry_on = not (order.get("carry_on") is bool) or order["carry_on"]
	cruise.reports = not (order.get("reports") is bool) or order["reports"]
	cruise.only_drives = not _helper_game   # the player's rig, money and reports are the player's
	cruise.begin(_number(order, "kmh", 30.0), _number(order, "careful_kmh", 8.0), to, x)
	return _done("The game is driving: %d km/h to %s." % [roundi(cruise.kmh), "%.0f game m" % to if to < INF else "wherever the drive goes"])


# A script's next step is run when its time has come, roaming lays its next route, and what the game's own
# driving has done goes in the diary.
func _play_on(delta: float) -> void:
	var driving: Driving = _main.driving
	var cruising: bool = driving != null and driving.remote.cruise.on
	if driving != null:
		for line in driving.remote.cruise.take_news():
			_log(line)
	if not _steps.is_empty():
		_wait -= delta
		if cruising or _wait > 0.0:
			return
		var step: Dictionary = _steps[_step]
		var result := _done("Waiting %s s." % step.get("seconds", 0)) if step["do"] == "wait" else _run(step)
		if step["do"] == "wait":
			_wait = _number(step, "seconds", 0.0)
		_log("script step %d of %d, %s: %s" % [_step + 1, _steps.size(), step["do"], result["said"]])
		_step += 1
		if _step >= _steps.size() or (not result["ok"] and not (step.get("go_on") is bool and step["go_on"])):
			_log("script ended%s" % ("" if result["ok"] or _step >= _steps.size() else ": that step was refused"))
			_steps = []
		return
	if _roam.is_empty() or cruising:
		return
	if _roam.has("hours") and (Time.get_ticks_msec() - int(_roam["began"])) / 3600000.0 >= _number(_roam, "hours", INF):
		_log("roaming ended: its hours are up, %d routes and %.0f km done" % [_roam["routes"], _roam["km"]])
		_roam = {}
		if driving != null:
			_main.back_to_map()
		return
	if driving != null:
		var cruise := driving.remote.cruise
		if cruise.ended == "player" or cruise.ended == "stopped":
			_log("roaming ended: %s" % ("the player has the pedals" if cruise.ended == "player" else "stopped"))
			_roam = {}
			return
		var from_km: float = _roam.get("from_km", 0.0)
		_main.back_to_map()   # keeps the place the rig got to
		_roam["km"] += maxf(_main.trip.at_km - from_km, 0.0)
		_log("roaming: route %d ended (%s) at km %.1f of %.1f; %d places given up on it" % [_roam["routes"], cruise.ended, _main.trip.at_km, _main.trip.route.length_km(), cruise.stuck.size()])
		if cruise.ended == "stuck" or cruise.ended == "broken down":
			_main.rig.read(_roam["rig"])   # to the workshop, and out again somewhere else
			_main.rig.save_file(_main.rig_path)
			_main.trip.route.clear()
			_main.trip.at_km = 0.0
			_log("roaming: the rig is put right and starts again somewhere else")
	_roam_on()


# Lay the next route to roam and set off along it.
func _roam_on() -> void:
	var planner: RoutePlanner = _main.planner
	if _roam.has("pack") and _main.map.pack != String(_roam["pack"]):
		_main.change_pack(String(_roam["pack"]))
	planner.scale_to(_number(_roam, "scale", _main.rules.game_m_per_real_km), _number(_roam, "heights", _main.rules.height_scale), _number(_roam, "water", _main.rules.water))
	if _roam.get("rigs") is Array and not _roam["rigs"].is_empty():
		var wanted := String(_roam["rigs"][int(_roam["routes"]) % _roam["rigs"].size()])
		var took := _rig({ "name": wanted })
		_log("roaming: rig %s: %s" % [wanted, took["said"]])
		if took["ok"]:
			_roam["rig"] = _main.rig.to_data(true)
	var map: MapData = _main.map
	var trip: Trip = _main.trip
	var from := trip.route.place_at(minf(trip.at_km, trip.route.length_km())) if trip.route.waypoints() > 0 else PackedFloat64Array()
	var km := maxf(_number(_roam, "km_each", 40.0), 1.0)
	for n in ROAM_TRIES:
		if from.is_empty():   # nowhere to go from: another place to start from
			from = PackedFloat64Array([randf_range(map.west, map.east), randf_range(map.south, map.north)])
		var way := randf() * TAU
		var to := [from[0] + km * sin(way) / (111.2 * maxf(cos(deg_to_rad(from[1])), 0.1)), from[1] + km * cos(way) / 111.2]
		if planner.lay_route([[from[0], from[1]], to]) == "" and planner.why_no_drive() == "":
			trip.save(_main._trip_path())
			_roam["routes"] += 1
			_roam["from_km"] = 0.0
			_log("roaming: route %d, %.1f km from %s to %s on %s" % [_roam["routes"], trip.route.length_km(), MapData.gps(from[0], from[1]), MapData.gps(to[0], to[1]), map.name])
			_main.drive_route()
			var cruise: Cruise = _main.driving.remote.cruise
			cruise.only_drives = false
			cruise.carry_on = true
			cruise.reports = not (_roam.get("reports") is bool) or _roam["reports"]
			cruise.begin(_number(_roam, "kmh", 30.0), _number(_roam, "careful_kmh", 8.0), _main.driving.ground.end_x, _main.driving.position_x())
			return
		if n >= ROAM_TRIES / 2 - 1:
			from = PackedFloat64Array()
	_log("roaming: no route found this time: trying again")


func _script_told() -> Dictionary:
	return { "on": not _steps.is_empty(), "step": _step, "of": _steps.size() }


func _roam_told() -> Dictionary:
	return { "on": not _roam.is_empty(), "routes": _roam.get("routes", 0), "km": snappedf(_roam.get("km", 0.0), 0.1) }


# A line in the helper's diary, with the time. Only the helper's game keeps one.
func _log(line: String) -> void:
	if not _helper_game:
		return
	var path: String = _main.HELPER_FOLDER.path_join(LOG_FILE)
	var file := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line("%s  %s" % [Time.get_datetime_string_from_system(false, true), line])


func _place(order: Dictionary) -> Dictionary:
	var driving: Driving = _main.driving
	if driving == null:
		return _failed("Not on a drive.")
	if driving.on_foot.out or driving.barges.holding():
		return _failed("The driver is out of the seat, or a barge has the rig.")
	var x := NAN
	if order.has("m"):
		x = _number(order, "m", NAN)
	elif order.has("km") and driving.ground is RouteGround:
		x = (driving.ground as RouteGround).x_at(_number(order, "km", NAN))
	if is_nan(x):
		return _failed("Give \"km\" (on a route) or \"m\".")
	var asked := clampf(x, driving.ground.near_x() + 5.0 if driving.ground.near_x() > -INF else x, driving.ground.far_x() - 5.0 if driving.ground.far_x() < INF else x)
	driving.place_rig_at(asked)
	var out := _done("The rig stands at %.1f game m." % driving.position_x())
	out["asked_m"] = snappedf(x, 0.01)
	if absf(driving.position_x() - x) > 1.0:   # set down ashore, or held inside the ground's ends
		out["said"] += " (%.1f m asked: %s)" % [x, "that was in a river, so it stands on the bank" if driving.ground.set_down_at(asked) != asked else "the ground ends there"]
	return out


# C, as the driver presses it: let the last rig pulled off its hitch (stopped), or hitch one backed up to.
func _hitch(order: Dictionary) -> Dictionary:
	var driving: Driving = _main.driving
	if driving == null:
		return _failed("Not on a drive.")
	if driving.towed == null:
		return _failed("The rig tows nothing: send tow on the map first.")
	if driving.on_foot.out:
		return _failed("The driver is out of the seat: send get_in.")
	driving.last_told = ""
	var did := false
	if order.has("which"):   # that one of the row, counted from 1 behind the rig
		var i := int(_number(order, "which", 0.0)) - 1
		if i < 0 or i >= driving.sim.trailer_count():
			return _failed("\"which\" is 1 to %d: the rigs towed, counted from the one on the rig's hitch." % driving.sim.trailer_count())
		var called := (driving.train[i]["rig"] as RigModel).name
		if driving.sim.hitched(i):
			if absf(driving.sim.rig_readings()["speed"]) > Driving.DOOR_SPEED:
				driving.last_told = "Stop to let it off the hitch"
			else:
				driving.sim.unhitch(i)
				driving.last_told = "%s is off its hitch" % called
				did = true
		elif driving.sim.rehitch(Driving.HITCH_REACH, i):
			driving.last_told = "%s hitched" % called
			did = true
		else:
			driving.last_told = "%s's coupling is %.2f m from its ball: back up to it" % [called, driving.sim.coupling_gap(i)]
	else:
		did = driving.hitch_or_unhitch()
	var out := _done(driving.last_told) if did else _failed(driving.last_told if driving.last_told != "" else "Nothing to hitch or let off.")
	out["towing"] = driving.towing_told()
	return out


# Put a rig behind the helper's rig to tow (on the map): see HELP.
func _tow(order: Dictionary) -> Dictionary:
	if _main.driving != null or _main.garage_layer.visible:
		return _failed("Send map first: what the rig tows is set on the map screen.")
	var rig: RigModel = _main.rig
	var catalog: PartsCatalog = _main.catalog
	if order.get("none") is bool and order["none"]:
		rig.trailer = {}
		rig.save_file(_main.rig_path)
		return _done("The rig tows nothing.")
	var data: Variant = order.get("data")
	if order.get("ready") is String:
		if String(order["ready"]) not in RigHitch.READY_MADE:
			return _failed("\"ready\" is one of %s." % ", ".join(RigHitch.READY_MADE))
		data = JsonFile.read(RigHitch.READY_MADE_AT % order["ready"])
	elif not (data is Dictionary):
		var wanted := String(order.get("name", ""))
		data = _main.garage.shelf.take(wanted)
		if data == null:
			data = RigShelf.new(_main.players_rigs_folder()).take(wanted)
		if data == null:
			return _failed("Give \"ready\" (a ready-made trailer), \"name\" (a rig on a shelf) or \"data\" (a rig file).")
	if not (data is Dictionary) or _rig_faults(data) != "":
		return _failed("That is not a rig the game can read: %s" % (_rig_faults(data) if data is Dictionary else "no rig file"))
	for key: String in ["hitch", "towbar"]:
		if order.has(key) and not (order[key] is String and catalog.part(order[key]).has(key)):
			return _failed("\"%s\" is the id of a %s part (send parts)." % [key, "tow hitch" if key == "hitch" else "towbar"])
	var had := RigHitch.of(rig)
	var had_id: String = "" if had.is_empty() else String(rig.parts[had["part"]]["part"])
	if order.get("hitch") is String and had_id != order["hitch"]:   # the hitch asked for, in place of any other
		var at := _end_place(rig, false, -1.0) + Vector2(-0.05, 0.0)
		for i in range(rig.parts.size() - 1, -1, -1):
			if catalog.part(rig.parts[i]["part"]).has("hitch"):
				at = rig.parts[i]["at"]
				rig.remove_part(i)
		rig.add_part(order["hitch"], at, false)
	var hitch := RigHitch.of(rig)
	if hitch.is_empty():
		return _failed("The rig has no tow hitch on its frame: give \"hitch\" (a part id under Tow hitches) to put one on its tail.")
	var whole: Dictionary = (data as Dictionary).duplicate(true)
	if not (order.get("its_row") is bool and order["its_row"]):
		whole.erase("trailer")   # a saved rig may tow a trailer of its own: left in the yard unless asked for
	var towed := RigModel.new(catalog)
	towed.read(whole)
	towed.put_right()
	if order.get("towbar") is String:   # pinned to its nose, as near level with the ball as its frame allows
		var ball_high: float = hitch["at"].y - RigHitch.floor_of(rig)
		towed.add_part(order["towbar"], _end_place(towed, true, ball_high + RigHitch.floor_of(towed)) + Vector2(0.05, 0.0), false)
	var kept := RigHitch.readable(towed.to_data(true), catalog)
	if kept.is_empty():
		return _failed("That rig cannot be towed (it may tow more than %d in a row)." % RigHitch.MOST_TOWED)
	var heavy := RigHitch.weight(towed)
	var bar := RigHitch.towbar(towed)
	var made_for: float = minf(hitch["tow_kg"], bar["tow_kg"]) if not bar.is_empty() else hitch["tow_kg"]
	if heavy > OVER_RATING * made_for and not (order.get("anyway") is bool and order["anyway"]):
		var out := _failed("%s weighs %d kg: far more than the %s is made to tow (%d kg). Give a stronger \"hitch\" or \"towbar\", or \"anyway\": true." % [towed.name, roundi(heavy),
				String(hitch["name"] if made_for == hitch["tow_kg"] else bar["name"]).to_lower(), roundi(made_for)])
		out["towed_kg"] = roundi(heavy)
		out["tow_kg"] = roundi(made_for)
		out["over_rating"] = true
		return out
	rig.trailer = kept
	rig.save_file(_main.rig_path)
	var held := RigHitch.towed(rig)
	var out := _done("Towing %s on the %s.%s" % [held.name, String(hitch["name"]).to_lower(),
			" More than it is made to tow (%d kg): it may tear off." % roundi(made_for) if heavy > made_for else ""])
	out["over_rating"] = heavy > made_for
	out["ball_kg"] = roundi(RigHitch.on_ball(held))
	out["towed_kg"] = roundi(RigHitch.weight(held))
	out["tow_kg"] = roundi(made_for)
	out["towbar"] = RigHitch.towbar(held).get("name", "")
	out["bar_rise_m"] = snappedf(RigHitch.bar_rise(rig, hitch, held), 0.001)
	out["needs_towbar"] = RigHitch.needs_towbar(held)
	out["long_m"] = snappedf(RigHitch.train_long(rig), 0.01)
	return out


# A node at one end of a rig's frame (front: the nose, else the tail): of those within 0.4 m of that end, the
# one whose height is nearest `high` (rig frame; -1: the lowest).
static func _end_place(rig: RigModel, front: bool, high: float) -> Vector2:
	var end := -INF if front else INF
	for key in rig.nodes:
		end = maxf(end, rig.nodes[key].x) if front else minf(end, rig.nodes[key].x)
	var best := Vector2(end, 0.0)
	var miss := INF
	for key in rig.nodes:
		var at: Vector2 = rig.nodes[key]
		if absf(at.x - end) > 0.4:
			continue
		var off := at.y if high == -1.0 else absf(at.y - high)
		if off < miss:
			miss = off
			best = at
	return best


func _rig(order: Dictionary) -> Dictionary:
	if _main.driving != null or _main.garage_layer.visible:
		return _failed("Send map first: a rig is taken on the map screen.")
	var data: Variant = order.get("data")
	if not (data is Dictionary):
		var wanted := String(order.get("name", ""))
		data = _main.garage.shelf.take(wanted)
		if data == null:
			data = RigShelf.new(_main.players_rigs_folder()).take(wanted)
		if data == null:
			return _failed("No rig \"%s\" on either shelf. Send rigs for their names." % wanted)
	var wrong := _rig_faults(data)
	if wrong != "":
		return _failed(wrong)
	var rig: RigModel = _main.rig
	rig.read(data)
	rig.put_right()   # a rig put by bent comes off the shelf straight
	rig.save_file(_main.rig_path)
	if order.get("keep") is bool and order["keep"]:
		_main.garage.shelf.keep(rig)
	_main.book.fit_tank(_main.haulage.tank_of(rig), _main.haulage)
	_main.planner.show_trip()
	var check := RigCheck.new(rig)
	var tank: Dictionary = _main.haulage.tank_of(rig)
	var out := _done("The rig is \"%s\"." % rig.name)
	out["kg"] = roundi(_main._rig_kg())
	out["long_m"] = snappedf(rig.long(), 0.01)
	out["tank_l"] = tank["holds"]
	out["can_drive"] = check.can_drive()
	out["problems"] = Array(check.problems())
	return out


# What is wrong with a rig file's contents that would stop the game reading it; "" if nothing. (What the rig
# then cannot do is another matter: RigCheck tells that.)
func _rig_faults(data: Dictionary) -> String:
	if not (data.get("format") is float or data.get("format") is int) or int(data["format"]) != RigModel.FORMAT:
		return "A rig file has \"format\": %d." % RigModel.FORMAT
	if not (data.get("nodes") is Dictionary) or not (data.get("tubes") is Array) or data["tubes"].is_empty():
		return "A rig has \"nodes\" { name: [x, y] } and \"tubes\" [[node, node], ...]: a frame of at least one tube."
	for key: Variant in data["nodes"]:
		if not _is_place(data["nodes"][key]):
			return "Node \"%s\" is not [x, y]." % key
	for pair: Variant in data["tubes"]:
		if not (pair is Array and pair.size() == 2 and data["nodes"].has(pair[0]) and data["nodes"].has(pair[1])):
			return "Each tube is [node, node], both among \"nodes\"."
	for list: Array in [["parts", ["part"], ["at"]], ["stations", ["axle", "tyre", "coilover"], ["hub"]]]:
		if data.has(list[0]) and not (data[list[0]] is Array):
			return "\"%s\" is a list." % list[0]
		for one: Variant in data.get(list[0], []):
			if not (one is Dictionary):
				return "Each of \"%s\" is an object." % list[0]
			for key: String in list[1]:
				if not (one.get(key) is String):
					return "Each of \"%s\" names its \"%s\"." % [list[0], key]
			for key: String in list[2]:
				if not _is_place(one.get(key)):
					return "Each of \"%s\" has \"%s\": [x, y]." % [list[0], key]
	for station: Dictionary in data.get("stations", []):
		for key: String in ["arm_pivot", "shock_top"]:
			if not (station.get(key) is String and data["nodes"].has(station[key])) and not _is_place(station.get(key)):
				return "A station's \"%s\" is a node's name or [x, y]." % key
	return ""


static func _is_place(value: Variant) -> bool:
	return value is Array and value.size() == 2 and (value[0] is float or value[0] is int) and (value[1] is float or value[1] is int)


static func _number(order: Dictionary, key: String, otherwise: float) -> float:
	var value: Variant = order.get(key)
	return float(value) if value is float or value is int else otherwise


static func _done(said: String) -> Dictionary:
	return { "ok": true, "said": said }


static func _failed(said: String) -> Dictionary:
	return { "ok": false, "said": said }
