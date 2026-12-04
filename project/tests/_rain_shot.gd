extends SceneTree
## dev: a downpour screenshot. godot --path project --resolution 1600x900 -s tests/_rain_shot.gd -- --out=<png>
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
		main.events.dev_rain(true)
	if f > 20:
		main.events.rain = 1.0
	if f == 140:
		var out := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				out = a.substr(6)
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
