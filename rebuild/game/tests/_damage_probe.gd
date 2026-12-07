extends SceneTree
## Dev probe: drive the buggy flat out along the test track and print what the ground does to its frame.
## godot --headless --path rebuild/game -s tests/_damage_probe.gd -- [--at=190] [--foot=1.0] [--seconds=12] [--drop=2.0]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	var at := float(args.get("at", "190"))
	stream.load_all_around(at)
	sim.place_rig(RigPhysics.spec(rig), at)
	var metal := RigBend.steel(rig)
	print("tube pair: folds at %.0f N m, squashes at %.0f kN; the lightest blow that bends anything: %.1f kN; the rig weighs %.1f kN" % [metal["hinge"], metal["squash"] / 1000.0, RigBend.weakest(rig) / 1000.0, sim.rig_readings()["mass"] * 9.81 / 1000.0])
	var blows := Blows.new(sim, [rig])
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(float(args.get("foot", "1.0")), 0.0, false)
	var was := rig.nodes.duplicate()
	for k in int(float(args.get("seconds", "12")) * 120.0):
		sim.step_fixed(1)
		stream.update(sim.rig_bodies()[0], 1, sim.rig_bodies()[0])
		var done := blows.take()
		if done == 2:
			var b := sim.rig_bodies()
			print("%5.2f s  x %6.1f  %5.1f km/h  bend %d, hardest blow so far %.0f kN" % [sim.time(), b[0], sim.rig_readings()["speed"] * 3.6, blows.bends, blows.hardest / 1000.0])
	var b := sim.rig_bodies()
	print("ended at x %.1f, %.1f km/h, pitch %.0f deg; %d bends, %d scars, %d nodes (%d as built), hardest blow %.0f kN" % [b[0], sim.rig_readings()["speed"] * 3.6, rad_to_deg(b[2]), blows.bends, rig.scars.size(), rig.nodes.size(), was.size(), blows.hardest / 1000.0])
	for key: String in rig.nodes:
		var moved: float = rig.nodes[key].distance_to(was[key]) if was.has(key) else -1.0
		if moved != 0.0:
			print("  %s %s" % [key, "kinked in" if moved < 0.0 else "moved %.3f m" % moved])
	if args.has("save"):
		rig.save_file(args["save"])
	quit()
