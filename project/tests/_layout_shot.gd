extends SceneTree
## dev: the game's backdrop with the default placement, then with a test layout.json (mid moved up, near shrunk)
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
		main.sky.theme_override = "pinewood"
	if f == 260:
		root.get_viewport().get_texture().get_image().save_png(out + "/game_layout_default.png")
		var d := SkyView.place("pinewood", "mid", Vector2(1568, 658)); var n := SkyView.place("pinewood", "near", Vector2(1568, 610))
		print("LAYOUT default mid ", d, " near ", n)
		var lay := {"pinewood": {"mid": {"foot": float(d.foot) - 0.12, "height": d.height, "x": 0.0, "fill_below": false},
			"near": {"foot": n.foot, "height": float(n.height) * 0.6, "x": 0.25, "fill_below": false}}}
		var fa := FileAccess.open(ProjectSettings.globalize_path(SkyView.LAYOUT_PATH), FileAccess.WRITE); fa.store_string(JSON.stringify(lay, " ")); fa.close()
		SkyView.reload_layout()
		print("LAYOUT test mid ", SkyView.place("pinewood", "mid", Vector2(1568, 658)))
	if f == 275:
		root.get_viewport().get_texture().get_image().save_png(out + "/game_layout_test.png")
		quit()
	return false
