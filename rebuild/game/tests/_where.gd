extends SceneTree
## Dev probe: where on the map a stand is found, or which stand is at a place.
## godot --headless --path rebuild/game -s tests/_where.gd -- --stand=tropical_mangrove [--near=131,-12.5,2.0]   or   --at=lon,lat


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var map := MapData.load_file("res://data/maps/australia.json")
	var flora := Flora.shared(map, "res://data/maps/australia.json")
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	if args.has("at"):
		var at: PackedStringArray = args["at"].split(",")
		var stand := flora.look(float(at[0]), float(at[1]), into)
		print("%s" % (flora.stand_names[stand] if stand >= 0 else "nothing"))
	for wanted: String in String(args.get("stand", "")).split(",", false):
		var dice := RandomNumberGenerator.new()
		dice.seed = 11
		var near: PackedStringArray = args.get("near", "").split(",", false)
		var found := 0
		for n in 400000:
			var lon := dice.randf_range(map.west, map.east)
			var lat := dice.randf_range(map.south, map.north)
			if near.size() == 3:
				lon = float(near[0]) + dice.randf_range(-1.0, 1.0) * float(near[2])
				lat = float(near[1]) + dice.randf_range(-1.0, 1.0) * float(near[2])
			var stand := flora.look(lon, lat, into)
			# a place with the same stand a little way east and west too, so a route through it stays in it
			if stand >= 0 and flora.stand_names[stand] == wanted and flora.look(lon + 0.02, lat, into) == stand and flora.look(lon - 0.02, lat, into) == stand:
				print("%s at %.3f,%.3f" % [wanted, lon, lat])
				found += 1
				if found >= 4:
					break
	quit()
