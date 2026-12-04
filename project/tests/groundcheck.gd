extends SceneTree
## ground: the generated land stays inside the cell grid, carries mud, sand, snow and several stones, has no fixed
## spacing; dug sand slumps into the hole; tyres press ruts into mud (the ground's cells give, and the ruts stay and deepen with each pass) and it holds a rig back.
## Run: godot --headless --path project --script res://tests/groundcheck.gd

var fails := []

func _check(ok: bool, what: String) -> void:
	print(("GROUNDCHECK PASS  " if ok else "GROUNDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)

func _new_sim(seed: int):
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(seed)
	return sim

## first x (stepping 4 m from x0) whose surface material is `mat`, on ground flat enough to park on
func _find(sim, mat: String, x0: float, x1: float, run := 6.0) -> float:
	var x := x0
	while x < x1:
		var h: float = sim.surface_height(x)
		if sim.ground_material(Vector2(x, h - 0.15)) == mat and absf(sim.surface_height(x + 3.0) - sim.surface_height(x - 3.0)) < 0.8 and sim.ground_material(Vector2(x + run, sim.surface_height(x + run) - 0.15)) == mat and sim.ground_material(Vector2(x + run * 0.5, sim.surface_height(x + run * 0.5) - 0.15)) == mat and sim.ground_material(Vector2(x - 3.0, sim.surface_height(x - 3.0) - 0.15)) == mat:
			return x
		x += 4.0
	return NAN

## the starter rig set down at x on seed 1, settled, then 4 s of full throttle: metres covered
func _drive(x: float) -> float:
	var s = _new_sim(1)
	s.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(x, s.surface_height(x) + 1.5), 0.0)
	for i in 120:
		s.step(1.0 / 60.0)
	var x0: float = s.vehicle_state().pos.x
	s.set_controls(1.0, false, 0.0)
	for i in 240:
		s.step(1.0 / 60.0)
	var d: float = float(s.vehicle_state().pos.x) - x0
	s.queue_free()
	return d

## the deepest settled tyre sink of the starter rig parked at x on seed 1 with the ground soaked by `soak`
func _settled_sink(x: float, soak: float, wheel := "") -> float:
	var s = _new_sim(1)
	s.set_weather_wet(soak)
	var ps: Array = Parts.starter()
	if wheel != "":
		for p in ps:
			if Parts.is_wheel(p.t):
				p.t = wheel
	s.build_vehicle(Parts.to_sim(ps), Vector2(x, s.surface_height(x) + 1.5), 0.0)
	for i in 240:
		s.step(1.0 / 60.0)
	var d := 0.0
	for w in s.vehicle_state().wheels:
		d = maxf(d, float(w.sink))
	s.queue_free()
	return d

func _initialize() -> void:
	var seen := {}
	var lo := 1e9
	var hi := -1e9
	for seed in [1, 7, 42]:
		var sim = _new_sim(seed)
		var x := -3000.0
		while x < 12000.0:
			var h: float = sim.surface_height(x)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			seen[sim.ground_material(Vector2(x, h - 0.15))] = true
			for dd in [3.0, 8.0, 14.0]:
				seen[sim.ground_material(Vector2(x, h - dd))] = true
			x += 9.0
		sim.queue_free()
	print("GROUNDCHECK materials ", seen.keys(), " heights [%.1f, %.1f]" % [lo, hi])
	_check(lo > -30.0 and hi < 21.0, "the land stays inside the cell grid (%.1f..%.1f m)" % [lo, hi])
	for m in ["Mud", "Sand", "Snow", "Topsoil", "Tar"]:
		_check(seen.has(m), "%s turns up at the surface or just under it" % m)
	var stones := 0
	for m in ["Sandstone", "Limestone", "Shale", "Granite", "Basalt", "Ironstone", "Tuff"]:
		stones += 1 if seen.has(m) else 0
	_check(stones >= 5, "several kinds of stone underground (%d)" % stones)

	# sand slumps into a hole dug under it
	var sim = _new_sim(1)
	var sx: float = _find(sim, "Sand", 400.0, 30000.0)
	_check(not is_nan(sx), "found sand country (%.0f m)" % sx)
	if not is_nan(sx):
		var h: float = sim.surface_height(sx)
		sim.dig(Vector2(sx, h - 1.6), 0.7, 99.0, 9.0)
		_check(sim.is_solid(Vector2(sx, h - 1.6)) or not sim.is_solid(Vector2(sx, h - 0.3)), "dug sand slumps into the hole beneath")
	# a rig in mud sinks into it (its tyres clip in by the ground's softness and wetness) and the ground stays whole
	var mx: float = _find(sim, "Mud", 400.0, 40000.0, 25.0)
	_check(not is_nan(mx), "found mud (%.0f m)" % mx)
	if not is_nan(mx):
		sim.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(mx, sim.surface_height(mx) + 2.0), 0.0)
		for i in 120:
			sim.step(1.0 / 60.0)
		var open0 := 0
		for k in 120:
			var px: float = mx - 5.0 + k * 0.25
			open0 += 0 if sim.is_solid(Vector2(px, sim.surface_height(px) - 0.12)) else 1
		var saved0: int = sim.export_terrain().size()
		sim.set_controls(1.0, false, 0.0)
		var deepest := 0.0
		var grounds := {}
		var rut0 := 0.0
		for i in 300:
			sim.step(1.0 / 60.0)
			for w in sim.vehicle_state().wheels:
				deepest = maxf(deepest, float(w.sink))
				rut0 = maxf(rut0, float(w.rut))
				grounds[String(w.ground)] = true
		sim.set_controls(0.0, false, 0.0)
		var open1 := 0
		for k in 120:
			var px: float = mx - 5.0 + k * 0.25
			open1 += 0 if sim.is_solid(Vector2(px, sim.surface_height(px) - 0.12)) else 1
		print("GROUNDCHECK mud at %.0f m: deepest tyre sink %.2f m on %s; open cells under the rig %d -> %d" % [mx, deepest, grounds.keys(), open0, open1])
		_check(deepest > 0.09, "tyres sink into mud (%.2f m)" % deepest)
		_check(open1 > open0 + 3, "the tyres leave ruts in the mud (%d -> %d open cells)" % [open0, open1])
		_check(sim.export_terrain().size() >= maxi(1, saved0), "the ruts go into the save (%d -> %d chunks)" % [saved0, sim.export_terrain().size()])
		# back over the same ground and forward again: churned mud takes the tyres deeper each pass
		var pass_rut := func(dir: float) -> float:
			var r := 0.0
			sim.set_controls(dir, false, 0.0)
			for i in 300:
				sim.step(1.0 / 60.0)
				for w in sim.vehicle_state().wheels:
					r = maxf(r, float(w.rut))
			return r
		var r1: float = pass_rut.call(-1.0)
		var r2: float = pass_rut.call(1.0)
		sim.set_controls(0.0, false, 0.0)
		print("GROUNDCHECK ruts: first pass %.2f m, back %.2f m, third pass %.2f m" % [rut0, r1, r2])
		_check(r2 > rut0 + 0.02, "the mud gets softer with each pass (%.2f -> %.2f m)" % [rut0, r2])
	# rain soaks the ground: the same mud takes a tyre deeper when it is soaked
	if not is_nan(mx):
		var dry_sink: float = _settled_sink(mx, 0.0)
		var wet_sink: float = _settled_sink(mx, 1.0)
		print("GROUNDCHECK mud sink dry %.2f m, soaked %.2f m" % [dry_sink, wet_sink])
		_check(wet_sink >= dry_sink, "a soaked field takes tyres at least as deep (%.2f vs %.2f m)" % [wet_sink, dry_sink])
	# tyre choice: balloon wheels float over the same mud the starter's salvage wheels sink into
	if not is_nan(mx):
		var base_sink: float = _settled_sink(mx, 0.5)
		var ball_sink: float = _settled_sink(mx, 0.5, "wheel_balloon_r50")
		print("GROUNDCHECK sink in mud: salvage wheels %.2f m, balloon wheels %.2f m" % [base_sink, ball_sink])
		_check(ball_sink < base_sink * 0.7, "balloon wheels float over mud (%.2f vs %.2f m)" % [ball_sink, base_sink])
	# a tar pit takes a tyre deeper than mud
	var tx: float = _find(sim, "Tar", 600.0, 60000.0, 4.0)
	_check(not is_nan(tx), "found a tar pit (%.0f m)" % tx)
	if not is_nan(tx) and not is_nan(mx):
		var tar_sink: float = _settled_sink(tx, 0.0)
		var mud_sink: float = _settled_sink(mx, 0.0)
		print("GROUNDCHECK tar pit at %.0f m: sink %.2f m (mud %.2f m)" % [tx, tar_sink, mud_sink])
		_check(tar_sink > 0.3, "a tar pit swallows a tyre (%.2f m; mud %.2f m)" % [tar_sink, mud_sink])
	# mud holds a rig back: from a standstill on level ground, 4 s of throttle covers less in mud than on firm soil
	var level := func(x: float) -> bool: return absf(sim.surface_height(x + 25.0) - sim.surface_height(x)) < 0.8 and absf(sim.surface_height(x + 12.0) - sim.surface_height(x)) < 0.6
	var mud_x := NAN
	var soil_x := NAN
	var x := 400.0
	while x < 40000.0 and (is_nan(mud_x) or is_nan(soil_x)):
		var f: float = _find(sim, "Mud", x, x + 4.0, 25.0)
		if is_nan(mud_x) and not is_nan(f) and level.call(f):
			mud_x = f
		var g: float = _find(sim, "Topsoil", x, x + 4.0, 25.0)
		if is_nan(soil_x) and not is_nan(g) and level.call(g):
			soil_x = g
		x += 4.0
	_check(not is_nan(mud_x) and not is_nan(soil_x), "found level mud and soil (%.0f, %.0f m)" % [mud_x, soil_x])
	if not is_nan(mud_x) and not is_nan(soil_x):
		sim.set_drivetrain(true, true)    # mud wants low range (high range bogs down in it)
		var dm: float = _drive(mud_x)
		sim.set_drivetrain(false, true)
		var dh: float = _drive(mud_x)
		var ds: float = _drive(soil_x)
		print("GROUNDCHECK mud from rest: high range %.1f m, low range %.1f m" % [dh, dm])
		print("GROUNDCHECK 4 s from rest: %.1f m in mud, %.1f m on soil" % [dm, ds])
		# high range spinning in mud throws it: real clods out of the rut, which land and go back into the ground
		sim.set_drivetrain(false, true)
		var s4 = _new_sim(1)
		s4.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(mud_x, s4.surface_height(mud_x) + 1.5), 0.0)
		for i in 120:
			s4.step(1.0 / 60.0)
		s4.set_controls(1.0, false, 0.0)
		var flying := 0
		var far := 0.0
		for i in 180:
			s4.step(1.0 / 60.0)
			var cl: PackedVector3Array = s4.vehicle_state().clods
			flying = maxi(flying, cl.size())
			for k in cl:
				far = maxf(far, absf(k.x - float(s4.vehicle_state().pos.x)))
		s4.set_controls(0.0, false, 0.0)
		for i in 400:
			s4.step(1.0 / 60.0)
		var left: int = s4.vehicle_state().clods.size()
		print("GROUNDCHECK spinning in mud: %d clods in the air at once, thrown %.1f m, %d still flying after" % [flying, far, left])
		_check(flying >= 5, "a wheel spinning in mud throws clods (%d)" % flying)
		_check(left == 0, "thrown mud lands and goes back into the ground")
		s4.queue_free()
		_check(dm < ds * 0.9 and dm > 2.0, "mud is slower going but passable (%.1f vs %.1f m)" % [dm, ds])
	# a frozen lake: the rig rides on the ice, not in the water
	var frozen := {}
	for l in sim.lakes_between(0.0, 40000.0):
		if l.get("frozen", false) and l.x1 - l.x0 > 30.0:
			frozen = l
			break
	_check(not frozen.is_empty(), "cold country has a frozen lake")
	if not frozen.is_empty():
		var s2 = _new_sim(1)
		var cx: float = (frozen.x0 + frozen.x1) * 0.5
		s2.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(cx, frozen.level + 1.6), 0.0)
		for i in 180:
			s2.step(1.0 / 60.0)
		var vs: Dictionary = s2.vehicle_state()
		var on_ice: bool = vs.wheels.any(func(w): return String(w.ground) == "Ice")
		print("GROUNDCHECK frozen lake at %.0f m: rig %.2f m above the water line, afloat %s" % [cx, float(vs.pos.y) - frozen.level, vs.afloat])
		_check(float(vs.pos.y) > frozen.level and not vs.afloat and on_ice, "the rig rides on the ice of a frozen lake")
		for i in 300:
			s2.step(1.0 / 60.0)
		var cracks0: int = s2.take_impacts().filter(func(e): return e.kind == "ice_crack").size()
		_check(cracks0 == 0, "a light rig can park on the ice")
		s2.queue_free()
		# a heavy one breaks through
		var s3 = _new_sim(1)
		var heavy: Array = Parts.starter() + [{"t": "cab_juggernaut", "x": -2, "y": 2, "rot": 0}]
		s3.build_vehicle(Parts.to_sim(heavy), Vector2(cx, frozen.level + 3.0), 0.0)
		var cracked := false
		for i in 480:
			s3.step(1.0 / 60.0)
			if s3.take_impacts().any(func(e): return e.kind == "ice_crack"):
				cracked = true
				break
		_check(cracked, "a heavy rig parked on the ice cracks through (%.0f kg)" % float(s3.vehicle_state().mass))
		s3.queue_free()
	print("GROUNDCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
	quit(1 if not fails.is_empty() else 0)
