extends SceneTree
## Dev probe: the ready-made crawler (or --rig=file) driven across the proving ground (dune, bog, hill, rock
## garden), telling how far it got, how its track ran and whatever broke.
## godot --headless --path rebuild/game -s tests/_track_probe.gd -- [--rig=res://data/rigs/crawler.json] [--go=1.0] [--seconds=60] [--low] [--links=steel_600] [--tension=20]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var catalog := PartsCatalog.load_file("res://data/parts.json")
	var rig := RigModel.load_file(args.get("rig", "res://data/rigs/crawler.json"), catalog)
	if args.has("links"):
		rig.track_links = args["links"]
	if args.has("tension"):
		rig.track_tension_kn = float(args["tension"])
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	stream.load_all_around(track.start_x)
	var spec := RigPhysics.spec(RigCheck.new(rig).held_copy())
	if args.has("take_up") and spec.has("track"):
		spec["track"]["take_up"] = float(args["take_up"])
	sim.place_rig(spec, track.start_x)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)
	sim.set_selector(RigSim.SELECT_DRIVE)
	if args.has("low"):
		sim.set_low_range(true)
		sim.step_fixed(120)
	sim.set_drive(float(args.get("go", "1.0")), 0.0, false)
	var seconds := float(args.get("seconds", "60"))
	var worst_pull := 0.0
	var most_slack := 0.0
	for k in int(seconds * 120.0):
		sim.step_fixed(1)
		var x: float = sim.rig_bodies()[0]
		stream.load_all_around(x)
		var r: Dictionary = sim.rig_readings().get("track", {})
		worst_pull = maxf(worst_pull, r.get("pull", 0.0))
		most_slack = maxf(most_slack, r.get("slack", 0.0))
		if args.has("trace") and r.get("pull", 0.0) > 100000.0:
			print("  %.2f s: pull %.0f tension %.0f length %.3f fitted %.3f drive %.0f" % [k / 120.0, r["pull"], r["tension"], r["length"], r["fitted"], r["drive_torque"]])
		var breaks := sim.take_breaks()
		for b in range(0, breaks.size(), 3):
			print("%.1f s at %.0f m: broke kind %d (load %.0f)" % [k / 120.0, x, int(breaks[b + 1]), breaks[b + 2]])
		if args.has("every") and k % 120 == 0:
			var b := sim.rig_bodies()
			print("  %.0f s: x %.1f y %.2f a %.2f | speed %.1f belt %.1f thrust %.0f load %.0f contact %.2f drive %.0f tension %.0f len %.2f" % [k / 120.0, b[0] - track.start_x, b[1], b[2], sim.rig_readings()["speed"], r.get("speed", 0.0), r.get("thrust", 0.0), r.get("load", 0.0), r.get("contact_length", 0.0), r.get("drive_torque", 0.0), r.get("tension", 0.0), r.get("length", 0.0)])
		if k % 600 == 0:
			var t: Dictionary = sim.rig_readings()
			print("%.0f s: %.0f m, %.0f km/h, track %s on %s, sunk %.2f m, pull %.0f N, slack %.3f m, belt %.0f km/h, rpm %.0f, y %.1f" % [k / 120.0, x - track.start_x, t["speed"] * 3.6, "OFF" if r.get("off", false) else "on", r.get("soil", -1), r.get("sinkage", 0.0), r.get("pull", 0.0), r.get("slack", 0.0), r.get("speed", 0.0) * 3.6, t.get("rpm", -1.0), sim.rig_bodies()[1]])
	print("got %.0f m in %.0f s; hardest pull %.0f N, most slack %.3f m" % [sim.rig_bodies()[0] - track.start_x, seconds, worst_pull, most_slack])
	quit()
