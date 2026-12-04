extends SceneTree
## dev tyre sink: step it in and screenshot the tyres settled into the ground
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.zoom = 3.0
	if f == 60:
		for k in 12:
			main.dev_panel._act("sink:0.01")
		print("SINK %.3f m" % main.dev_tire_sink)
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
