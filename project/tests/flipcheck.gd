extends SceneTree
## build mode: the mouse wheel turns the part in hand both ways (Ctrl+wheel steps the list), Shift+R turns back, F
## flips a grid part (and one picked up), and a flipped part joins mirrored (its east side faces west).
## Run: godot --headless --path project --script res://tests/flipcheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("FLIPCHECK PASS  " if ok else "FLIPCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _wheel(up: bool, ctrl := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	e.ctrl_pressed = ctrl
	main._unhandled_input(e)
func _key(k: Key, shift := false) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	e.shift_pressed = shift
	main._unhandled_input(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		main._key_event(KEY_B)
	if f == 40:
		main.snap_on = true   # the grid path (tracks, joints, legs still fit the grid; snap is otherwise always off)
		main.build_cat = Parts.CATEGORIES.find("structural")
		main.build_sel = 0
		main.build_rot = 0
		_wheel(true)
		var a: int = main.build_rot
		_wheel(false)
		_wheel(false)
		var b: int = main.build_rot
		_check(a == 1 and b == 3, "the wheel turns the part both ways (%d, then %d)" % [a, b])
		_key(KEY_R, true)
		_check(main.build_rot == 2, "Shift+R turns it back (%d)" % main.build_rot)
		var s0: int = main.build_sel
		_wheel(false, true)
		_check(main.build_sel == s0 + 1, "Ctrl+wheel steps the parts list")
		_key(KEY_F)
		_check(main.build_flip, "F flips a grid part")
		var p := {"t": "diesel_engine_xs_scrap", "x": 0, "y": 0, "rot": 0}
		var q := {"t": "diesel_engine_xs_scrap", "x": 0, "y": 0, "rot": 0, "flip": true}
		_check(Parts.side_type(p, "E") == Parts.side_type(q, "W") and Parts.side_type(p, "W") == Parts.side_type(q, "E"), "a flipped part joins mirrored (E %s / W %s)" % [Parts.side_type(q, "E"), Parts.side_type(q, "W")])
		print("FLIPCHECK OK" if fails.is_empty() else "FLIPCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
