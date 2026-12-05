extends SceneTree
## Dev probe: stand the buggy somewhere, floor it (or part throttle) and print what the tyres do, 10 times a second.
## godot --headless --path rebuild/game -s tests/_launch_probe.gd -- --at=110 [--foot=1.0] [--seconds=3] [--low] [--two]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var sim := RigSim.new()
	var rows := soils.physics_rows()
	for row in rows:
		for key: String in args:
			if key.begins_with("soil.") and row.has(key.trim_prefix("soil.")):
				row[key.trim_prefix("soil.")] = float(args[key])
	sim.set_soils(rows)
	var stream := GroundStream.new(sim, track)
	var at := float(args.get("at", "110"))
	stream.load_all_around(at)
	sim.place_rig(rig.physics_spec(), at)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_low_range(args.has("low"))
	sim.set_four_wheel_drive(not args.has("two"))
	sim.set_drive(0.0, 1.0, false)
	if args.has("settle"):
		for k in 40:
			var r0 := sim.rig_readings()
			var b0 := sim.rig_bodies()
			var s0: Array = r0["stations"]
			print("settle %5.3f  frame y %.3f  rear: load %6.0f rut %5.1f shock %.3f wheel y %.3f | front: load %6.0f rut %5.1f shock %.3f" % [sim.time(), b0[1], s0[0]["load"], s0[0]["sinkage"] * 100.0, s0[0]["shock_length"], b0[7], s0[1]["load"], s0[1]["sinkage"] * 100.0, s0[1]["shock_length"]])
			sim.step_fixed(int(args["settle"]))
	sim.step_fixed(240)
	sim.set_drive(float(args.get("foot", "1.0")), 0.0, false)
	print("   t      x    km/h   rpm gear |  rear: load thrust  slip   rut | front: load thrust  slip   rut | pitch")
	var every := int(args.get("every", "12"))
	for k in int(float(args.get("seconds", "3")) * 120.0 / every) + 1:
		if k > 0:
			sim.step_fixed(every)
		var b := sim.rig_bodies()
		var r := sim.rig_readings()
		var s: Array = r["stations"]
		print("%5.2f %7.2f %6.1f %5.0f  %d   | %5.0f %6.0f %6.1f %5.1f | %5.0f %6.0f %6.1f %5.1f | %+5.1f" % [sim.time() - 2.0, b[0], r["speed"] * 3.6, r["engine_speed"] * 9.549, r["gear"],
				s[0]["load"], s[0]["thrust"], s[0]["slip_speed"], s[0]["sinkage"] * 100.0, s[1]["load"], s[1]["thrust"], s[1]["slip_speed"], s[1]["sinkage"] * 100.0, rad_to_deg(b[2])])
		if args.has("ledger"):
			var l: Dictionary = sim.soil_ledger()
			print("        soil so far, cm2: pressed %.0f  shoved %.0f  dug %.0f  thrown and landed %.0f" % [l["pressed"] * 1e4, l["shoved"] * 1e4, l["dug"] * 1e4, l["deposited"] * 1e4])
		if args.has("wheels"):
			print("        rear wheel y %.3f (ground under it %.3f)  shock %.3f  drive %5.0f N m | front wheel y %.3f (ground %.3f) shock %.3f" % [b[7], sim.ground_height(b[6]), s[0]["shock_length"], s[0]["drive_torque"], b[17], sim.ground_height(b[16]), s[1]["shock_length"]])
	quit()
