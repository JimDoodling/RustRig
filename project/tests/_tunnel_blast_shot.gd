extends SceneTree
## dev: a charge going off in a tunnel: the blasted hole must show the dug ground's far wall, never sky. -- --out=<png>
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
		main.zoom = 1.6
	if f == 30:
		var x0: float = main.sim.vehicle_state().pos.x - 12.0
		var s: float = main.sim.surface_height(x0)
		# a cavern under the ground, 9 m long and about 3.5 m high (taller than the blast: the case that showed sky)
		for k in 40:
			for h in [3.0, 4.2, 5.4]:
				main.sim.dig(Vector2(x0 + k * 0.22, s - h), 0.9, 99.0, 9.0)
		main.set_meta("blast_at", Vector2(x0 + 4.0, s - 5.9))
	if f == 40:
		main.combat.explode(main.get_meta("blast_at"), 2.1)
	if f == 80:
		main.hud.get_parent().visible = false
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out)
		print("BLAST shot")
		quit()
	return false
