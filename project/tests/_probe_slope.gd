extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		for c in [638.0, 903.0]:
			var line := "SLOPE %.0f:" % c
			for dx in range(-10, 9, 1):
				var x: float = c + dx
				line += " %.1f" % main.sim.surface_height(x)
			print(line)
			var g := ""
			for dx in range(-4, 5, 2):
				g += " %s" % main.sim.ground_material(Vector2(c + dx, main.sim.surface_height(c + dx) - 0.2))
			print("SLOPE ground", g, "  wetness? zone ", main.sim.zone_at(c))
		quit()
	return false
