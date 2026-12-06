extends SceneTree
## Dev probe: drive the garage with real mouse and key events, to see that they reach the tools.
var _main: Node
var _frames := 0
var _before := Vector2.ZERO

func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)

func _process(_delta: float) -> bool:
	_frames += 1
	var garage: Garage = _main.garage
	if _frames == 3:
		_main.save_path = "user://probe_trip.json"
		garage.save_path = "user://probe_rig.json"
		_main.rig.read(JsonFile.read(_main.STARTING_RIG))
		print("garage visible in tree while on the map: ", garage.is_visible_in_tree())
		_key(KEY_DELETE)
	if _frames == 5:
		_main.open_garage()
		print("tubes before: ", _main.rig.tubes.size(), "  zoom ", garage.view.pixels_per_metre)
		for child in garage.get_children():
			print("   ", child, " filter ", child.mouse_filter, " rect ", child.get_global_rect())
			if child is PanelContainer:
				print("      column filter ", child.get_child(0).mouse_filter)
		print("   garage itself: filter ", garage.mouse_filter, " rect ", garage.get_global_rect())
	if _frames == 7:
		_button(MOUSE_BUTTON_WHEEL_UP, Vector2(1200, 500), true)
		_button(MOUSE_BUTTON_WHEEL_UP, Vector2(1200, 500), false)
	if _frames == 9:
		print("panel rect a few frames on: ", garage.get_child(1).get_global_rect())
		print("zoom after wheel: ", garage.view.pixels_per_metre)
		_button(MOUSE_BUTTON_LEFT, Vector2(1200, 150), true)
		_button(MOUSE_BUTTON_LEFT, Vector2(1200, 150), false)
	if _frames == 11:
		_button(MOUSE_BUTTON_LEFT, Vector2(1500, 150), true)
		_button(MOUSE_BUTTON_LEFT, Vector2(1500, 150), false)
	if _frames == 13:
		print("tubes after two clicks in the air: ", _main.rig.tubes.size(), "  frame tool busy: ", garage.in_hand.busy())
		_button(MOUSE_BUTTON_RIGHT, Vector2(1500, 300), true)
		_button(MOUSE_BUTTON_RIGHT, Vector2(1500, 300), false)
	if _frames == 15:
		print("after right-click, busy: ", garage.in_hand.busy())
		for at: Vector2 in [Vector2(200, 180), Vector2(60, 300), Vector2(300, 300), Vector2(300, 420)]:
			garage.in_hand.cancel()
			_button(MOUSE_BUTTON_LEFT, at, true)   # on the side panel: must not reach the rig
			_button(MOUSE_BUTTON_LEFT, at, false)
			Input.flush_buffered_events()
			print("  click on the panel at ", at, ": busy ", garage.in_hand.busy(), " hovered ", root.gui_get_hovered_control())
	if _frames == 17:
		print("after a click on the panel, busy: ", garage.in_hand.busy(), "  tubes ", _main.rig.tubes.size(), "  under the mouse: ", root.gui_get_hovered_control())
		garage.in_hand.cancel()
		_before = garage.view.to_screen(Vector2.ZERO)
		_button(MOUSE_BUTTON_RIGHT, Vector2(1500, 300), true)
	if _frames == 18:
		var move := InputEventMouseMotion.new()
		move.position = Vector2(1600, 340)
		move.global_position = Vector2(1600, 340)
		move.relative = Vector2(100, 40)
		move.button_mask = MOUSE_BUTTON_MASK_RIGHT
		Input.parse_input_event(move)
	if _frames == 19:
		_button(MOUSE_BUTTON_RIGHT, Vector2(1600, 340), false)
	if _frames == 20:
		print("right-drag moved the view by ", garage.view.to_screen(Vector2.ZERO) - _before, "  busy ", garage.in_hand.busy())
		_key(KEY_Z, true)
	if _frames == 21:
		print("tubes after Ctrl+Z: ", _main.rig.tubes.size())
		_key(KEY_ESCAPE)
	if _frames == 23:
		print("after Esc: garage ", _main.garage_layer.visible, "  map ", _main.map_layer.visible)
		return true
	return false

func _button(index: MouseButton, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.position = at
	event.global_position = at
	event.pressed = down
	Input.parse_input_event(event)

func _key(code: Key, ctrl := false) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.ctrl_pressed = ctrl
		event.pressed = down
		Input.parse_input_event(event)
