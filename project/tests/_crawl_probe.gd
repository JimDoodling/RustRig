extends SceneTree
## dev: the rock crawler template over the physics test course: how far it gets, its arms' swing, glitches, flips.
## -- --shot=<png> saves a picture mid-course
var main: Node
var f := 0
var x0 := 0.0
var sw := {}
var max_tilt := 0.0
var shot := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = a.substr(7)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.econ.cargo["diesel"] = 80
		main.dev_free_build = true
		main._key_event(KEY_B)
		main.frame_builder.load_crawler()
		main.dev_free_build = false
		main._key_event(KEY_B)
		print("CRAWL mode ", main.mode)
		main.dev_test_course()
		x0 = float(main.sim.vehicle_state().pos.x)
		var e := InputEventKey.new(); e.keycode = KEY_D; e.physical_keycode = KEY_D; e.pressed = true
		Input.parse_input_event(e)
	if f > 20:
		var st: Dictionary = main.sim.vehicle_state()
		max_tilt = maxf(max_tilt, absf(float(st.angle)))
		for w in st.wheels:
			var wd = main.sim_wheel_w.get(int(w.part), null)
			if wd == null or not FrameRig.has_arm(wd): continue
			var piv: Vector2 = Vector2(st.pos) + Vector2(wd.arm).rotated(float(st.angle))
			var a: float = wrapf((Vector2(w.pos) - piv).angle() - (Parts.mount_center(wd) - Vector2(wd.arm)).rotated(float(st.angle)).angle(), -PI, PI)
			var k := int(w.part)
			if not sw.has(k): sw[k] = [a, a]
			sw[k] = [minf(sw[k][0], a), maxf(sw[k][1], a)]
		var g: String = main.sim.take_glitch()
		if g != "": print("CRAWL glitch ", g, " at frame ", f)
	if shot != "" and f == 700:
		main.get_viewport().get_texture().get_image().save_png(shot)
	if f == 1500:
		var st: Dictionary = main.sim.vehicle_state()
		print("CRAWL dist %.1f m in 1480 frames, max tilt %.2f rad, angle now %.2f" % [float(st.pos.x) - x0, max_tilt, float(st.angle)])
		for k in sw: print("CRAWL arm swing %d: %.3f .. %.3f rad" % [k, sw[k][0], sw[k][1]])
		quit()
	return false
