extends SceneTree
## Dev probe: what a load on the buggy feels over the proving ground at a set speed: for each section the
## share of the time over 2, 3, 4, 6 and 8 g, and the hardest knock; and what the engine burned.
## godot --headless --path rebuild/game -s tests/_load_probe.gd -- [--kmh=30] [--cargo=diesel] [--count=2] [--to=560]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()
	var catalog := PartsCatalog.load_file("res://data/parts.json")
	var rules := Haulage.load_file("res://data/haulage.json")
	rules.stock(catalog)
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", catalog)
	var job := { "cargo": args.get("cargo", "diesel"), "count": int(args.get("count", "2")) }
	var empty_kg := RigWeights.new(rig, RigDriveline.new(rig)).mass
	Loading.put_on(rig, rules.pieces(job))
	var load := Loading.carried(rig)
	print("rig %.0f kg, load %.0f kg riding at %s" % [empty_kg, load["kg"], load["at"]])
	for placed in rig.parts:
		if catalog.part(placed["part"]).get("freight", false):
			print("  %s at %s" % [placed["part"], placed["at"]])
	var kind := rules.cargo_of(job["cargo"])
	var care := LoadCare.new()
	care.setup(load["at"], kind["takes_g"], kind["loss"], rules.care["spill"], 1.0)
	var track: GroundSource = Track.load_file("res://data/tracks/proving_ground.json", soils)
	var from: float = track.get("start_x")
	var on_route := args.has("route")
	if on_route:   # --route=lon,lat,lon,lat [--pack=australia] [--km=200]: a real route, told every 500 m
		var map := MapData.load_pack(args.get("pack", "australia"))
		var ground_rules := RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json"))
		ground_rules.game_m_per_real_km = float(args.get("km", str(ground_rules.game_m_per_real_km)))
		var numbers: PackedStringArray = args["route"].split(",")
		var route := Route.new()
		for n in range(0, numbers.size(), 2):
			route.add(float(numbers[n]), float(numbers[n + 1]))
		track = RouteGround.new(RouteSurvey.new(route, map, ground_rules), map, ground_rules)
		from = float(args.get("from", "5"))
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	var to := float(args.get("to", "560"))
	var target := float(args.get("kmh", "30")) / 3.6
	stream.load_all_around(from)
	sim.place_rig(RigPhysics.spec(rig), from)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	for n in 240:
		sim.step_fixed(1)
		care.feel(sim.rig_bodies(), 1.0 / 120.0)
	print("settled: frame %.3f m over the ground, pitch %.2f deg, feels %.2f g, condition %.3f" % [sim.rig_bodies()[1] - sim.ground_height(sim.rig_bodies()[0]), rad_to_deg(sim.rig_bodies()[2]), care.felt, care.condition])
	var meters: Array[LoadCare] = []   # g2-seconds (the square of how far over, times how long) over each of these, to set a cargo's numbers by
	var over_g := [2.3, 2.6, 3.0, 4.0, 6.0]
	for takes: float in over_g:
		var meter := LoadCare.new()
		meter.setup(load["at"], takes, 0.0001, 0.0, 1.0)
		meters.append(meter)
	var fuel := FuelUse.new()
	fuel.setup(RigDriveline.new(rig).engine["def"]["engine"], rules.fuel)
	var section := ""
	var over := [0, 0, 0, 0, 0]
	var steps := 0
	var worst := 0.0
	var was := care.condition
	var top := 0.0
	while sim.time() < 600.0:
		var bodies := sim.rig_bodies()
		var x := bodies[0]
		var speed: float = sim.rig_readings()["speed"]
		var now := "%5d m  %s" % [floori(x / 500.0) * 500, track.place_name(floorf(x / 500.0) * 500.0 + 250.0)] if on_route else track.place_name(x)
		if now != section or x >= to:
			if section != "" and steps > 0:
				print("%-26s top %3.0f km/h  over 2 g %4.1f%%  3 g %4.1f%%  4 g %4.1f%%  6 g %4.1f%%  8 g %4.1f%%  worst %4.1f g   condition lost %.3f" % [section, top * 3.6,
						100.0 * over[0] / steps, 100.0 * over[1] / steps, 100.0 * over[2] / steps, 100.0 * over[3] / steps, 100.0 * over[4] / steps, worst, was - care.condition])
			section = now
			over = [0, 0, 0, 0, 0]
			steps = 0
			worst = 0.0
			top = 0.0
			was = care.condition
		if x >= to or absf(rad_to_deg(bodies[2])) > 100.0 or sim.time() > 590.0:
			print("ended at %.0f m in %s, pitch %.0f deg, after %.0f s" % [x, now, rad_to_deg(bodies[2]), sim.time()])
			break
		top = maxf(top, speed)
		sim.set_drive(clampf((target - speed) * 0.6, 0.0, 1.0), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
		for n in 12:
			sim.step_fixed(1)
			care.feel(sim.rig_bodies(), 1.0 / 120.0)
			for meter in meters:
				meter.feel(sim.rig_bodies(), 1.0 / 120.0)
			fuel.burn(sim.rig_readings(), 1.0 / 120.0)
			steps += 1
			worst = maxf(worst, care.felt)
			for k in 5:
				if care.felt > [2.0, 3.0, 4.0, 6.0, 8.0][k]:
					over[k] += 1
		stream.update(x)
	print("condition at the end %.3f" % care.condition)
	var km := (sim.rig_bodies()[0] - from) / 1000.0
	print("  fuel: %.2f litres of %s in %.2f km of driving: %.0f litres to 100 km, %.1f litres an hour" % [fuel.litres, fuel.kind, fuel.metres / 1000.0, fuel.litres / fuel.metres * 1e5, fuel.litres / sim.time() * 3600.0])
	for n in meters.size():
		print("  over %.1f g: %.2f g2-seconds a km" % [over_g[n], (1.0 - meters[n].condition) / 0.0001 / km])
	quit()
