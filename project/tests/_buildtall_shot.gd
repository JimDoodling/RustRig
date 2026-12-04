extends SceneTree
## dev: drag the build window's resize corner down (panel moved to the top, big icons) and check it grows
## taller with more rows of parts, and stays clear of the toolbar. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var h0 := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _press(bp: Control, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at - bp.position
	e.global_position = at
	bp._gui_input(e)
func _move(bp: Control, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at - bp.position
	e.global_position = at
	bp._gui_input(e)
func _process(_d: float) -> bool:
	f += 1
	var bp: Control = main.build_panel if main != null else null
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_teleport(60.0)
	if f == 60:
		main._key_event(KEY_B)
		bp.big = true
		bp.ph = 0.0
		bp.docked = false
		bp.free_pos = Vector2(40, 10)
	if f == 80:
		h0 = bp.size.y
		print("BUILDTALL before h=%.0f rows=%d" % [h0, bp._rows()])
		var c: Vector2 = bp.position + bp.size - Vector2(4, 4)
		_press(bp, c, true)
		_move(bp, c + Vector2(0, 250))
		_move(bp, c + Vector2(0, 500))
		_press(bp, c + Vector2(0, 500), false)
	if f == 100:
		var vp := root.get_viewport().get_visible_rect().size
		print("BUILDTALL after h=%.0f rows=%d bottom=%.0f limit=%.0f grew=%s" % [bp.size.y, bp._rows(), bp.position.y + bp.size.y, vp.y - Toolbar.H - 74.0, bp.size.y > h0 + 100.0])
		root.get_viewport().get_texture().get_image().save_png(out + "_tall.png")
		return true
	return false
