extends SceneTree
## dev probe: a made tar pit 40 m long and 1.4 m deep on level grassland; the starter rig (or a preset) drives HIGH
## then LOW: from a standstill inside the pit, and rolling in from 20 m back. Reports metres made and tyre sink.
##   godot --headless --path project -s tests/_tar_probe.gd -- [--mass=<extra kg>]
var extra := 0.0
var verbose := false
var lurch := -1.0
func _new_sim():
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1)
	return sim
## level ground: the first x past 300 m where the surface stays within 0.3 m over 80 m
func _level(sim) -> float:
	var x := 300.0
	while x < 20000.0:
		var h0: float = sim.surface_height(x)
		var ok := true
		for k in 17:
			if absf(sim.surface_height(x + k * 5.0) - h0) > 0.3:
				ok = false
				break
		if ok and sim.water_level(x + 40.0) < h0 - 1.0 if sim.has_method("water_level") else ok:
			return x
		x += 10.0
	return 300.0
func _pit(sim, x0: float) -> void:
	var h: float = sim.surface_height(x0)
	var x := x0
	while x < x0 + 40.0:
		for d in [0.5, 1.1]:
			sim.dig(Vector2(x, h - d), 0.7, 99.0, 9.0)
		x += 0.4
	x = x0
	while x < x0 + 40.0:
		for d in [0.4, 1.0]:
			sim.place_ground(Vector2(x, h - d), 0.75, 21)
		x += 0.4
func _run(low: bool, rolling: bool) -> String:
	var s = _new_sim()
	var x0: float = _level(s)
	_pit(s, x0 + 30.0)
	var start: float = x0 + (8.0 if rolling else 36.0)
	s.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(start, s.surface_height(start) + 1.5), 0.0)
	if extra > 0.0:
		s.set_cargo_mass(extra)
	s.set_drivetrain(low, true)
	if lurch >= 0.0:
		s.set_tuning({"lurch": lurch})
	for i in 120:
		s.step(1.0 / 60.0)
	var xs: float = s.vehicle_state().pos.x
	s.set_controls(1.0, false, 0.0)
	var sink := 0.0
	var vmax := 0.0
	var bounce := 0.0
	var pitch := 0.0
	var nb := 0
	var a_last := 0.0
	for i in 900:
		s.step(1.0 / 60.0)
		var st: Dictionary = s.vehicle_state()
		vmax = maxf(vmax, st.vel.x)
		if i > 240 and i < 899:
			bounce += st.vel.y * st.vel.y
			pitch += ((float(st.angle) - a_last) * 60.0) ** 2
			nb += 1
		a_last = float(st.angle)
		if verbose and i % 60 == 59:
			var gs: Dictionary = s.gearbox_state()
			var l := "   t%2d v%.2f x%.1f g%s rpm%.2f tq%.0f" % [(i + 1) / 60, st.vel.x, st.pos.x - (x0 + 30.0), gs.get("gear"), float(gs.get("rpm", 0)), float(gs.get("wheel_torque", 0))]
			for w in st.wheels:
				l += " [%s s%.2f sl%.2f mu%.2f]" % [String(w.ground).left(1), w.sink, w.slip_ratio, w.mu]
			print(l)
		for w in st.wheels:
			if String(w.ground) == "Tar":
				sink = maxf(sink, float(w.sink))
	var st2: Dictionary = s.vehicle_state()
	var into: float = st2.pos.x - (x0 + 30.0)
	var r := "%s %s: %.1f m made in 15 s (%.1f m into the pit), top %.1f km/h, deepest sink %.2f m, bounce %.2f m/s rms, pitch %.2f rad/s rms" % ["LOW " if low else "HIGH", "rolling in" if rolling else "from rest ", st2.pos.x - xs, into, vmax * 3.6, sink, sqrt(bounce / maxf(1, nb)), sqrt(pitch / maxf(1, nb))]
	s.queue_free()
	return r
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lurch="):
			lurch = float(a.substr(8))
		if a == "-v":
			verbose = true
		if a.begins_with("--mass="):
			extra = float(a.substr(7))
	for rolling in [false, true]:
		for low in [false, true]:
			print("TARPIT ", _run(low, rolling))
	quit()
