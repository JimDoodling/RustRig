extends SceneTree
## Dev probe: the washouts along a route (where each is, how wide and deep, how steep its two banks, what
## lies on its bed), where the route says water runs, and how the starting buggy gets over them at a held speed.
## godot --headless --path rebuild/game -s tests/_washout_probe.gd -- [--pack=north_america] [--route=-104.6,39.7,-102.0,39.5] [--from=0] [--metres=6000] [--kmh=15,25,40] [--list]
## --list: every washout, not only the count and the spread.


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var map := MapData.load_pack(args.get("pack", "north_america"))
	var ends: PackedStringArray = String(args.get("route", "-104.6,39.7,-102.0,39.5")).split(",")
	var route := Route.new()
	route.add(float(ends[0]), float(ends[1]))
	route.add(float(ends[2]), float(ends[3]))
	var survey := RouteSurvey.new(route, map)
	var ground := RouteGround.new(survey, map, RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json")))
	var from := float(args.get("from", "0"))
	var far := float(args.get("metres", "6000"))

	var began := Time.get_ticks_msec()
	var runs := ground.water_runs(from, from + far)
	print("water runs across the route at %d places in %.1f km of driving (found in %d ms)" % [runs.size() / 2, far / 1000.0, Time.get_ticks_msec() - began])
	if args.has("list"):
		for n in runs.size() / 2:
			print("  water at %7.0f m, size %.2f" % [runs[2 * n], runs[2 * n + 1]])
	var washouts: Array[Dictionary] = []
	for stretch: Dictionary in ground._stretches:
		washouts.append_array(stretch["detail"].washouts(maxf(from, stretch["from"]), minf(from + far, stretch["to"])))
	var gaps := PackedFloat64Array()
	var swales := 0
	var deepest := 0.0
	var steepest := 0.0
	for n in washouts.size():
		var washout := washouts[n]
		var banks := [0.0, 0.0]   # the steepest 10 cm of each bank, without the bumps
		var x: float = washout["from"]
		while x < washout["to"]:
			var slope := rad_to_deg(atan((ground.shape(x + 0.1, false) - ground.shape(x, false)) / 0.1))
			banks[0] = maxf(banks[0], -slope)
			banks[1] = maxf(banks[1], slope)
			x += 0.1
		var deep := -ground.shape(washout["at"], false)
		swales += int(washout["swale"])
		deepest = maxf(deepest, deep)
		steepest = maxf(steepest, maxf(banks[0], banks[1]))
		if n > 0:
			gaps.append(washout["at"] - washouts[n - 1]["at"])
		if args.has("list"):
			print("  %s at %7.0f m: %4.1f m from lip to lip, bed %4.1f m, %.2f m deep with the rolls, %.2f its own; banks %4.1f and %4.1f deg; %s on its bed; %s" % [
					"swale  " if washout["swale"] else "washout", washout["at"], washout["lip_to"] - washout["lip"], washout["toe_to"] - washout["toe"], deep, washout["depth"],
					banks[0], banks[1], soils.names[ground.stack(washout["at"], 0.0)[0][0]] if "names" in soils else soils.ids[ground.stack(washout["at"], 0.0)[0][0]], ground.place_name(washout["at"])])
	gaps.sort()
	if gaps.size() > 2:
		print("%d washouts (%d swales) in %.1f km: one to %.0f m; from one to the next %.0f m at the least, %.0f in the middle, %.0f at the most; deepest %.2f m, steepest bank %.1f deg" % [
				washouts.size(), swales, far / 1000.0, far / washouts.size(), gaps[0], gaps[gaps.size() / 2], gaps[gaps.size() - 1], deepest, steepest])
	else:
		print("%d washouts in %.1f km" % [washouts.size(), far / 1000.0])

	var spec := RigPhysics.spec(rig)
	for kmh: String in String(args.get("kmh", "")).split(",", false):
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, ground)
		stream.load_all_around(from)
		sim.place_rig(spec, from)
		sim.set_selector(RigSim.SELECT_DRIVE)
		sim.set_four_wheel_drive(true)
		sim.step_fixed(240)
		var blows := Blows.new(sim, [rig.copy()])
		var target := float(kmh) / 3.6
		var said := PackedStringArray()
		var slowest := INF
		var stuck_for := 0.0
		var most_pitch := 0.0
		while sim.time() < 900.0:
			var bodies := sim.rig_bodies()
			var speed: float = absf(sim.rig_readings()["speed"])
			if bodies[0] - from > far or absf(rad_to_deg(bodies[2])) > 100.0:
				break
			most_pitch = maxf(most_pitch, absf(rad_to_deg(bodies[2])))
			if sim.time() > 6.0:
				slowest = minf(slowest, speed)
			stuck_for = stuck_for + 0.1 if speed < 0.15 else 0.0
			if stuck_for > 15.0:
				said.append("stuck at %.0f m on %s" % [bodies[0], ground.place_name(bodies[0])])
				break
			sim.set_drive(clampf((target - speed) * 0.6, 0.0, 1.0), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
			for k in 12:
				blows.hold()
				sim.step_fixed(1)
				blows.take()
			if not blows.news.is_empty():
				said.append("%s at %.0f m (%.0f km/h)" % [blows.tell(), bodies[0], speed * 3.6])
			stream.update(bodies[0])
		print("held at %s km/h: got %.0f m in %.0f s; slowest %.1f km/h; most pitch %.0f deg; hardest knock %.0f kN; frame bends %d, breaks %d" % [kmh, sim.rig_bodies()[0] - from, sim.time(), slowest * 3.6, most_pitch, blows.hardest / 1000.0, blows.bends, blows.breaks])
		for line in said:
			print("    ", line)
	quit()
