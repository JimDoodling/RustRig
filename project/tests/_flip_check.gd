extends SceneTree
## dev: the new-game rig at full throttle for 60 s (D held): distance, worst tilt and flips; -- --old swaps the old engine back in
var main: Node
var f := 0
var worst := 0.0
var flips := 0
var up := true
var x0 := 0.0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 5 and "--firm" in OS.get_cmdline_user_args():
		main.dev_teleport(main.dev_find_biome("grassland"))
	if f == 40:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		if "--old" in OS.get_cmdline_user_args():
			for p in main.parts:
				if p.t == "diesel_engine_xs_scrap":
					p.t = "diesel_engine_s_scrap"
			main._rebuild()
		if "--low" in OS.get_cmdline_user_args():
			main.drivetrain["low"] = true
			main.apply_drivetrain()
		x0 = float(main.sim.vehicle_state().pos.x)
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)
	if f == 42 and "--low" in OS.get_cmdline_user_args():
		print("FLIP low set: ", main.drivetrain)
	if f > 40 and f % 300 == 0:
		var q: Dictionary = main.sim.vehicle_state()
		print("FLIP t=%d x=%.0f vel=%.2f wheels %s" % [f / 60, float(q.pos.x) - x0, float(q.vel.x), q.wheels.map(func(w): return [w.get("ground", ""), snappedf(float(w.get("sink", 0.0)), 0.01)])])
	if f > 40:
		var st: Dictionary = main.sim.vehicle_state()
		var a: float = absf(wrapf(float(st.angle), -PI, PI))
		worst = maxf(worst, a)
		if up and a > 1.4:
			flips += 1
			up = false
		elif a < 0.5:
			up = true
	if f == 40 + 60 * 30:
		var st: Dictionary = main.sim.vehicle_state()
		print("FLIP %s%s ground %s torque %.0f mass %.0f · %.0f m in 30 s · worst tilt %.2f rad · flips %d" % ["old" if "--old" in OS.get_cmdline_user_args() else "new", " low" if "--low" in OS.get_cmdline_user_args() else " high", main.sim.ground_material(Vector2(x0, main.sim.surface_height(x0) - 0.2)), st.torque, st.mass, float(st.pos.x) - x0, worst, flips])
		quit()
	return false
