extends SceneTree
## Dev probe: what the handbrake does. From a run-up on the flat start pad, lift off and pull the handbrake:
## how far and how long to stop, whether the braked wheels lock. Then whether it holds the rig on the hill.
## godot --headless --path rebuild/game -s tests/_brake_probe.gd -- [--kmh=50] [--nm=3000,6000] [--rig=path]

func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()   # what is measured here is the rig: the soils are held the same everywhere
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var rig := RigModel.load_file(args.get("rig", "res://data/rigs/long_travel_buggy.json"), PartsCatalog.load_file("res://data/parts.json"))
	var kmh := float(args.get("kmh", "50"))
	for text: String in args.get("nm", "0").split(","):
		var spec := RigPhysics.spec(RigCheck.new(rig).held_copy())
		if float(text) > 0.0:
			for station: Dictionary in spec["stations"]:
				if station["handbrake_torque"] > 0.0:
					station["handbrake_torque"] = float(text)
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, track)
		stream.load_all_around(-60.0)
		sim.place_rig(spec, -70.0)
		sim.set_selector(RigSim.SELECT_DRIVE)
		sim.step_fixed(120)
		while sim.rig_readings()["speed"] * 3.6 < kmh and sim.time() < 20.0:
			sim.set_drive(1.0, 0.0, false)
			sim.step_fixed(6)
			stream.update(sim.rig_bodies()[0])
		var from: float = sim.rig_bodies()[0]
		var began := sim.time()
		var slowest_wheel := INF
		var from_speed: float = sim.rig_readings()["speed"]
		sim.set_drive(0.0, 0.0, true)
		while sim.rig_readings()["speed"] > 0.3 and sim.time() - began < 30.0:
			sim.step_fixed(6)
			stream.update(sim.rig_bodies()[0])
			for station: Dictionary in sim.rig_readings()["stations"]:
				slowest_wheel = minf(slowest_wheel, absf(station["wheel_speed"]))
		var took := sim.time() - began
		print("handbrake %s N m from %.0f km/h on the flat: stops in %.1f m, %.1f s (%.2f g average); slowest wheel %.1f rad/s%s" % [
				text if float(text) > 0.0 else "as built", from_speed * 3.6, sim.rig_bodies()[0] - from, took, from_speed / took / 9.81,
				slowest_wheel, "" if sim.rig_readings()["speed"] <= 0.3 else "  DID NOT STOP"])
		# on the hill climb, in drive, feet off: does it hold?
		stream.load_all_around(466.0)
		sim.place_rig(spec, 466.0)
		sim.set_drive(0.0, 1.0, false)
		sim.step_fixed(240)
		var parked: float = sim.rig_bodies()[0]
		sim.set_drive(0.0, 0.0, true)
		sim.step_fixed(120 * 5)
		print("   on the hill (%.0f deg), in drive, feet off: moved %.2f m in 5 s" % [rad_to_deg(sim.rig_bodies()[2]), sim.rig_bodies()[0] - parked])
		sim.set_drive(0.5, 0.0, true)
		sim.step_fixed(120 * 3)
		print("   on the hill with half throttle against it: moved %.2f m more in 3 s" % (sim.rig_bodies()[0] - parked))
	quit()
