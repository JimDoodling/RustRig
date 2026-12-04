extends SceneTree
## dev: the red rock backdrop in game. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var THEME := "pinewood"
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--theme="):
			THEME = a.substr(8)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var x := 2000.0
		while x < 60000.0 and not (SkyView.theme_for(main.sim.biome_at(x), x) == THEME and SkyView.theme_for(main.sim.biome_at(x), x + 200.0) == THEME):
			x += 50.0
		print("RED at ", x)
		main.sky.theme_override = THEME
		main.dev_teleport(x)
	if f == 160:
		root.get_viewport().get_texture().get_image().save_png(out + "_redrock.png")
		print("RED theme ", main.sky.theme)
		quit()
	return false
