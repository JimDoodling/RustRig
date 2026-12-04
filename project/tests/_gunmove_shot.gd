extends SceneTree
## dev: the starter's machine gun close up; then picked up (empty hand click), carried, and set down one cell over.
## -- --out=<prefix> [--nosnap]
var main: Node
var f := 0
var out := ""
var nosnap := false
var gi := -1
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a == "--nosnap":
			nosnap = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _click(at: Vector2) -> void:
	main.mouse_override = at
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		main._unhandled_input(e)
func _gun_world() -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	for i in main.parts.size():
		if main.parts[i].t == "mg_light":
			return st.pos + Parts.center(main.parts[i]).rotated(st.angle)
	for w in main.welds:
		if w.t == "mg_light":
			return st.pos + (Vector2(w.x, w.y) * Parts.PG).rotated(st.angle)
	return st.pos
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		main.zoom = 4.0
	if f == 80:
		main.camera.position = _gun_world() * Vector2(main.PPM, -main.PPM)
		root.get_viewport().get_texture().get_image().save_png(out + "_gun_drive.png")
		main._key_event(KEY_B)
		if nosnap:
			main.snap_on = false
		main.build_sel = -1
	if f > 90:
		main.build_panel.modulate.a = 0.0
		main.camera.position_smoothing_enabled = false
		main.camera.position = _gun_world() * Vector2(main.PPM, -main.PPM)
	if f == 110:
		var g: Vector2 = _gun_world()
		_click(g)
		print("GUNMOVE in hand ", main.build_part(), " carry ", main.carry_cab, " welds ", main.welds.map(func(w): return w.t))
		main.mouse_override = g + Vector2(-1.6, 0.0)
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_gun_carry.png")
		_click(g_target())
		print("GUNMOVE after placing: parts ", main.parts.filter(func(p): return p.t == "mg_light").map(func(p): return [p.x, p.y]), " welds ", main.welds.map(func(w): return [w.t, snappedf(float(w.x), 0.1), snappedf(float(w.y), 0.1)]))
	if f == 170:
		main._key_event(KEY_B)
	if f == 220:
		main.camera.position = _gun_world() * Vector2(main.PPM, -main.PPM)
		root.get_viewport().get_texture().get_image().save_png(out + "_gun_after.png")
		quit()
	return false
func g_target() -> Vector2:
	return main.mouse_override
