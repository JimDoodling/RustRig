extends SceneTree
## real mouse events: open the cluster, drag it by the plate, resize it from the corner grip, then a screenshot
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://suspension_ui.cfg"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _win(p: Vector2) -> Vector2:
	return p * (float(DisplayServer.window_get_size().x) / root.get_visible_rect().size.x)   # virtual -> window pixels
func _mouse(p: Vector2, down: bool) -> void:
	p = _win(p)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)
func _move(p: Vector2) -> void:
	p = _win(p)
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
	root.warp_mouse(p)
func _process(_d: float) -> bool:
	f += 1
	var w = main.susp_widget
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var t: Control = w._tab
		var c: Vector2 = t.global_position + t.size * 0.5 * w._ui_scale
		_mouse(c, true)
	if f == 22:
		_mouse(w._tab.global_position + w._tab.size * 0.5 * w._ui_scale, false)
	if f == 26:
		print("SUSPUI open %s at %s scale %.2f" % [w._open, w._holder.position, w._ui_scale])
		var cl: Control = w._cluster
		var grab: Vector2 = cl.global_position + Vector2(200, 160) * w._ui_scale   # plate, between the dials and the gauge strip
		_mouse(grab, true)
		for k in 10:
			_move(grab + Vector2(-420, 25) * (k + 1) / 10.0)
		_mouse(grab + Vector2(-420, 25), false)
	if f == 30:
		print("SUSPUI moved to %s" % [w._holder.position])
		var cl: Control = w._cluster
		var g: Vector2 = cl.global_position + (cl.size - Vector2(6, 6)) * w._ui_scale
		_mouse(g, true)
		for k in 10:
			_move(g + Vector2(120, 60) * (k + 1) / 10.0)
		_mouse(g + Vector2(120, 60), false)
	if f == 34:
		print("SUSPUI resized to scale %.2f at %s" % [w._ui_scale, w._holder.position])
	if f == 36:
		DisplayServer.window_set_size(Vector2i(900, 900))   # a smaller, squarer screen
	if f == 44:
		var vs: Vector2 = root.get_visible_rect().size
		var r := Rect2(w._holder.position, w.BASE * w._holder.scale.x)
		print("SUSPUI after resize to 900x900: view %s, cluster %s, fully on screen %s" % [vs, r, Rect2(Vector2.ZERO, vs).encloses(r)])
	if f == 48:
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false