extends SceneTree
## Dev probe: drive a rig along the test track and print the jolts its driver feels in the seat (SeatJolts),
## to see how hard a belt must hold to keep the driver in through rough driving but not through a crash.
## godot --headless --path rebuild/game -s tests/_jolt_probe.gd -- [--at=190] [--foot=1.0] [--seconds=12] [--rig=res://data/rigs/long_travel_buggy.json] [--track=file.json] [--every=1]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file(args.get("rig", "res://data/rigs/long_travel_buggy.json"), PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file(args.get("track", "res://data/tracks/proving_ground.json"), soils)
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	var at := float(args.get("at", "190"))
	stream.load_all_around(at)
	sim.place_rig(RigPhysics.spec(rig), at)
	var jolts := SeatJolts.new()
	var seat := rig.seat()
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(float(args.get("foot", "1.0")), 0.0, false)
	var every := float(args.get("every", "1"))
	var peak := 0.0
	var peak_all := 0.0
	var peak_at := 0.0
	var leaned := 0.0
	var bobs := Vector2.ZERO
	var leans: Array[float] = []
	for k in int(float(args.get("seconds", "12")) * 120.0):
		sim.step_fixed(1)
		stream.update(sim.rig_bodies()[0])
		jolts.feel(sim.rig_bodies(), seat, rig.seat_faces(), 1.0 / 120.0)
		if k > 120:
			if jolts.belt > float(args.get("tell", "6")) and jolts.belt > peak:
				print("    %.2f s  x %.1f  belt %.1f g (all %.1f g)  angle %.0f" % [k / 120.0, sim.rig_bodies()[0], jolts.belt, jolts.g, rad_to_deg(sim.rig_bodies()[2])])
			peak = maxf(peak, jolts.belt)
			if jolts.belt > peak_all:
				peak_all = jolts.belt
				peak_at = sim.rig_bodies()[0]
		leaned = maxf(leaned, absf(jolts.lean))
		bobs = Vector2(minf(bobs.x, jolts.bob), maxf(bobs.y, jolts.bob))
		leans.append(jolts.lean)
		if (k + 1) % int(every * 120.0) == 0:
			var b := sim.rig_bodies()
			print("%5.1f s  x %6.1f  %5.1f km/h  angle %4.0f deg  hardest on the belt %5.1f g  lean %3.0f deg" % [(k + 1) / 120.0, b[0], sim.rig_readings()["speed"] * 3.6, rad_to_deg(b[2]), peak, rad_to_deg(jolts.lean)])
			peak = 0.0
	var moved := 0.0
	for k in range(1, leans.size()):
		moved += absf(leans[k] - leans[k - 1])
	print("hardest on the belt %.1f g at x %.1f; most lean %.0f deg; lean moved %.0f deg a second on average; sat %.0f mm down to %.0f mm up" % [peak_all, peak_at, rad_to_deg(leaned), rad_to_deg(moved) / (leans.size() / 120.0), -bobs.x * 1000.0, bobs.y * 1000.0])
	quit()
