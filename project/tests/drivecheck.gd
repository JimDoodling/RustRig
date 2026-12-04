extends SceneTree
## the drivetrain as data (DrivetrainProfile): the built-in salvage 5-speed, gearbox and transfer case parts, LOW range
## on every rig (stronger with a transfer case) and only near a standstill, manual gearboxes, tyre treads (grip by surface, kinetic,
## sink resistance) into the sim, and the telemetry (revs, wheel torque, slip ratio, grip) out of it.
## Run: godot --headless --path project --script res://tests/drivecheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0
func _check(ok: bool, what: String) -> void:
	print(("DRIVECHECK PASS  " if ok else "DRIVECHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		main.mode = "drive"
		main.apply_drivetrain()
		var pf: Dictionary = main.dt_profile
		_check(pf.transmission.gears.size() == 5 and pf.transfer and not pf.transfer_case and absf(float(pf.low_tq) - DrivetrainProfile.BASIC_LOW_TQ) < 0.01, "no gearbox fitted: the built-in 5-speed, with the basic LOW range")
		_check(int(main.sim.gearbox_state().gears) == 5, "the sim runs the 5-speed")
		_check(main.try_set_low(true) and bool(main.drivetrain.get("low", false)) and main.try_set_low(false), "every rig has LOW, without a transfer case too")
		_check(Catalog.parts.has("gearbox_alloy_5") and Catalog.parts.has("transfer_case_steel") and Parts.def("gearbox_steel_4").role == "gearbox", "gearbox and transfer case parts are in the catalog")
		main.welds.append({"t": "transfer_case_steel", "x": 0.0, "y": 1.0, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		main.welds.append({"t": "gearbox_alloy_5", "x": 1.0, "y": 1.0, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		main.apply_drivetrain()
		_check(main.dt_profile.transfer_case and float(main.dt_profile.low_tq) > DrivetrainProfile.BASIC_LOW_TQ and int(main.sim.gearbox_state().gears) == 12, "fitting the alloy 12-speed and a transfer case: 12 gears and a stronger LOW")
		_check(main.try_set_low(true) and main.sim.gearbox_state().low, "LOW goes in at a standstill")
		_check(main.try_set_low(false), "and back out")
		main.welds.pop_back()
		main.welds.append({"t": "gearbox_steel_5m", "x": 1.0, "y": 1.0, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		main.drivetrain["auto"] = true
		main.apply_drivetrain()
		_check(not bool(main.drivetrain.auto) and not main.sim.gearbox_state().auto, "a manual gearbox turns the automatic off")
		main.welds.pop_back()
		main.drivetrain["auto"] = true
		main.apply_drivetrain()
		# tyres
		_check(DrivetrainProfile.tread_of("wheel_road_r50") == "street" and DrivetrainProfile.tread_of("wheel_offroad_r50") == "mud_terrain" and DrivetrainProfile.tread_of("wheel_spiked_r50") == "paddle_snow", "tyres get their tread types")
		var road: Dictionary = Parts.def("wheel_road_r50")
		var mudt: Dictionary = Parts.def("wheel_offroad_r50")
		_check(road.tread.size() == 6 and float(road.tread[3]) / float(road.tread[1]) < float(mudt.tread[3]) / float(mudt.tread[1]), "street tyres lose more grip in mud than mud tyres")
		_check(float(road.sink_res) < float(mudt.sink_res) and float(road.kinetic) < float(mudt.kinetic), "and dig in more and keep less grip spinning")
		var sp: Array = Parts.to_sim([{"t": "wheel_offroad_r50", "x": 0, "y": 0, "rot": 0}])
		_check(not sp.is_empty() and sp[0].has("tread") and sp[0].has("sink_res"), "the sim gets each tyre's tread")
		x0 = float(main.sim.vehicle_state().pos.x)
	if f == 31:
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)   # hold D, as a player would
	if f == 200:
		var gs: Dictionary = main.sim.gearbox_state()
		var st: Dictionary = main.sim.vehicle_state()
		_check(gs.has("rpm_abs") and gs.has("wheel_torque") and gs.has("slip") and gs.has("grip") and gs.has("surface"), "telemetry: revs, wheel torque, slip, grip, surface")
		_check(not st.wheels.is_empty() and st.wheels[0].has("slip_ratio") and st.wheels[0].has("mu") and st.wheels[0].has("sink_offset") and st.wheels[0].has("slipping"), "per-tyre hooks: slip ratio, slipping, grip, sink")
		var moved: float = float(st.pos.x) - x0
		print("DRIVECHECK info  moved %.1f m, gear %d, %d rpm, %d N m, slip %.2f, grip %.2f on %s" % [moved, int(gs.gear), int(gs.rpm_abs), int(gs.wheel_torque), float(gs.slip), float(gs.grip), String(gs.surface)])
		_check(absf(moved) > 3.0, "the rig still drives")
		_check(float(gs.rpm_abs) >= float(gs.idle_rpm) * 0.9 and float(gs.rpm_abs) <= float(gs.max_rpm) * 1.15, "revs within idle and redline")
		print("DRIVECHECK OK" if fails.is_empty() else "DRIVECHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
