extends SceneTree
## Dev probe: the water about a place on a route, and the ground under and beside it, to see whether the water
## stands higher than the land that holds it.
## godot --headless --path rebuild/game -s tests/_water_probe.gd -- --pack=siberia --route=lon,lat,lon,lat --at=2035 [--reach=80] [--scale=150,0.2] [--flood=0] [--every=1]

func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var map := MapData.load_pack(String(args.get("pack", "siberia")))
	map.use_water(float(args.get("flood", "0")))
	var rules := RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json"))
	var scale: PackedStringArray = String(args.get("scale", "150,0.2")).split(",")
	rules.game_m_per_real_km = float(scale[0])
	rules.height_scale = float(scale[1])
	var route := Route.new()
	var numbers: PackedStringArray = String(args["route"]).split(",")
	for n in range(0, numbers.size(), 2):
		route.add(float(numbers[n]), float(numbers[n + 1]))
	var ground := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var at := float(args.get("at", "0"))
	var reach := float(args.get("reach", "80"))
	var every := float(args.get("every", "1"))
	print("far_x %.1f" % ground.far_x())
	for pool in ground.pools_between(at - reach, at + reach):
		print("POOL %s" % [pool])
	var x := at - reach
	while x <= at + reach:
		var pool := ground.pool_at(x)
		var line := "%8.1f  ground %7.2f" % [x, ground.height(x)]
		if not pool.is_empty():
			line += "  water %7.2f  deep %5.2f" % [pool["level"], pool["level"] - ground.height(x)]
		line += "  %s" % ground.surface_name(x) if ground.has_method("surface_name") else ""
		print(line)
		x += every
	quit()
