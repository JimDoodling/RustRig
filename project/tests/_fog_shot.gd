extends SceneTree
## dev: a fog bank, with raiders out in the haze. -- --out=<prefix>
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
		main.dev_teleport(main.dev_find_biome("forest"))
	if f == 60:
		pass
		var x: float = main.sim.vehicle_state().pos.x
		main.combat.spawn_raider(x + 9.0, null)
		main.combat.spawn_raider(x + 26.0, null)
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out + "_fog.png")
		print("FOG ", main.events.fog)
		quit()
	return false
