extends RefCounted
## Key rebinding and gamepad input. The game's handlers are written against each action's default key; this layer
## translates pressed keys into those defaults (translate) and answers held-key questions through the bindings
## (held), so any action can sit on any key.
## A gamepad works through the same layer, with its own bindings (every action can sit on any pad button or trigger):
## a pad button press arrives as its action's default key (pad_event). The left stick moves (drives, walks, tilts,
## climbs); the right stick moves the mouse cursor (aim, pick); the Fire and Alt actions (RT / LT by default) click
## the left and right mouse buttons there. The pad is whichever controller is connected (not only slot 0).
## Bindings and pad settings (deadzone, cursor speed, invert Y) live in settings.cfg.

const PATH := "user://settings.cfg"
## [id, label, default key]
const ACTIONS := [
	["right", "Drive right", KEY_D], ["left", "Drive left", KEY_A], ["tilt_up", "Tilt up", KEY_W], ["tilt_down", "Tilt down", KEY_S],
	["brake", "Brake / jump", KEY_SPACE], ["thrust", "Thrusters", KEY_SHIFT], ["exit", "Get out / board", KEY_E],
	["build", "Build mode", KEY_B], ["drone", "Drone", KEY_Q], ["winch", "Winch", KEY_T], ["drill", "Drill arm / salvage", KEY_F],
	["latch", "Latch / dock", KEY_L], ["bridge", "Bridge", KEY_X], ["mine", "Lay mine", KEY_M], ["smoke", "Smoke", KEY_Y],
	["lights", "Lights", KEY_I], ["rotors", "Rotors / dump pack stone", KEY_V], ["anchors", "Anchors", KEY_END], ["recover", "Recover rig", KEY_BACKSPACE],
	["craft", "Machines", KEY_K], ["research", "Research", KEY_U], ["workshop", "Workshop", KEY_C], ["logic", "Logic", KEY_O],
	["dump", "Cargo", KEY_J], ["trade", "Trade", KEY_N], ["command", "Command mode", KEY_Z], ["help", "Help", KEY_H],
	["rotate", "Rotate part / low range", KEY_R], ["park", "Parking brake", KEY_PERIOD],
	["layer_up", "Bump part forward", KEY_BRACKETRIGHT], ["layer_down", "Bump part back", KEY_BRACKETLEFT],
	["map", "Road log (map)", KEY_TAB], ["turn", "Turn the rig round", KEY_SLASH],
]
## actions only a pad needs (the keyboard has a mouse and Esc): [id, label, what it does]
const PAD_ONLY := [["fire", "Fire / place (left click)", "mouse_l"], ["alt", "Remove / alt (right click)", "mouse_r"],
	["menu", "Menu", "esc"]]
## pad codes: Godot's JoyButton values, plus the two triggers read as buttons
const TRIG_L := 100
const TRIG_R := 101
const NONE := -1
## default pad layout
const PAD_DEFAULT := {"brake": JOY_BUTTON_A, "exit": JOY_BUTTON_B, "winch": JOY_BUTTON_X, "build": JOY_BUTTON_Y,
	"drone": JOY_BUTTON_LEFT_SHOULDER, "thrust": JOY_BUTTON_RIGHT_SHOULDER, "help": JOY_BUTTON_BACK, "menu": JOY_BUTTON_START,
	"drill": JOY_BUTTON_DPAD_UP, "recover": JOY_BUTTON_DPAD_DOWN, "latch": JOY_BUTTON_DPAD_LEFT, "bridge": JOY_BUTTON_DPAD_RIGHT,
	"lights": JOY_BUTTON_RIGHT_STICK, "command": JOY_BUTTON_LEFT_STICK, "fire": TRIG_R, "alt": TRIG_L}
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L-stick click",
	JOY_BUTTON_RIGHT_STICK: "R-stick click", JOY_BUTTON_BACK: "View / Back", JOY_BUTTON_START: "Menu / Start",
	JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right", JOY_BUTTON_MISC1: "Share",
	TRIG_L: "LT", TRIG_R: "RT", NONE: "-"}

var bound := {}      # default key -> the key it is bound to now (only for rebound actions)
var _rev := {}       # bound key -> default key
var pad := {}        # action id -> pad code (every action; NONE for unbound)
var deadzone := 0.2
var cursor_speed := 900.0   # px/s at full right-stick deflection
var invert_y := false
var device := ""            # the controller the player picked (its name); "" = automatic (a gamepad first)
var capture := Callable()   # set while the Controls screen waits for a pad press: gets the code instead of the game
var _trig := {TRIG_L: false, TRIG_R: false}
var typing := false         # a text box has the keyboard (the inventory's search): held keys don't drive

func load_file() -> void:
	var cf := ConfigFile.new()
	bound = {}
	var ok := cf.load(PATH) == OK
	if ok and cf.has_section("keys"):
		for a in ACTIONS:
			var k: int = int(cf.get_value("keys", a[0], a[2]))
			if k != a[2]:
				bound[a[2]] = k
	pad = PAD_DEFAULT.duplicate()
	for id in _all_ids():
		if not pad.has(id):
			pad[id] = NONE
		if ok and cf.has_section_key("pad", id):
			pad[id] = int(cf.get_value("pad", id, pad[id]))
	if ok:
		deadzone = float(cf.get_value("pad_settings", "deadzone", deadzone))
		cursor_speed = float(cf.get_value("pad_settings", "cursor_speed", cursor_speed))
		invert_y = bool(cf.get_value("pad_settings", "invert_y", invert_y))
		device = String(cf.get_value("pad_settings", "device", device))
	_rebuild()

func save_file() -> void:
	var cf := ConfigFile.new()
	cf.load(PATH)
	for a in ACTIONS:
		cf.set_value("keys", a[0], key_for(a[2]))
	for id in pad:
		cf.set_value("pad", id, int(pad[id]))
	cf.set_value("pad_settings", "deadzone", deadzone)
	cf.set_value("pad_settings", "cursor_speed", cursor_speed)
	cf.set_value("pad_settings", "invert_y", invert_y)
	cf.set_value("pad_settings", "device", device)
	cf.save(PATH)

func _all_ids() -> Array:
	var out := []
	for a in ACTIONS:
		out.append(a[0])
	for a in PAD_ONLY:
		out.append(a[0])
	return out

func _rebuild() -> void:
	_rev = {}
	for d in bound:
		_rev[bound[d]] = d

func key_for(default_key: int) -> int:
	return int(bound.get(default_key, default_key))

func key_name(default_key: int) -> String:
	return OS.get_keycode_string(key_for(default_key))

## bind an action to a key; an action that already had that key swaps onto this one's old key
func rebind(default_key: int, key: int) -> void:
	var old := key_for(default_key)
	for a in ACTIONS:
		if a[2] != default_key and key_for(a[2]) == key:
			_assign(a[2], old)
	_assign(default_key, key)
	_rebuild()

func _assign(default_key: int, key: int) -> void:
	if key == default_key:
		bound.erase(default_key)
	else:
		bound[default_key] = key

## bind an action to a pad button or trigger; an action that already had it swaps onto this one's old one
func rebind_pad(id: String, code: int) -> void:
	var old: int = int(pad.get(id, NONE))
	for other in pad:
		if other != id and int(pad[other]) == code:
			pad[other] = old
	pad[id] = code

func pad_name_of(id: String) -> String:
	if int(pad.get(id, NONE)) == NONE and id in ["right", "left", "tilt_up", "tilt_down"]:
		return "Left stick"
	return String(PAD_NAMES.get(int(pad.get(id, NONE)), "Button %d" % int(pad.get(id, NONE))))

func reset() -> void:
	bound = {}
	pad = PAD_DEFAULT.duplicate()
	for id in _all_ids():
		if not pad.has(id):
			pad[id] = NONE
	deadzone = 0.2
	cursor_speed = 900.0
	invert_y = false
	device = ""
	_rebuild()

## the controller the game reads: the one the player picked; else the first one Godot knows as a gamepad (a flight
## stick, wheel or pedals can sit in an earlier slot and must not steal the pad); else the first connected; -1: none
func pad_id() -> int:
	var ids := Input.get_connected_joypads()
	if ids.is_empty():
		return -1
	if device != "":
		for i in ids:
			if Input.get_joy_name(i) == device:
				return int(i)
	var best := -1
	var best_s := -99
	for i in ids:
		var s := _pad_score(Input.get_joy_name(i), Input.is_joy_known(i))
		if s > best_s:
			best_s = s
			best = int(i)
	return best

## how much a device looks like a gamepad: named like one (Xbox, PlayStation, Switch, 8BitDo ...) first; flight sticks,
## throttles, rudder pedals and wheels last
const PAD_WORDS := ["xbox", "xinput", "gamepad", "game pad", "controller", "dualsense", "dualshock", "ps4", "ps5",
	"wireless", "pro controller", "8bitdo", "joy-con", "f310", "f710", "steam"]
const SIM_WORDS := ["t16000", "t.16000", "hotas", "throttle", "rudder", "pedal", "wheel", "flight", "stick", "x52", "x56",
	"warthog", "twcs", "yoke", "button box", "g29", "g920"]
static func _pad_score(name: String, known: bool) -> int:
	var n := name.to_lower()
	for w in SIM_WORDS:
		if w in n:
			return -10
	for w in PAD_WORDS:
		if w in n:
			return 10
	return 1 if known else 0

func pad_label() -> String:
	var p := pad_id()
	if p < 0:
		return "No controller detected"
	return ("%s" if device != "" else "Auto: %s") % Input.get_joy_name(p)

## the Controls screen's controller picker: automatic, then each connected device in turn
func cycle_device(dir: int) -> void:
	var opts: Array = [""]
	for i in Input.get_connected_joypads():
		opts.append(Input.get_joy_name(i))
	var k: int = maxi(0, opts.find(device))
	device = String(opts[(k + dir + opts.size()) % opts.size()])

## a key event as the handlers expect it (keycode = the action's default key), or null for a key whose action has
## moved elsewhere; keys no action uses pass through unchanged
func translate(ev: InputEventKey):
	if ev.has_meta("pad"):
		return ev
	var k: int = ev.keycode
	if _rev.has(k):
		var e: InputEventKey = ev.duplicate()
		e.keycode = _rev[k]
		e.physical_keycode = _rev[k]
		return e
	if bound.has(k):
		return null
	return ev

func _action_of(code: int) -> String:
	for id in pad:
		if int(pad[id]) == code:
			return id
	return ""

func _default_key(id: String) -> int:
	for a in ACTIONS:
		if a[0] == id:
			return a[2]
	return KEY_NONE

## what pressing (or letting go of) the pad control `code` does: a key event (already the action's default key), a
## mouse click at the cursor, or null
func _event_for(code: int, pressed: bool, vp: Viewport = null):
	var id := _action_of(code)
	if id == "":
		return null
	if id == "fire" or id == "alt":
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT if id == "fire" else MOUSE_BUTTON_RIGHT
		m.pressed = pressed
		if vp != null:
			m.position = vp.get_mouse_position()
			m.global_position = m.position
		return m
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE if id == "menu" else _default_key(id)
	if e.keycode == KEY_NONE:
		return null
	e.physical_keycode = e.keycode
	e.pressed = pressed
	e.set_meta("pad", true)   # already the action's default key: translate() must not remap it again
	return e

## a gamepad button as the event it stands for, or null. A click (Fire / Alt) is fed to Godot's input, so menus and
## buttons under the cursor get it too, and null comes back
func pad_event(ev: InputEventJoypadButton, vp: Viewport = null):
	if capture.is_valid():
		return null
	var e = _event_for(ev.button_index, ev.pressed, vp)
	if e is InputEventMouseButton:
		Input.parse_input_event(e)
		return null
	return e

func _pad_down(code: int) -> bool:
	var p := pad_id()
	if p < 0 or code == NONE:
		return false
	if code == TRIG_L or code == TRIG_R:
		return Input.get_joy_axis(p, JOY_AXIS_TRIGGER_LEFT if code == TRIG_L else JOY_AXIS_TRIGGER_RIGHT) > 0.5
	return Input.is_joy_button_pressed(p, code)

## is the action whose default key is `default_key` held (its bound key, or its pad control)?
func held(default_key: int) -> bool:
	if not typing and Input.is_key_pressed(key_for(default_key)):
		return true
	for a in ACTIONS:
		if a[2] == default_key and _pad_down(int(pad.get(a[0], NONE))):
			return true
	return false

func _dz(v: Vector2) -> Vector2:
	return Vector2(v.x if absf(v.x) > deadzone else 0.0, v.y if absf(v.y) > deadzone else 0.0)

## left stick: x drives / walks, y tilts / climbs (up is +); zero without a gamepad
func stick() -> Vector2:
	var p := pad_id()
	if p < 0:
		return Vector2.ZERO
	var v := Vector2(Input.get_joy_axis(p, JOY_AXIS_LEFT_X), -Input.get_joy_axis(p, JOY_AXIS_LEFT_Y))
	if invert_y:
		v.y = -v.y
	return _dz(v)

## each frame: the triggers (read as buttons, so they can be bound like any button) and the right stick moving the
## mouse cursor
func poll(dt: float, vp: Viewport) -> void:
	var p := pad_id()
	if p < 0 or vp == null:
		return
	for code in [TRIG_L, TRIG_R]:
		var down := _pad_down(code)
		if down == _trig[code]:
			continue
		_trig[code] = down
		if down and capture.is_valid():
			capture.call(code)
			continue
		if capture.is_valid():
			continue
		var e = _event_for(code, down, vp)
		if e != null:
			Input.parse_input_event(e)
	var r := _dz(Vector2(Input.get_joy_axis(p, JOY_AXIS_RIGHT_X), Input.get_joy_axis(p, JOY_AXIS_RIGHT_Y)))
	if r != Vector2.ZERO:
		# a gentle curve: fine aim near the centre, full speed at the edge
		var c: Vector2 = r * r.length()
		var size: Vector2 = vp.get_visible_rect().size
		var to: Vector2 = (vp.get_mouse_position() + c * cursor_speed * dt).clamp(Vector2.ZERO, size - Vector2.ONE)
		vp.warp_mouse(to)
