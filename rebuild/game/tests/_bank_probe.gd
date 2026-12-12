extends SceneTree
## Dev probe: the heap of soil a rig pushes up ahead of itself, driven flat out into the proving ground's bog.
## godot --headless --path rebuild/game -s tests/_bank_probe.gd -- [--rig=file.json] [--at=372] [--seconds=20] [--tyre=tractor_50] [--high] [--pack=hawaii --route=lon,lat,...]

func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning(String(args.get("tuning", "res://data/soil_tuning.json")))   # --tuning=<a player's soil_tuning.json>
	if not args.has("route"):
		soils.stop_varying()
	var rig := RigModel.load_file(String(args.get("rig", "res://data/rigs/long_travel_buggy.json")), PartsCatalog.load_file("res://data/parts.json"))
	if args.has("tyre"):
		for station in rig.stations:
			station["tyre"] = String(args["tyre"])
	if args.has("obstacles"):   # --obstacles=<a player's obstacles.json>: theirs on the ground (set before the ground is laid)
		var list := Obstacles.new()
		list.load_file(String(args["obstacles"]))
		Obstacles.use(list)
	var track: GroundSource = Track.load_file("res://data/tracks/proving_ground.json", soils)
	if args.has("route"):   # a route on a map pack, at the scale set for that pack: --pack=hawaii --route=lon,lat,lon,lat,...
		var map := MapData.load_pack(String(args.get("pack", "australia")))
		var rules := RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json"))
		if args.has("scale"):   # --scale=1000,0.4: game metres to a real km, and heights times
			rules.game_m_per_real_km = float(String(args["scale"]).split(",")[0])
			rules.height_scale = float(String(args["scale"]).split(",")[1])
		var route := Route.new()
		var numbers: PackedStringArray = String(args["route"]).split(",")
		for n in range(0, numbers.size(), 2):
			route.add(float(numbers[n]), float(numbers[n + 1]))
		track = RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var held := RigCheck.new(rig).held_copy()
	var x := float(args.get("at", "372"))
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	stream.load_all_around(x)
	sim.place_rig(RigPhysics.spec(held), x)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_low_range(not args.has("high"))
	sim.set_four_wheel_drive(true)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)
	if args.has("dig"):   # --dig=5338,6: first spin the wheels there for so many seconds, then come at the hole from --at
		var dig: PackedStringArray = String(args["dig"]).split(",")
		stream.load_all_around(float(dig[0]))
		sim.place_rig(RigPhysics.spec(held), float(dig[0]))
		sim.step_fixed(240)
		sim.set_drive(1.0, 0.0, false)
		sim.step_fixed(120 * int(dig[1]))
		var ruts := PackedStringArray()
		for station: Dictionary in sim.rig_readings()["stations"]:
			ruts.append("%.0f" % (station["sinkage"] * 100.0))
		print("dug in at %s m for %s s: ruts %s cm" % [dig[0], dig[1], " ".join(ruts)])
		sim.place_rig(RigPhysics.spec(held), x)
		sim.set_drive(0.0, 1.0, false)
		sim.step_fixed(240)
	sim.set_drive(float(args.get("throttle", "1")), 0.0, false)
	var tallest := 0.0
	var steepest := 0.0
	var thrown_ahead := 0.0
	for second in int(args.get("seconds", "20")):
		var heap := 0.0
		var heap_at := 0.0
		var step := 0.0
		for k in 10:
			sim.step_fixed(12)
			var at: float = sim.rig_bodies()[0]
			stream.update(at)
			if args.has("trace") and second + 1 >= int(args["trace"]) - 1 and second + 1 <= int(args["trace"]):
				var rr := sim.rig_readings()
				var b := sim.rig_bodies()
				print("    t %.1f  x %.2f  y %.2f  ang %.2f  %.1f km/h  ground under %.2f, 1 m ahead %.2f, 3 m ahead %.2f  broken %s" % [second + 0.1 * (k + 1), b[0], b[1], b[2], rr["speed"] * 3.6, sim.ground_height(b[0]), sim.ground_height(b[0] + 1.0), sim.ground_height(b[0] + 3.0), str(rr.get("broken", ""))])
			for throw: Dictionary in sim.take_throws():
				if throw.get("speed", 0.0) > 0.0:
					thrown_ahead += throw["area"]
			var before := sim.ground_height(at - 4.0)
			for i in 160:
				var px := at - 4.0 + 0.05 * (i + 1)
				var h := sim.ground_height(px)
				if h - track.height(px) > heap:
					heap = h - track.height(px)
					heap_at = px - at
				step = maxf(step, absf(h - before))
				before = h
		tallest = maxf(tallest, heap)
		steepest = maxf(steepest, step)
		var r := sim.rig_readings()
		var ruts := PackedStringArray()
		for station: Dictionary in r["stations"]:
			ruts.append("%.0f" % (station["sinkage"] * 100.0))
		print("%2d s: at %.1f m (%s) %.1f km/h, ruts %s cm, tallest heap %.2f m above the ground as it was (%.1f m from the rig's middle), tallest step in 5 cm %.2f m" % [
				second + 1, sim.rig_bodies()[0], track.place_name(sim.rig_bodies()[0]), r["speed"] * 3.6, " ".join(ruts), heap, heap_at, step])
	print("tallest heap %.2f m, tallest step %.2f m, thrown ahead %.3f m2" % [tallest, steepest, thrown_ahead])
	if args.has("profile"):   # --profile: the ground round the rig now, against the ground as it was laid
		var mid: float = sim.rig_bodies()[0]
		for i in range(-60, 61, 2):
			var px := mid + 0.1 * i
			print("  %+5.1f  now %7.3f  laid %7.3f  %+.3f" % [px - mid, sim.ground_height(px), track.height(px), sim.ground_height(px) - track.height(px)])
	quit()
