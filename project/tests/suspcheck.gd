extends SceneTree
## suspension dynamics: at rest each wheel sits near its ride height; once the rig leaves the ground the preloaded
## springs drive the wheels down to their droop stops within a fraction of a second (so they keep the ground as long
## as they can); a 3 m drop lands and settles without bouncing away or flipping; the rig drives.
## Run: godot --headless --path project --script res://tests/suspcheck.gd
var fails := []

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

## each wheel's position along its strut (+ = compressed), from the sim state
func _travel(sim) -> Array:
	var st: Dictionary = sim.vehicle_state()
	var out := []
	var up := Vector2(0, 1).rotated(st.angle)
	for w in st.wheels:
		# the sim reports the mount 0.35 m above the wheel part's centre (see VehicleView)
		out.append((w.pos - (w.mount - up * 0.35)).dot(up))
	return out

func _init():
	Catalog.ensure()
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1337)
	var tune: Dictionary = sim.get_tuning()
	var lower: float = tune.susp_lower
	var ride: float = tune.susp_ride
	# a flat pad to test on
	var x := 0.0
	var g: float = sim.surface_height(x)
	sim.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(x, g + 1.6), 0.0)
	for i in 240:
		sim.step(1.0 / 60.0)
	var t0 := _travel(sim)
	print("  at rest: wheel travel %s (ride %.2f, droop stop %.2f)" % [str(t0.map(func(v): return snappedf(v, 0.01))), ride, lower])
	_check(t0.all(func(v): return absf(v - ride) < 0.15), "at rest the wheels sit near ride height")
	var vy: float = absf(sim.vehicle_state().vel.y)
	_check(vy < 0.2, "and the rig is settled (%.2f m/s)" % vy)
	# launch it: the wheels should be at the droop stop well before the top of the arc
	sim.set_vehicle_velocity(Vector2(0, 7.0))
	for i in 24:
		sim.step(1.0 / 60.0)
	var t1 := _travel(sim)
	print("  0.4 s into the air: wheel travel %s" % str(t1.map(func(v): return snappedf(v, 0.01))))
	_check(not sim.vehicle_state().wheels.any(func(w): return w.contact), "the rig is off the ground")
	_check(t1.all(func(v): return v < lower + 0.1), "the springs drive the wheels down to their droop stops")
	# land and settle
	var vmax := 0.0
	for i in 300:
		sim.step(1.0 / 60.0)
		if i > 120:
			vmax = maxf(vmax, absf(sim.vehicle_state().vel.y))
	var st: Dictionary = sim.vehicle_state()
	_check(vmax < 0.8 and absf(st.angle) < 0.4, "it lands and settles (bounce %.2f m/s, angle %.2f)" % [vmax, st.angle])
	# a 3 m drop
	sim.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(x, g + 4.0), 0.0)
	var cmax := -9.0
	for i in 240:
		sim.step(1.0 / 60.0)
		for v in _travel(sim):
			cmax = maxf(cmax, v)
	st = sim.vehicle_state()
	_check(absf(st.angle) < 0.4 and absf(st.vel.y) < 0.6, "a 3 m drop lands upright (deepest compression %.2f m)" % cmax)
	# drive
	var x0: float = st.pos.x
	sim.set_drivetrain(true, true)   # the starter on the start's sand: low range
	sim.set_controls(1.0, false, 0.0)
	for i in 300:
		sim.step(1.0 / 60.0)
	st = sim.vehicle_state()
	_check(st.pos.x - x0 > 6.0 and absf(st.angle) < 1.0, "it drives (%.1f m in 5 s)" % (st.pos.x - x0))
	sim.set_drivetrain(false, true)
	sim.queue_free()
	print("SUSPCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	quit(1 if fails.size() > 0 else 0)
