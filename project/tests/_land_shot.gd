extends SceneTree
## dev: the banner when the rig drives into a new land. -- --out=<prefix>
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
		main.testing = false
		var x := 0.0
		for b in ["forest", "desert", "tundra", "jungle", "mountains", "salt_flats"]:
			var bx: float = main.dev_find_biome(b)
			if bx > 1500.0 and bx < 15000.0:
				x = bx
				print("LAND ", b, " at ", x)
				break
		main.dev_teleport(x)
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_land.png")
		print("LAND banner ", main.hud.banner)
		quit()
	return false
