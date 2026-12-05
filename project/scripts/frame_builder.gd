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
var tool := "frame"        # frame | wheels | susp | paint
var wheel_t := "pp_wheel_offroad"   # the wheel the Wheels tool puts on
var coil := "coil"         # the coilover the Suspension tool fits
var susp_w := -1           # Suspension tool: the wheel being hung (weld index), -1 none
var susp_piv = null        # its arm's pivot once clicked (rig-local m), else null
var mount_cat := "engines"   # Mount tool: engines | lights | controls | stock
var mount_t := ""          # the part in hand
var mount_a := 0.0         # its angle (degrees, free)
var mount_flip := false
var _mount_key := ""       # what the mount row was built for
var drv: Array = []        # Driveline tool: the run being drawn (rig-local m points), empty when none
var drv_branch := false    # it starts on another run (a transfer case there)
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
var _wheel_row: HBoxContainer
var _coil_row: HBoxContainer
var _wheel_btns := {}
var _mount_row: VBoxContainer
var _mount_items: HFlowContainer
var _coil_btns := {}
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
	_susp_reset()
	drv = []
	if on:
		if not main.frame.has("drive"):
			main.frame["drive"] = []
		if _panel == null:
			_build_panel()
		if not _unlocked(mat):
			mat = "scrap"
		main.hud.toast("Tube builder: click to drop points, each click runs a tube on. Right click takes one off. Nothing snaps", 6.0)
	if _panel != null:
		_panel.visible = on
		_tip.visible = false

## the top of the builder's panel on screen (px), 0 when it isn't showing: the camera centres the rig above it
func panel_top() -> float:
	return _panel.position.y if _panel != null and _panel.visible else 0.0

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
	_panel.reset_size()   # shrink to the rows showing
	_panel.position = Vector2(floor((vp.x - _panel.size.x) / 2.0), vp.y - Toolbar.H - _panel.size.y - 30.0)
	_mat_row.visible = tool == "frame"
	_paint_row.visible = tool == "paint"
	_wheel_row.visible = tool == "wheels"
	_coil_row.visible = tool == "susp"
	_mount_row.visible = tool == "mount"
	if tool == "mount":
		_fill_mount_row()
	for t in _wheel_btns:
		var b: Button = _wheel_btns[t]
		b.button_pressed = t == wheel_t
		b.disabled = _wheel_why(t) != ""
	for c in _coil_btns:
		var b: Button = _coil_btns[c]
		b.button_pressed = c == coil
		b.disabled = not _coil_unlocked(c)
	if susp_w >= main.welds.size():
		_susp_reset()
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
	var bare := _bare_wheels()
	if bare > 0:
		s += "\n%d wheel%s on no suspension: %s off when you drive. Hang %s on the frame with the Suspension tool" % [bare, "s" if bare > 1 else "", "they fall" if bare > 1 else "it falls", "them" if bare > 1 else "it"]
	if main.tube_rig() and not main.welds.filter(func(w): return FrameRig.is_engine(String(w.t))).is_empty():
		var ds: Dictionary = FrameRig.drive_state(main.frame, main.welds)
		if ds.engines.is_empty():
			var best := 0
			for e in ds.reach:
				best = maxi(best, ds.reach[e].size())
			s += "\nEngine won't drive: its driveline reaches %d of %d wheels. Draw it on with the Driveline tool" % [best, ds.all.size()]
		else:
			s += "\nEngine drives all %d wheels" % ds.all.size()
	if tool == "mount":
		s += "\n" + ("Click to mount the %s anywhere against a tube · R / Shift+R turn it 15° · F flips · right click a part takes it off" % Parts.def(mount_t).name if mount_t != "" else "Pick a part to mount")
	if tool == "drive":
		s += "\n" + ("Click to bend the shaft (a U-joint goes there) · click a wheel to finish at its diff · right click backs up a bend" if not drv.is_empty() else
			"Click the engine to start a driveline, or click on a driveline to branch it (a transfer case goes there) · right click a run takes it off")
	if tool == "wheels":
		s += "\nClick to put the wheel on, anywhere · right click a wheel takes it off · then hang it on the frame with Suspension"
	elif tool == "susp":
		s += "\n" + ["Click a wheel", "Click a tube where the wheel's arm pivots", "Click a tube where the coilover's top mounts"][_susp_step()] + " · right click cancels, or takes a wheel's suspension off"
	if tool == "frame":
		s += "\n" + ("Click to run the tube on · click a point to join it · right click or Esc ends the run" if sel >= 0 else
			"Click anywhere to start a tube · drag a point to move it · right click takes a tube or point off · Ctrl+click re-tubes")
	return s

func _update_tip(at: Vector2) -> void:
	_tip.visible = false
	if tool == "drive" and not drv.is_empty():
		var g := _drv_ghost(at)
		_tip.text = String(g.label)
		_tip.add_theme_color_override("font_color", BAD if String(g.why) != "" else OK_COL)
		_tip.position = main.world_to_screen(main.mouse_world()) + Vector2(18, 10)
		_tip.visible = true
		return
	if tool == "susp" and susp_w >= 0:
		var g := _susp_ghost(at)
		_tip.text = String(g.label)
		_tip.add_theme_color_override("font_color", BAD if String(g.why) != "" else OK_COL)
		_tip.position = main.world_to_screen(main.mouse_world()) + Vector2(18, 10)
		_tip.visible = true
		return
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
	if tool == "mount" and event is InputEventKey and event.pressed and event.keycode in [KEY_R, KEY_F]:
		if event.keycode == KEY_R:
			mount_a = wrapf(mount_a + (-15.0 if event.shift_pressed else 15.0), -180.0, 180.0)
		else:
			mount_flip = not mount_flip
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if susp_w >= 0 or not drv.is_empty():
			_susp_reset()
			drv = []
			get_viewport().set_input_as_handled()
		elif sel >= 0:
			_end_run()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_MIDDLE]:
		return   # zoom and pan stay the camera's
	if tool in ["wheels", "susp", "drive", "mount"]:
		if event is InputEventMouseButton and event.pressed:
			get_viewport().set_input_as_handled()
			if tool == "mount":
				_mount_click(_local_mouse(), event.button_index == MOUSE_BUTTON_RIGHT)
			elif tool == "drive":
				_drv_click(_local_mouse(), event.button_index == MOUSE_BUTTON_RIGHT)
			elif tool == "wheels":
				_wheel_click(_local_mouse(), event.button_index == MOUSE_BUTTON_RIGHT)
			else:
				_susp_click(_local_mouse(), event.button_index == MOUSE_BUTTON_RIGHT)
		elif event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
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

# ---------------- wheels ----------------
## every wheel on the rig that's free-placed: [weld index, hub (rig-local m), radius]
func _wheels() -> Array:
	var out := []
	for k in main.welds.size():
		var wd: Dictionary = main.welds[k]
		if Parts.def(String(wd.t)).get("role", "") == "wheel":
			out.append([k, Parts.mount_center(wd), float(Parts.def(String(wd.t)).get("wheel_r", 0.4))])
	return out

func _wheel_at(p: Vector2) -> int:
	for w in _wheels():
		if Vector2(w[1]).distance_to(p) <= float(w[2]):
			return int(w[0])
	return -1

func _bare_wheels() -> int:
	if main.frame.tubes.is_empty():
		return 0
	return _wheels().filter(func(w): return not FrameRig.has_arm(main.welds[int(w[0])])).size()

## why wheel t can't go on now ("" = it can): in the parts inventory, or researched and makeable here
func _wheel_why(t: String) -> String:
	if not Catalog.parts.has(t):
		return "not in this game"
	if main.dev_free_build or main.econ.stock_index(t) >= 0:
		return ""
	if not main.research.part_unlocked(t):
		return "not researched (or found) yet"
	return main.production.can_make(t)

func _wheel_click(at: Vector2, right: bool) -> void:
	var k := _wheel_at(at)
	if right:
		if k >= 0:
			var nm: String = Parts.def(String(main.welds[k].t)).name
			main._weld_to_stock(k)
			main.vehicle_view.welds = main.welds
			main._rebuild()
			main.hud.toast("%s back in the parts inventory" % nm, 2.0)
		return
	if k >= 0:
		tool = "susp"   # clicking a wheel with the Wheels tool hangs it
		_susp_click(at, false)
		return
	var r: float = float(Parts.def(wheel_t).get("wheel_r", 0.4))
	for w in _wheels():
		if Vector2(w[1]).distance_to(at) < float(w[2]) + r - 0.05:
			main.hud.toast("Can't put a wheel there: it runs into another wheel", 2.0)
			return
	var why := _wheel_why(wheel_t)
	if why != "":
		main.hud.toast("Can't fit the %s: %s" % [Parts.def(wheel_t).name, why], 2.5)
		return
	var d := Parts.def(wheel_t)
	var hp: float = d.hp
	var si: int = main.econ.stock_index(wheel_t)
	if si >= 0:
		hp = main.stock_hp(main.econ.stock[si], d.hp)
		main._take_stock(si)
	elif not main.dev_free_build:
		for c in d.cost:
			main.econ.cargo[c] = int(main.econ.cargo.get(c, 0)) - int(d.cost[c])
	main.welds.append({"t": wheel_t, "x": snappedf(at.x / Parts.PG, 0.01), "y": snappedf(at.y / Parts.PG, 0.01), "a": 0.0, "flip": false, "layer": 1, "hp_left": hp, "drive": true})
	main.vehicle_view.welds = main.welds
	main._rebuild()
	main.road_log.count("built")
	main.hud.toast("%s on. Now hang it on the frame: click it with Suspension" % d.name, 3.0)

# ---------------- suspension ----------------
func _coil_unlocked(c: String) -> bool:
	var u := String(FrameRig.coil_def(c).unlock)
	return u == "" or main.dev_free_build or main.research.unlocked([u])

func _susp_reset() -> void:
	susp_w = -1
	susp_piv = null

func _susp_step() -> int:
	if susp_w < 0:
		return 0
	return 1 if susp_piv == null else 2

## the Suspension tool's next click at `at`: {at: where it lands (on a tube), why: "" or what's wrong, label}
func _susp_ghost(at: Vector2) -> Dictionary:
	var wd: Dictionary = main.welds[susp_w]
	var hub: Vector2 = Parts.mount_center(wd)
	var ot := FrameRig.on_tube(main.frame, at)
	var p: Vector2 = ot[0]
	var why := "" if ot[1] else "on a tube"
	if susp_piv == null:
		var l: float = hub.distance_to(p)
		if why == "" and l < FrameRig.ARM_MIN:
			why = "arm too short"
		elif why == "" and l > FrameRig.ARM_MAX:
			why = "arm too long (%.1f m at most)" % FrameRig.ARM_MAX
		return {"at": p, "why": why, "label": "arm %.2f m%s" % [l, ("  " + why) if why != "" else "  click: pivot here"]}
	var low := FrameRig.shock_low(susp_piv, hub, p)
	var sl: float = low.distance_to(p)
	if why == "" and sl < FrameRig.SHOCK_MIN:
		why = "coilover too short"
	elif why == "" and sl > FrameRig.SHOCK_MAX:
		why = "coilover too long (%.1f m at most)" % FrameRig.SHOCK_MAX
	if why == "":
		why = _can_pay(FrameRig.susp_cost(coil, hub.distance_to(susp_piv)))
	return {"at": p, "low": low, "why": why, "label": "%s %.2f m%s" % [FrameRig.coil_def(coil).name, sl, ("  " + why) if why != "" else "  " + _cost_str(FrameRig.susp_cost(coil, hub.distance_to(susp_piv)))]}

func _susp_click(at: Vector2, right: bool) -> void:
	if right:
		if susp_w >= 0:
			_susp_reset()
			return
		var k := _wheel_at(at)
		if k >= 0 and FrameRig.has_arm(main.welds[k]):
			var wd: Dictionary = main.welds[k]
			main.pay_tubes(FrameRig.wheel_susp_cost(wd), -1)
			wd.erase("arm")
			wd.erase("shock")
			wd.erase("coil")
			main._rebuild()
			main.hud.toast("Suspension off: the arm and coilover are back in cargo", 2.0)
		return
	if susp_w < 0:
		var k := _wheel_at(at)
		if k < 0:
			main.hud.toast("Click a wheel first", 1.5)
			return
		if main.frame.tubes.is_empty():
			main.hud.toast("Build some frame first: the arm pivots on a tube", 2.5)
			return
		susp_w = k
		return
	var g := _susp_ghost(at)
	if String(g.why) != "":
		main.hud.toast("Can't mount it there: " + String(g.why), 2.0)
		return
	if susp_piv == null:
		susp_piv = g.at
		return
	var wd: Dictionary = main.welds[susp_w]
	main.pay_tubes(FrameRig.wheel_susp_cost(wd), -1)   # re-hanging a wheel: its old arm comes off first
	wd["arm"] = susp_piv
	wd["shock"] = g.at
	wd["coil"] = coil
	main.pay_tubes(FrameRig.wheel_susp_cost(wd))
	main.vehicle_view.welds = main.welds
	_susp_reset()
	main._rebuild()
	main.hud.toast("%s hung on its arm with a %s" % [Parts.def(String(wd.t)).name, FrameRig.coil_def(String(wd.coil)).name], 2.5)

# ---------------- mounting equipment ----------------
func _mount_list() -> Array:
	match mount_cat:
		"engines": return FrameRig.ENGINES.filter(func(t): return Catalog.parts.has(t))
		"lights": return FrameRig.LIGHTS.filter(func(t): return Catalog.parts.has(t))
		"controls": return FrameRig.CONTROLS.filter(func(t): return Catalog.parts.has(t))
	var out := []   # whatever is in the parts inventory that goes on freely (not wheels: those have their own tool)
	for e in main.econ.stock:
		var t := String(e.t)
		if not out.has(t) and Catalog.parts.has(t) and not Parts.is_wheel(t) and not Parts.grid_only(t):
			out.append(t)
	return out

## why part t can't be mounted now ("" = it can)
func _part_why(t: String) -> String:
	if main.dev_free_build or main.econ.stock_index(t) >= 0:
		return ""
	if not main.research.part_unlocked(t):
		return "not researched (or found) yet"
	return main.production.can_make(t)

func _fill_mount_row() -> void:
	var key := "%s|%d|%d" % [mount_cat, main.econ.stock.size(), main.research.done.size()]
	if key == _mount_key:
		for b in _mount_items.get_children():
			b.button_pressed = String(b.get_meta("t")) == mount_t
		return
	_mount_key = key
	for c in _mount_items.get_children():
		c.queue_free()
	for t in _mount_list():
		var pt: String = t
		var d := Parts.def(t)
		var why := _part_why(t)
		var extra := ""
		if d.get("role", "") == "engine":
			extra = " %d kW" % int(d.get("power", 0))
		var b := _btn(d.name + extra, "%s\n%d kg%s" % [d.name, int(d.mass), ("\n" + why) if why != "" else ""], func(): mount_t = pt, true)
		b.set_meta("t", t)
		b.disabled = why != ""
		_mount_items.add_child(b)

## where the part in hand goes at `at`: {weld: the weld it would be, why}
func _mount_ghost(at: Vector2) -> Dictionary:
	var wd := {"t": mount_t, "x": at.x / Parts.PG, "y": at.y / Parts.PG, "a": mount_a, "flip": mount_flip, "layer": _layer_for(mount_t)}
	var why := ""
	if not (main._on_frame(wd) or main._touches_weld(at / Parts.PG, mount_t)):
		why = "it has to touch a tube (or a part on one)"
	if why == "":
		why = _part_why(mount_t)
	return {"weld": wd, "why": why}

## engines sit behind the cage, lights and controls in front of it
func _layer_for(t: String) -> int:
	var r := String(Parts.def(t).get("role", ""))
	if r == "engine":
		return 0
	if r == "light":
		return 2
	return 1

func _mount_click(at: Vector2, right: bool) -> void:
	var k: int = main._weld_at(at / Parts.PG)
	if right:
		if k >= 0 and not Parts.is_wheel(String(main.welds[k].t)):
			var nm: String = Parts.def(String(main.welds[k].t)).name
			_drop_runs_from(k)
			main._weld_to_stock(k)
			main.vehicle_view.welds = main.welds
			main._rebuild()
			main.hud.toast("%s back in the parts inventory" % nm, 2.0)
		return
	if mount_t == "":
		main.hud.toast("Pick a part to mount first", 1.5)
		return
	var g := _mount_ghost(at)
	if String(g.why) != "":
		main.hud.toast("Can't mount it there: " + String(g.why), 2.0)
		return
	var d := Parts.def(mount_t)
	var hp: float = d.hp
	var si: int = main.econ.stock_index(mount_t)
	if si >= 0:
		hp = main.stock_hp(main.econ.stock[si], d.hp)
		main._take_stock(si)
	elif not main.dev_free_build:
		for c in d.cost:
			main.econ.cargo[c] = int(main.econ.cargo.get(c, 0)) - int(d.cost[c])
	var wd: Dictionary = g.weld
	wd.x = snappedf(float(wd.x), 0.01)
	wd.y = snappedf(float(wd.y), 0.01)
	wd["hp_left"] = hp
	main.welds.append(wd)
	main.vehicle_view.welds = main.welds
	main._rebuild()
	main.road_log.count("built")
	_mount_key = ""   # the inventory changed
	var hint := ". Draw its driveline to every wheel with Driveline" if d.get("role", "") == "engine" else ""
	main.hud.toast("%s mounted%s" % [d.name, hint], 3.0)

## an engine coming off takes the driveline runs that start at it (they're paid back)
func _drop_runs_from(k: int) -> void:
	if not FrameRig.is_engine(String(main.welds[k].t)):
		return
	var runs: Array = main.frame.get("drive", [])
	for i in range(runs.size() - 1, -1, -1):
		if i < main.frame.drive.size() and FrameRig.engine_at([main.welds[k]], main.frame.drive[i].pts[0]) == 0:
			_remove_run(i)

# ---------------- driveline ----------------
## the Driveline tool's next click at `at`: {at, wheel (weld index or -1), why, label, cost}
func _drv_ghost(at: Vector2) -> Dictionary:
	var w := _wheel_at(at)
	var p: Vector2 = at
	if w >= 0:
		p = Parts.mount_center(main.welds[w])
	var pts: Array = drv + [p]
	var cost := FrameRig.run_cost(pts, drv_branch)
	var why := ""
	if Vector2(drv[-1]).distance_to(p) < 0.1:
		why = "too short"
	elif w >= 0:
		why = _can_pay(cost)
	var what := "click: diff at the wheel" if w >= 0 else "click: bend (U-joint)"
	return {"at": p, "wheel": w, "why": why, "cost": cost, "label": "%.2f m  %s" % [FrameRig.run_len(pts), ("  " + why) if why != "" else (what + "  " + (_cost_str(cost) if w >= 0 else ""))]}

func _drv_click(at: Vector2, right: bool) -> void:
	var f: Dictionary = main.frame
	if not f.has("drive"):
		f["drive"] = []
	if right:
		if not drv.is_empty():
			drv.pop_back()   # back up one bend (all the way: no run)
			if drv.is_empty():
				drv_branch = false
			return
		var ol := FrameRig.on_line(f, at)
		if int(ol[1]) >= 0:
			_remove_run(int(ol[1]))
		return
	if drv.is_empty():
		var e := FrameRig.engine_at(main.welds, at)
		var ol := FrameRig.on_line(f, at)
		if int(ol[1]) >= 0:
			drv = [ol[0]]
			drv_branch = true
		elif e >= 0:
			drv = [Parts.mount_center(main.welds[e])]
			drv_branch = false
		else:
			main.hud.toast("Start the driveline at the engine, or on a driveline to branch it", 2.5)
		return
	var g := _drv_ghost(at)
	if String(g.why) != "":
		main.hud.toast("Can't run the shaft there: " + String(g.why), 2.0)
		return
	if int(g.wheel) < 0:
		drv.append(g.at)
		return
	drv.append(g.at)
	main.pay_tubes(g.cost)
	f.drive.append({"pts": drv.duplicate(), "branch": drv_branch})
	drv = []
	drv_branch = false
	main._rebuild()
	var ds: Dictionary = FrameRig.drive_state(f, main.welds)
	main.hud.toast("Driveline to the %s. %s" % [Parts.def(String(main.welds[int(g.wheel)].t)).name,
		"The engine drives every wheel" if not ds.engines.is_empty() else "Run it to every wheel and the engine drives"], 3.0)

## take run i off (and every run branching off it), paying their parts back
func _remove_run(i: int) -> void:
	var f: Dictionary = main.frame
	var gone := {i: true}
	var grew := true
	while grew:
		grew = false
		for j in f.drive.size():
			if gone.has(j):
				continue
			var p0: Vector2 = f.drive[j].pts[0]
			for k in gone:
				var pts: Array = f.drive[k].pts
				for s in range(1, pts.size()):
					if not gone.has(j) and Geometry2D.get_closest_point_to_segment(p0, pts[s - 1], pts[s]).distance_to(p0) < 0.06:
						gone[j] = true
						grew = true
	var keep := []
	for j in f.drive.size():
		if gone.has(j):
			main.pay_tubes(FrameRig.run_cost(f.drive[j].pts, bool(f.drive[j].get("branch", false))), -1)
		else:
			keep.append(f.drive[j])
	f.drive = keep
	main._rebuild()
	main.hud.toast("Driveline off: %d run%s, the parts back in cargo" % [gone.size(), "s" if gone.size() > 1 else ""], 2.0)

## swap the rig for the rock crawler template (the old rig goes into the parts inventory)
func load_crawler() -> void:
	var f := FrameRig.crawler_frame(mat if _unlocked(mat) else "scrap")
	var fc := FrameRig.frame_cost(f)
	for k in FrameRig.crawler_susp_cost():
		fc[k] = int(fc.get(k, 0)) + int(FrameRig.crawler_susp_cost()[k])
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
		FastDraw.arc(self, p, 0.1, 0.0, TAU, 18, AMBER if on else Color(AMBER, 0.75), 0.035)
	if tool in ["wheels", "susp"]:
		for w in _wheels():
			var hung: bool = FrameRig.has_arm(main.welds[int(w[0])])
			FastDraw.arc(self, w[1], float(w[2]) + 0.06, 0.0, TAU, 40, Color(OK_COL if hung else BAD, 0.9 if int(w[0]) == susp_w else 0.55), 0.05)
	if tool == "susp" and susp_w >= 0 and susp_w < main.welds.size():
		var hub: Vector2 = Parts.mount_center(main.welds[susp_w])
		var g := _susp_ghost(_local_mouse())
		var col: Color = OK_COL if String(g.why) == "" else BAD
		if susp_piv == null:
			draw_line(hub, g.at, col, 0.07)
		else:
			draw_line(hub, susp_piv, AMBER, 0.08)
			draw_circle(susp_piv, 0.06, AMBER)
			draw_line(g.low, g.at, col, 0.09)
		draw_circle(g.at, 0.05, col)
	if tool == "mount" and mount_t != "":
		var g := _mount_ghost(_local_mouse())
		var wd: Dictionary = g.weld
		var sz: Vector2 = Parts.weld_size(mount_t) * Parts.PG
		draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)) + Parts.mount_center(wd).rotated(float(st.get("angle", 0.0))), float(st.get("angle", 0.0)) + deg_to_rad(mount_a), Vector2.ONE)
		var col: Color = OK_COL if String(g.why) == "" else BAD
		draw_rect(Rect2(-sz * 0.5, sz), Color(col, 0.25))
		draw_rect(Rect2(-sz * 0.5, sz), col, false, 0.04)
		draw_line(Vector2(0, 0), Vector2(sz.x * (-0.5 if mount_flip else 0.5), 0), col, 0.03)
		draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)), float(st.get("angle", 0.0)), Vector2.ONE)
	if tool == "drive":
		var ds: Dictionary = FrameRig.drive_state(f, main.welds)
		for k in FrameRig.engines_in(main.welds):
			var c: Vector2 = Parts.mount_center(main.welds[k])
			var sz: Vector2 = Parts.weld_size(String(main.welds[k].t)) * Parts.PG
			draw_rect(Rect2(c - sz * 0.5, sz), Color(OK_COL if ds.engines.has(k) else BAD, 0.8), false, 0.05)
		for w in _wheels():
			FastDraw.arc(self, w[1], float(w[2]) + 0.06, 0.0, TAU, 40, Color(OK_COL if ds.wheels.has(int(w[0])) else BAD, 0.6), 0.05)
		if not drv.is_empty():
			var g := _drv_ghost(_local_mouse())
			var col: Color = OK_COL if String(g.why) == "" else BAD
			for i in range(1, drv.size()):
				draw_line(drv[i - 1], drv[i], AMBER, 0.07)
			draw_dashed_line(drv[-1], g.at, col, 0.05, 0.12)
			for p in drv:
				draw_circle(p, 0.06, AMBER)
	if tool == "frame" and sel >= 0 and sel < f.nodes.size() and not _dragging:
		var a: Vector2 = f.nodes[sel]
		var to := _snap_target(_local_mouse())
		var b: Vector2 = to[0]
		var ok: bool = _tube_why(a, b) == ""
		draw_dashed_line(a, b, OK_COL if ok else BAD, 0.04, 0.12)
		draw_circle(b, 0.05, OK_COL if ok else BAD)
		FastDraw.arc(self, a, 0.13, 0.0, TAU, 20, AMBER, 0.035)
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
	for t in [["frame", "Frame", "Click points, tubes run between them"], ["wheels", "Wheels", "Put wheels on anywhere: each needs suspension to hold on"],
			["susp", "Suspension", "Click a wheel, then where its arm pivots on a tube, then where its coilover mounts on a tube"],
			["mount", "Mount", "Engines, lights, seats and anything from the parts inventory go on anywhere against a tube, at any angle"],
			["drive", "Driveline", "Click the engine, click to bend the shaft, click a wheel to finish. The engine drives once every wheel is reached"], ["paint", "Paint", "The frame's colour"]]:
		var tid: String = t[0]
		var b := _btn(t[1], t[2], func(): tool = tid; sel = -1; _susp_reset(); drv = [], true)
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
	_wheel_row = HBoxContainer.new()
	v.add_child(_wheel_row)
	for t in FrameRig.WHEELS:
		if not Catalog.parts.has(t):
			continue
		var wt: String = t
		var wdf := Parts.def(t)
		var b := _btn("%s %.1f m" % [wdf.name, float(wdf.get("wheel_r", 0.4)) * 2.0], "%s: %.1f m tall, %d kg" % [wdf.name, float(wdf.get("wheel_r", 0.4)) * 2.0, int(wdf.mass)], func(): wheel_t = wt, true)
		_wheel_btns[t] = b
		_wheel_row.add_child(b)
	_coil_row = HBoxContainer.new()
	v.add_child(_coil_row)
	for c in FrameRig.COIL_ORDER:
		var cd := FrameRig.coil_def(c)
		var cid: String = c
		var b := _btn(cd.name, "%s\nTravel %.2f m up, %.2f m down · costs %s plus its arm in mild tube" % [cd.desc, float(cd.up), float(cd.dn), _cost_str(cd.cost)] + ("" if String(cd.unlock) == "" else "\nResearch: " + String(main.research.node(String(cd.unlock)).get("name", cd.unlock))), func(): coil = cid, true)
		_coil_btns[c] = b
		_coil_row.add_child(b)
	_mount_row = VBoxContainer.new()
	v.add_child(_mount_row)
	var cats := HBoxContainer.new()
	_mount_row.add_child(cats)
	for c in [["engines", "Engines"], ["lights", "Lights"], ["controls", "Seats & controls"], ["stock", "Parts inventory"]]:
		var cid: String = c[0]
		cats.add_child(_btn(c[1], "", func(): mount_cat = cid; _mount_key = ""))
	_mount_items = HFlowContainer.new()
	_mount_items.custom_minimum_size = Vector2(760, 0)
	_mount_row.add_child(_mount_items)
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
