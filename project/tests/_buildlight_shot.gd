extends SceneTree
## dev: build mode at night: before (driving), then in build mode (work lights, framed zoom), then zoomed in with +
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
		main.settings.values["time_of_day"] = "night"
		main.dev_teleport(60.0)
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_drive.png")
		main._key_event(KEY_B)
		main.testing = false
	if f == 150:
		print("BUILDLIGHT zoom=%.2f light=%.2f" % [main.camera.zoom.x, main._build_light])
		root.get_viewport().get_texture().get_image().save_png(out + "_build.png")
		var e := InputEventKey.new()
		e.keycode = KEY_EQUAL
		e.pressed = true
		main._unhandled_input(e)
		main._unhandled_input(e)
	if f == 200:
		print("BUILDLIGHT zoom=%.2f" % main.camera.zoom.x)
		root.get_viewport().get_texture().get_image().save_png(out + "_zoomin.png")
		main.testing = true
		return true
	return false
