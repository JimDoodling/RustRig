class_name Toolbar
extends Control
## On-screen action buttons along the bottom of the screen, in a scrapyard style: a welded rail with hazard-stripe
## edges, and rusted riveted plates, each with a hand-drawn icon, a stencilled label and its key. A click sends the same
## key the keyboard would (main._key_event), so buttons and keys always behave alike. The button of an open panel or
## active mode gets an amber lamp and a hazard stripe; actions that don't apply in the current mode are dimmed.

const BW := 64.0             # button width
const BH := 58.0             # button height
const GAP := 4.0
const H := BH + 16.0         # bar height (BuildPanel sits above it)
const BONE := Color("e8dcc0")
const INKC := Color("1a120c")
const AMBER := Color("ffb347")

var main = null
var _hover := -1
var _rects: Array = []
var _drawn_key := ""

## [label, key, icon, panel flag or mode it shows as active ("" none), modes it works in ([] all)]
const BUTTONS := [
	["BUILD", KEY_B, "hammer", "mode:build", ["drive", "foot", "build"]],
	["MACHINES", KEY_K, "cog", "prod_open", ["drive", "foot", "drone"]],
	["RESEARCH", KEY_U, "flask", "research_open", ["drive", "foot", "drone"]],
	["WORKSHOP", KEY_C, "wrench", "craft_open", ["drive", "foot", "drone"]],
	["LOGIC", KEY_O, "chip", "logic_open", ["drive", "foot", "drone"]],
	["INVENTORY", KEY_J, "crate", "inv:open", ["drive", "foot", "drone", "build"]],
	["DRONE", KEY_Q, "drone", "mode:drone", []],
	["COMMAND", KEY_Z, "flag", "cmd_on", ["drive", "foot"]],
	["EXIT", KEY_E, "door", "mode:foot", ["drive", "foot"]],
	["DRILL", KEY_F, "drill", "", ["drive"]],
	["WINCH", KEY_T, "hook", "", ["drive"]],
	["LIGHTS", KEY_I, "bulb", "lights_lit", []],
	["RECOVER", KEY_BACKSPACE, "jack", "", ["drive"]],
	["TURN", KEY_SLASH, "uturn", "", ["drive"]],
	["TO CAMP", KEY_HOME, "tent", "", ["drive"]],
	["ANCHOR", KEY_END, "anchor", "anchored", ["drive"]],
	["SAVE", KEY_F5, "save", "", []],
	["LOAD", KEY_F9, "load", "", []],
	["HELP", KEY_H, "help", "help_open", []],
	["MENU", KEY_ESCAPE, "menu", "", []],
]
## what each button does, shown when the mouse rests on it
const TIPS := {
	"BUILD": "Build mode: add, move and remove parts on your rig (or on the ground at camp)",
	"MACHINES": "Machines: what your rig's and camp's machines are making, and their power",
	"RESEARCH": "Research: unlock new parts and recipes",
	"WORKSHOP": "Workshop: craft items, ammo and charges from what you carry",
	"LOGIC": "Logic: wire up sensors, switches and parts so they act on their own",
	"INVENTORY": "Inventory: everything you own, on the rig, in camp and in your pack",
	"DRONE": "Launch or recall your drone and fly it",
	"COMMAND": "Command mode: time slows down and the camera pulls back. Drag to select combat drones, right-click to order them",
	"EXIT": "Climb out of the rig and walk around, or get back in",
	"DRILL": "Swing the drill arm at the cursor (needs a drill on the rig)",
	"WINCH": "Fire the winch at the cursor to hook a tree, rock, wreck or the ground. Again to let go (needs a winch)",
	"LIGHTS": "Turn the rig's lights on or off",
	"RECOVER": "Stuck or on your roof? Puts the rig back on its wheels",
	"TURN": "Turn the rig around to face the other way",
	"TO CAMP": "Tow the rig back to camp",
	"ANCHOR": "Drop or raise the anchors and outriggers to hold the rig still (needs anchors)",
	"SAVE": "Save the game",
	"LOAD": "Load your last save",
	"HELP": "Show all the keys and controls",
	"MENU": "The menu: settings, save, load and quit",
}
const PANELS := ["prod_open", "research_open", "craft_open", "logic_open", "dump_open"]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudSkin.style_tooltips()   # (the toolbar is always there, so the game's tooltips get their look here)

func _process(_dt: float) -> void:
	if main == null:
		return
	var vp := get_viewport_rect().size
	var w := BUTTONS.size() * (BW + GAP) - GAP + 28.0
	size = Vector2(w, H)
	position = Vector2(floor((vp.x - w) / 2.0), vp.y - H - 34.0)   # clear of the key-hint line below
	# 19 hand-drawn buttons are costly to rebuild, so redraw only when what they show changes
	var key := "%s|%d|%s|%s" % [main.mode, _hover, vp, main.keys.bound if main.get("keys") != null else {}]
	key += "|%d" % main.parts.size()   # tools come and go with parts
	for b in BUTTONS:
		key += "1" if _active(b[3]) else "0"
	if key != _drawn_key:
		_drawn_key = key
		queue_redraw()

func _active(flag: String) -> bool:
	if flag == "":
		return false
	if flag.begins_with("mode:"):
		return main.mode == flag.substr(5)
	if flag == "inv:open":   # J opens the inventory (everything you own); its Cargo grid button the stack grid
		return main.get("items_win") != null and (main.items_win.visible or main.inventory.visible)
	return bool(main.get(flag))

## a button works in this mode, and for a tool, the rig has one (DRILL and WINCH lit on a rig with neither misled)
func _usable(b: Array) -> bool:
	if not _enabled(b[4]):
		return false
	if b[1] == KEY_F and main.mode == "drive":
		return main.parts.any(func(p): return Parts.def(p.t).role == "drill")
	if b[1] == KEY_T:
		return not main.sim.vehicle_state().get("winches", []).is_empty()
	return true

func _enabled(modes: Array) -> bool:
	return modes.is_empty() or main.mode in modes

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := -1
		for i in _rects.size():
			if _rects[i].has_point(event.position):
				h = i
		if h != _hover:
			_hover = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _rects.size():
			if _rects[i].has_point(event.position):
				_press(i)
	accept_event()

## the description of the button under the mouse (Godot shows it as a tooltip when the mouse rests)
func _get_tooltip(at: Vector2) -> String:
	if main == null:
		return ""
	for i in _rects.size():
		if _rects[i].has_point(at):
			var b: Array = BUTTONS[i]
			var tip: String = TIPS.get(b[0], "")
			if not _usable(b):
				tip += "\n(Not available right now)"
			return tip
	return ""

func _make_custom_tooltip(for_text: String) -> Object:
	return HudSkin.tooltip(for_text)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1

## mouse over the bar (main keeps the build ghost and world clicks away from it)
func mouse_over() -> bool:
	return visible and (_hover >= 0 or get_global_rect().has_point(get_viewport().get_mouse_position()))

func _press(i: int) -> void:
	var b: Array = BUTTONS[i]
	if not _usable(b):
		return
	var flag: String = b[3]
	# opening a panel closes any other one first (each panel swallows keys while it is open)
	if flag in PANELS and not _active(flag):
		for pf in PANELS:
			main.set(pf, false)
	if main.sfx != null:
		main.sfx.play("click", 0.8)
	main._key_event(b[1])

func _draw() -> void:
	var font := ThemeDB.fallback_font
	# the rail: dark welded steel with hazard-stripe edges and weld beads
	var rail := Rect2(Vector2.ZERO, size)
	draw_rect(rail, Color(0.09, 0.075, 0.06, 0.92))
	_hazard(Rect2(0, 0, size.x, 5))
	_hazard(Rect2(0, size.y - 5, size.x, 5))
	var beads := PackedVector2Array()
	var bx := 10.0
	while bx < size.x - 6.0:
		beads.append_array([Vector2(bx, 7.5), Vector2(bx + 3.0, 7.5), Vector2(bx, size.y - 7.5), Vector2(bx + 3.0, size.y - 7.5)])
		bx += 9.0
	_ml(beads, Color("5a4a38"), 2.0)
	_rects = []
	for i in BUTTONS.size():
		var b: Array = BUTTONS[i]
		var r := Rect2(14.0 + i * (BW + GAP), 8.0, BW, BH)
		_rects.append(r)
		_plate(r, i, b, font)

## yellow and black diagonal stripes filling `r`
func _hazard(r: Rect2) -> void:
	draw_rect(r, Color("d8a020"))
	var x := r.position.x - r.size.y
	var stripes := PackedVector2Array()
	while x < r.end.x:
		stripes.append_array([Vector2(x, r.end.y), Vector2(x + r.size.y, r.position.y)])
		x += 10.0
	_ml(stripes, Color("1a1712"), 4.0)

func _plate(r: Rect2, i: int, b: Array, font: Font) -> void:
	var on := _active(b[3])
	var ok := _usable(b)
	var hover := i == _hover and ok
	var base := Color("4a3b2c")
	if hover:
		base = Color("5e4a36")
	if on:
		base = Color("5a4630")
	draw_rect(r, base)
	draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)), Color(1, 1, 1, 0.06))      # light on top
	# rust blooms and scratches, the same every frame for the same button
	for k in 3:
		var rp := r.position + Vector2(_h(i, k) * r.size.x, _h(i, k + 9) * r.size.y)
		draw_circle(rp, 3.0 + _h(i, k + 4) * 5.0, Color(0.55, 0.27, 0.12, 0.35))
	for k in 2:
		var sp := r.position + Vector2(_h(i, k + 20) * r.size.x, _h(i, k + 30) * r.size.y)
		draw_line(sp, sp + Vector2(6.0 + _h(i, k + 40) * 10.0, -2.0 - _h(i, k + 50) * 4.0), Color(1, 1, 1, 0.12), 1.0)
	# bevel and rivets
	draw_line(r.position + Vector2(1, 1), Vector2(r.end.x - 1, r.position.y + 1), Color(1, 1, 1, 0.18), 1.5)
	draw_line(Vector2(r.position.x + 1, r.end.y - 1), r.end - Vector2(1, 1), Color(0, 0, 0, 0.5), 1.5)
	for q in [r.position + Vector2(5, 5), Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), r.end - Vector2(5, 5)]:
		draw_circle(q, 2.0, Color("2a2018"))
		draw_circle(q - Vector2(0.6, 0.6), 1.0, Color("8a7a64"))
	if on:
		_hazard(Rect2(r.position.x + 2, r.end.y - 6, r.size.x - 4, 4))
		draw_circle(Vector2(r.end.x - 11, r.position.y + 11), 4.0, AMBER)                        # amber lamp
		draw_circle(Vector2(r.end.x - 11, r.position.y + 11), 7.0, Color(AMBER, 0.25))
	draw_rect(r, Color("1a120c"), false, 1.5)
	var ic := BONE if ok else Color(BONE, 0.3)
	_icon(b[2], r.position + Vector2(r.size.x * 0.5, 22.0), ic)
	var label: String = b[0]
	if b[1] == KEY_E and main.mode == "foot":
		label = "BOARD"
	draw_string(font, Vector2(r.position.x, r.end.y - 13.0), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, Color(BONE, 0.95 if ok else 0.35))
	var key: String = main.keys.key_name(b[1]) if b[1] != KEY_ESCAPE else "ESC"
	draw_string(font, Vector2(r.position.x, r.end.y - 3.0), key, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, Color(AMBER, 0.8 if ok else 0.25))

func _h(i: int, k: int) -> float:
	var v := sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453
	return v - floorf(v)

## icons in a ~28 px box centred at `c`: bone-white strokes with a dark under-stroke so they read on rusty metal
func _icon(kind: String, c: Vector2, col: Color) -> void:
	var lines := PackedVector2Array()
	var dots: Array = []        # [centre, radius, filled]
	match kind:
		"uturn":   # a U-turn arrow: up one side, over the top, down the other to an arrowhead
			var arc := PackedVector2Array()
			for k in 9:
				arc.append(c + Vector2(-5, -2) + Vector2.from_angle(PI + k * PI / 8.0) * 6.0)
			lines.append_array([c + Vector2(-11, 10), c + Vector2(-11, -2)])
			for k in 8:
				lines.append_array([arc[k], arc[k + 1]])
			lines.append_array([c + Vector2(1, -2), c + Vector2(1, 10), c + Vector2(1, 10), c + Vector2(-3, 5), c + Vector2(1, 10), c + Vector2(5, 5)])
			lines.append_array([c + Vector2(6, 0), c + Vector2(12, 0), c + Vector2(12, 0), c + Vector2(9, -3), c + Vector2(12, 0), c + Vector2(9, 3)])
		"hammer":
			lines.append_array([c + Vector2(-9, 10), c + Vector2(4, -3)])
			lines.append_array([c + Vector2(-2, -10), c + Vector2(10, 2), c + Vector2(-2, -10), c + Vector2(-6, -6), c + Vector2(10, 2), c + Vector2(6, 6)])
		"cog":
			dots.append([c, 7.0, false])
			for k in 8:
				var dv := Vector2.from_angle(k * TAU / 8.0)
				lines.append_array([c + dv * 7.0, c + dv * 11.0])
			dots.append([c, 2.5, true])
		"flask":
			lines.append_array([c + Vector2(-3, -11), c + Vector2(-3, -3), c + Vector2(3, -11), c + Vector2(3, -3)])
			lines.append_array([c + Vector2(-3, -3), c + Vector2(-10, 10), c + Vector2(3, -3), c + Vector2(10, 10), c + Vector2(-10, 10), c + Vector2(10, 10)])
			lines.append_array([c + Vector2(-5, -11), c + Vector2(5, -11), c + Vector2(-6, 4), c + Vector2(6, 4)])
		"wrench":
			lines.append_array([c + Vector2(-8, 9), c + Vector2(4, -3)])
			dots.append([c + Vector2(6, -6), 5.0, false])
			lines.append_array([c + Vector2(6, -6), c + Vector2(11, -11)])
		"chip":
			lines.append_array([c + Vector2(-7, -7), c + Vector2(7, -7), c + Vector2(7, -7), c + Vector2(7, 7), c + Vector2(7, 7), c + Vector2(-7, 7), c + Vector2(-7, 7), c + Vector2(-7, -7)])
			for k in 3:
				var o := -4.0 + k * 4.0
				lines.append_array([c + Vector2(o, -7), c + Vector2(o, -11), c + Vector2(o, 7), c + Vector2(o, 11), c + Vector2(-7, o), c + Vector2(-11, o), c + Vector2(7, o), c + Vector2(11, o)])
		"crate":
			lines.append_array([c + Vector2(-9, -2), c + Vector2(9, -2), c + Vector2(9, -2), c + Vector2(9, 11), c + Vector2(9, 11), c + Vector2(-9, 11), c + Vector2(-9, 11), c + Vector2(-9, -2), c + Vector2(-9, -2), c + Vector2(9, 11)])
			lines.append_array([c + Vector2(0, -12), c + Vector2(0, -4), c + Vector2(-4, -8), c + Vector2(0, -4), c + Vector2(4, -8), c + Vector2(0, -4)])
		"drone":
			lines.append_array([c + Vector2(-10, -6), c + Vector2(10, -6), c + Vector2(-5, -6), c + Vector2(-5, 2), c + Vector2(5, -6), c + Vector2(5, 2), c + Vector2(-6, 2), c + Vector2(6, 2)])
			lines.append_array([c + Vector2(-14, -9), c + Vector2(-6, -9), c + Vector2(6, -9), c + Vector2(14, -9)])
			dots.append([c + Vector2(0, 7), 3.0, true])
		"flag":
			lines.append_array([c + Vector2(-7, 12), c + Vector2(-7, -11), c + Vector2(-7, -11), c + Vector2(9, -6), c + Vector2(9, -6), c + Vector2(-7, -1)])
		"door":
			lines.append_array([c + Vector2(-8, 12), c + Vector2(-8, -11), c + Vector2(-8, -11), c + Vector2(6, -11), c + Vector2(6, -11), c + Vector2(6, 12)])
			lines.append_array([c + Vector2(2, 1), c + Vector2(13, 1), c + Vector2(9, -3), c + Vector2(13, 1), c + Vector2(9, 5), c + Vector2(13, 1)])
		"drill":
			lines.append_array([c + Vector2(-4, -11), c + Vector2(4, -11), c + Vector2(4, -11), c + Vector2(4, -3), c + Vector2(-4, -11), c + Vector2(-4, -3)])
			lines.append_array([c + Vector2(-5, -3), c + Vector2(5, -3), c + Vector2(-5, -3), c + Vector2(0, 12), c + Vector2(5, -3), c + Vector2(0, 12), c + Vector2(-4, 1), c + Vector2(3, 4), c + Vector2(-2, 6), c + Vector2(2, 8)])
		"hook":
			lines.append_array([c + Vector2(0, -12), c + Vector2(0, 2)])
			dots.append([c + Vector2(0, -12), 2.5, false])
		"save":
			lines.append_array([c + Vector2(-10, -5), c + Vector2(10, -5), c + Vector2(10, -5), c + Vector2(10, 10), c + Vector2(10, 10), c + Vector2(-10, 10), c + Vector2(-10, 10), c + Vector2(-10, -5), c + Vector2(-10, 1), c + Vector2(10, 1)])
			lines.append_array([c + Vector2(-4, -5), c + Vector2(-4, -11), c + Vector2(-4, -11), c + Vector2(4, -11), c + Vector2(4, -11), c + Vector2(4, -5)])
			dots.append([c + Vector2(0, 5), 2.0, true])
		"load":
			lines.append_array([c + Vector2(-10, 3), c + Vector2(-10, 11), c + Vector2(-10, 11), c + Vector2(10, 11), c + Vector2(10, 11), c + Vector2(10, 3)])
			lines.append_array([c + Vector2(0, 6), c + Vector2(0, -11), c + Vector2(-5, -6), c + Vector2(0, -11), c + Vector2(5, -6), c + Vector2(0, -11)])
		"help":
			lines.append_array([c + Vector2(-5, -6), c + Vector2(-3, -10), c + Vector2(-3, -10), c + Vector2(3, -10), c + Vector2(3, -10), c + Vector2(5, -6), c + Vector2(5, -6), c + Vector2(0, -1), c + Vector2(0, -1), c + Vector2(0, 4)])
			dots.append([c + Vector2(0, 10), 2.0, true])
		"bulb":
			dots.append([c + Vector2(0, -3), 7.0, false])
			lines.append_array([c + Vector2(-3, 4), c + Vector2(-3, 9), c + Vector2(3, 4), c + Vector2(3, 9), c + Vector2(-3, 9), c + Vector2(3, 9)])
			for k in 5:
				var dv := Vector2.from_angle(PI + (k + 0.5) * PI / 5.0)
				lines.append_array([c + Vector2(0, -3) + dv * 10.0, c + Vector2(0, -3) + dv * 13.0])
		"jack":
			# a bottle jack: base, body, ram and a lift arrow
			lines.append_array([c + Vector2(-9, 11), c + Vector2(9, 11), c + Vector2(-5, 11), c + Vector2(-5, 0), c + Vector2(5, 11), c + Vector2(5, 0), c + Vector2(-5, 0), c + Vector2(5, 0)])
			lines.append_array([c + Vector2(0, 0), c + Vector2(0, -7), c + Vector2(-4, -7), c + Vector2(4, -7)])
			lines.append_array([c + Vector2(-11, -6), c + Vector2(-11, -12), c + Vector2(-14, -9), c + Vector2(-11, -12), c + Vector2(-8, -9), c + Vector2(-11, -12)])
		"tent":
			lines.append_array([c + Vector2(-12, 10), c + Vector2(12, 10), c + Vector2(-10, 10), c + Vector2(0, -9), c + Vector2(10, 10), c + Vector2(0, -9), c + Vector2(0, -9), c + Vector2(0, -12)])
			lines.append_array([c + Vector2(0, 10), c + Vector2(-3, 3), c + Vector2(0, 10), c + Vector2(3, 3)])
		"anchor":
			lines.append_array([c + Vector2(0, -11), c + Vector2(0, 9), c + Vector2(-7, -6), c + Vector2(7, -6)])
			lines.append_array([c + Vector2(-10, 3), c + Vector2(-6, 9), c + Vector2(-6, 9), c + Vector2(0, 9), c + Vector2(0, 9), c + Vector2(6, 9), c + Vector2(6, 9), c + Vector2(10, 3)])
		"menu":
			for k in 3:
				lines.append_array([c + Vector2(-9, -7 + k * 7), c + Vector2(9, -7 + k * 7)])
	var shadow := PackedVector2Array()
	for q in lines:
		shadow.append(q + Vector2(1, 1))
	if not lines.is_empty():
		_ml(shadow, INKC, 3.5)
		_ml(lines, col, 2.2)
	if kind == "hook":
		FastDraw.arc(self, c + Vector2(-4, 3), 5.0, -0.2, PI, 10, INKC, 3.5)
		FastDraw.arc(self, c + Vector2(-4, 3), 5.0, -0.2, PI, 10, col, 2.2)
	for dd in dots:
		if dd[2]:
			draw_circle(dd[0], dd[1], col)
		else:
			FastDraw.arc(self, dd[0], dd[1], 0, TAU, 16, INKC, 3.5)
			FastDraw.arc(self, dd[0], dd[1], 0, TAU, 16, col, 2.2)

## draw_multiline, skipping empty or odd point lists (the engine rejects those with an error)
func _ml(pts: PackedVector2Array, c: Color, w: float) -> void:
	if pts.size() >= 2 and pts.size() % 2 == 0:
		draw_multiline(pts, c, w)
