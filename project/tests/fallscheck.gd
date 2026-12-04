extends SceneTree
## waterfalls: they sit only on real ledges (the ground drops 2 m+ under the lip), wet country gets water, volcanic
## country lava, and there are some within the first 15 km. Run: godot --headless --path project --script res://tests/fallscheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("FALLSCHECK PASS  " if ok else "FALLSCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var all := []
		for s in range(3, 150):
			all.append_array(main.falls.falls_in(s))
		var water: Array = all.filter(func(fl): return not fl.lava)
		var lava: Array = all.filter(func(fl): return fl.lava)
		print("FALLS %d water, %d lava in the first 15 km: %s" % [water.size(), lava.size(), str(all.slice(0, 4).map(func(fl): return int(fl.x)))])
		_check(water.size() >= 2, "waterfalls along the road (%d)" % water.size())
		_check(lava.size() >= 1, "lava falls in volcanic country (%d)" % lava.size())
		var real := true
		for fl in all:
			if float(fl.top) - main.sim.surface_height(float(fl.x) + float(fl.dir) * 1.5) < Falls.MIN_DROP - 0.01:
				real = false
			if fl.lava != (main.sim.biome_at(float(fl.x)) == "volcanic"):
				real = false
		_check(real, "every fall pours off a real ledge, lava only in volcanic country")
		print("FALLSCHECK OK" if fails.is_empty() else "FALLSCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
