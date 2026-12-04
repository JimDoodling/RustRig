extends SceneTree
## dev: how often does the terrain drop steeply (a ledge water could pour over) in the first 20 km, and where
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var by := {}
		var n := 0
		var x := 300.0
		var last := -1e9
		while x < 20000.0:
			for dir in [1.0, -1.0]:
				var a: float = main.sim.surface_height(x)
				var b: float = main.sim.surface_height(x + dir * 1.5)
				if a - b > 2.5 and x - last > 60.0:
					n += 1
					last = x
					var bi: String = main.sim.biome_at(x)
					by[bi] = by.get(bi, 0) + 1
					if n <= 12:
						print("DROP at %.0f (%s) %.1f m %s" % [x, bi, a - b, "east" if dir > 0 else "west"])
			x += 1.0
		print("DROP total ", n, " by biome ", by)
		quit()
	return false
