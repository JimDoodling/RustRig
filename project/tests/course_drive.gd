extends SceneTree
## Drive a rig over the physics test course (scripts/test_course.gd) and print how it rode each section.
##   godot --path project --script res://tests/course_drive.gd -- [--rig=starter|warrig|res://path.json] [--god]
##         [--zoom=2.4] [--frames=2400] [--shot=path --at=frame]
##   video: put --write-movie out.avi --fixed-fps 30 before --script
## A rig file is a JSON array of parts ({"t", "x", "y", "rot"}) or an art layout ({"parts": [{"id", "x", "y", "z"}]}).
var main: Node
var f := 0
var rig_arg := "starter"
var zoom := 2.4
var frames := 2400
var shot := ""
var at := 300
var stuck := 0.0
var done := false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rig="):
			rig_arg = a.substr(6)
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
		elif a.begins_with("--frames="):
			frames = int(a.substr(9))
		elif a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--at="):
			at = int(a.substr(5))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _key(k: Key, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)

func _load_rig(arg: String) -> Array:
	if arg == "starter":
		return []
	var path := arg if "/" in arg else "res://art/rig/%s.json" % arg   # a rig by name (warrig, interceptor) or a file
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	var rows: Array = j.parts if j is Dictionary else j
	rows = rows.duplicate()
	if not rows.is_empty() and rows[0].has("z"):
		rows.sort_custom(func(a, b): return float(a.z) < float(b.z))
	var rig := []
	for a in rows:
		var t: String = a.get("id", a.get("t", ""))
		rig.append({"t": t, "x": int(a.x), "y": int(a.y), "rot": int(a.get("rot", 0)), "hp_left": Parts.def(t).hp})
	return rig

func _process(dt: float) -> bool:
	f += 1
	if f == 10:
		var rig := _load_rig(rig_arg)
		if not rig.is_empty():
			main.parts = rig
			main._rebuild()
		print("COURSE rig %s · %d parts · connected %s" % [rig_arg, main.parts.size(), Parts.connected_ok(main.parts)])
		main.dev_test_course()
		main.zoom = zoom
		# --stiff= / --damp= / --lift= set the suspension widget (as the player would); --show-susp opens it
		var sv: Dictionary = main.suspension.duplicate()
		for a in OS.get_cmdline_user_args():
			for k in ["stiff", "damp", "lift"]:
				if a.begins_with("--%s=" % k):
					sv[k] = float(a.get_slice("=", 1))
		main.susp_widget.load_values(sv, true)
		# --low / --2wd throw the transfer-case switches
		main.drivetrain = {"low": "--low" in OS.get_cmdline_user_args(), "awd": not "--2wd" in OS.get_cmdline_user_args()}
		main.apply_drivetrain()
		if "--show-susp" in OS.get_cmdline_user_args():
			main.susp_widget._set_open(true)
		print("COURSE suspension %s · drivetrain %s" % [main.suspension, main.drivetrain])
		GameTune.god = "--god" in OS.get_cmdline_user_args()
		for n in ["hud", "toolbar"]:
			if main.get(n) != null:
				main.get(n).visible = false
	if f == 60:
		main.course._sec = -1        # measure from the moment it drives off, not the drop onto the pad
		main.course._rec = {}
		main.course.results = []
		var st0: Dictionary = main.sim.vehicle_state()
		var tot := 0.0
		for w in st0.wheels:
			tot += (w.mount - w.pos).length()
		main.course.rest_len = tot / maxf(1.0, st0.wheels.size())
	if f > 60 and not done:
		var st: Dictionary = main.sim.vehicle_state()
		var end_x: float = main.course.sections[-1].x1 if not main.course.sections.is_empty() else INF
		stuck = stuck + dt if st.vel.length() < 0.4 else 0.0
		var k: int = main.course._sec
		if stuck > 4.0 and k >= 0 and k < main.course.sections.size() - 1:
			# beaten by this section: note it and carry on from the next one, so every section gets driven
			print("COURSE   (stuck on %s, skipped to %s)" % [main.course.sections[k].name, main.course.sections[k + 1].name])
			main.course._rec["stuck"] = true
			var nx: float = main.course.sections[k + 1].x0 + 1.5
			main.sim.build_vehicle(main._sim_parts(), Vector2(nx, main.course.origin.y + main.spawn_clearance()), 0.0)
			stuck = 0.0
			return false
		# hold the advised speed: throttle below it, coast near it, brake when well over it (ahead of a harsh section)
		var want: float = main.course.advised_kmh(st.com.x)
		var kmh: float = st.vel.length() * 3.6
		_key(KEY_D, kmh < want - 1.0)
		_key(KEY_SPACE, kmh > want + 3.0)
		if st.com.x > end_x - 8.0 or stuck > 6.0 or f >= frames:
			done = true
			_key(KEY_D, false)
			main.course._finish_section()
			print("COURSE %s at %.0f m of %.0f m" % ["finished" if st.com.x > end_x - 8.0 else ("stuck" if stuck > 6.0 else "timed out"),
				st.com.x - main.course.origin.x, end_x - main.course.origin.x])
			f = frames - 45   # a moment more on screen, then quit
	if shot != "" and f == at:
		root.get_viewport().get_texture().get_image().save_png(shot)
		quit()
	if f >= frames:
		quit()
	return false
