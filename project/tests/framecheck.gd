extends SceneTree
## the tube builder (FrameBuilder, FrameRig): clicks lay tubes and pay for them by the metre, right clicks take them
## off and pay back, dragging a point re-cuts its tubes, too-long and unaffordable tubes are refused, the frame saves
## and loads, mirrors with the rig, and the rock crawler template builds and drives with its parts held on the tubes.
## Prints FRAMECHECK lines and "FRAMECHECK PASS" / "FRAMECHECK FAIL"
var main: Node
var f := 0
var fails := []
var x0 := 0.0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _check(ok: bool, what: String) -> void:
	print("FRAMECHECK %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails.append(what)
func _at(local: Vector2) -> void:
	var st: Dictionary = main.sim.vehicle_state()
	main.mouse_override = Vector2(st.pos) + local.rotated(float(st.angle))
func _mouse(local: Vector2, button: int, down: bool, ctrl := false) -> void:
	_at(local)
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.ctrl_pressed = ctrl
	main.frame_builder._unhandled_input(e)
func _click(local: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	_mouse(local, button, true)
	_mouse(local, button, false)
func _drag(a: Vector2, b: Vector2) -> void:
	_mouse(a, MOUSE_BUTTON_LEFT, true)
	_at(b)
	var m := InputEventMouseMotion.new()
	main.frame_builder._unhandled_input(m)
	_mouse(b, MOUSE_BUTTON_LEFT, false)
func _rods() -> int:
	return int(main.econ.cargo.get("iron_rod", 0))
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.econ.cargo["diesel"] = 60
		main.econ.cargo["iron_rod"] = 20
		main._key_event(KEY_B)
		main.set_frame_builder(true)
		_check(main.frame_builder_on and not main.build_panel.visible, "the tube builder opens and the parts panel hides")
		main.frame_builder.mat = "mild"
		var r0 := _rods()
		_click(Vector2(0, 2.5))
		_click(Vector2(1.5, 2.5))
		_check(main.frame.tubes.size() == 1 and _rods() == r0 - 2, "a 1.5 m mild tube costs 2 iron rod (%d tubes, %d rods)" % [main.frame.tubes.size(), r0 - _rods()])
		_click(Vector2(1.5, 3.7))
		_check(main.frame.tubes.size() == 2 and _rods() == r0 - 4, "a click runs the tube on from the last point")
		_click(Vector2(1.5, 3.7) + Vector2(4.8, 0))
		_check(main.frame.tubes.size() == 2, "a tube past 4.5 m is refused")
		_click(Vector2(5, 5), MOUSE_BUTTON_RIGHT)   # ends the run
		_check(main.frame_builder.sel == -1, "right click in the open ends the run")
		_click(Vector2(0.75, 2.5), MOUSE_BUTTON_RIGHT)
		_check(main.frame.tubes.size() == 1 and main.frame.nodes.size() == 2 and _rods() == r0 - 2, "right click takes a tube off and pays it back")
		_drag(Vector2(1.5, 3.7), Vector2(1.5, 5.5))
		var n1: Vector2 = main.frame.nodes[1]
		_check(n1.distance_to(Vector2(1.5, 5.5)) < 0.01 and _rods() == r0 - 3, "dragging a point stretches its tube and pays the difference (%s, %d)" % [n1, r0 - _rods()])
		main.econ.cargo["iron_rod"] = 0
		_click(Vector2(1.5, 5.5))
		_click(Vector2(0.5, 5.5))
		_check(main.frame.tubes.size() == 1, "no iron rod, no tube")
		main.frame_builder._end_run()
		main.econ.cargo["iron_rod"] = 10
		# a point in the middle of a tube splits it
		_click(Vector2(1.5, 4.0))
		_click(Vector2(0.3, 4.0))
		_check(main.frame.tubes.size() == 3 and main.frame.nodes.size() == 4, "clicking a tube puts a point in it (%d tubes)" % main.frame.tubes.size())
		main.frame_builder._end_run()
		_check(main.sim.vehicle_state().get("mass", 1.0) > 0.0, "the rig rebuilds with its tubes")
		var saved: Dictionary = main.frame.duplicate(true)
		main._key_event(KEY_B)   # saves are made driving
		main.save_game()
		main.frame = FrameRig.empty()
		main.load_game()
		_check(main.frame.get("tubes", []).size() == saved.tubes.size() and Vector2(main.frame.nodes[1]).distance_to(saved.nodes[1]) < 0.001, "the frame saves and loads")
	if f == 25:
		# wheels and suspension: a wheel goes on anywhere, holds on only once it's hung on an arm with a coilover
		if main.mode != "build":
			main._key_event(KEY_B)
		main.set_frame_builder(true)
		var fb = main.frame_builder
		main.dev_free_build = true
		fb.tool = "wheels"
		fb.wheel_t = "pp_wheel_offroad"
		var n0: int = main.welds.size()
		_click(Vector2(1.5, 3.0))
		_check(main.welds.size() == n0 + 1, "the Wheels tool puts a wheel on where you click")
		var wk: int = main.welds.size() - 1
		_check(not main._welds_attached().has(wk), "a wheel with no suspension doesn't hold on")
		main.dev_free_build = false
		main.econ.cargo["iron_rod"] = 20
		main.econ.cargo["bolts"] = 10
		fb.tool = "susp"
		fb.coil = "coil"
		_click(Vector2(1.5, 3.0))
		_check(fb.susp_w == wk, "Suspension: a click picks the wheel")
		_click(Vector2(1.5, 5.4))   # on the tube from (1.5, 4) to (1.5, 5.5)
		_check(fb.susp_piv != null, "a click on a tube sets the arm's pivot")
		var r0 := _rods()
		var b0 := int(main.econ.cargo.bolts)
		_click(Vector2(0.4, 4.05))  # the coilover's top, on the tube from (1.5, 4) to (0.3, 4)
		var wd: Dictionary = main.welds[wk]
		_check(FrameRig.has_arm(wd) and fb.susp_w == -1, "a third click on a tube mounts the coilover")
		_check(r0 - _rods() == 5 and b0 - int(main.econ.cargo.bolts) == 4, "the coilover and its arm are paid for (%d rods, %d bolts)" % [r0 - _rods(), b0 - int(main.econ.cargo.bolts)])
		_check(main._welds_attached().has(wk), "a hung wheel holds on")
		var sim_arm := false
		for e in main._sim_parts():
			if e.get("arm", false): sim_arm = true
		_check(sim_arm, "the sim gets the wheel's arm")
		var a0: Vector2 = wd.arm
		TurnAround.mirror(main)
		var moved: bool = Vector2(wd.arm).distance_to(a0) > 0.01
		TurnAround.mirror(main)
		_check(moved and Vector2(wd.arm).distance_to(a0) < 0.001, "the arm's mounts mirror with the rig")
		_click(Vector2(1.5, 3.0), MOUSE_BUTTON_RIGHT)
		_check(not FrameRig.has_arm(wd) and _rods() == r0 and int(main.econ.cargo.bolts) == b0, "right click takes the suspension off and pays it back")
	if f == 30:
		# turned round twice the frame is back where it was
		var before: Array = main.frame.nodes.duplicate()
		TurnAround.mirror(main)
		var moved: bool = Vector2(main.frame.nodes[0]).distance_to(before[0]) > 0.01
		TurnAround.mirror(main)
		_check(moved and Vector2(main.frame.nodes[0]).distance_to(before[0]) < 0.001, "the frame mirrors with the rig")
		if main.mode != "build":
			main._key_event(KEY_B)
		main.dev_free_build = true
		main.frame_builder.load_crawler()
		main.dev_free_build = false
		_check(main.frame.tubes.size() == FrameRig.CRAWLER_TUBES.size() and main.parts.size() == 1, "the rock crawler template builds")
		_check(main.has_steering() and not main.welds.any(func(w): return Parts.is_controls(String(w.t))), "the driver seat's own steering wheel drives it: no second wheel welded on")
		# the driveline: the engine drives only while its runs reach every wheel
		_check(main.tube_drive_ok() and main.rig_can_drive(), "the crawler's engine drives through its driveline")
		var fb = main.frame_builder
		fb.tool = "drive"
		main.econ.cargo["iron_rod"] = 20
		main.econ.cargo["iron_gear"] = 20
		main.econ.cargo["bolts"] = 20
		var g0 := int(main.econ.cargo.iron_gear)
		_click(Vector2(0.5, -0.4), MOUSE_BUTTON_RIGHT)   # the front run, along the belly
		_check(main.frame.drive.size() == 1 and not main.tube_drive_ok() and not main.rig_can_drive(), "with the front run off the engine drives nothing")
		_check(int(main.econ.cargo.iron_gear) == g0 + 5, "the run's U-joint, diff and transfer case come back (%d gears)" % (int(main.econ.cargo.iron_gear) - g0))
		var nod := false
		for e in main._sim_parts():
			if float(e.get("power", 0.0)) > 0.0: nod = true
		_check(not nod, "the sim's engine has no power without a full driveline")
		_click(Vector2(-1.3, -0.15))     # on the rear run: a transfer case
		_check(fb.drv.size() == 1 and fb.drv_branch, "a click on a driveline starts a branch")
		_click(Vector2(-0.2, -0.3))      # a bend
		_click(Vector2(1.95, -0.6))      # the front wheel
		_check(main.frame.drive.size() == 2 and main.tube_drive_ok() and main.rig_can_drive(), "drawn to the front wheel, the engine drives again")
		var fsim := false
		for e in main._sim_parts():
			if float(e.get("wheel_r", 0.0)) > 0.0 and not e.get("nodrive", true): fsim = true
		_check(fsim, "the sim's wheels take the drive")
		# mounting: anywhere against a tube, at any angle, nowhere in the open
		fb.tool = "mount"
		main.dev_free_build = true
		fb.mount_t = "light_bar_s"
		fb.mount_a = 30.0
		var n1: int = main.welds.size()
		_click(Vector2(-0.8, 1.45))   # on the roof tube
		_check(main.welds.size() == n1 + 1 and absf(float(main.welds[-1].a) - 30.0) < 0.01, "a light bar mounts on the roof at 30 degrees, off any grid")
		_click(Vector2(0.3, 4.5))
		_check(main.welds.size() == n1 + 1, "nothing mounts out in the open")
		_click(Vector2(-1.75, 0.55), MOUSE_BUTTON_RIGHT)
		_check(FrameRig.engines_in(main.welds).is_empty() and main.frame.drive.is_empty(), "taking the engine off takes its driveline with it")
		fb.mount_t = "eng_sbv8_57"
		fb.mount_a = 0.0
		_click(Vector2(-1.75, 0.5))
		_check(FrameRig.engines_in(main.welds).size() == 1 and not main.tube_drive_ok(), "a new engine goes on, and waits for its driveline")
		fb.tool = "drive"
		_click(Vector2(-1.75, 0.5)); _click(Vector2(-1.3, -0.15)); _click(Vector2(-2.1, -0.6))
		_click(Vector2(-1.3, -0.15)); _click(Vector2(-0.2, -0.3)); _click(Vector2(1.95, -0.6))
		_check(main.tube_drive_ok(), "its driveline drawn back to both wheels, it drives")
		main.dev_free_build = false
		main._key_event(KEY_B)
		_check(main.mode == "drive" and main._welds_attached().size() == main.welds.size(), "every crawler part holds on the tubes (%d/%d)" % [main._welds_attached().size(), main.welds.size()])
		x0 = float(main.sim.vehicle_state().pos.x)
		var e := InputEventKey.new(); e.keycode = KEY_D; e.physical_keycode = KEY_D; e.pressed = true
		Input.parse_input_event(e)
	if f == 330:
		var st: Dictionary = main.sim.vehicle_state()
		_check(float(st.pos.x) - x0 > 15.0 and absf(float(st.angle)) < 0.8, "the crawler drives east on its tubes (%.1f m, angle %.2f)" % [float(st.pos.x) - x0, float(st.angle)])
		print("FRAMECHECK " + ("PASS" if fails.is_empty() else "FAIL"))
		quit(0 if fails.is_empty() else 1)
	return false
