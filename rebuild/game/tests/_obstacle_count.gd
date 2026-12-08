extends SceneTree
## Probe: how many obstacles lie along a route, by kind and by surface. Run with:
##   -s tests/_obstacle_count.gd -- --helper [--route=lon,lat,lon,lat] [--scale=500] [--pack=australia]
var _main: Node
var _frames := 0
var _route := [[133.8807, -23.698], [133.95, -23.75], [134.05, -23.8]]
var _scale := 500.0
var _pack := "australia"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scale="): _scale = float(arg.get_slice("=", 1))
		if arg.begins_with("--pack="): _pack = arg.get_slice("=", 1)
		if arg.begins_with("--route="):
			var n := arg.get_slice("=", 1).split_floats(",")
			_route = []
			for i in range(0, n.size() - 1, 2):
				_route.append([n[i], n[i + 1]])
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		print(_main.commands._run({ "do": "route", "pack": _pack, "scale": _scale, "heights": 1.0, "water": 0.0, "points": _route })["said"])
		print(_main.commands._run({ "do": "drive" })["said"])
	if _frames == 10:
		var ground: GroundSource = _main.driving.ground
		var end: float = ground.end_x
		var found := ground.obstacles_between(0.0, end)
		var by_kind := {}
		var covered := 0.0
		for one in found:
			by_kind[one["kind"]["name"]] = by_kind.get(one["kind"]["name"], 0) + 1
			covered += one["to"] - one["from"]
		print("%d obstacles in %.0f m: one to every %.0f m, %.0f%% of the ground under one" % [found.size(), end, end / maxf(found.size(), 1), 100.0 * covered / end])
		print(by_kind)
		print(_main.commands._run({ "do": "map" })["said"])
		quit(0)
		return true
	return false
