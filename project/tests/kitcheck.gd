extends SceneTree
## rig kit added for the late eras: a deployable bridge lays across a trench, carries the rig over it, folds back up
## and survives a save/load; docking clamps, tractor beams, bucket wheels, drill tracks, cameras and lander legs
## have behaviours. Run: godot --headless --path project --script res://tests/kitcheck.gd
var main: Node
var f := 0
var fails := []
var trench_x := 0.0
var min_y := INF
var laid := ""
var ore_at := Vector2.ZERO
var ore0 := 0
var n_before := 0

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _press(k: Key, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)

func _process(_d: float) -> bool:
	f += 1
	var sim = main.sim
	if f == 10:
		_check(Parts.def("docking_clamp_l_alloy").role == "grab" and Parts.def("docking_clamp_l_alloy").grab_kg >= 50000.0, "docking clamps latch heavy loads")
		_check(Parts.def("tractor_beam").role == "tractor" and Parts.def("tractor_beam").get("winch", false) and Parts.def("tractor_beam").reach > 16.0, "the tractor beam is a long-reach cable-less winch")
		_check(Parts.def("bucket_wheel_m_alloy").role == "digger" and Parts.def("bucket_wheel_m_alloy").dig_r > 0.8, "bucket wheels dig")
		_check(Parts.def("drill_track_8x2_alloy").role == "track", "drill tracks run as tracks")
		_check(Parts.def("camera").role == "radar" and Parts.def("lander_leg_s").role == "anchor", "cameras spot, lander legs brace")
		_check(Parts.def("bridge_8_steel").role == "bridge" and Parts.def("bridge_8_steel").span == 8.0, "an 8 m bridge spans 8 m")
		main.econ.cargo["coal"] = 200
		main.parts.append({"t": "bridge_8_steel", "x": 0, "y": 2, "rot": 0})
		for p in main.parts:
			if p.t == "diesel_engine_xs_scrap":
				p.t = "diesel_engine_s_scrap"   # the bridge test wants a rig with some pull, not the clapped-out starter
			p["hp_left"] = Parts.def(p.t).hp
		main._rebuild()
		main.dev_teleport(60.0)
	if f == 60:
		# a trench about 5 m wide and 3 m deep, starting just ahead of the nose
		var st: Dictionary = sim.vehicle_state()
		trench_x = st.pos.x + 5.0
		for k in 9:
			for j in 4:
				sim.dig(Vector2(trench_x - 2.0 + k * 0.5, sim.surface_height(trench_x) - 0.4 - j * 0.8), 0.7, 99.0, 9.0)
		_check(not sim.is_solid(Vector2(trench_x, sim.surface_height(trench_x) - 1.5)), "the trench is open")
	if f == 90:
		laid = main.toggle_bridge()
		_check(laid == "laid" and main.bridges.size() == 1, "the bridge lays across the trench (%s)" % laid)
		_check(main.toggle_bridge() == "collected" and main.bridges.is_empty(), "it folds back up while the rig is at it")
		laid = main.toggle_bridge()
		main.drivetrain["low"] = true   # the starter on sand: low range, as a player would
		main.apply_drivetrain()
		_press(KEY_D, true)
	if f > 90 and f < 400:
		var st: Dictionary = sim.vehicle_state()
		if absf(st.pos.x - trench_x) < 1.0:
			min_y = minf(min_y, st.pos.y - sim.surface_height(trench_x - 3.0))
		if st.pos.x > trench_x + 3.0 and Input.is_key_pressed(KEY_D):
			_press(KEY_D, false)
			_press(KEY_SPACE, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot=") and f == 175:
			root.get_viewport().get_texture().get_image().save_png(a.substr(7))
	if f == 400:
		_press(KEY_D, false)
		_press(KEY_SPACE, false)
		var st: Dictionary = sim.vehicle_state()
		_check(st.pos.x > trench_x + 3.0, "the rig crossed the trench (%.1f m past it)" % (st.pos.x - trench_x))
		_check(min_y > -0.6, "it stayed up on the deck (lowest %.2f m against the near bank)" % min_y)
		var r: String = main.toggle_bridge()
		_check(r == "collected", "it folds the bridge up from the far end (%s)" % r)
		main.toggle_bridge()
		main.save_game(true)
		main.load_game()
		_check(main.bridges.size() == 1 and main.parts.any(func(p): return p.get("laid", false)), "a laid bridge survives save and load")
		# drones: the stock drone, then one built from a frame, modules and a brain
		var s0: Dictionary = main.drone_spec()
		_check(s0.speed == main.DRONE_SPEED and s0.cap == main.DRONE_CAP and s0.brain == "", "no drone parts: the stock drone")
		main.parts.append({"t": "drone_dock_s", "x": -4, "y": 2, "rot": 0})
		main.parts.append({"t": "drone_frame_heavy_lift", "x": -4, "y": 4, "rot": 0})
		main.parts.append({"t": "drone_mod_heavy_drill", "x": -4, "y": 6, "rot": 0})
		main.parts.append({"t": "drone_mod_welder", "x": -3, "y": 6, "rot": 0})
		main.parts.append({"t": "drone_brain_mk1", "x": -2, "y": 6, "rot": 0})
		for p in main.parts:
			p["hp_left"] = Parts.def(p.t).hp
		main._rebuild()
		_check(Parts.connected_ok(main.parts), "the drone kit is built onto the rig")
		var s1: Dictionary = main.drone_spec()
		_check(s1.tier >= 5.0 and s1.cap > s0.cap + 10 and s1.brain == "drone_brain_mk1" and s1.frame == "drone_frame_heavy_lift" and s1.weld > 0.0, "frame, drill, welder and brain change the drone (tier %d, hold %d)" % [s1.tier, s1.cap])
		var st2: Dictionary = sim.vehicle_state()
		sim.reveal(st2.com + Vector2(0, -7), 12.0)
		ore_at = sim.find_ore(st2.com, 16.0)
		_check(not is_nan(ore_at.x) or not main.MINING, "seen ore near the rig for the drone (%s)" % ore_at)   # no ore with mining off
		main.drone.batt = main._drone_bmax()
		main.autotest = false
		main._toggle_drone()
		_check(main.drone.state == "auto" and main.mode == "drive", "with a brain the drone flies itself and the driver keeps driving")
		ore0 = Economy.ore_count(main.drone.hold) + Economy.ore_count(main.econ.cargo)
	if f == 1500:
		var got: int = Economy.ore_count(main.drone.hold) + Economy.ore_count(main.econ.cargo) - ore0
		_check(got > 0 or not main.MINING, "the drone mined ore on its own (%d, state %s)" % [got, main.drone.state])
		# welder: a docked welder drone rebuilds a lost part
		main._dock_drone()
		main.dev_free_build = true
		n_before = main.parts.size()
		var ci: int = main.parts.find(main.parts.filter(func(p): return p.t == "wedge_1x1_scrap")[0])
		main.parts[ci].hp_left = 0.0
		main._break_parts()
		_check(main.parts.size() < n_before and main.lost_parts.size() > 0, "a destroyed part goes on the blueprint")
		n_before = main.parts.size()
	if f == 1800:
		_check(main.parts.size() > n_before and main.parts.any(func(p): return p.t == "wedge_1x1_scrap"), "the welder drone rebuilds the lost parts (%d back, %d to go)" % [main.parts.size() - n_before, main.lost_parts.size()])
		# docking: decouple a section, then dock it back with a clamp
		main.parts = Parts.starter()
		main.parts.append({"t": "decoupler_mechanical_s", "x": -4, "y": 2, "rot": 0})
		main.parts.append({"t": "block_2x1_scrap", "x": -4, "y": 3, "rot": 0})
		main.parts.append({"t": "docking_clamp_s_alloy", "x": 2, "y": 2, "rot": 0})
		for p in main.parts:
			p["hp_left"] = Parts.def(p.t).hp
		_check(Parts.connected_ok(main.parts), "the docking test rig is valid")
		main._rebuild()
		n_before = main.parts.size()
	if f == 1830:
		main.fire_decouplers()
		_check(main.parts.size() == n_before - 2 and main.wrecks.list.any(func(w): return w.has("section")), "decoupling parks the section")
	if f == 1880:
		# the section may have rolled away on sloping ground: drive back alongside it
		var sec: Array = main.wrecks.list.filter(func(w): return w.has("section"))
		if not sec.is_empty():
			main.dev_teleport(float(sec[0].x) - 1.0)
	if f == 1900:
		var r: String = main.toggle_latch()
		_check(r == "docked" and main.parts.size() == n_before, "the docking clamp takes the section back (%s, %d of %d parts)" % [r, main.parts.size(), n_before])
		_check(not main.wrecks.list.any(func(w): return w.has("section")), "nothing is left parked")
		print("KITCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
