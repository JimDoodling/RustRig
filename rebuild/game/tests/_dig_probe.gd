extends SceneTree
## Probe: digging with the real mouse. Needs a window:
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_dig_probe.gd

var _main: Node
var _frames := 0
var _target := Vector2i.ZERO


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 5:
		_main.dug = DigSites.load_saved("user://dig_probe.json")
		_main.drive_track()
		_main.driving.help.visible = false
	if _frames == 120:
		print("stepped out: ", _main.driving.step_out())
	if _frames == 300:   # the view has moved in: point the mouse at the ground a step ahead
		var driving: Driving = _main.driving
		var person: Walker = driving.on_foot.walker
		_target = Diggings.cell_at(person.x + 0.9, person.y - 0.1)
		var canvas := driving.space.point(Diggings.middle(_target.x), Diggings.middle(_target.y))
		var on_screen: Vector2 = driving.on_foot.get_viewport().get_canvas_transform() * canvas
		_mouse(on_screen, false, MOUSE_BUTTON_LEFT, true)
		_mouse(on_screen, true, MOUSE_BUTTON_LEFT, true)
		print("mouse to ", on_screen)
	if _frames == 420:
		var driving: Driving = _main.driving
		print("aimed at ", Diggings.cell_at(driving.on_foot.aim_x, driving.on_foot.aim_y), " wanted ", _target, "; cell is now kind ", driving.front.diggings.kind(_target), " (3 = loose)")
		_mouse(Vector2.ZERO, true, MOUSE_BUTTON_LEFT, false)
		root.get_texture().get_image().save_png("/tmp/dig_probe.png")
		return true
	return false


func _mouse(at: Vector2, button: bool, index: MouseButton, down: bool) -> void:
	var event: InputEventMouse
	if button:
		event = InputEventMouseButton.new()
		event.button_index = index
		event.pressed = down
	else:
		event = InputEventMouseMotion.new()
	event.position = root.get_final_transform().basis_xform(at)
	event.global_position = event.position
	Input.parse_input_event(event)
