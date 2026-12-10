extends SceneTree
## Dev probe: in a box, how much ground is a farm stand with its crops, its wild twin, or other.
## godot --headless --path rebuild/game -s tests/_crops_probe.gd -- --pack=europe --box=10.5,42.8,12.5,44


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var map := MapData.load_pack(args.get("pack", "australia"))
	var flora := Flora.shared(map)
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	var box: PackedStringArray = args["box"].split(",")
	var counts := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for n in 20000:
		var stand := flora.look(dice.randf_range(float(box[0]), float(box[2])), dice.randf_range(float(box[1]), float(box[3])), into)
		var name: String = flora.stand_names[stand] if stand >= 0 else "-"
		counts[name] = counts.get(name, 0) + 1
	var names := counts.keys()
	names.sort_custom(func(a, b): return counts[a] > counts[b])
	for name: String in names.slice(0, 14):
		print("%6d %s" % [counts[name], name])
	quit()
