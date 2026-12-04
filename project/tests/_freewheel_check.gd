extends SceneTree
## dev: no snapping, move the rear wheel to a spot off the grid: it stays a real wheel (the physics has two wheels) and
## the rig still drives on it
var main: Node
var f := 0
var x0 := 0.0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _cell_screen(c: Vector2) -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	return main.world_to_screen(Vector2(st.pos) + (c * Parts.PG).rotated(float(st.angle)))
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main._key_event(KEY_B)
		main.build_panel.set_process(false)
		main.build_panel.visible = false
		main.dev_no_snap = true
		main.dev_free_build = true
	if f == 40:
		for p in main.parts:
			if p.t == "wheel_salvage_r50" and int(p.x) < 0:
				Input.warp_mouse(_cell_screen(Vector2(p.x + 0.5, p.y + 0.5)))
	if f == 43:
		print("FW lifted: ", main._lift_part_at_cursor(), " in hand ", main.build_part())
		main.weld_angle = 0.0
		Input.warp_mouse(_cell_screen(Vector2(-4.6, -1.6)))   # a little behind and below where it was, off the grid
	if f == 46:
		main._place_part()
		var st: Dictionary = main.sim.vehicle_state()
		print("FW welds ", main.welds.map(func(w): return [w.t, w.x, w.y]), " physics wheels ", st.wheels.size())
		main._key_event(KEY_B)   # back to driving
	if f == 90:
		x0 = float(main.sim.vehicle_state().pos.x)
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)
	if f == 90 + 240:
		var st: Dictionary = main.sim.vehicle_state()
		print("FW drove %.1f m in 4 s on %d wheels, mode %s" % [float(st.pos.x) - x0, st.wheels.size(), main.mode])
		quit()
	return false
