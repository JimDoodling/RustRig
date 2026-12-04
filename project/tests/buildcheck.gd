extends SceneTree
## building: parts join on every side (a block sits on a gun or an engine, side by side with anything); chassis
## frames come in four sizes, cost no research to start with, and a rig built on one drives; the build ghost
## auto-fits a part that does not go where it was aimed. Run: godot --headless --path project --script res://tests/buildcheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _with(extra: Array) -> bool:
	var ps: Array = Parts.starter()
	ps.append_array(extra)
	return Parts.connected_ok(ps)

func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		# the starter: engine (-2..-1, 1..2), gun (0..1, 1), seat (2, 1), wedge (3, 1)
		_check(_with([{"t": "block_1x1_scrap", "x": 0, "y": 2, "rot": 0}]), "a block sits on top of the gun")
		_check(_with([{"t": "block_1x1_scrap", "x": -2, "y": 3, "rot": 0}]), "and on top of the engine")
		_check(_with([{"t": "crate_s_scrap", "x": -5, "y": 1, "rot": 0}, {"t": "block_1x1_scrap", "x": -5, "y": 2, "rot": 0}]), "crates and blocks stack beside the rig")
		_check(_with([{"t": "radar_s", "x": 0, "y": 2, "rot": 0}]), "a radar mounts on the gun")
		var ch: Array = Catalog.parts.keys().filter(func(t): return Catalog.parts[t].subfamily == "chassis" and not Catalog.parts[t].stats.has("art"))   # painted clones aside
		_check(ch.size() == 10 and ch.all(func(t): return Parts.def(t).role == "struct" and Catalog.recipes.has("rcp_" + t)), "ten chassis sections with recipes, 1 to 24 cells, platforms included (%d)" % ch.size())
		var frame := [{"t": "chassis_2x1_scrap", "x": -9, "y": 0, "rot": 0}, {"t": "chassis_6x1_scrap", "x": -7, "y": 0, "rot": 0},
			{"t": "chassis_1x1_scrap", "x": -1, "y": 0, "rot": 0}, {"t": "chassis_10x1_scrap", "x": 0, "y": 0, "rot": 0},
			{"t": "crew_open_seat", "x": 8, "y": 1, "rot": 0}, {"t": "wheel_salvage_r50", "x": -11, "y": 0, "rot": 0}]
		_check(Parts.connected_ok(frame), "sections end to end make one frame, and a wheel can hang off its end")
		_check(Parts.def("plate_2x1_scrap").get("shape", "box") != "half" and Parts.def("half_1x1_scrap").get("shape", "box") != "half", "plates and half blocks fill their whole cell")
		_check(main.research.part_unlocked("chassis_2x1_scrap") and main.production.can_make("chassis_2x1_scrap") == "", "the short scrap chassis section is buildable from the start, by hand")
		_check(not main.research.part_unlocked("chassis_10x1_scrap"), "longer frames have to be found and reverse-engineered first")
		main.research.known["chassis_10x1_scrap"] = true
		_check(main.production.can_make("chassis_10x1_scrap") == "", "once reverse-engineered, a long frame is buildable by hand")
		main.research.known.erase("chassis_10x1_scrap")
		# a rig built on a 10-cell frame with three wheels under it
		var rig := [
			{"t": "chassis_10x1_scrap", "x": -5, "y": 0, "rot": 0}, {"t": "crew_open_seat", "x": 3, "y": 1, "rot": 0},
			{"t": "diesel_engine_s_scrap", "x": -4, "y": 1, "rot": 0}, {"t": "crate_s_scrap", "x": -1, "y": 1, "rot": 0},
			{"t": "wheel_salvage_r50", "x": -5, "y": -2, "rot": 0}, {"t": "wheel_salvage_r50", "x": -1, "y": -2, "rot": 0},
			{"t": "wheel_salvage_r50", "x": 3, "y": -2, "rot": 0},
		]
		_check(Parts.connected_ok(rig), "a rig on a chassis frame is valid")
		for p in rig:
			p["hp_left"] = Parts.def(p.t).hp
		main.parts = rig
		main._rebuild()
		main.dev_teleport(60.0)
		# auto-fit: aimed into the engine's cells, the ghost finds the nearest free place instead
		var base: Array = Parts.starter()
		var fit: Dictionary = main._auto_fit(base, {"t": "block_2x1_scrap", "x": -2, "y": 2, "rot": 0}, false)
		_check(not fit.is_empty() and Parts.connected_ok(base + [fit]), "auto-fit moves a part off an occupied cell to where it joins (%s)" % str(fit))
		var vert: Dictionary = main._auto_fit(base, {"t": "plate_4x1_scrap", "x": 3, "y": 1, "rot": 1}, false)
		_check(not vert.is_empty(), "and finds a rotation that fits")
	if f == 60:
		x0 = main.sim.vehicle_state().pos.x
		var ev := InputEventKey.new()
		ev.keycode = KEY_D
		ev.physical_keycode = KEY_D
		ev.pressed = true
		Input.parse_input_event(ev)
	if f == 300:
		var dx: float = main.sim.vehicle_state().pos.x - x0
		_check(dx > 8.0, "the chassis rig drives (%.1f m in 4 s)" % dx)
		print("BUILDCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
