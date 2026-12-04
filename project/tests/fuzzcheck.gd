extends SceneTree
## fuzzing builds: random rigs grown part by part from random catalog parts (kept only where the build rules allow
## them) are dropped on the ground and run for 4 s; none may explode (non-finite or runaway position and speed).
## Run: godot --headless --path project --script res://tests/fuzzcheck.gd
var fails := []

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _init():
	Catalog.ensure()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201
	var pool: Array = Catalog.parts.keys().filter(func(t): return Parts.has_role(t) and Parts.def(t).w <= 4 and Parts.def(t).h <= 4 and Parts.def(t).role != "cockpit")
	pool.sort()
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1337)
	var bad := 0
	var sizes := []
	var roles := {}
	for n in 25:
		var ps: Array = Parts.starter()
		for p in ps:
			p["hp_left"] = Parts.def(p.t).hp
		for tries in 70:
			var t: String = pool[rng.randi() % pool.size()]
			var host: Dictionary = ps[rng.randi() % ps.size()]
			var hc: Array = Parts.cells(host)
			var c: Vector2i = hc[rng.randi() % hc.size()]
			var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			var dv: Vector2i = dirs[rng.randi() % 4]
			var d := Parts.def(t)
			var q := {"t": t, "x": c.x + dv.x * (1 if dv.x > 0 else d.w), "y": c.y + dv.y * (1 if dv.y > 0 else d.h), "rot": rng.randi() % 4 if not Parts.is_wheel(t) else 0, "hp_left": d.hp}
			var occ := Parts.occupancy(ps)
			if Parts.cells(q).any(func(cc): return occ.has(cc)):
				continue
			ps.append(q)
			if not Parts.connected_ok(ps):
				ps.pop_back()
			else:
				roles[d.role] = true
		sizes.append(ps.size())
		var x := 60.0 + n * 40.0
		sim.build_vehicle(Parts.to_sim(ps), Vector2(x, sim.surface_height(x) + 5.0), 0.0)
		sim.set_controls(1.0 if n % 2 == 0 else -1.0, false, 0.0)
		sim.set_actuators(n % 3 == 0, n % 4 == 0)
		var ok := true
		for i in 240:
			sim.step(1.0 / 60.0)
			var st: Dictionary = sim.vehicle_state()
			var p: Vector2 = st.pos
			var v: Vector2 = st.vel
			if not (is_finite(p.x) and is_finite(p.y) and is_finite(v.x) and is_finite(v.y)) or v.length() > 150.0 or absf(p.x - x) > 400.0:
				ok = false
				print("  rig %d (%d parts) blew up at step %d: pos %s vel %s" % [n, ps.size(), i, p, v])
				break
		if not ok:
			bad += 1
	print("  rig sizes %s, roles used %d" % [str(sizes), roles.size()])
	_check(sizes.max() >= 20, "fuzzing grows big rigs (up to %d parts)" % sizes.max())
	_check(bad == 0, "no random rig blows up (%d of 25 did)" % bad)
	sim.queue_free()
	print("FUZZCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	quit(1 if fails.size() > 0 else 0)
