extends SceneTree
## Dev probe: lay a route and list the rocks and logs (Rubble) along a stretch of it, with the recipe there.
## godot --headless --path rebuild/game -s tests/_rubble_probe.gd -- --route=118.0,-22.4,119.0,-22.4 [--km=40] [--long=300] [--pack=australia]

func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var pack: String = args.get("pack", "australia")
	for key in Rubble.KNOBS:   # --amount=2 --logs=0 --size=1.5 --tall=2
		if args.has(key):
			Rubble.shared().set(key, float(args[key]))
	var soils := SoilTable.load_file("res://data/soils.json")
	var map := MapData.load_pack(pack)
	var rules := RouteRules.load_file("res://data/route_ground.json", soils, map.beside("ground.json"))
	if args.has("scale"):   # --scale=150,0.2: game metres to a real km, and heights times
		rules.game_m_per_real_km = float(String(args["scale"]).split(",")[0])
		rules.height_scale = float(String(args["scale"]).split(",")[1])
	var numbers: PackedStringArray = String(args.get("route", "118.0,-22.4,119.0,-22.4")).split(",")
	var route := Route.new()
	for n in range(0, numbers.size(), 2):
		route.add(float(numbers[n]), float(numbers[n + 1]))
	var ground := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var from: float = float(args["x"]) if args.has("x") else ground.x_at(float(args.get("km", "40")))
	var long := float(args.get("long", "300"))
	var start := Time.get_ticks_msec()
	var found := ground.rubble_between(from, from + long)
	print("%d pieces in %.0f m (%d ms) at %s" % [found.size(), long, Time.get_ticks_msec() - start, ground.place_name(from)])
	print("recipe: ", ground._rubble_recipe(from).map(func(r: Array) -> String: return "%s %.2f" % [Rubble.family_names()[r[0]], r[1]]))
	for piece in found:
		print("  %7.1f (x %.1f) %-20s %.2f m wide  %.2f m up  base %.2f" % [piece["x"] - from, piece["x"], Rubble.family_names()[piece["family"]], piece["half"] * 2.0, piece["above"] + piece["rise"], piece["base"]])
	# heights at the first piece
	if not found.is_empty():
		var p: Dictionary = found[0]
		var line := ""
		for k in 12:
			var x: float = p["x"] - p["half"] - 0.2 + k * (p["half"] * 2.0 + 0.4) / 11.0
			line += "%.2f " % (ground.height(x) - p["base"] + p["rise"])
		print("heights across the first: ", line)
		print("stack at its middle: ", ground.stack(p["x"], 0.0))
	quit()
