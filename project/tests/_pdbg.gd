extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.wrecks.ensure(20000.0)
		var pw: Array = main.wrecks.list.filter(func(w): return w.get("pileup", false))
		print("PDBG pileup wrecks ", pw.size(), " xs ", pw.map(func(w): return int(w.x)), " testing ", main.testing)
		var civ := 0
		var x := 0.0
		while x < 20000.0:
			if Wrecks.PILEUP_LANDS.has(String(main.sim.biome_at(x))):
				civ += 1
			x += 50.0
		print("PDBG old-world land: %.1f km of 20" % (civ * 0.05))
		quit()
	return false
