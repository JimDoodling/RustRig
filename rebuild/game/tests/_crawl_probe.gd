extends SceneTree
## Dev probe: a loaded buggy on tractor tyres, flat out in the proving ground's bog, in low and in crawl.

func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	rig.transfer_case = "tcase_crawl"
	for station in rig.stations:
		station["tyre"] = String(args.get("tyre", "tractor_50"))
		if args.has("gears"):
			station["final_drive"] = float(args["gears"])
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var held := RigCheck.new(rig).held_copy()
	var x := float(args.get("at", "444"))
	for mode: Array in [["low", false, 1.0], ["crawl", true, 1.0], ["low", false, -1.0], ["crawl", true, -1.0]]:
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, track)
		stream.load_all_around(x)
		sim.place_rig(RigPhysics.spec(held), x)
		sim.set_selector(RigSim.SELECT_FIRST if mode[2] > 0.0 else RigSim.SELECT_REVERSE)
		sim.set_low_range(true)
		sim.set_crawl_range(mode[1])
		sim.set_four_wheel_drive(true)
		sim.set_drive(0.0, 1.0, false)
		sim.step_fixed(240)
		sim.set_drive(float(args.get("throttle", "1")), 0.0, false)
		var spin := 0.0
		var deepest := 0.0
		for second in int(args.get("seconds", "15")):
			for k in 10:
				sim.step_fixed(12)
				stream.update(sim.rig_bodies()[0])
				for station: Dictionary in sim.rig_readings()["stations"]:
					spin = maxf(spin, absf(station["wheel_speed"]) * 0.63)
					deepest = maxf(deepest, station["sinkage"])
		var r := sim.rig_readings()
		print("%s %s at %.0f m (%s): went %.1f m in %d s, now %.1f km/h, tyres turned at up to %.1f m/s, deepest rut %.0f cm, engine %.0f rpm" % [
				mode[0], "forward" if mode[2] > 0.0 else "reverse", x, track.place_name(x), sim.rig_bodies()[0] - x, int(args.get("seconds", "15")), r["speed"] * 3.6, spin, deepest * 100.0, r["engine_speed"] * 9.549])
	quit()
