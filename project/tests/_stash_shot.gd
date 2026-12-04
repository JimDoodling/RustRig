extends SceneTree
## dev: a buried stash, revealed. godot --path project --resolution 1600x900 -s tests/_stash_shot.gd -- --out=<png>
var main: Node
var f := 0
var out := ""
var sw := {}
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
		main.wrecks.ensure(4000.0)
		var best := {}
		for w in main.wrecks.list:
			if w.kind == "stash" and (best.is_empty() or main.sim.surface_height(w.x) - float(w.y) < main.sim.surface_height(best.x) - float(best.y)):
				best = w
		sw = best
		main.dev_teleport(float(sw.x) - 3.0)
	if f == 80:
		# a shaft dug down to it and the cave lit by radar
		var s: float = main.sim.surface_height(sw.x)
		var y := s - 1.0
		while y > float(sw.y) + 1.0:
			main.sim.dig(Vector2(float(sw.x) - 3.0, y), 0.9, 99.0, 99.0)
			y -= 0.6
		main.sim.reveal(Vector2(sw.x, float(sw.y) + 0.5), 6.0)
		main.zoom = 0.7
	if f == 160:
		root.get_viewport().get_texture().get_image().save_png(out)
		print("STASH at depth %.1f m" % (main.sim.surface_height(sw.x) - float(sw.y)))
		quit()
	return false
