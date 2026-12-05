extends Control
## The player's suspension setting, adjustable at any time, driving included, as a salvaged gauge cluster bolted to
## the right edge: three dials (stiffness, damping, ride height) whose needles you drag or scroll, a live LOAD gauge
## showing how hard the springs are working, a red BOTTOM lamp when they hit the bump stops, and a reset toggle.
## A riveted tab opens and closes it. Values go to the sim live (IronSim.set_rig_suspension) and into
## main.suspension, which the save stores.

var main
var _open := false
var _tab: TabPlate
var _cluster: Cluster
var _vals := {}
const DEFS := [   # key, label, min, max, step, readout format
	["stiff", "STIFF", 0.4, 2.5, 0.05, "%.2fx"],
	["damp", "DAMP", 0.4, 2.5, 0.05, "%.2fx"],
	["lift", "RIDE", -0.12, 0.4, 0.01, "%+.2fm"],
]
# palette: oil, rust, dust, steel
const OIL := Color("17120e")
const PLATE := Color("3a2c22")
const PLATE_HI := Color("5a4232")
const RUST := Color("8a4a26")
const DUST := Color("c8b07a")
const FACE := Color("d6c69c")
const FACE_STAIN := Color("a88a5a")
const STEEL := Color("6a6e70")
const STEEL_HI := Color("a0a4a4")
const NEEDLE := Color("c8381c")
const LAMP_ON := Color("ff4a20")
const LAMP_OFF := Color("4a1a10")

## the tab and the cluster ride on one holder, which the player drags anywhere and resizes from the corner grip;
## where it sits and how big it is are kept in user://suspension_ui.cfg
var _holder: Control
var _ui_scale := 1.0
var _ui_frac := Vector2(-1, -1)     # where the holder sits, as a fraction of the free screen room; (-1, -1) = default
const BASE := Vector2(392, 262)     # the holder's size at scale 1: the tab row plus the cluster
const AMBER := Color("ffb02a")
const AMBER_OFF := Color("4a3010")
const UI_CFG := "user://suspension_ui.cfg"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder = Control.new()
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.size = BASE
	add_child(_holder)
	_tab = TabPlate.new()
	_tab.w = self
	_holder.add_child(_tab)
	_cluster = Cluster.new()
	_cluster.w = self
	_holder.add_child(_cluster)
	var cf := ConfigFile.new()
	if cf.load(UI_CFG) == OK:
		_ui_scale = clampf(float(cf.get_value("ui", "scale", 1.0)), 0.6, 2.2)
		var fr = cf.get_value("ui", "frac", Vector2(-1, -1))
		_ui_frac = fr.clamp(Vector2.ZERO, Vector2.ONE) if fr is Vector2 and fr.x >= 0.0 else Vector2(-1, -1)
	load_values(main.suspension if main != null else {}, false)
	_set_open(false)
	get_viewport().size_changed.connect(_layout)   # follow every window resize or resolution change

func _set_open(o: bool) -> void:
	_open = o
	_cluster.visible = o
	_layout()
	_tab.queue_redraw()

func _layout() -> void:
	var vs := get_viewport_rect().size
	_tab.size = Vector2(132, 34)
	_tab.position = Vector2(BASE.x - _tab.size.x, 0)
	_cluster.size = Vector2(BASE.x, BASE.y - 38)
	_cluster.position = Vector2(0, 38)
	_holder.scale = Vector2(_ui_scale, _ui_scale)
	# never bigger than the screen, so a smaller resolution can't push it out of reach
	_holder.scale = Vector2.ONE * minf(_ui_scale, minf(vs.x / BASE.x, vs.y / BASE.y) * 0.98)
	var free := _free_space()
	var f := _ui_frac if _ui_frac.x >= 0.0 else Vector2(1.0, 0.16)   # default: docked on the right edge, above the dash
	_holder.position = Vector2(f.x * free.x, f.y * free.y).round()

## the room the cluster can move in: the screen less its own size (so any fraction 0..1 keeps it fully visible)
func _free_space() -> Vector2:
	var vs := get_viewport_rect().size
	return (vs - BASE * _holder.scale.x).max(Vector2.ZERO)

## its place is kept as a fraction of that room, not in pixels, so on any resize or resolution change it keeps its
## spot relative to the screen edges (docked right stays docked right) and can never end up off screen
func move_by(d: Vector2) -> void:
	var free := _free_space()
	var p := (_holder.position + d).clamp(Vector2.ZERO, free)
	_ui_frac = Vector2(p.x / free.x if free.x > 0 else 0.0, p.y / free.y if free.y > 0 else 0.0)
	_holder.position = p.round()

## resize so the holder's bottom-right corner follows the mouse (screen position)
func resize_to(screen_pt: Vector2) -> void:
	var w: float = screen_pt.x - _holder.global_position.x
	if _ui_frac.x < 0.0:
		move_by(Vector2.ZERO)   # pin its current spot before growing it
	_ui_scale = clampf(w / BASE.x, 0.6, 2.2)
	var keep := _holder.position
	_layout()
	move_by(keep - _holder.position)   # grow from the top-left corner, then re-fit to the screen

func save_ui() -> void:
	var cf := ConfigFile.new()
	cf.set_value("ui", "scale", _ui_scale)
	cf.set_value("ui", "frac", _ui_frac)
	cf.save(UI_CFG)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _tab != null:
		_layout()

func _process(_dt: float) -> void:
	visible = main == null or main.get("esc_menu") == null or not main.esc_menu.visible   # not through the title / menu
	if _open:
		_cluster.queue_redraw()   # the live LOAD needle and BOTTOM lamp move with the rig

## set the dials (and the sim) from a saved setting
func load_values(vals: Dictionary, apply := true) -> void:
	for d in DEFS:
		var dv: float = 0.0 if d[0] == "lift" else 1.0
		_vals[d[0]] = clampf(float(vals.get(d[0], dv)), d[2], d[3])
	if _cluster != null:
		_cluster.queue_redraw()
	if apply:
		_push()

func set_value(k: String, v: float) -> void:
	for d in DEFS:
		if d[0] == k:
			v = clampf(snappedf(v, d[4]), d[2], d[3])
	if is_equal_approx(_vals.get(k, INF), v):
		return
	_vals[k] = v
	_cluster.queue_redraw()
	_push()

## flip a transfer-case switch ("low" range or "awd" 4WD); it applies at once, driving or not
func set_drive(k: String, v: bool) -> void:
	if main == null:
		return
	if k == "low":
		main.try_set_low(v)   # needs a transfer case and a (near) standstill
	else:
		main.drivetrain[k] = v
		main.apply_drivetrain()
	_cluster.queue_redraw()

func _push() -> void:
	if main == null:
		return
	main.suspension = _vals.duplicate()
	main.apply_suspension()

## how hard the springs are working now: 0 at full droop to 1 on the bump stops (and whether any is bottomed)
func live_load() -> Array:
	if main == null or main.sim == null:
		return [0.0, false]
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty() or st.wheels.is_empty():
		return [0.0, false]
	var tot := 0.0
	var bottom := false
	for wh in st.wheels:
		var l: float = (wh.mount - wh.pos).length()
		var u := clampf(inverse_lerp(0.75, 0.2, l), 0.0, 1.0)   # strut length: long = drooped, short = squashed
		tot += u
		bottom = bottom or u > 0.92
	return [tot / st.wheels.size(), bottom]

# ---------------------------------------------------------------- the tab
class TabPlate extends Control:
	var w
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var _press := Vector2.INF   # where a press began (screen); a drag moves the whole cluster, a click opens it
	var _last := Vector2.ZERO
	var _moved := false
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press = get_global_transform() * e.position
				_last = _press
				_moved = false
			else:
				if not _moved:
					w._set_open(not w._open)
				else:
					w.save_ui()
				_press = Vector2.INF
			accept_event()
		elif e is InputEventMouseMotion and _press != Vector2.INF:
			var g: Vector2 = get_global_transform() * e.position
			if _moved or g.distance_to(_press) > 5.0:
				_moved = true
				w.move_by(g - _last)
			_last = g
			accept_event()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		w._plate(self, r)
		# a little dial on the tab
		var c := Vector2(20, size.y * 0.5)
		draw_circle(c, 11, w.STEEL)
		draw_circle(c, 8.5, w.FACE)
		draw_line(c, c + Vector2.from_angle(-PI * 0.25 if w._open else -PI * 0.75) * 7, w.NEEDLE, 2.0)
		draw_circle(c, 2, w.OIL)
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(37, size.y * 0.5 + 5), "SUSPENSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, w.DUST)

## a rusted riveted plate (shared by the tab and the cluster)
static func _plate(ci: CanvasItem, r: Rect2) -> void:
	var W = load("res://scripts/suspension_widget.gd")
	ci.draw_rect(r.grow(2), W.OIL)
	ci.draw_rect(r, W.PLATE)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), W.PLATE_HI)
	# rust blooms and grime streaks, the same every frame
	var rng := RandomNumberGenerator.new()
	rng.seed = int(r.size.x * 7 + r.size.y)
	for k in int(r.size.x * r.size.y / 2600.0) + 2:
		# an irregular bloom: a few overlapping specks, faded, some rust, some grime
		var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		var col: Color = W.RUST if rng.randf() < 0.7 else Color("1a120c")
		for q in rng.randi_range(3, 6):
			var o := Vector2(rng.randf_range(-9, 9), rng.randf_range(-5, 5))
			ci.draw_circle(p + o, rng.randf_range(1.5, 5.5), Color(col, rng.randf_range(0.08, 0.22)))
	for k in int(r.size.x / 40.0):
		var x := r.position.x + rng.randf() * r.size.x
		ci.draw_line(Vector2(x, r.position.y + 4), Vector2(x + rng.randf_range(-3, 3), r.position.y + rng.randf_range(10, r.size.y * 0.6)), Color(0, 0, 0, 0.18), 1.5)
	# rivets in the corners and along the long edges
	var pts := [r.position + Vector2(7, 7), Vector2(r.end.x - 7, r.position.y + 7), Vector2(r.position.x + 7, r.end.y - 7), r.end - Vector2(7, 7)]
	if r.size.x > 200:
		pts.append_array([Vector2(r.get_center().x, r.position.y + 7), Vector2(r.get_center().x, r.end.y - 7)])
	for p in pts:
		ci.draw_circle(p, 3.2, W.OIL)
		ci.draw_circle(p - Vector2(0.6, 0.6), 2.2, W.STEEL)
		ci.draw_circle(p - Vector2(1.1, 1.1), 0.9, W.STEEL_HI)
	ci.draw_rect(r, W.OIL, false, 2.0)

# ---------------------------------------------------------------- the cluster
class Cluster extends Control:
	var w
	var _drag := ""
	const R := 44.0
	const A0 := PI * 0.75          # needle sweep: from lower left, over the top, to lower right
	const SWEEP := PI * 1.5
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _centre(i: int) -> Vector2:
		return Vector2(58 + i * 104, 70)
	func _frac(d: Array) -> float:
		return inverse_lerp(d[2], d[3], w._vals[d[0]])
	func _dial_at(p: Vector2) -> int:
		for i in w.DEFS.size():
			if p.distance_to(_centre(i)) < R + 6:
				return i
		return -1
	func _set_from(i: int, p: Vector2) -> void:
		var d: Array = w.DEFS[i]
		var a := (p - _centre(i)).angle()   # -PI..PI, 0 = right, PI/2 = down
		var t := fposmod(a - A0, TAU) / SWEEP
		if t > 1.0:
			t = 0.0 if t > 1.0 + (TAU / SWEEP - 1.0) * 0.5 else 1.0
		w.set_value(d[0], lerpf(d[2], d[3], t))
	var _mode := ""             # "" | "move" (dragging the plate) | "size" (dragging the corner grip)
	var _last := Vector2.ZERO
	func _grip_rect() -> Rect2:
		return Rect2(size.x - 18, size.y - 18, 18, 18)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			var i := _dial_at(e.position)
			if e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					if _grip_rect().has_point(e.position):
						_mode = "size"
					elif i >= 0:
						_drag = w.DEFS[i][0]
						_set_from(i, e.position)
					elif _reset_rect().has_point(e.position):
						w.load_values({"stiff": 1.0, "damp": 1.0, "lift": 0.0}, true)
					elif _switch_rect(0).has_point(e.position):
						w.set_drive("low", not bool(w.main.drivetrain.get("low", false)))
					elif _switch_rect(1).has_point(e.position):
						w.set_drive("awd", not bool(w.main.drivetrain.get("awd", true)))
					else:
						_mode = "move"   # grab the plate anywhere else to carry the cluster
						_last = get_global_transform() * e.position
				else:
					if _mode != "":
						w.save_ui()
					_drag = ""
					_mode = ""
			elif e.pressed and i >= 0 and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
				var d: Array = w.DEFS[i]
				w.set_value(d[0], w._vals[d[0]] + d[4] * (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0))
			accept_event()
		elif e is InputEventMouseMotion and _mode == "move":
			var g: Vector2 = get_global_transform() * e.position
			w.move_by(g - _last)
			_last = g
			accept_event()
		elif e is InputEventMouseMotion and _mode == "size":
			w.resize_to(get_global_transform() * e.position)
			accept_event()
		elif e is InputEventMouseMotion and _drag != "":
			for i in w.DEFS.size():
				if w.DEFS[i][0] == _drag:
					_set_from(i, e.position)
			accept_event()
		elif e is InputEventMouseMotion:
			var hot: bool = _dial_at(e.position) >= 0 or _switch_rect(0).has_point(e.position) or _switch_rect(1).has_point(e.position)
			mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE if _grip_rect().has_point(e.position) else (Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_MOVE)
	func _reset_rect() -> Rect2:
		return Rect2(size.x - 100, size.y - 34, 64, 24)
	## the transfer-case switches: 0 = RANGE (HI / LO), 1 = DRIVE (2WD / 4WD), on a strip under the dials
	func _switch_rect(i: int) -> Rect2:
		return Rect2(14 + i * 186, 128, 176, 44)
	## a bat-handle toggle on a riveted plate: its name, the two positions either side, the lever thrown to one,
	## and an amber lamp lit when the switch is in its working position (LO, 4WD)
	func _switch(r: Rect2, title: String, left: String, right: String, on_right: bool, f: Font) -> void:
		draw_rect(r.grow(2), w.OIL)
		draw_rect(r, w.PLATE.darkened(0.25))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), w.PLATE_HI)
		for p in [r.position + Vector2(5, 5), Vector2(r.end.x - 5, r.position.y + 5), Vector2(r.position.x + 5, r.end.y - 5), r.end - Vector2(5, 5)]:
			draw_circle(p, 2.2, w.OIL)
			draw_circle(p - Vector2(0.5, 0.5), 1.4, w.STEEL)
		draw_string(f, r.position + Vector2(10, 15), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, w.DUST)
		var piv := Vector2(r.position.x + 98, r.end.y - 10)
		draw_string(f, piv + Vector2(-44, -3), left, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, w.DUST if not on_right else w.DUST.darkened(0.5))
		draw_string(f, piv + Vector2(20, -3), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, w.DUST if on_right else w.DUST.darkened(0.5))
		# the toggle: a hex boss, a chrome bat handle thrown left or right, a ball on its tip
		draw_circle(piv, 8, w.OIL)
		draw_circle(piv, 6.5, w.STEEL.darkened(0.2))
		var tip := piv + Vector2.from_angle(-PI * 0.5 + (0.6 if on_right else -0.6)) * 22.0
		draw_line(piv, tip, w.OIL, 6.0)
		draw_line(piv, tip, w.STEEL_HI, 3.5)
		draw_circle(tip, 4.5, w.OIL)
		draw_circle(tip, 3.4, w.STEEL_HI)
		draw_circle(tip - Vector2(1, 1), 1.2, Color(1, 1, 1, 0.6))
		# the lamp
		var lamp := Vector2(r.end.x - 20, r.position.y + r.size.y * 0.55)
		draw_circle(lamp, 8, w.OIL)
		draw_circle(lamp, 6, w.AMBER if on_right else w.AMBER_OFF)
		if on_right:
			draw_circle(lamp, 11, Color(w.AMBER, 0.22))
		draw_circle(lamp + Vector2(-2, -2), 1.6, Color(1, 1, 1, 0.35))
	func _draw() -> void:
		w._plate(self, Rect2(Vector2.ZERO, size))
		var f := ThemeDB.fallback_font
		for i in w.DEFS.size():
			_dial(_centre(i), R, w.DEFS[i], f)
		# the transfer case
		var dt: Dictionary = w.main.drivetrain if w.main != null else {"low": false, "awd": true}
		_switch(_switch_rect(0), "RANGE", "HI", "LO", bool(dt.get("low", false)), f)
		_switch(_switch_rect(1), "DRIVE", "2WD", "4WD", bool(dt.get("awd", true)), f)
		# live LOAD gauge and the BOTTOM lamp, on a strip along the bottom
		var ll: Array = w.live_load()
		var lc := Vector2(34, size.y - 24)
		_bar_gauge(Rect2(lc.x - 14, lc.y - 9, 210, 18), ll[0], f)
		var lamp := Vector2(size.x - 126, size.y - 22)
		var blink: bool = ll[1] and int(Time.get_ticks_msec() / 120) % 2 == 0
		draw_circle(lamp, 9, w.OIL)
		draw_circle(lamp, 7, w.LAMP_ON if blink else w.LAMP_OFF)
		if blink:
			draw_circle(lamp, 13, Color(w.LAMP_ON, 0.25))
		draw_circle(lamp + Vector2(-2, -2), 2, Color(1, 1, 1, 0.35))
		draw_string(f, lamp + Vector2(-22, -12), "BOTTOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, w.DUST.darkened(0.2))
		# reset toggle switch
		var rr := _reset_rect()
		draw_rect(rr, w.OIL)
		draw_rect(rr.grow(-2), w.STEEL.darkened(0.4))
		draw_rect(Rect2(rr.position + Vector2(4, 4), Vector2(18, rr.size.y - 8)), w.STEEL_HI)
		draw_string(f, rr.position + Vector2(25, 16), "RESET", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, w.DUST)
		# resize grip: three filed grooves in the bottom-right corner
		var gr := _grip_rect()
		for k in 3:
			var o := 5.0 + k * 4.5
			draw_line(gr.end - Vector2(o, 2), gr.end - Vector2(2, o), w.STEEL_HI, 1.6)
	func _dial(c: Vector2, r: float, d: Array, f: Font) -> void:
		# bezel: dark ring, steel ring with a lit upper edge
		draw_circle(c, r + 7, w.OIL)
		draw_circle(c, r + 5, w.STEEL.darkened(0.25))
		FastDraw.arc(self, c, r + 4, PI * 1.05, PI * 1.95, 24, w.STEEL_HI, 2.0)
		draw_circle(c, r + 1, w.OIL)
		# aged face with stains
		draw_circle(c, r, w.FACE)
		draw_circle(c + Vector2(r * 0.3, r * 0.35), r * 0.45, Color(w.FACE_STAIN, 0.35))
		draw_circle(c + Vector2(-r * 0.4, -r * 0.1), r * 0.25, Color(w.FACE_STAIN, 0.25))
		# red zones at both ends of the sweep, ticks and numbers
		FastDraw.arc(self, c, r * 0.84, A0, A0 + SWEEP * 0.12, 10, Color(w.NEEDLE, 0.75), r * 0.12)
		FastDraw.arc(self, c, r * 0.84, A0 + SWEEP * 0.88, A0 + SWEEP, 10, Color(w.NEEDLE, 0.75), r * 0.12)
		for k in 11:
			var a := A0 + SWEEP * k / 10.0
			var dir := Vector2.from_angle(a)
			var long := k % 5 == 0
			draw_line(c + dir * r * (0.72 if long else 0.8), c + dir * r * 0.93, w.OIL, 2.2 if long else 1.2)
		# the ends' names sit in the open gap at the bottom of the dial, clear of the red zones
		draw_string(f, c + Vector2(-r * 0.62, r * 0.86), "SOFT" if d[0] != "lift" else "LOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, w.OIL.lightened(0.15))
		draw_string(f, c + Vector2(r * 0.16, r * 0.86), "HARD" if d[0] != "lift" else "HIGH", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, w.OIL.lightened(0.15))
		draw_string(f, c + Vector2(-r, -r * 0.2), d[1], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 12, w.OIL)
		draw_string(f, c + Vector2(-r, r * 0.42), d[5] % w._vals[d[0]], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, w.RUST.darkened(0.2))
		# needle with a counterweight tail, its hub a bolt
		var na := A0 + SWEEP * _frac(d)
		var nd := Vector2.from_angle(na)
		draw_line(c - nd * r * 0.18, c + nd * r * 0.82, Color(0, 0, 0, 0.3), 4.0)
		draw_line(c - nd * r * 0.2, c + nd * r * 0.8, w.NEEDLE, 2.6)
		draw_circle(c, 5, w.OIL)
		draw_circle(c, 3.2, w.STEEL_HI)
		# cracked glass: a glint and a hairline crack
		FastDraw.arc(self, c, r * 0.9, PI * 1.15, PI * 1.45, 10, Color(1, 1, 1, 0.28), 3.0)
		FastDraw.polyline(self, PackedVector2Array([c + Vector2(r * 0.15, -r * 0.85), c + Vector2(r * 0.3, -r * 0.45), c + Vector2(r * 0.22, -r * 0.2), c + Vector2(r * 0.5, r * 0.05)]), Color(1, 1, 1, 0.3), 1.0)
	func _bar_gauge(r: Rect2, v: float, f: Font) -> void:
		draw_rect(r.grow(2), w.OIL)
		draw_rect(r, w.FACE.darkened(0.1))
		for k in 11:
			var x := r.position.x + r.size.x * k / 10.0
			draw_line(Vector2(x, r.position.y), Vector2(x, r.position.y + (6 if k % 5 == 0 else 3)), w.OIL, 1.0)
		draw_rect(Rect2(r.position.x + r.size.x * 0.85, r.position.y, r.size.x * 0.15, r.size.y), Color(w.NEEDLE, 0.4))
		var x := r.position.x + r.size.x * clampf(v, 0.0, 1.0)
		draw_line(Vector2(x, r.position.y - 3), Vector2(x, r.end.y + 3), w.NEEDLE, 3.0)
		draw_string(f, Vector2(r.position.x + 4, r.end.y - 3), "LOAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, w.OIL)
