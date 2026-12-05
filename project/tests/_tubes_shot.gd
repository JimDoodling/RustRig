extends SceneTree
## dev: the tube builder. Builds the rock crawler template (free build), opens the tube builder mid-run, then drives.
## -- --out=<prefix>   writes <prefix>_build.png and <prefix>_drive.png
var main: Node
var f := 0
var out := "/tmp/tubes"
var zm := 1.8
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--zoom="): zm = float(a.substr(7))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_free_build = true
		main._key_event(KEY_B)
	if f == 30:
		main.set_frame_builder(true)
		main.frame_builder.load_crawler()
		main.zoom = minf(zm, 1.8)
		main.build_zoom_mul = zm / 1.8
		print("TUBES ", main.frame.tubes.size(), " welds ", main.welds.size(), " parts ", main.parts.size(), " mass ", FrameRig.frame_mass(main.frame))
	if f == 60:
		# a run in progress: from the roof's front corner toward the nose
		var st: Dictionary = main.sim.vehicle_state()
		if "--mount" in OS.get_cmdline_user_args():
			main.frame_builder.tool = "mount"
			main.frame_builder.mount_t = "light_bar_l"
			main.frame_builder.mount_a = -15.0
			main.mouse_override = Vector2(st.pos) + Vector2(0.4, 1.85).rotated(float(st.angle))
		elif "--drive" in OS.get_cmdline_user_args():
			main.frame_builder.tool = "drive"
			main.frame_builder.drv = [Vector2(-1.75, 0.5), Vector2(-1.3, -0.15)]
			main.mouse_override = Vector2(st.pos) + Vector2(0.4, -0.35).rotated(float(st.angle))
		elif "--susp" in OS.get_cmdline_user_args():
			main.frame_builder.tool = "susp"
			for k in main.welds.size():
				if Parts.def(String(main.welds[k].t)).role == "wheel":
					main.frame_builder.susp_w = k
					break
			main.frame_builder.susp_piv = Vector2(-0.55, -0.45)
			main.mouse_override = Vector2(st.pos) + Vector2(-1.2, 1.1).rotated(float(st.angle))
		else:
			main.frame_builder.sel = 6
			main.mouse_override = Vector2(st.pos) + Vector2(2.9, 1.0).rotated(float(st.angle))
	if f == 90:
		main.get_viewport().get_texture().get_image().save_png(out + "_build.png")
		main.mouse_override = null
		main.frame_builder.sel = -1
		main.frame_builder._susp_reset()
		main.frame_builder.drv = []
		main.frame_builder.mount_t = ""
		main._key_event(KEY_B)
		main.zoom = zm
		main.camera.zoom = Vector2(zm, zm)
		print("held welds ", main._welds_attached().size(), " / ", main.welds.size(), " mode ", main.mode)
	if f == 110:
		var ev := InputEventKey.new(); ev.keycode = KEY_D; ev.physical_keycode = KEY_D; ev.pressed = true
		Input.parse_input_event(ev)
	if f == 250:
		main.get_viewport().get_texture().get_image().save_png(out + "_drive1.png")
	if f == 400:
		var st: Dictionary = main.sim.vehicle_state()
		print("drive pos ", st.pos, " angle ", st.angle, " welds ", main.welds.size())
		main.get_viewport().get_texture().get_image().save_png(out + "_drive.png")
		quit()
	return false
