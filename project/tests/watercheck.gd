extends SceneTree
## water: lakes exist and differ per seed; a starter rig dropped in a lake floats; buoyancy tanks make it ride
## higher; a screw propeller or a paddle wheel moves it across the water faster than its road wheels can paddle.
## Run: godot --headless --path project --script res://tests/watercheck.gd

var fails := []

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _lake(sim) -> Dictionary:
	var best := {}
	for l in sim.lakes_between(0.0, 30000.0):
		if l.x1 - l.x0 > 40.0 and not l.get("frozen", false) and (l.x0 + l.x1) * 0.5 > 3600.0 and (best.is_empty() or l.x0 < best.x0):
			best = l
	return best

## drop `parts` in the middle of the lake, run `secs` at `throttle`; returns [rest height above the water line, distance moved, afloat]
func _float(seed: int, parts: Array, throttle: float, secs: float) -> Array:
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(seed)
	var l := _lake(sim)
	var x: float = l.x0 + (l.x1 - l.x0) * 0.4
	var sp: Array = Parts.to_sim(parts)
	sim.build_vehicle(sp, Vector2(x, l.level + 1.5), 0.0)
	sim.set_controls(0.0, false, 0.0)
	for i in 240:
		sim.step(1.0 / 60.0)
	var x0: float = sim.vehicle_state().pos.x
	sim.set_controls(throttle, false, 0.0)
	var afloat_n := 0
	var steps := int(secs * 60.0)
	for i in steps:
		sim.step(1.0 / 60.0)
		if sim.vehicle_state().afloat:
			afloat_n += 1
	var st: Dictionary = sim.vehicle_state()
	var out := [float(st.pos.y) - float(l.level), float(st.pos.x) - x0, afloat_n > steps / 2, st.get("submerged", 0.0)]
	sim.queue_free()
	return out

func _ballast_run(parts: Array) -> Array:
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1337)
	var l := _lake(sim)
	var x: float = l.x0 + (l.x1 - l.x0) * 0.5
	sim.build_vehicle(Parts.to_sim(parts), Vector2(x, l.level + 1.5), 0.0)
	var out := []
	for b in [0.0, 1.0, 0.0]:
		sim.set_ballast(b)
		for i in 300:
			sim.step(1.0 / 60.0)
		out.append(float(sim.vehicle_state().pos.y) - float(l.level))
	sim.queue_free()
	return out

func _drone_modes() -> Array:
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1337)
	var out := []
	sim.spawn_drone(Vector2(60, sim.surface_height(60) + 5.0))
	sim.set_drone_mode(0)
	for i in 120:
		sim.step(1.0 / 60.0)
	out.append(float(sim.drone_state().pos.y) - sim.surface_height(60))
	sim.spawn_drone(Vector2(60, sim.surface_height(60) + 3.0))
	sim.set_drone_mode(2)
	sim.set_drone_velocity(Vector2(3, 0))
	for i in 180:
		sim.step(1.0 / 60.0)
	var p: Vector2 = sim.drone_state().pos
	out.append(p.y - sim.surface_height(p.x))
	out.append(p.x - 60.0)
	var l := _lake(sim)
	var x: float = (l.x0 + l.x1) * 0.5
	sim.spawn_drone(Vector2(x, l.level - 1.2))
	sim.set_drone_mode(3)
	sim.set_drone_velocity(Vector2.ZERO)
	for i in 180:
		sim.step(1.0 / 60.0)
	out.append(float(l.level) - float(sim.drone_state().pos.y))
	sim.queue_free()
	return out

func _init():
	Catalog.ensure()
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1337)
	var a: Array = sim.lakes_between(0.0, 20000.0)
	_check(a.size() >= 5, "seed 1337 has lakes in the first 20 km (%d)" % a.size())
	_check(a.all(func(l): return absf(l.x0) > 400.0), "no lake near the start")
	var dry := 0
	for l in a:
		var c: float = (l.x0 + l.x1) * 0.5
		if l.get("frozen", false):
			_check(sim.surface_height(c) >= l.level - 0.05 and sim.is_solid(Vector2(c, l.level - 0.3)), "lake at %.0f m is frozen over: ice at the water line" % c)
		else:
			var need: float = 0.5 if l.x1 - l.x0 < 30.0 or absf(c) < 3500.0 else 1.0   # creeks and the early lakes are shallow fords
			_check(sim.surface_height(c) < l.level - need, "%s at %.0f m holds water (bed %.1f below the surface)" % ["creek" if need < 1.0 else "lake", c, l.level - sim.surface_height(c)])
		if sim.water_level(c) != l.level:
			dry += 1
	_check(dry == 0, "water_level matches the lake list")
	_check(sim.water_level(0.0) < -1e8, "no water at the start")
	sim.init_world(4242)
	var b: Array = sim.lakes_between(0.0, 20000.0)
	_check(b.size() >= 3 and (b.size() != a.size() or b[0].x0 != a[0].x0), "another seed puts its lakes elsewhere")
	# flooding: a channel dug from the lake below its surface fills; a pit further off, cut off by rock, stays dry
	sim.init_world(1337)
	var lk: Dictionary = _lake(sim)
	var y: float = lk.level - 0.8
	var x := float(lk.x1) - 3.0
	while x < lk.x1 + 12.0:
		sim.dig(Vector2(x, y), 0.6, 99.0, 9.0)
		x += 0.4
	sim.dig(Vector2(lk.x1 + 30.0, lk.level - 0.8), 0.8, 99.0, 9.0)
	for i in 60:
		sim.step(1.0 / 60.0)
	_check(sim.water_level(lk.x1 + 10.0) == lk.level, "a channel dug out of the lake floods")
	_check(sim.water_level(lk.x1 + 30.0) < -1e8, "a pit cut off from it stays dry")
	sim.queue_free()

	var base: Array = Parts.starter()
	var r0 := _float(1337, base, 0.0, 4.0)
	print("  starter: rides %.2f m above the water line, afloat %s, %.0f%% under" % [r0[0], r0[2], r0[3] * 100.0])
	_check(r0[2], "the starter rig floats")
	var tanks: Array = base.duplicate(true)
	tanks.append({"t": "buoyancy_s_scrap", "x": -2, "y": -1, "rot": 0})
	tanks.append({"t": "buoyancy_s_scrap", "x": 0, "y": -1, "rot": 0})
	var r1 := _float(1337, tanks, 0.0, 4.0)
	print("  with two buoyancy tanks: rides %.2f m above the water line, %.0f%% under" % [r1[0], r1[3] * 100.0])
	_check(r1[2] and r1[0] > r0[0] + 0.1, "buoyancy tanks make it ride higher")
	var heavy: Array = base.duplicate(true)
	for k in 3:
		heavy.append({"t": "block_2x2_scrap", "x": -4 + k * 2, "y": 4, "rot": 0})
	var r2 := _float(1337, heavy, 0.0, 4.0)
	print("  loaded with 1.5 t of scrap blocks: %.2f m from the water line, afloat %s" % [r2[0], r2[2]])
	_check(not r2[2] or r2[0] < -1.0, "a rig loaded with solid blocks sinks")
	# the drive tests use a rebuilt scrap diesel: the starter's clapped-out one is too weak to show the water drives
	for p in tanks:
		if p.t == "diesel_engine_xs_scrap":
			p.t = "diesel_engine_s_scrap"
	var w0 := _float(1337, tanks, 1.0, 6.0)
	var screw: Array = tanks.duplicate(true)
	screw.append({"t": "screw_s_steel", "x": -5, "y": -1, "rot": 0})
	var w1 := _float(1337, screw, 1.0, 6.0)
	var paddle: Array = tanks.duplicate(true)
	paddle.append({"t": "paddle_wheel_s_scrap", "x": -8, "y": -1, "rot": 0})
	var w2 := _float(1337, paddle, 1.0, 6.0)
	print("  6 s at full throttle: wheels only %.1f m, screw %.1f m, paddle wheel %.1f m" % [w0[1], w1[1], w2[1]])
	_check(w0[1] > 1.0, "road wheels paddle a little")
	_check(w1[1] > w0[1] * 2.0 and w1[1] > 10.0, "a screw propeller drives the rig across the water")
	_check(w2[1] > w0[1] * 1.5 and w2[1] > 6.0, "a paddle wheel drives the rig across the water")   # (the real-figured scrap diesel paddles its road wheels less)
	# ballast: alloy floats flood to dive and blow to surface
	var bal: Array = base.duplicate(true)
	bal.append({"t": "buoyancy_s_alloy", "x": -2, "y": -1, "rot": 0})
	bal.append({"t": "buoyancy_s_alloy", "x": 0, "y": -1, "rot": 0})
	var b3 := _ballast_run(bal)
	print("  ballast: blown %.2f m, flooded %.2f m, blown again %.2f m (from the water line)" % [b3[0], b3[1], b3[2]])
	_check(b3[1] < b3[0] - 1.1 and b3[2] > b3[1] + 1.1, "flooding the ballast dives the rig and blowing it brings it back up")
	# drones: walkers fall to the ground and walk, swimmers hover under water, fliers stay up
	var dr := _drone_modes()
	print("  drone: flier %.1f m up, walker %.1f m up moved %.1f m, swimmer %.1f m under the surface" % [dr[0], dr[1], dr[2], dr[3]])
	_check(dr[0] > 3.0 and dr[1] < 0.8 and dr[2] > 3.0 and dr[3] > 0.5 and dr[3] < 2.5, "drone frames fly, walk and swim")
	_check(Parts.def("buoyancy_s_scrap").role == "float" and Parts.def("screw_s_steel").role == "water_drive" and Parts.def("rudder_steel").role == "water_drive", "water parts have roles")
	print("WATERCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
	quit(1 if fails.size() > 0 else 0)
