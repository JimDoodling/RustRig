class_name DrivelineTool
extends Node2D
## Build mode: the rig's driveline, as a bar across the rig with a grip on its back end. Click the grip (or the bar,
## once it's selected) to select it; drag to move it up or down (it is saved with the rig in drivetrain.line; the
## drawn shafts run along it). Selected, it pops up buttons: Connect wheels (then click wheels to connect or
## disconnect them: only connected wheels take the drive, the rest roll free), Auto height, Done. The buttons are
## always up in build mode, docked on the left side of the screen, clear of the rig (the grip is often hidden behind
## a painted body, and a popup by it sat over the wheels you click).
## Wheels can go anywhere on the rig (on its roof too, so a rig that rolls over still has driven wheels to drive on).
## A child of the VehicleView, so it draws in its metres (y up).

var main = null
var selected := false
var connecting := false
var _drag := false
var _pop: PanelContainer
var _btn_connect: Button
var _btn_done: Button
var _susp := {}   # suspension key -> [slider, readout label, format]
var _line_cache := [0, 0.0]   # [parts hash, auto height]

const AMBER := Color("ffb347")
const ON := Color("8fd18a")
const OFF := Color(0.8, 0.3, 0.25)

func _active() -> bool:
	return main != null and main.mode == "build" and main.build_target == "rig" and main.carry_cab < 0 and not main.parts.is_empty() and not main.frame_builder_on

## the driveline's height (rig-local metres): where the player put it, else under the chassis's lowest part
func line_y() -> float:
	if main.drivetrain.has("line"):
		return float(main.drivetrain.line)
	var h: int = main.parts.hash()
	if _line_cache[0] != h:
		_line_cache = [h, Parts.driveline_y(main.parts)]
	return float(_line_cache[1])

## the rig's span along x (rig-local metres), not counting wheels
func _span() -> Vector2:
	var x0 := INF
	var x1 := -INF
	for p in main.parts:
		if Parts.is_wheel(String(p.t)):
			continue
		var r: Rect2 = Parts.rig_rect(p)
		x0 = minf(x0, r.position.x)
		x1 = maxf(x1, r.end.x)
	return Vector2(x0, x1)

func _grip() -> Vector2:
	return Vector2(_span().x - 0.35, line_y())

func _local_mouse() -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	return (main.mouse_world() - Vector2(st.get("pos", Vector2.ZERO))).rotated(-float(st.get("angle", 0.0)))

## every wheel on the rig: [hub (rig-local m), radius, dict holding its "drive" flag]
func wheels() -> Array:
	var out := []
	for p in main.parts:
		if Parts.def(String(p.t)).role == "wheel":
			out.append([Parts.center(p), float(Parts.def(String(p.t)).get("wheel_r", 0.4)), p])
	for w in main.welds:
		if Parts.def(String(w.t)).role == "wheel":
			out.append([Parts.mount_center(w), float(Parts.def(String(w.t)).get("wheel_r", 0.4)), w])
	return out

func _wheel_at(at: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for w in wheels():
		var d: float = Vector2(w[0]).distance_to(at)
		if d <= float(w[1]) + 0.1 and d < bd:
			bd = d
			best = w[2]
	return best

func _process(_dt: float) -> void:
	if main == null:
		return
	main.vehicle_view.driveline_h = float(main.drivetrain.get("line", INF))
	if not _active() and (selected or connecting):
		_deselect()
	if _active() and _pop == null:
		_build_popup()
	if _pop != null:
		_pop.visible = _active()
	if _pop != null and _pop.visible:
		# docked on the left side of the screen, halfway down (under the stats panel): always in view, off the rig and its wheels
		var vp: Vector2 = get_viewport().get_visible_rect().size
		_pop.position = Vector2(12.0, floor(vp.y * 0.5 - _pop.size.y * 0.5))
		_btn_connect.text = "Connecting: click wheels" if connecting else "Connect wheels"
		_sync_susp()
		if _btn_done.visible != (selected or connecting):
			_btn_done.visible = selected or connecting
			_pop.reset_size()   # shrink back when Done goes away
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not _active():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _drag:
				_drag = false
				get_viewport().set_input_as_handled()
			return
		var at: Vector2 = _local_mouse()
		if connecting:
			var w: Dictionary = _wheel_at(at)
			if not w.is_empty():
				w["drive"] = not bool(w.get("drive", true))
				main._rebuild()
				main.hud.toast("%s: %s" % [Parts.def(String(w.t)).name, "connected to the driveline: it takes the drive" if w.drive else "disconnected: it rolls free"], 2.5)
			get_viewport().set_input_as_handled()   # while connecting, clicks don't build
			return
		var sp: Vector2 = _span()
		var on_bar: bool = selected and absf(at.y - line_y()) < 0.14 and at.x > sp.x - 0.5 and at.x < sp.y + 0.2
		if at.distance_to(_grip()) < 0.3 or on_bar:
			_select()
			_drag = true
			get_viewport().set_input_as_handled()
		elif selected:
			_deselect()
	elif event is InputEventMouseMotion and _drag:
		main.drivetrain["line"] = snappedf(_local_mouse().y, 0.05)
		get_viewport().set_input_as_handled()
	elif (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT) 			or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if connecting:
			connecting = false
			get_viewport().set_input_as_handled()
		elif selected:
			_deselect()
			get_viewport().set_input_as_handled()

func _select() -> void:
	selected = true

func _deselect() -> void:
	selected = false
	connecting = false
	_drag = false

func _build_popup() -> void:
	_pop = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.9)
	sb.border_color = AMBER
	sb.set_border_width_all(1)
	sb.set_content_margin_all(6)
	_pop.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	_pop.add_child(v)
	var l := Label.new()
	l.text = "DRIVELINE"
	l.tooltip_text = "Drag the grip on the rig's back end to move the driveline up or down"
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_color_override("font_color", AMBER)
	l.add_theme_font_size_override("font_size", 12)
	v.add_child(l)
	var h := VBoxContainer.new()
	v.add_child(h)
	_btn_connect = Button.new()
	_btn_connect.text = "Connect wheels"
	_btn_connect.tooltip_text = "Then click wheels to connect them to the driveline (they take the drive) or disconnect them (they roll free)"
	_btn_connect.pressed.connect(func():
		connecting = not connecting
		selected = selected or connecting   # show the wheels' links while connecting
		if connecting:
			main.hud.toast("Click wheels to connect or disconnect them. Right click or Esc when done", 4.0))
	h.add_child(_btn_connect)
	var auto := Button.new()
	auto.text = "Auto height"
	auto.tooltip_text = "Back under the chassis's lowest part"
	auto.pressed.connect(func(): main.drivetrain.erase("line"))
	h.add_child(auto)
	_btn_done = Button.new()
	_btn_done.text = "Done"
	_btn_done.pressed.connect(_deselect)
	h.add_child(_btn_done)
	for b in [_btn_connect, auto, _btn_done]:
		b.focus_mode = Control.FOCUS_NONE
	# the suspension, set here too (the same values as the gauge cluster: main.suspension, saved with the game)
	var sl := Label.new()
	sl.text = "SUSPENSION"
	sl.add_theme_color_override("font_color", AMBER)
	sl.add_theme_font_size_override("font_size", 12)
	v.add_child(sl)
	var grid := GridContainer.new()
	grid.columns = 3
	v.add_child(grid)
	for d in [["stiff", "Stiff", 0.4, 2.5, 0.05, "%.2fx", "How hard the springs are: stiffer rolls and sags less, softer soaks up bumps"],
			["damp", "Damp", 0.4, 2.5, 0.05, "%.2fx", "How fast the bounce dies away"],
			["lift", "Ride", -0.12, 0.4, 0.01, "%+.2fm", "Ride height: the wheels hang lower (more clearance) or tuck up"]]:
		var nl := Label.new()
		nl.text = d[1]
		nl.tooltip_text = d[6]
		nl.mouse_filter = Control.MOUSE_FILTER_PASS
		grid.add_child(nl)
		var s := HSlider.new()
		s.min_value = d[2]
		s.max_value = d[3]
		s.step = d[4]
		s.custom_minimum_size = Vector2(72, 0)
		s.focus_mode = Control.FOCUS_NONE
		s.tooltip_text = d[6]
		var key: String = d[0]
		s.value_changed.connect(func(val: float): _set_susp(key, val))
		grid.add_child(s)
		var rl := Label.new()
		rl.custom_minimum_size = Vector2(48, 0)
		grid.add_child(rl)
		_susp[key] = [s, rl, d[5]]
	_sync_susp()
	main.build_panel.get_parent().add_child(_pop)

func _set_susp(k: String, v: float) -> void:
	if main.susp_widget != null:
		main.susp_widget.set_value(k, v)   # clamps, applies to the sim and keeps the gauge cluster in step
	else:
		main.suspension[k] = v
		main.apply_suspension()
	_sync_susp()

## the sliders show the current suspension (it can be changed on the gauge cluster too)
func _sync_susp() -> void:
	for k in _susp:
		var e: Array = _susp[k]
		var v: float = float(main.suspension.get(k, 0.0 if k == "lift" else 1.0))
		e[0].set_value_no_signal(v)
		e[1].text = String(e[2]) % v

func _draw() -> void:
	if not _active():
		return
	var st: Dictionary = main.sim.vehicle_state()
	draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)), float(st.get("angle", 0.0)), Vector2.ONE)
	var sp: Vector2 = _span()
	var y: float = line_y()
	var hot: bool = selected
	var col := AMBER if hot else Color(AMBER, 0.55)
	# the wheels' links: connected ones a solid shaft up (or down) to the line, the rest dashed (shown while selected)
	for w in wheels():
		var hub: Vector2 = w[0]
		var on: bool = bool(w[2].get("drive", true))
		var foot := Vector2(clampf(hub.x, sp.x, sp.y), y)
		if on:
			draw_line(hub, foot, Color(ON, 0.85 if hot else 0.45), 0.06)
			draw_circle(hub, 0.07, ON)
		elif hot:
			draw_dashed_line(hub, foot, Color(OFF, 0.8), 0.03, 0.12)
		if connecting:
			FastDraw.arc(self, hub, float(w[1]) + 0.06, 0.0, TAU, 32, ON if on else OFF, 0.05)
	# the bar and its grip
	if hot:
		draw_line(Vector2(sp.x - 0.35, y), Vector2(sp.y, y), col, 0.07)
	else:
		draw_dashed_line(Vector2(sp.x - 0.35, y), Vector2(sp.y, y), col, 0.04, 0.2)
	var g: Vector2 = _grip()
	draw_circle(g, 0.2, Color(0.1, 0.09, 0.08, 0.9))
	FastDraw.arc(self, g, 0.2, 0.0, TAU, 24, col, 0.05)
	draw_line(g - Vector2(0, 0.1), g + Vector2(0, 0.1), col, 0.04)
	draw_line(g - Vector2(0.06, 0.05), g + Vector2(0, 0.1), col, 0.03)
	draw_line(g + Vector2(0.06, 0.05), g + Vector2(0, 0.1), col, 0.03)
	draw_line(g - Vector2(0.06, -0.05), g - Vector2(0, 0.1), col, 0.03)
	draw_line(g + Vector2(0.06, -0.05), g - Vector2(0, 0.1), col, 0.03)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
