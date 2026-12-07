extends SceneTree
## Dev probe: the dunes along a route and how the starting buggy gets over them at a held speed: what each
## dune is (crest, height, steepest of each side), then where a drive got to and what it broke.
## godot --headless --path rebuild/game -s tests/_dune_probe.gd -- [--route=139.35,-25.9,136.5,-25.9] [--from=300] [--metres=1500] [--kmh=15,25,40] [--throttle=0.5] [--gear=first] [--low] [--back] [--trace=10]
## --throttle: the most the driver's foot goes down. --back drives the same ground the other way, up the slip
## faces. --trace: a line of readings every so many tenths of a second.


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var map := MapData.load_pack(args.get("pack", "australia"))
	var ends: PackedStringArray = String(args.get("route", "139.35,-25.9,136.5,-25.9")).split(",")
	var route := Route.new()
	route.add(float(ends[0]), float(ends[1]))
	route.add(float(ends[2]), float(ends[3]))
	var survey := RouteSurvey.new(route, map)
	var ground := RouteGround.new(survey, map, RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json")))
	var by_surface: PackedFloat64Array = survey.summary()["km_by_surface"]
	for value in by_surface.size():
		if by_surface[value] > 0.0:
			print("%s: %.0f km" % [map.surface_names[value], by_surface[value]])
	var from := float(args.get("from", "300"))
	var far := float(args.get("metres", "1500"))

	# each dune: the ground without its bumps, from one flat to the next
	var step := 0.25
	var foot := from
	var crest := from
	var up := 0.0
	var down := 0.0
	var x := from
	while x < from + far:
		var here := ground.shape(x, false)
		var slope := rad_to_deg(atan((ground.shape(x + step, false) - here) / step))
		if here > ground.shape(crest, false):
			crest = x
		up = maxf(up, slope)
		down = minf(down, slope)
		if here < 0.3 and ground.shape(crest, false) > 1.0 and x > crest:
			print("  dune: crest at %.0f m, %.1f m tall, up at most %.1f deg, down at most %.1f deg, %s" % [crest, ground.shape(crest, false), up, -down, ground.place_name(crest)])
			foot = x
			crest = x
			up = 0.0
			down = 0.0
		x += step
	var steepest := 0.0
	x = from
	while x < from + far:
		steepest = maxf(steepest, absf(ground.height(x + 0.5) - ground.height(x)) / 0.5)
		x += 0.1
	print("the steepest half metre of the ground as driven, the map's own slope and the ripples with it: %.1f deg" % rad_to_deg(atan(steepest)))

	var spec := RigPhysics.spec(rig)
	var back := args.has("back")
	var most_throttle := float(args.get("throttle", "1"))
	for kmh: String in String(args.get("kmh", "15,25,40")).split(","):
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, ground)
		var start := from + far if back else from
		stream.load_all_around(start)
		sim.place_rig(spec, start)
		sim.set_selector(RigSim.SELECT_REVERSE if back else { "first": RigSim.SELECT_FIRST, "second": RigSim.SELECT_SECOND }.get(args.get("gear", ""), RigSim.SELECT_DRIVE))
		sim.set_low_range(args.has("low"))
		sim.set_four_wheel_drive(true)
		sim.step_fixed(240)
		var driven := rig.copy()
		var blows := Blows.new(sim, [driven])
		var target := float(kmh) / 3.6
		var said := PackedStringArray()
		var slowest := INF
		var stuck_for := 0.0
		var most_pitch := 0.0
		while sim.time() < 600.0:
			var bodies := sim.rig_bodies()
			var speed: float = absf(sim.rig_readings()["speed"])
			if absf(bodies[0] - start) > far or absf(rad_to_deg(bodies[2])) > 100.0:
				break
			most_pitch = maxf(most_pitch, absf(rad_to_deg(bodies[2])))
			if sim.time() > 6.0:
				slowest = minf(slowest, speed)
			stuck_for = stuck_for + 0.1 if speed < 0.15 else 0.0
			if stuck_for > 15.0:
				said.append("stuck at %.0f m on %s" % [bodies[0], ground.place_name(bodies[0])])
				break
			sim.set_drive(clampf((target - speed) * 0.6, 0.0, most_throttle), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
			for k in 12:
				blows.hold()
				sim.step_fixed(1)
				blows.take()
			if not blows.news.is_empty():
				said.append("%s at %.0f m (%.0f km/h)" % [blows.tell(), bodies[0], speed * 3.6])
			stream.update(bodies[0])
			if args.has("trace") and int(sim.time() * 10.0) % int(args["trace"]) == 0:
				var readings := sim.rig_readings()
				var line := "    %5.1f s  %7.1f m  %5.1f km/h  pitch %+5.1f  ground %+5.1f deg  engine %4.0f rpm  gear %.2f" % [sim.time(), bodies[0], readings["speed"] * 3.6, rad_to_deg(bodies[2]),
						rad_to_deg(atan((ground.height(bodies[0] + 1.5) - ground.height(bodies[0] - 1.5)) / 3.0)), readings["engine_speed"] * 30.0 / PI, readings["gear_ratio"]]
				for station: Dictionary in readings["stations"]:
					line += "   load %5.0f N, slip %+5.1f m/s, sunk %3.0f cm" % [station["load"], station["slip_speed"], station["sinkage"] * 100.0]
				print(line)
		print("held at %s km/h: got %.0f m in %.0f s; slowest %.1f km/h; most pitch %.0f deg; hardest knock %.0f kN; frame bends %d" % [kmh, absf(sim.rig_bodies()[0] - start), sim.time(), slowest * 3.6, most_pitch, blows.hardest / 1000.0, blows.bends])
		for line in said:
			print("    ", line)
	quit()
