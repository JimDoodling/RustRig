extends SceneTree
## Dev probe: the buggy with a winch on its nose, hooked ahead and wound in, at places on the proving ground.
## godot --headless --path rebuild/game -s tests/_winch_probe.gd -- [--at=410,444] [--ahead=15] [--seconds=40] [--throttle=0.3] [--nowinch]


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
	var nose := Vector2(-INF, 0.0)
	for node: Variant in rig.nodes:
		if rig.nodes[node].x > nose.x:
			nose = rig.nodes[node]
	rig.add_part("winch", nose, false)
	var held := RigCheck.new(rig).held_copy()
	var winch := RigWinch.of(held)
	print("winch at %s on a nose at %s; held parts %d of %d" % [winch.get("at", "none"), nose, held.parts.size(), rig.parts.size()])
	for soil in soils.ids.size():
		print("  anchor in %s holds %.1f kN" % [soils.ids[soil], RigWinch.holds(winch, soils, soil) / 1000.0])
	for at: String in String(args.get("at", "410,444")).split(","):
		var x := float(at)
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, track)
		stream.load_all_around(x)
		sim.place_rig(RigPhysics.spec(held), x)
		sim.set_selector(RigSim.SELECT_NEUTRAL)
		sim.set_drive(0.0, 1.0, false)
		sim.step_fixed(240)
		var to := x + float(args.get("ahead", "15"))
		var there := track.height(to)
		var soil := RigWinch.soil_at_depth(track.stack(to, there), winch["depth"])
		var ok := sim.winch_hook(to, there, RigWinch.holds(winch, soils, soil))
		print("at %.0f m (%s): hooked %s to %s %.0f m ahead, %.1f m higher" % [x, track.place_name(x), ok, soils.ids[soil], to - x, there - track.height(x)])
		sim.set_drive(float(args.get("throttle", "0")), 0.0, false)
		if args.has("throttle"):
			sim.set_selector(RigSim.SELECT_DRIVE)
			sim.set_low_range(true)
			sim.set_four_wheel_drive(true)
		sim.set_winch(0 if args.has("nowinch") else 1)
		var most := 0.0
		for second in int(args.get("seconds", "40")):
			for k in 10:
				sim.step_fixed(12)
				stream.update(sim.rig_bodies()[0], 4)
				var line: Dictionary = sim.rig_readings()["winch"]
				most = maxf(most, line["tension"])
			var line: Dictionary = sim.rig_readings()["winch"]
			if second % 5 == 4 or not line["hooked"]:
				print("  %2d s: rig at %.2f m, %.2f m of rope out, pulling %.1f kN (most %.1f), hooked %s" % [second + 1, sim.rig_bodies()[0], line["out"], line["tension"] / 1000.0, most / 1000.0, line["hooked"]])
			if not line["hooked"]:
				print("  broke: ", sim.take_breaks())
				break
	quit()
