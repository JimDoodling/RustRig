extends SceneTree
## Dev probe: drive the proving ground at a held speed and say what breaks short of the frame, where, and
## how near each tyre, coilover and shaft came to its limit.
## godot --headless --path rebuild/game -s tests/_break_probe.gd -- [--kmh=25,40,60] [--whole] [--route=lon,lat,lon,lat --metres=3000] [--rig=res://data/rigs/long_travel_buggy.json]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()   # what is measured here is the rig: the soils are held the same everywhere
	var rig := RigModel.load_file(args.get("rig", "res://data/rigs/long_travel_buggy.json"), PartsCatalog.load_file("res://data/parts.json"))
	var track: GroundSource = Track.load_file("res://data/tracks/proving_ground.json", soils)
	var far := 500.0
	if args.has("route"):   # --route=lon,lat,lon,lat: a real route on the map instead, for --metres of it
		var map := MapData.load_pack("australia")
		var ends: PackedStringArray = args["route"].split(",")
		var route := Route.new()
		route.add(float(ends[0]), float(ends[1]))
		route.add(float(ends[2]), float(ends[3]))
		track = RouteGround.new(RouteSurvey.new(route, map), map, RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json")))
		far = float(args.get("metres", "3000"))
	var from := track.start_x + (300.0 if args.has("route") else 0.0)   # a route's first metres are the edge of its ground
	var spec := RigPhysics.spec(rig)
	for i in rig.stations.size():
		print("station %d: tyre cut at %.1f kN on the rim, coilover blown at %.1f kN, shaft snaps at %.1f kN m" % [i, spec["stations"][i]["tyre"]["pinch_load"] / 1000.0,
				spec["stations"][i]["coilover"]["blow_force"] / 1000.0, spec["driveline"]["axles"][i]["shaft_strength"] / 1000.0])
	if args.has("whole"):   # nothing breaks: see what loads the drive asks of sound parts
		for i in rig.stations.size():
			spec["stations"][i]["tyre"]["pinch_load"] = 0.0
			spec["stations"][i]["coilover"]["blow_force"] = 0.0
			spec["driveline"]["axles"][i]["shaft_strength"] = 0.0
	for kmh: String in String(args.get("kmh", "25,40,60,200")).split(","):
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, track)
		stream.load_all_around(from)
		sim.place_rig(spec, from)
		sim.set_selector(RigSim.SELECT_DRIVE)
		sim.set_four_wheel_drive(true)
		sim.step_fixed(240)
		var driven := rig.copy()
		var blows := Blows.new(sim, [driven])
		var target := float(kmh) / 3.6
		var most := [0.0, 0.0, 0.0]   # rim load, coilover force each, shaft torque
		var said := PackedStringArray()
		var fastest := 0.0
		while sim.time() < 240.0:
			var bodies := sim.rig_bodies()
			var readings := sim.rig_readings()
			var speed: float = readings["speed"]
			fastest = maxf(fastest, speed)
			if bodies[0] > from + far or absf(rad_to_deg(bodies[2])) > 100.0:
				break
			sim.set_drive(clampf((target - speed) * 0.6, 0.0, 1.0), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
			for k in 12:
				blows.hold()
				sim.step_fixed(1)
				blows.take()
				for station: Dictionary in sim.rig_readings()["stations"]:
					most[0] = maxf(most[0], station["rim_load"])
					most[1] = maxf(most[1], station["shock_force"] / 2.0)
					most[2] = maxf(most[2], absf(station["drive_torque"]))
			if not blows.news.is_empty():
				said.append("%s at %.0f m (%s, %.0f km/h)" % [blows.tell(), bodies[0], track.place_name(bodies[0]), speed * 3.6])
			stream.update(bodies[0])
		print("held at %s km/h (fastest %.0f): reached %.0f m in %.0f s; most rim load %.1f kN, coilover %.1f kN each, shaft %.1f kN m; frame bends %d" % [kmh, fastest * 3.6, sim.rig_bodies()[0], sim.time(), most[0] / 1000.0, most[1] / 1000.0, most[2] / 1000.0, blows.bends])
		for line in said:
			print("    ", line)
	quit()
