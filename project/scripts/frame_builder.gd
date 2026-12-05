class_name FrameBuilder
extends Node2D
## The tube builder: build mode's no-snap builder (the Tube builder button in the parts panel opens it). Nothing snaps
## to a grid: the frame is points wherever you click, joined by tubes (FrameRig, main.frame).
##   Frame tool:  click to drop a point; keep clicking and each click runs a tube on from the last point. Click a point
##                to run a tube to it (or to carry on from it), click a tube to put a point in it. Drag a point to move
##                it. Right click a point or a tube takes it off (its material comes back), right click in the open or
##                Esc ends the run. Ctrl+click a tube re-tubes it in the material picked in the panel.
##   Paint tool:  pick the frame's colour.
## Tubes cost their material by the metre. Open it any time you're in build mode to add to the frame, if you have the
## material. A child of the VehicleView: it draws in rig-local metres (y up) over the rig.

var main = null
var tool := "frame"        # frame | paint
var mat := "mild"          # the tube material new tubes are cut from
var sel := -1              # the point the current run carries on from (-1: none)
var _press := Vector2.INF  # where a left press on a point started (rig-local m), to tell a click from a drag
var _press_node := -1
var _dragging := false
var _drag_from := Vector2.ZERO
var _hover_tube := -1
var _panel: PanelContainer
var _info: Label
var _tip: Label
var _mat_row: HBoxContainer
var _paint_row: HBoxContainer
var _tool_btns := {}
var _mat_btns := {}
var view: FrameView

const AMBER := Color("ffb347")
const OK_COL := Color("8fd18a")
const BAD := Color(0.9, 0.3, 0.25)
const MOVE_PX := 6.0

func _ready() -> void:
	# the frame itself is drawn by a FrameView, among the rig's own drawing (over the body, under the wheels)
	view = FrameView.new()
	view.main = main
	get_parent().add_child.call_deferred(view)

func active() -> bool:
	return main != null and main.frame_builder_on and main.mode == "build"

func opened(on: bool) -> void:
	sel = -1
	_dragging = false
	_press_node = -1
	if on:
		if _panel == null:
			_build_panel()
		if not _unlocked(mat):
			mat = "scrap"
		main.hud.toast("Tube builder: click to drop points, each click runs a tube on. Right click takes one off. Nothing snaps", 6.0)
	if _panel != null:
		_panel.visible = on
		_tip.visible = false

func _unlocked(m: String) -> bool:
	var u := String(FrameRig.tube_def(m).unlock)
	return u == "" or main.dev_free_build or main.research.unlocked([u])

func _can_pay(cost: Dictionary) -> String:
	if main.dev_free_build:
		return ""
	for k in cost:
		if int(main.econ.cargo.get(k, 0)) < int(cost[k]):
			return "needs %d %s (have %d)" % [int(cost[k]), Catalog.item_name(k), int(main.econ.cargo.get(k, 0))]
	return ""

func _local_mouse() -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	return (main.mouse_world() - Vector2(st.get("pos", Vector2.ZERO))).rotated(-float(st.get("angle", 0.0)))

## the tube under p (not near either end), -1 if none
func _tube_at(p: Vector2) -> int:
	var f: Dictionary = main.frame
	var nt: Array = FrameRig.nearest_tube(f, p)
	if int(nt[1]) < 0 or float(nt[0]) > 0.1:
		return -1
	return int(nt[1])

func _process(_dt: float) -> void:
	if main == null:
		return
	if main.frame_builder_on and main.mode != "build":
		main.frame_builder_on = false
		opened(false)
	if not active():
		if _panel != null and _panel.visible:
			_panel.visible = false
			_tip.visible = false
		queue_redraw()
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_panel.position = Vector2(floor((vp.x - _panel.size.x) / 2.0), vp.y - Toolbar.H - _panel.size.y - 30.0)
	_mat_row.visible = tool == "frame"
	_paint_row.visible = tool == "paint"
	for k in _tool_btns:
		_tool_btns[k].button_pressed = k == tool
	for m in _mat_btns:
		var b: Button = _mat_btns[m]
		b.button_pressed = m == mat
		b.disabled = not _unlocked(m)
	var at := _local_mouse()
	_hover_tube = _tube_at(at) if FrameRig.node_at(main.frame, at) < 0 else -1
	_info.text = _info_text(at)
	_update_tip(at)
	queue_redraw()

func _info_text(at: Vector2) -> String:
	var f: Dictionary = main.frame
	var s := "Frame: %d tubes, %.1f m, %d kg" % [f.tubes.size(), FrameRig.total_len(f), int(FrameRig.frame_mass(f))]
	var td := FrameRig.tube_def(mat)
	var per := []
	for k in td.cost:
		per.append("%d %s" % [int(td.cost[k]), Catalog.item_name(k)])
	s += "   ·   %s: %s per metre, %.1f kg/m" % [td.name, ", ".join(per), float(td.kg_m)]
	if tool == "frame":
		s += "\n" + ("Click to run the tube on · click a point to join it · right click or Esc ends the run" if sel >= 0 else
			"Click anywhere to start a tube · drag a point to move it · right click takes a tube or point off · Ctrl+click re-tubes")
	return s

func _update_tip(at: Vector2) -> void:
	_tip.visible = false
	if tool != "frame" or sel < 0 or _dragging or sel >= main.frame.nodes.size():
		return
	var to := _snap_target(at)
	var a: Vector2 = main.frame.nodes[sel]
	var len: float = a.distance_to(to[0])
	var why := _tube_why(a, to[0])
	_tip.text = "%.2f m%s" % [len, ("  " + why) if why != "" else ("  " + _cost_str(FrameRig.tube_cost(mat, len)))]
	_tip.add_theme_color_override("font_color", BAD if why != "" else OK_COL)
	_tip.position = main.world_to_screen(main.mouse_world()) + Vector2(18, 10)
	_tip.visible = true

func _cost_str(c: Dictionary) -> String:
	var out := []
	for k in c:
		out.append("%d %s" % [int(c[k]), Catalog.item_name(k)])
	return ", ".join(out)

## where a click at `at` lands: [point position, node index or -1, tube index to split or -1]
func _snap_target(at: Vector2) -> Array:
	var n := FrameRig.node_at(main.frame, at)
	if n >= 0:
		return [Vector2(main.frame.nodes[n]), n, -1]
	var t := _tube_at(at)
	if t >= 0:
		var e := FrameRig.ends(main.frame, main.frame.tubes[t])
		return [Geometry2D.get_closest_point_to_segment(at, e[0], e[1]), -1, t]
	return [at, -1, -1]

## why a tube from a to b can't be cut ("" = it can)
func _tube_why(a: Vector2, b: Vector2) -> String:
	var len := a.distance_to(b)
	if len < FrameRig.MIN_TUBE:
		return "too short"
	if len > FrameRig.MAX_TUBE:
		return "too long (%.1f m at most)" % FrameRig.MAX_TUBE
	return _can_pay(FrameRig.tube_cost(mat, len))

func _unhandled_input(event: InputEvent) -> void:
	if not active():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if sel >= 0:
			_end_run()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_MIDDLE]:
		return   # zoom and pan stay the camera's
	if tool != "frame":
		if event is InputEventMouseButton:
			get_viewport().set_input_as_handled()   # clicks on the rig don't build parts while the tube builder is open
		return
	var at := _local_mouse()
	if event is InputEventMouseMotion:
		if _press_node >= 0 and not _dragging and main.world_to_screen(main.mouse_world()).distance_to(main.world_to_screen(_world_of(_press))) > MOVE_PX:
			_dragging = true
			_drag_from = main.frame.nodes[_press_node]
		if _dragging:
			main.frame.nodes[_press_node] = at
		return
	var mb := event as InputEventMouseButton
	get_viewport().set_input_as_handled()
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			var n := FrameRig.node_at(main.frame, at)
			if n >= 0 and not mb.ctrl_pressed:
				_press_node = n   # a click or the start of a drag: decided on release / motion
				_press = at
				return
			_click(at, mb.ctrl_pressed)
		else:
			if _dragging:
				_finish_drag()
			elif _press_node >= 0:
				_click(at, false)
			_press_node = -1
			_dragging = false
	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		_right_click(at)

func _world_of(local: Vector2) -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	return Vector2(st.get("pos", Vector2.ZERO)) + local.rotated(float(st.get("angle", 0.0)))

func _click(at: Vector2, retube: bool) -> void:
	var f: Dictionary = main.frame
	var to := _snap_target(at)
	if retube:
		if int(to[2]) >= 0:
			_retube(int(to[2]))
		return
	var n: int = int(to[1])
	if sel < 0:
		# start a run: from a point, from a new point in a tube, or from a new point in the open
		if n < 0:
			n = _add_node(to[0], int(to[2]))
		sel = n
		return
	if n == sel:
		_end_run()
		return
	var a: Vector2 = f.nodes[sel]
	var b: Vector2 = to[0]
	if n >= 0 and FrameRig.tube_between(f, sel, n) >= 0:
		sel = n   # already joined: carry on from there
		return
	var why := _tube_why(a, b)
	if why != "":
		main.hud.toast("Can't cut that tube: " + why, 2.5)
		return
	if n < 0:
		n = _add_node(b, int(to[2]))
	var cost := FrameRig.tube_cost(mat, a.distance_to(b))
	main.pay_tubes(cost)
	f.tubes.append({"a": sel, "b": n, "m": mat})
	sel = n
	main._rebuild()

## a new point at p; in tube `split` (>= 0) it cuts that tube in two there (the halves cost what the whole did)
func _add_node(p: Vector2, split: int) -> int:
	var f: Dictionary = main.frame
	f.nodes.append(p)
	var n: int = f.nodes.size() - 1
	if split >= 0:
		var t: Dictionary = f.tubes[split]
		f.tubes.append({"a": n, "b": int(t.b), "m": t.m})
		t.b = n
	return n

func _end_run() -> void:
	sel = -1
	_tidy()

## points left with no tube on them go
func _tidy() -> void:
	var before: int = main.frame.nodes.size()
	FrameRig.prune(main.frame)
	if main.frame.nodes.size() != before:
		sel = -1

func _finish_drag() -> void:
	var f: Dictionary = main.frame
	var n := _press_node
	var to: Vector2 = f.nodes[n]
	# what the tubes on it cost now against before: pay the difference (or get it back)
	f.nodes[n] = _drag_from
	var old := {}
	var tubes_on := []
	for t in f.tubes:
		if int(t.a) == n or int(t.b) == n:
			tubes_on.append(t)
			var c := FrameRig.tube_cost(String(t.m), FrameRig.tube_len(f, t))
			for k in c:
				old[k] = int(old.get(k, 0)) + int(c[k])
	f.nodes[n] = to
	var now := {}
	for t in tubes_on:
		var len := FrameRig.tube_len(f, t)
		if len > FrameRig.MAX_TUBE or len < FrameRig.MIN_TUBE:
			f.nodes[n] = _drag_from
			main.hud.toast("Can't stretch a tube that far: %.1f m at most" % FrameRig.MAX_TUBE, 2.5)
			return
		var c := FrameRig.tube_cost(String(t.m), len)
		for k in c:
			now[k] = int(now.get(k, 0)) + int(c[k])
	var extra := {}
	for k in now:
		var d: int = int(now[k]) - int(old.get(k, 0))
		if d > 0:
			extra[k] = d
	var why := _can_pay(extra)
	if why != "":
		f.nodes[n] = _drag_from
		main.hud.toast("Can't stretch those tubes: " + why, 2.5)
		return
	main.pay_tubes(old, -1)
	main.pay_tubes(now)
	main._rebuild()

func _right_click(at: Vector2) -> void:
	var f: Dictionary = main.frame
	var n := FrameRig.node_at(f, at)
	if n >= 0:
		for t in f.tubes:
			if int(t.a) == n or int(t.b) == n:
				main.pay_tubes(FrameRig.tube_cost(String(t.m), FrameRig.tube_len(f, t)), -1)
		FrameRig.remove_node(f, n)
		if sel == n:
			sel = -1
		elif sel > n:
			sel -= 1
		_tidy()
		main._rebuild()
		return
	var t := _tube_at(at)
	if t >= 0:
		var tb: Dictionary = f.tubes[t]
		main.pay_tubes(FrameRig.tube_cost(String(tb.m), FrameRig.tube_len(f, tb)), -1)
		f.tubes.remove_at(t)
		_tidy()
		main._rebuild()
		return
	_end_run()

func _retube(t: int) -> void:
	var f: Dictionary = main.frame
	var tb: Dictionary = f.tubes[t]
	if String(tb.m) == mat:
		return
	var len := FrameRig.tube_len(f, tb)
	var why := _can_pay(FrameRig.tube_cost(mat, len))
	if why != "":
		main.hud.toast("Can't re-tube it: " + why, 2.5)
		return
	main.pay_tubes(FrameRig.tube_cost(String(tb.m), len), -1)
	main.pay_tubes(FrameRig.tube_cost(mat, len))
	tb.m = mat
	main._rebuild()

## every tube in the material picked (what the whole frame takes, less what the old tubes give back)
func retube_all() -> void:
	var f: Dictionary = main.frame
	var old := FrameRig.frame_cost(f)
	var g := f.duplicate(true)
	for t in g.tubes:
		t.m = mat
	var now := FrameRig.frame_cost(g)
	var extra := {}
	for k in now:
		var d: int = int(now[k]) - int(old.get(k, 0))
		if d > 0:
			extra[k] = d
	var why := _can_pay(extra)
	if why != "":
		main.hud.toast("Can't re-tube the frame: " + why, 3.0)
		return
	main.pay_tubes(old, -1)
	main.pay_tubes(now)
	for t in f.tubes:
		t.m = mat
	main._rebuild()
	main.hud.toast("Frame re-tubed in %s" % FrameRig.tube_def(mat).name)

## swap the rig for the rock crawler template (the old rig goes into the parts inventory)
func load_crawler() -> void:
	var f := FrameRig.crawler_frame(mat if _unlocked(mat) else "scrap")
	var fc := FrameRig.frame_cost(f)
	main.refund_frame()   # the old frame's tubes count toward the new one
	var why := _can_pay(fc)
	if why != "":
		main.hud.toast("Can't build the crawler's frame: " + why, 4.0)
		return
	if main.load_preset([FrameRig.CRAWLER_SEAT], "Rock Crawler", FrameRig.crawler_weld_rows()) != "":
		return
	main.frame = f
	main.pay_tubes(fc)
	sel = -1
	main._rebuild()

func _draw() -> void:
	if not active():
		return
	var st: Dictionary = main.sim.vehicle_state()
	draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)), float(st.get("angle", 0.0)), Vector2.ONE)
	var f: Dictionary = main.frame
	if _hover_tube >= 0 and _hover_tube < f.tubes.size() and tool == "frame":
		var e := FrameRig.ends(f, f.tubes[_hover_tube])
		draw_line(e[0], e[1], Color(AMBER, 0.5), 0.16)
	for i in f.nodes.size():
		var p: Vector2 = f.nodes[i]
		var on: bool = i == sel or (_dragging and i == _press_node)
		draw_circle(p, 0.1, Color(0.08, 0.07, 0.06, 0.75))
		draw_arc(p, 0.1, 0.0, TAU, 18, AMBER if on else Color(AMBER, 0.75), 0.035)
	if tool == "frame" and sel >= 0 and sel < f.nodes.size() and not _dragging:
		var a: Vector2 = f.nodes[sel]
		var to := _snap_target(_local_mouse())
		var b: Vector2 = to[0]
		var ok: bool = _tube_why(a, b) == ""
		draw_dashed_line(a, b, OK_COL if ok else BAD, 0.04, 0.12)
		draw_circle(b, 0.05, OK_COL if ok else BAD)
		draw_arc(a, 0.13, 0.0, TAU, 20, AMBER, 0.035)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _btn(text: String, tip: String, cb: Callable, toggle := false) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func _build_panel() -> void:
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.92)
	sb.border_color = AMBER
	sb.set_border_width_all(1)
	sb.set_content_margin_all(8)
	_panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var l := Label.new()
	l.text = "TUBE BUILDER  "
	l.add_theme_color_override("font_color", AMBER)
	top.add_child(l)
	for t in [["frame", "Frame", "Click points, tubes run between them"], ["paint", "Paint", "The frame's colour"]]:
		var tid: String = t[0]
		var b := _btn(t[1], t[2], func(): tool = tid; sel = -1, true)
		_tool_btns[tid] = b
		top.add_child(b)
	top.add_child(VSeparator.new())
	top.add_child(_btn("Rock crawler template", "Start over from the rock crawler: your rig goes into the parts inventory", load_crawler))
	top.add_child(_btn("Re-tube all", "Every tube in the material picked below", retube_all))
	top.add_child(_btn("Parts panel", "Back to the parts panel: wheels, engines, lights and the rest go on there, free, against the tubes", func(): main.set_frame_builder(false)))
	_mat_row = HBoxContainer.new()
	v.add_child(_mat_row)
	for m in FrameRig.TUBE_ORDER:
		var td := FrameRig.tube_def(m)
		var mid: String = m
		var b := _btn(td.name, "%s\n%.1f kg and %d hp a metre" % [td.desc, float(td.kg_m), int(td.hp_m)] + ("" if String(td.unlock) == "" else "\nResearch: " + String(main.research.node(String(td.unlock)).get("name", td.unlock))), func(): mat = mid, true)
		_mat_btns[m] = b
		_mat_row.add_child(b)
	_paint_row = HBoxContainer.new()
	v.add_child(_paint_row)
	for pc in FrameRig.PAINTS:
		var pid: String = pc[0]
		var b := _btn("  " if pid != "" else "Bare", pc[1], func(): main.frame.paint = pid)
		if pid != "":
			var s := StyleBoxFlat.new()
			s.bg_color = Color(pid)
			s.set_border_width_all(1)
			s.border_color = Color(0, 0, 0)
			s.set_content_margin_all(10)
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, s)
		_paint_row.add_child(b)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 12)
	v.add_child(_info)
	main.build_panel.get_parent().add_child(_panel)
	_tip = Label.new()
	_tip.add_theme_font_size_override("font_size", 13)
	_tip.add_theme_color_override("font_outline_color", Color.BLACK)
	_tip.add_theme_constant_override("outline_size", 4)
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.build_panel.get_parent().add_child(_tip)
