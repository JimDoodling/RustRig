extends SceneTree
## Dev probe: a tracked rig stopped in drive with the brakes off, rocked by a drop: does its belt turn to and fro
## while the rig stands? godot --headless --path rebuild/game -s tests/_track_rock_probe.gd -- [--rig=file.json] [--drop=0.3]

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
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	var at := track.start_x + float(args.get("at", "0"))
	stream.load_all_around(at)
	sim.place_rig(RigPhysics.spec(RigCheck.new(rig).held_copy()), at)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)
	sim.carry_rig(0.0, float(args.get("drop", "0.3")), false)   # dropped onto its springs: it rocks
	sim.set_selector(RigSim.SELECT_NEUTRAL if args.has("neutral") else RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 0.0, false)
	var x0: float = sim.rig_bodies()[0]
	var worst_belt := 0.0
	var worst_rig := 0.0
	var travel0 := 0.0
	var swing := 0.0
	for k in 120 * 10:
		sim.step_fixed(1)
		var r: Dictionary = sim.rig_readings()
		if k == 240:
			travel0 = r["track"]["travel"]
		if k > 240:
			worst_belt = maxf(worst_belt, absf(r["track"]["speed"] - r["speed"]))
			worst_rig = maxf(worst_rig, absf(r["speed"]))
			swing = maxf(swing, absf(r["track"]["travel"] - travel0 - (sim.rig_bodies()[0] - x0)))
	print("after the first 2 s: belt runs ahead of or behind the rig by up to %.3f m/s, rig up to %.3f m/s, the belt ran %.3f m to and fro, rig moved %.3f m in all" % [worst_belt, worst_rig, swing, sim.rig_bodies()[0] - x0])
	quit()
