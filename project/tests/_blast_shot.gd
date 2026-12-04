extends SceneTree
## dev: two blasts on the same spot of ground ahead of the rig, and a burst of bullets into the ground: the bowl, the
## kicked-up dirt in the air, and the bowl after the second blast (no deeper). -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var at := Vector2.ZERO
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _depth() -> float:
	var y: float = main.sim.surface_height(at.x) + 1.0
	while y > main.sim.surface_height(at.x) - 3.0 and not main.sim.is_solid(Vector2(at.x, y)):
		y -= 0.02
	return main.sim.surface_height(at.x) - y
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(400.0)
		main.zoom = 1.1
	if f == 60:
		var x: float = main.sim.vehicle_state().pos.x + 7.0
		at = Vector2(x, main.sim.surface_height(x) + 0.2)
		main.combat.explode(at, 2.1)
	if f == 70:
		root.get_viewport().get_texture().get_image().save_png(out + "_blast1.png")
	if f == 140:
		print("BLAST bowl after one blast %.2f m" % _depth())
		main.combat.explode(at, 2.1)
	if f == 146:
		root.get_viewport().get_texture().get_image().save_png(out + "_blast2.png")
	if f == 230:
		print("BLAST bowl after two blasts %.2f m" % _depth())
		root.get_viewport().get_texture().get_image().save_png(out + "_blast3.png")
		quit()
	return false
