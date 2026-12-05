extends SceneTree
## dev: drag panels about (PanelGrip): the drive tuning window moved left and resized, the dash's control panel moved
## up and scaled, the RIG CARGO HUD panel moved, the guns panel scaled, the workshop moved and resized; then a
## double-click puts the workshop back. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _btn(c: Control, at: Vector2, down: bool, dbl := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.double_click = dbl
	e.position = c.get_global_transform().affine_inverse() * at
	e.global_position = at
	c._gui_input(e)
func _drag(c: Control, from: Vector2, to: Vector2) -> void:
	_btn(c, from, true)
	for k in 4:
		var e := InputEventMouseMotion.new()
		var at := from.lerp(to, (k + 1) / 4.0)
		e.position = c.get_global_transform().affine_inverse() * at
		e.global_position = at
		c._gui_input(e)
	_btn(c, to, false)
func _corner(c: Control) -> Vector2:
	return c.get_global_rect().end - Vector2(4, 4)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_teleport(60.0)
	if f == 50:
		main.drive_tuner.toggle()
	if f == 60:
		var dt: Control = main.drive_tuner
		print("PANELS tuner at %s size %s" % [dt.position, dt.size])
		_drag(dt, dt.position + Vector2(dt.size.x - 200, 5), Vector2(400, 60))
		_drag(dt, _corner(dt), _corner(dt) + Vector2(-150, -200))
		var dc: Control = main.dash_controls
		print("PANELS dash at %s scale %s" % [dc.position, dc.scale])
		_drag(dc, dc.position + Vector2(6, 6), dc.position + Vector2(-300, -250))
		_drag(dc, _corner(dc), _corner(dc) + Vector2(-120, 0))
		var hc: Control = main.hud.handles["cargo"]
		print("PANELS cargo at %s" % hc.position)
		_drag(hc, hc.position + Vector2(20, 20), Vector2(1250, 420))
		var wp: Control = main.weapon_panel
		_drag(wp, _corner(wp), _corner(wp) + Vector2(80, 0))
	if f == 80:
		var dt: Control = main.drive_tuner
		print("PANELS tuner now at %s size %s" % [dt.position, dt.size])
		print("PANELS dash now at %s scale %s" % [main.dash_controls.position, main.dash_controls.scale])
		print("PANELS cargo now at %s, guns scale %s" % [main.hud.handles["cargo"].position, main.weapon_panel.scale])
		root.get_viewport().get_texture().get_image().save_png(out + "_moved.png")
		main.drive_tuner.toggle()
		main.mode = "drive"
		main.craft_open = true
	if f == 90:
		var w: Control = main.menu_wins[0]
		print("PANELS workshop visible=%s at %s size %s" % [w.visible, w.position, w.size])
		_drag(w, w.position + Vector2(200, 10), w.position + Vector2(0, -150))
		_drag(w, _corner(w), _corner(w) + Vector2(200, 100))
	if f == 100:
		var w: Control = main.menu_wins[0]
		print("PANELS workshop now at %s size %s" % [w.position, w.size])
		root.get_viewport().get_texture().get_image().save_png(out + "_workshop.png")
		_btn(w, w.position + Vector2(200, 10), true, true)
		_btn(w, w.position + Vector2(200, 10), false)
	if f == 110:
		var w: Control = main.menu_wins[0]
		print("PANELS workshop after double-click at %s size %s moved=%s" % [w.position, w.size, w.grip.moved()])
		return true
	return false
