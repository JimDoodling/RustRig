extends SceneTree
## Dev probe: survey a route across the map and print what the drive will be like.
## godot --headless --path rebuild/game -s tests/_route_probe.gd -- --route=133.88,-23.70,131.04,-25.34 [--heights=1.4] [--km=150] [--stretches] [--chunks]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var t := Time.get_ticks_msec()
	var soils := SoilTable.load_file("res://data/soils.json")
	var map := MapData.load_pack(args.get("pack", "australia"))
	print("map read in %d ms" % (Time.get_ticks_msec() - t))
	var rules := RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json"))
	rules.height_scale = float(args.get("heights", str(rules.height_scale)))
	rules.game_m_per_real_km = float(args.get("km", str(rules.game_m_per_real_km)))
	var numbers: PackedStringArray = args.get("route", "133.88,-23.70,131.04,-25.34").split(",")
	var route := Route.new()
	for n in range(0, numbers.size(), 2):
		route.add(float(numbers[n]), float(numbers[n + 1]))
	t = Time.get_ticks_msec()
	var survey := RouteSurvey.new(route, map)
	var summary := survey.summary()
	print("surveyed in %d ms: %.0f km, climbs %.0f m, %.0f to %.0f m, steepest %.0f m per km" % [Time.get_ticks_msec() - t, summary["length_km"], summary["climb_m"], summary["lowest_m"], summary["highest_m"], summary["steepest"]])
	for value in map.surface_names.size():
		if summary["km_by_surface"][value] > 0.0:
			print("  %-6s %7.1f km" % [map.surface_names[value], summary["km_by_surface"][value]])
	t = Time.get_ticks_msec()
	var ground := RouteGround.new(survey, map, rules)
	print("ground set up in %d ms: %.1f km of driving, %d stretches, %d water crossings" % [Time.get_ticks_msec() - t, ground.end_x / 1000.0, ground._stretches.size(), ground.water.size()])
	# how steep the drive is, over 5 m runs
	var steps := int(ground.end_x / 5.0)
	var slopes := PackedFloat32Array()
	var before := ground.height(0.0)
	t = Time.get_ticks_msec()
	for i in range(1, steps + 1):
		var now := ground.height(i * 5.0)
		slopes.append(absf(rad_to_deg(atan((now - before) / 5.0))))
		before = now
	slopes.sort()
	print("slope over 5 m runs: half under %.1f deg, 90%% under %.1f, 99%% under %.1f, steepest %.1f   (%d heights in %d ms)" % [
			slopes[steps / 2], slopes[steps * 9 / 10], slopes[steps * 99 / 100], slopes[steps - 1], steps, Time.get_ticks_msec() - t])
	if args.has("stretches"):
		for stretch in survey.stretches(rules.shortest_stretch_m / rules.game_m_per_real_km):
			print("  %8.2f to %8.2f km  %s" % [stretch["from_km"], stretch["to_km"], map.surface_names[stretch["surface"]]])
		for pool in ground.water:
			print("  water from %.0f to %.0f m (%.2f to %.2f km)" % [pool["from"], pool["to"], ground.km_at(pool["from"]), ground.km_at(pool["to"])])
	if args.has("chunks"):
		t = Time.get_ticks_msec()
		for chunk in 40:
			ground.chunk_columns(chunk)
		print("40 chunks in %d ms" % (Time.get_ticks_msec() - t))
	quit()
