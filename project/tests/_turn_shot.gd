extends SceneTree
## dev: turn the rig round, drive west in forward gears, shots before and after. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var x0 := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.econ.cargo["diesel"] = 60
		main.zoom = 1.6
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_east.png")
		var n0: int = main.parts.size()
		main._key_event(KEY_SLASH)
		print("TURN facing=%s parts %d->%d sim=%s" % [main.facing, n0, main.parts.size(), main.sim.get_facing()])
	if f == 150:
		root.get_viewport().get_texture().get_image().save_png(out + "_west.png")
		x0 = main.sim.vehicle_state().pos.x
		_press(KEY_A, true)
	if f == 450:
		var st: Dictionary = main.sim.vehicle_state()
		var gs: Dictionary = main.sim.gearbox_state()
		print("TURN drove %.1f m west, gear %d, %.1f km/h" % [x0 - st.pos.x, int(gs.gear), absf(st.vel.x) * 3.6])
		root.get_viewport().get_texture().get_image().save_png(out + "_driving_west.png")
		_press(KEY_A, false)
		quit()
	return false
