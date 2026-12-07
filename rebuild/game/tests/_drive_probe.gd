extends SceneTree
## Dev probe: drive the track with a simple cruise-control foot and report how each section went.
## godot --headless --path rebuild/game -s tests/_drive_probe.gd -- [--from=12] [--to=560] [--kmh=30] [--low] [--two] [--foot=1.0]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()   # what is measured here is the rig: the soils are held the same everywhere
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	var from := float(args.get("from", str(track.start_x)))
	var to := float(args.get("to", "560"))
	var target := float(args.get("kmh", "30")) / 3.6
	var foot := float(args.get("foot", "1.0"))
	stream.load_all_around(from)
	sim.place_rig(RigPhysics.spec(rig), from)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_low_range(args.has("low"))
	sim.set_four_wheel_drive(not args.has("two"))
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)

	var section := ""
	var entered := 0.0
	var worst_pitch := 0.0
	var deepest := 0.0
	var top := 0.0
	var stuck_for := 0.0
	var started := Time.get_ticks_msec()
	while sim.time() < 600.0:
		var bodies := sim.rig_bodies()
		var readings := sim.rig_readings()
		var x := bodies[0]
		var speed: float = readings["speed"]
		var now := track.place_name(x)
		if now != section or x >= to:
			if section != "":
				print("%-18s %5.1f s   top %3.0f km/h   worst pitch %+5.1f deg   deepest rut %4.1f cm" % [section, sim.time() - entered, top * 3.6, worst_pitch, deepest * 100.0])
			section = now
			entered = sim.time()
			worst_pitch = 0.0
			deepest = 0.0
			top = 0.0
		if x >= to:
			break
		var pitch := rad_to_deg(bodies[2])
		if absf(pitch) > absf(worst_pitch):
			worst_pitch = pitch
		top = maxf(top, speed)
		for s: Dictionary in readings["stations"]:
			deepest = maxf(deepest, s["sinkage"])
		if absf(pitch) > 100.0:
			print("FLIPPED in %s at %.1f m" % [section, x])
			break
		stuck_for = stuck_for + 0.1 if absf(speed) < 0.15 else 0.0
		if stuck_for > 8.0:
			print("STUCK in %s at %.1f m (pitch %.1f deg, ruts %.0f / %.0f cm, engine %.0f rpm)" % [section, x, pitch,
					readings["stations"][0]["sinkage"] * 100.0, readings["stations"][1]["sinkage"] * 100.0, readings["engine_speed"] * 60.0 / TAU])
			break
		var throttle := clampf((target - speed) * 0.6, 0.0, foot)
		var brake := clampf((speed - target - 1.0) * 0.3, 0.0, 1.0)
		sim.set_drive(throttle, brake, false)
		sim.step_fixed(12)
		stream.update(x)
	print("%.0f s of driving simulated in %.1f s" % [sim.time(), (Time.get_ticks_msec() - started) / 1000.0])
	quit()
