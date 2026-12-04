extends SceneTree
## dev: a patch of ground dug with many small digs (as by hand), close up, to see the edge. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var x: float = main.sim.vehicle_state().pos.x + 2.5
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		# a narrow pit dug straight down, a bite at a time, as with a shovel
		var top: float = main.sim.surface_height(x + 2.0)
		for k in 14:
			for side in [-0.15, 0.15]:
				main.sim.dig(Vector2(x + 2.0 + side, top - 0.2 - k * 0.15), 0.3, 99.0, 9.0)
		main.zoom = 2.0
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_dig.png")
		quit()
	return false
