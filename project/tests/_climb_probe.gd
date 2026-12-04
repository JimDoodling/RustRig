extends SceneTree
## dev probe: the starter rig on a raised flat pad, then a straight ramp at a set angle. Reports whether it climbs it
## (high range, then LOW) and its reverse and forward speeds on the flat.
##   godot --headless --path project --script res://tests/_climb_probe.gd
var main: Node
var f := 0
var planks := []
var angles := [12.0, 18.0, 24.0, 30.0, 36.0]
var runs := []     # [angle, low]
var ri := -1
var t0 := 0
var base := Vector2.ZERO
var best := 0.0
var phase := "flat"
var vmax_f := 0.0
var vmax_r := 0.0
var y0 := 0.0
var top_h := 1.0

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--angles="):
			angles = Array(a.substr(9).split(",")).map(func(s): return float(s))
	for a in angles:
		runs.append([a, false])
		runs.append([a, true])

func _key(k: Key, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)

func _clear() -> void:
	for id in planks:
		main.sim.remove_static(id)
	planks = []

func _build(angle: float) -> void:
	_clear()
	var p0: Vector2 = main.sim.vehicle_state().pos
	base = Vector2(p0.x + 40.0, main.sim.surface_height(p0.x + 40.0) + 12.0)
	# flat pad 30 m then a ramp 25 m long at the angle (Godot y down: up is -y)
	var a := base
	var b := base + Vector2(30, 0)
	planks.append(main.sim.add_static_plank(a, b, 0.3))
	# a rounded foot and crest (no corner to hang the frame on), 25 m of straight ramp between
	var pts := [b]
	var p := b
	var steps := 12
	for i in steps:
		var a1: float = deg_to_rad(angle) * float(i + 1) / steps
		p += Vector2(cos(a1), sin(a1)) * 0.8
		pts.append(p)
	p += Vector2(cos(deg_to_rad(angle)), sin(deg_to_rad(angle))) * 25.0
	pts.append(p)
	for i in steps:
		var a2: float = deg_to_rad(angle) * float(steps - i - 1) / steps
		p += Vector2(cos(a2), sin(a2)) * 0.8
		pts.append(p)
	pts.append(p + Vector2(20, 0))
	for i in pts.size() - 1:
		planks.append(main.sim.add_static_plank(pts[i], pts[i + 1], 0.3))
	top_h = p.y - b.y

func _place(low: bool) -> void:
	main.drivetrain = {"low": low, "awd": true}
	main.apply_drivetrain()
	main.sim.build_vehicle(main._sim_parts(), Vector2(base.x + 18.0, base.y + main.spawn_clearance() + 0.3), 0.0)

func _process(_dt: float) -> bool:
	f += 1
	if f == 5 and "--save" in OS.get_cmdline_user_args():
		# the player's own rig, from a copy of their save (never written back)
		DirAccess.copy_absolute(ProjectSettings.globalize_path("user://ironroad_save.dat"), ProjectSettings.globalize_path("user://ironroad_probe.dat"))
		main.save_path = "user://ironroad_probe.dat"
		print("PROBE loaded save: ", main.load_game())
		if main.mode == "build":
			main._key_event(KEY_B)
		if main.mode == "foot":
			main.sim.remove_player()
	if f == 20:
		main.mode = "drive"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--engine="):
				for p in main.parts:
					if Parts.def(p.t).role == "engine":
						p.t = a.substr(9)
				main._rebuild()
		var eng := []
		var kg := 0.0
		for p in main.parts:
			kg += float(Parts.def(p.t).mass)
			if Parts.def(p.t).role == "engine":
				eng.append(p.t)
		print("PROBE rig: %d parts, %.0f kg, engines %s" % [main.parts.size(), kg, eng])
		_build(0.0)
		_place(false)
		t0 = f
	if f < 20:
		return false
	var st: Dictionary = main.sim.vehicle_state()
	if phase == "flat":
		var e := f - t0
		if e == 30:
			_key(KEY_D, true)
		if e > 30 and e < 330:
			vmax_f = maxf(vmax_f, st.vel.x)
		if e == 330:
			_key(KEY_D, false)
			_place(false)
			main.sim.build_vehicle(main._sim_parts(), Vector2(base.x + 24.0, base.y + main.spawn_clearance() + 0.3), 0.0)
		if e == 420:
			print("PROBE   before reversing: vel %.2f" % st.vel.x)
			_key(KEY_A, true)
		if e > 420 and e < 720:
			vmax_r = maxf(vmax_r, -st.vel.x)
		if e == 660:
			var gs: Dictionary = main.sim.gearbox_state()
			print("PROBE   reversing: gear %s rpm %.0f wheel_torque %.0f vel %.2f" % [gs.get("gear"), float(gs.get("rpm_abs", 0)), float(gs.get("wheel_torque", 0)), st.vel.x])
		if e == 720:
			_key(KEY_A, false)
			print("PROBE flat: forward %.1f km/h (5 s), reverse %.1f km/h (5 s)" % [vmax_f * 3.6, vmax_r * 3.6])
			phase = "ramp"
			ri = -1
			t0 = f - 1000
	if phase == "ramp":
		var e2 := f - t0
		if e2 >= 1000:
			if ri >= 0:
				var r: Array = runs[ri]
				var climbed: float = base.y - (st.pos.y)   # metres above the pad
				var top: float = top_h
				print("PROBE %2.0f deg %s: %s (peak %.1f of %.1f m)" % [r[0], "LOW " if r[1] else "HIGH", "CLIMBED" if best >= top - 0.5 else "failed", best, top])
			_key(KEY_D, false)
			ri += 1
			if ri >= runs.size():
				_clear()
				quit()
				return false
			_build(runs[ri][0])
			_place(runs[ri][1])
			_key(KEY_SPACE, true)
			best = 0.0
			t0 = f
			return false
		if e2 == 110:
			_key(KEY_SPACE, false)
		if e2 == 120:
			_key(KEY_D, true)
			y0 = st.pos.y
		if e2 > 120:
			best = maxf(best, st.pos.y - y0)
		if "--trace" in OS.get_cmdline_user_args() and e2 > 120 and e2 % 30 == 0:
			var g2: Dictionary = main.sim.gearbox_state()
			print("TRACE t %.1f gear %s shift %s rpm %.0f wt %.0f slip %.2f vel %.2f ang %.2f y %.1f" % [e2 / 60.0, g2.gear, g2.shifting, float(g2.rpm_abs), float(g2.wheel_torque), float(g2.slip), st.vel.length(), float(st.angle), st.pos.y - y0])
		if e2 == 120 + 12 * 60:
			var gs: Dictionary = main.sim.gearbox_state()
			print("PROBE   at 12 s: gear %s low %s rpm %.0f wheel_torque %.0f slip %.2f grip %.2f vel %.2f m/s" % [gs.get("gear"), gs.get("low"), float(gs.get("rpm_abs", 0)), float(gs.get("wheel_torque", 0)), float(gs.get("slip", 0)), float(gs.get("grip", 0)), st.vel.length()])
		# 14 s per run
		if e2 == 120 + 25 * 60:
			t0 = f - 1000
	return false
