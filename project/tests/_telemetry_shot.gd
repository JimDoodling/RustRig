extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		main.gear_panel.telemetry = true
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)
	if f == 150:
		var img: Image = main.get_viewport().get_texture().get_image()
		var gp: Rect2 = main.gear_panel.get_global_rect()
		img.get_region(Rect2i(Vector2i(0, int(gp.position.y) - 80), Vector2i(600, 80 + int(gp.size.y) + 10))).save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
