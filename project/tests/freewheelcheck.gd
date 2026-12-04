extends SceneTree
## snap is off by default; a wheel can go anywhere its tyre touches the rig (under it, or on its roof), and is driven
## only once connected to the driveline: a new wheel rolls free until the player connects it (the driveline tool).
## The sim gets a real wheel for it either way; the drawn shafts reach only connected wheels; the driveline's height
## is the player's to move.
## Run: godot --headless --path project --script res://tests/freewheelcheck.gd
var main: Node
var f := 0
var fails := []
var n0 := 0
var wt := ""
var tool: DrivelineTool
func _check(ok: bool, what: String) -> void:
	print(("FREEWHEEL PASS  " if ok else "FREEWHEEL FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		_check(not main.snap_on, "build snap is off (and can no longer be turned on)")
		for p in main.parts:
			if Parts.def(String(p.t)).role == "wheel":
				wt = String(p.t)
				break
		var xs := []
		var top := -INF
		for p in main.parts:
			if not Parts.is_wheel(String(p.t)):
				xs.append(Parts.rig_rect(p).get_center().x)
				top = maxf(top, Parts.rig_rect(p).end.y)
		var mx: float = (xs.min() + xs.max()) * 0.5
		var line: float = Parts.driveline_y(main.parts)
		var r: float = float(Parts.def(wt).wheel_r)
		_check(Parts.free_wheel_why(main.parts, wt, Vector2(mx, line - r * 0.8)) == "", "a wheel under the chassis is fine")
		_check(Parts.free_wheel_why(main.parts, wt, Vector2(mx, top + r * 0.8)) == "", "a wheel on the roof is fine (a rolled rig drives on)")
		_check(Parts.free_wheel_why(main.parts, wt, Vector2(mx, line - r - 3.0)) != "", "a wheel touching nothing is refused")
		_check(Parts.to_sim([{"t": wt, "x": 0, "y": 0, "rot": 0, "drive": false}])[0].nodrive, "an unconnected grid wheel rolls free in the sim")
		_check(not Parts.to_sim([{"t": wt, "x": 0, "y": 0, "rot": 0}])[0].nodrive, "a wheel from before connections (no flag) is driven")
		# in build mode a wheel can be set down touching nothing, hanging loose within reach like any part
		var st0: Dictionary = main.sim.vehicle_state()
		var m_was: String = main.mode
		main.mode = "build"
		main.build_target = "rig"
		var away := Vector2(xs.min() - 2.5, line - r - 1.5)   # off the rig's end, clear of every part
		main.mouse_override = st0.pos + away.rotated(float(st0.get("angle", 0.0)))
		var gl: Dictionary = main._weld_ghost(st0, wt)
		_check(String(gl.why) == "" or String(gl.why) == main.production.can_make(wt), "build mode: a wheel touching nothing can be set down loose (%s)" % gl.why)
		main.mouse_override = st0.pos + (away + Vector2(-40.0, 0.0)).rotated(float(st0.get("angle", 0.0)))
		_check(not main._weld_ghost(st0, wt).ok, "but not far out of reach of the rig")
		main.mouse_override = null
		main.mode = m_was
		n0 = main.sim.vehicle_state().wheels.size()
		var hub := Vector2(mx, top + r * 0.8)
		main.welds.append({"t": wt, "x": hub.x / Parts.PG, "y": hub.y / Parts.PG, "a": 0.0, "flip": false, "layer": 1, "hp_left": Parts.def(wt).hp, "drive": false})
		main.vehicle_view.welds = main.welds
		main._drop_floating_welds()
		_check(main.welds.any(func(w): return String(w.t) == wt), "the roof wheel isn't dropped as floating")
		var sp: Array = main._sim_parts()
		_check(sp.any(func(e): return e.src == -1 and float(e.wheel_r) > 0.0 and e.nodrive), "the sim gets the new wheel, rolling free until connected")
		main.dev_teleport(main.sim.vehicle_state().pos.x)
	if f == 60:
		var n1: int = main.sim.vehicle_state().wheels.size()
		_check(n1 == n0 + 1, "the sim has a real wheel for it (%d -> %d)" % [n0, n1])
		main.vehicle_view.sim_src = main.sim_src
		main.vehicle_view.sim_wheel_t = main.sim_wheel_t
		var cw: Array = main.vehicle_view._chassis_wheels()
		var free_w: Array = cw.filter(func(w): return int(w[4]) in main.sim_wheel_t)
		_check(free_w.size() == 1 and not bool(free_w[0][3].get("drive", true)), "the drawn driveline knows it isn't connected")
		# connect it, as the driveline tool's click does
		for w in main.welds:
			if String(w.t) == wt:
				w["drive"] = true
		_check(main._sim_parts().any(func(e): return e.src == -1 and float(e.wheel_r) > 0.0 and not e.nodrive), "connected, it takes the drive")
		# the driveline tool: its height is the player's
		for c in main.vehicle_view.get_children():
			if c is DrivelineTool:
				tool = c
		_check(tool != null, "the driveline tool is on the rig")
		var auto_h: float = tool.line_y()
		main.drivetrain["line"] = auto_h + 1.0
		_check(is_equal_approx(tool.line_y(), auto_h + 1.0), "the driveline moves where the player puts it")
		main.drivetrain.erase("line")
		_check(is_equal_approx(tool.line_y(), auto_h), "Auto height puts it back under the chassis")
		# the physics: the starter rig with its wheels connected drives off; with none connected they roll free
		var d_on: float = _drive(true)
		var d_off: float = _drive(false)
		_check(d_on > 3.0 and absf(d_off) < 0.5, "only connected wheels drive (connected %.1f m, none connected %.2f m)" % [d_on, d_off])
		# the steering, the one thing a rig needs: shot at, it's battered but stays; torn loose, it's re-rigged
		var ci: Dictionary = Parts.controls_of(main.parts, main.welds)
		if ci.get("weld", false):
			main.damage_weld(int(ci.i), 9999.0, false)
			_check(main.has_steering(), "the steering can't be shot off")
			main.welds.remove_at(int(Parts.controls_of(main.parts, main.welds).i))
			main._wreck_hint()
			_check(main.has_steering(), "steering torn loose is lashed back on what's left")
		_check(Combat.early_ease(100.0) == 0.5 and Combat.early_ease(3000.0) == 1.0, "raider fire is gentler on the early road")
		var o0: Dictionary = main.combat.outpost_for(0)
		_check(int(o0.cap) == 1 and int(o0.rcap) == 0, "the first outpost: one drone, no buggies")
		# no snap anywhere: structure goes on freely too, solid, and free parts build out from each other
		var blk := ""
		for id in Catalog.parts:
			if Parts.def(id).role == "struct" and not Parts.weld_only(id) and not Parts.is_decor(id) and Parts.def(id).w == 1 and Parts.def(id).h == 1:
				blk = id
				break
		_check(blk != "" and not Parts.grid_only(blk), "a structure block isn't tied to the grid (%s)" % blk)
		_check(Parts.grid_only("track_small") or not Catalog.parts.has("track_small"), "tracks still fit the grid")
		var top2 := -INF
		for p in main.parts:
			if not Parts.is_wheel(String(p.t)):
				top2 = maxf(top2, Parts.rig_rect(p).end.y)
		var b1 := Vector2(st_x() * 0.0 + Parts.rig_rect(main.parts[Parts.root_part(main.parts)]).get_center().x, top2 + 0.25) / Parts.PG
		main.welds.append({"t": blk, "x": b1.x, "y": b1.y, "a": 30.0, "flip": false, "layer": 1, "hp_left": Parts.def(blk).hp})
		var b2 := b1 + Vector2(0, 1.0)   # stacked on the first free block, not touching any grid part
		main.welds.append({"t": blk, "x": b2.x, "y": b2.y, "a": 0.0, "flip": false, "layer": 1, "hp_left": Parts.def(blk).hp})
		var held: Dictionary = main._welds_attached()
		_check(held.has(main.welds.size() - 1), "a free block stacked on a free block holds on")
		var boxes: Array = main._sim_parts().filter(func(e): return e.src == -1 and float(e.wheel_r) == 0.0 and e.t == blk)
		_check(boxes.size() == 2 and absf(float(boxes[0].ang) - deg_to_rad(30.0)) < 0.01, "free blocks are solid in the sim, at their angle")
		# no attacks while building
		var c = main.combat
		var m0: String = main.mode
		main.mode = "build"
		var nb: int = c.bullets.size()
		c._shoot(Vector2(st_x(), 5.0), Vector2(-20, 0), 1.0, false, 1.0)
		_check(c.bullets.size() == nb, "raiders hold their fire while the player builds")
		main.mode = m0
		c._shoot(Vector2(st_x(), 5.0), Vector2(-20, 0), 1.0, false, 1.0)
		_check(c.bullets.size() == nb + 1, "and fire again once building is done")
		print("FREEWHEEL OK" if fails.is_empty() else "FREEWHEEL FAILED (%d failures)" % fails.size())
		quit()
	return false

func _drive(connected: bool) -> float:
	var s = IronSim.new()
	root.add_child(s)
	s.init_world(1)
	var ps: Array = Parts.starter()
	for p in ps:
		p["drive"] = connected
	var x := 20.0
	while x < 2000.0:   # flat ground, so nothing rolls on its own
		var h0: float = s.surface_height(x - 6.0)
		if absf(s.surface_height(x + 6.0) - h0) < 0.25 and absf(s.surface_height(x) - h0) < 0.25 and absf(s.surface_height(x + 3.0) - h0) < 0.25:
			break
		x += 4.0
	s.build_vehicle(Parts.to_sim(ps), Vector2(x, s.surface_height(x) + 1.5), 0.0)
	for i in 120:
		s.step(1.0 / 60.0)
	var x0: float = s.vehicle_state().pos.x
	s.set_controls(1.0, false, 0.0)
	for i in 240:
		s.step(1.0 / 60.0)
	var d: float = float(s.vehicle_state().pos.x) - x0
	s.queue_free()
	return d

func st_x() -> float:
	return float(main.sim.vehicle_state().pos.x)
