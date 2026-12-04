extends SceneTree
## dev: the mouse wheel over the drive tuner's sliders and boxes scrolls the list and leaves the values alone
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
		main.drive_tuner.toggle()
	if f == 40:
		quit()
	if f == 30:
		var k: String = main.drive_tuner._sliders.keys()[1]
		var s: HSlider = main.drive_tuner._sliders[k]
		var b: SpinBox = main.drive_tuner._boxes[k]
		var v0: float = s.value
		var sc: ScrollContainer = s.get_parent().get_parent().get_parent()
		var y0: int = sc.scroll_vertical
		for c in [s, b.get_line_edit()]:
			for i in 3:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_WHEEL_DOWN
				e.pressed = true
				e.factor = 1.0
				e.position = c.get_global_rect().get_center()
				e.global_position = e.position
				root.push_input(e)
				var e2: InputEventMouseButton = e.duplicate()
				e2.pressed = false
				root.push_input(e2)
		set_meta("k", [k, v0, y0, sc])
	if f == 36 and has_meta("k"):
		var m: Array = get_meta("k")
		var s: HSlider = main.drive_tuner._sliders[m[0]]
		print("TUNERWHEEL value %s scrolled %s" % ["same" if absf(s.value - float(m[1])) < 1e-6 and absf(main.drive_tuner._boxes[m[0]].value - float(m[1])) < 1e-6 else "CHANGED", "yes" if m[3].scroll_vertical > int(m[2]) else "NO"])
		quit()
	return false
