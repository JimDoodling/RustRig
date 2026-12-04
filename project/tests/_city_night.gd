extends SceneTree
## dev: a mobile city after dark, from a distance. -- --out=<prefix>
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
		main.settings.values["time_of_day"] = "night"
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(main.city.city_x(0) - 48.0)
	if f == 60:
		main.zoom = 0.24
	if f == 160:
		root.get_viewport().get_texture().get_image().save_png(out + "_citynight.png")
		quit()
	return false
