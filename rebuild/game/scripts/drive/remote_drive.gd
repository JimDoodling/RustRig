class_name RemoteDrive
extends RefCounted
## Another program at the wheel: a helper that tests the game by driving it. It cannot hold a key down as a
## person does, so it keeps a small file fresh with where the pedals stand, and the game reads the file as
## the driver's feet for as long as it stays fresh. Gone quiet for FRESH_FOR, the rig is braked to a stop:
## it never drives on by itself. A chip on the dash says who is driving, and the moment the player touches
## a driving key the controls are theirs again, until the helper asks anew. What the helper needs to know
## of the drive is written back for it a few times a second. HELP is the whole of it, for whoever writes
## the helper; the game leaves it beside the two files.

const DRIVE_FILE := "user://remote_drive.json"
const STATE_FILE := "user://remote_state.json"
const HELP_FILE := "user://remote_drive_README.txt"
const FRESH_FOR := 1.0       # seconds without a new `seq` before the helper is taken to have gone quiet
const HOLD_MOST := 10.0     # the longest "hold_for" a helper may ask: pedals that stand this long with no new word
const GIVEN_UP := 10.0       # and before the controls are no longer held for it
const LOOK_LIVE := 1.0 / 30.0   # seconds between looks at the file while there is one,
const LOOK_IDLE := 0.5          # and while there is none
const STATE_EVERY := 0.2     # seconds between writings of the state
const STOP_BRAKE := 0.6      # the share of full braking that stops the rig when the helper goes quiet
const RANGES: Array[String] = ["high", "low", "crawl"]
const SELECTORS := { "drive": RigSim.SELECT_DRIVE, "first": RigSim.SELECT_FIRST, "second": RigSim.SELECT_SECOND }
const HELP := """RustRig: driving the rig from another program
=============================================

Write this file, in this folder, and keep writing it:   remote_drive.json
Read this one, which the game writes 5 times a second while yours is there:   remote_state.json
(With the helper's own game open, "Play as helper.bat", the pedals are that game's alone: the player's
own game, if it is open too, leaves this file be.)

remote_drive.json, one JSON object:
  "seq"        number   REQUIRED. Change it with every write (a counter or a clock). The game takes the
                        controls to be fresh for 1.0 second after the last change of seq.
  "engage"     number   REQUIRED to take the controls: any number. When the player takes the controls back,
                        this value is refused from then on: write a different one to take them again.
  "throttle"   -1 to 1  Above 0 the pedal that goes forward, under 0 the one that goes back, as the D and A
                        keys: going forward, the back pedal brakes, and held at a standstill for a quarter
                        of a second it puts the gearbox in reverse (and the other way about).
  "brake"      0 to 1   The foot brake, whichever way the rig is going.
  "handbrake"  true/false   On for as long as it is true.
  "lights"     true/false   Optional. The lamps, if the rig has any.
  "four_wheel" true/false   Optional. The front drive in or out.
  "range"      "high", "low" or "crawl"   Optional. Changes only when the rig is all but stopped.
  "selector"   "drive", "first" or "second"   Optional. The gear lever.
  "reverse"    true/false   Optional. The gearbox in reverse (true) or forward (false), changed once the rig
                        is all but stopped; then "throttle" above 0 drives it that way. Without it, a
                        throttle under 0 held at a standstill puts it in reverse, as the A key does.
  "hold_for"   seconds  Optional, 1 to 10 (1 if left out): how long these pedals stand with no new seq
                        before the game takes the helper to have gone quiet. For a helper that can only
                        write every few seconds: set it a little longer than the time between writes.
  "reset"      number   Optional. Each time it changes, the rig is set back on its wheels where it is.
  "name"       text     Optional, 12 letters at most: what the chip on the dash calls you. "REMOTE" if left out.
  "tilt" is read and not used: this game has no lean control.
Anything left out reads as nothing pressed. A file that cannot be read (half written) is skipped: the last
good one stands until it goes stale. Write it whole each time; 10 to 30 times a second is plenty.

What happens:
  - While seq is fresh and engage is not refused, the pedals are yours and the dash shows a chip with your
    name. The game looks at the file 30 times a second.
  - No new seq for 1.0 second (or "hold_for"): the pedals are let go and the rig is braked to a stop (the chip says
    "NO SIGNAL"). A new seq picks up where it left off. After 10 seconds the controls are let go altogether.
  - The player touches a driving key or pad button (go, back, handbrake, gears, range, four wheel drive,
    lamps, reset): the controls are theirs at once, the dash says so, and your engage value is refused.
    So do not send those keys yourself while you drive: use the fields above.
  - It works on a drive only (a route or the proving ground), with the driver in the seat and the rig not
    on a barge. Starting a drive from the map is still a key press or a click for now.

remote_state.json, one JSON object, written on a drive while remote_drive.json exists, or once a command has been sent (remote_command_README.txt):
  "control"    "remote" (you are driving), "lost" (you went quiet: braking), "player" (the player took the
               controls back from the engage value you are sending), "auto" (the game is driving for you:
               remote_command_README.txt, "cruise"), "none"
  "seq"        the last seq the game read from you      "t"  seconds since this drive began
  "at_m", "km", "height_m", "pitch_deg"                 where the rig is along the drive, and how it sits
  "speed_kmh" (signed: under 0 backing up), "rpm", "gear", "selector", "reversing", "range", "four_wheel",
  "handbrake", "lamps", "throttle", "brake"             the controls as the game has them
  "pedals_read" { "go", "back", "brake", "live", "lost", "quiet_s", "hold_for", "engage_refused" }   what the
               game has from your file now: "lost" true means it went quiet (no new seq for "hold_for"
               seconds, "quiet_s" since the last) and the rig is held with the stopping brake
  "wheels"     for each axle from the front: { "on": the ground's name or "in the air", "sunk_cm", "slipping" }
  "top_line"   the line at the top of the screen (km, height, country, obstacle, time)
  "obstacle"   the obstacle the rig is on or coming to, "" if none
  "broken"     what is broken on the rig, a list of words        "fuel_l", "tank_l", "dry"
  "on_foot", "on_barge"   the driver is out of the seat; a barge has the rig (your pedals wait)
  "build"      which build of the game this is
"""

var live := false        # the helper has the controls
var lost := false        # it has them and has gone quiet: the rig is being braked to a stop
var name := "REMOTE"
var go := 0.0            # the pedals as it holds them
var back := 0.0
var brake := 0.0
var handbrake := false
var wants := {}          # the switches it asks for: lights, four_wheel (bool), range, selector (String)
var reset_asked := false
var taken_back := false  # the player took the controls from the engagement the helper is still sending
var seq: Variant = null  # the last one read
var cruise := Cruise.new()   # the game's own driving for a helper: while it is on, it has the pedals
var _cruised := false
var _engage: Variant = null
var _refused: Variant = null
var _reset: Variant = null
var _quiet := INF        # seconds since seq last changed
var hold_for := FRESH_FOR   # how long the last pedals stand without a new seq (the helper's "hold_for")
var _look_in := 0.0
var _state_in := 0.0
var _there := false      # there is a drive file: the state is written for it
var _looked := false     # the file has been looked for once on this drive

static var _help_left := false


func _init() -> void:
	if not _help_left:
		_help_left = true
		var has := FileAccess.get_file_as_string(HELP_FILE) if FileAccess.file_exists(HELP_FILE) else ""
		if has != HELP:
			var file := FileAccess.open(HELP_FILE, FileAccess.WRITE)
			if file != null:
				file.store_string(HELP)


## `delta` seconds have gone by: look at the helper's file when it is time to, and say where it stands.
func look(delta: float) -> void:
	_quiet += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_LIVE if _there else LOOK_IDLE
		_there = FileAccess.file_exists(DRIVE_FILE)
		if _there:
			var order: Variant = JSON.parse_string(FileAccess.get_file_as_string(DRIVE_FILE))
			# with the helper's own game open beside the player's, the file is for that game: this one takes
			# nothing from it and writes no state over that game's
			var theirs := RemoteCommands.helpers_game_up()
			if order is Dictionary and order.has("seq") and order["seq"] != seq:
				seq = order["seq"]
				if _looked and not theirs:   # a file that was lying there when the drive began is an old one: nobody is writing it
					_quiet = 0.0
					_take(order)
			if theirs:
				_there = false
				cruise.end("stopped")
		_looked = true
	if _quiet <= hold_for and _engage != null and _engage != _refused:
		live = true
		lost = false
	elif live:
		lost = true
		go = 0.0
		back = 0.0
		handbrake = false
		brake = STOP_BRAKE
		wants.clear()
		if _quiet > GIVEN_UP:
			_let_go()
	if cruise.on:   # the game is driving for the helper: its pedals, whatever the file says
		_cruised = true
		live = true
		lost = false
		go = cruise.go
		back = cruise.back
		brake = cruise.brake
		handbrake = cruise.handbrake
		wants = cruise.wants.duplicate()   # its own copy: the file's orders and a file gone quiet clear `wants`, never what the game's driving asks
		reset_asked = reset_asked or cruise.reset_asked
		cruise.reset_asked = false
	elif _cruised:
		_cruised = false
		wants = {}
		_let_go()


## The player has touched the controls: they are the player's, until the helper asks anew.
func release() -> void:
	cruise.end("player")
	_cruised = false
	wants = {}
	_refused = _engage
	taken_back = true
	_let_go()


## Who has the controls, for the state: "remote", "lost", "player" or "none".
func control() -> String:
	return "auto" if cruise.on else "lost" if live and lost else "remote" if live else "player" if taken_back else "none"


## What the dash's chip says: nothing when the helper is not driving.
func chip() -> String:
	return "" if not live else "AUTO DRIVE" if cruise.on else name + ": NO SIGNAL" if lost else name + " DRIVING"


## Write the state for the helper, when there is a helper and it is time to: `state` is called for it.
func tell(delta: float, state: Callable) -> void:
	_state_in -= delta
	if _state_in > 0.0:
		return
	_state_in = STATE_EVERY
	# a helper is there if it writes the pedals' file, or has sent this game a command since it was started
	# (a cruise needs no pedals' file) and this is still the game its commands are for
	if not _there and (not RemoteCommands.heard or RemoteCommands.helpers_game_up()):
		return
	var now: Dictionary = state.call()
	now["control"] = control()
	now["seq"] = seq
	write_whole(STATE_FILE, JSON.stringify(now))


func _let_go() -> void:
	live = false
	lost = false
	go = 0.0
	back = 0.0
	brake = 0.0
	handbrake = false
	wants.clear()
	reset_asked = false


## Writes `text` to `path` so that a reader never finds it half written: whole into a file beside it, then
## put in its place. Where the old one cannot be moved aside (the helper has it open just now), written as it
## is, or skipped till the next time if that cannot be done either.
static func write_whole(path: String, text: String) -> void:
	var beside := path + ".part"
	var file := FileAccess.open(beside, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
		var dir := DirAccess.open(path.get_base_dir())
		if dir != null and dir.rename(beside.get_file(), path.get_file()) == OK:
			return
		DirAccess.remove_absolute(ProjectSettings.globalize_path(beside))
	file = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)


func _take(order: Dictionary) -> void:
	_engage = order.get("engage")
	if _engage != _refused:
		taken_back = false
	hold_for = clampf(_number(order, "hold_for"), FRESH_FOR, HOLD_MOST) if order.has("hold_for") else FRESH_FOR
	var throttle := clampf(_number(order, "throttle"), -1.0, 1.0)
	go = maxf(throttle, 0.0)
	back = maxf(-throttle, 0.0)
	brake = clampf(_number(order, "brake"), 0.0, 1.0)
	handbrake = order.get("handbrake") is bool and order["handbrake"]
	if order.get("name") is String and order["name"].strip_edges() != "":
		name = String(order["name"]).strip_edges().left(12).to_upper()
	wants.clear()
	for key: String in ["lights", "four_wheel"]:
		if order.get(key) is bool:
			wants[key] = order[key]
	if order.get("range") is String and order["range"] in RANGES:
		wants["range"] = order["range"]
	if order.get("reverse") is bool:
		wants["reverse"] = order["reverse"]
	if order.get("selector") is String and SELECTORS.has(order["selector"]):
		wants["selector"] = order["selector"]
	if order.has("reset") and order["reset"] != _reset:
		reset_asked = _reset != null   # the first one seen is where the count starts
		_reset = order["reset"]


static func _number(order: Dictionary, key: String) -> float:
	var value: Variant = order.get(key)
	return float(value) if value is float or value is int else 0.0
