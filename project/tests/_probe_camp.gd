extends SceneTree
## dev: what is the dark block at the first roadside camp? Print the ground material on a grid around it.
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(Roadside.camp_x(0) - 6.0)
	if f == 90:
		var cx: float = Roadside.camp_x(0)
		print("PROBE camp_x ", cx, " biome ", main.sim.biome_at(cx))
		for dx in [-4.0, 0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 14.0]:
			var x: float = cx + dx
			var s: float = main.sim.surface_height(x)
			var line := "PROBE x%+.0f surf %.2f :" % [dx, s]
			for dy in [0.2, -0.3, -0.8, -1.5, -2.5]:
				line += " %s" % str(main.sim.ground_material(Vector2(x, s + dy)))
			print(line)
		for w in main.wrecks.list:
			if absf(float(w.x) - cx) < 20.0:
				print("PROBE wreck ", w.kind, " at ", w.x, " y ", w.y)
		quit()
	return false
