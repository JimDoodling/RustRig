class_name TurnAround
## Turning the rig round (the TURN button, or /): stopped and near level, the whole rig is mirrored end for end about
## its own middle, so its front faces the other way, and the sim is told which way that is (set_facing) so the gears
## drive toward the front: a rig turned to face west drives west in its forward gears, not crawling back in reverse.
## Grid parts swap ends and flip their art; welded panels mirror across and turn the other way; logic wiring follows
## the parts it points at. Wheels and their springs, the driveline, cargo and damage all come along as they are.

const MAX_SPEED := 1.5      # m/s: stop first
const MAX_TILT := 25.0      # degrees off level

## why the rig can't turn round now, or "" when it can
static func blocked(main) -> String:
	if main.mode != "drive":
		return "Get in and drive to turn the rig round"
	if main.parts.is_empty():
		return "No rig to turn round"
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return "No rig to turn round"
	if Vector2(st.get("vel", Vector2.ZERO)).length() > MAX_SPEED:
		return "Stop the rig to turn it round"
	if absf(rad_to_deg(float(st.get("angle", 0.0)))) > MAX_TILT:
		return "Get the rig level to turn it round"
	return ""

## mirror the rig and rebuild it where it stands; returns the toast to show
static func run(main) -> String:
	var why := blocked(main)
	if why != "":
		return why
	var st: Dictionary = main.sim.vehicle_state()
	mirror(main)
	main.facing = -main.facing
	main.sim.set_facing(main.facing)
	main.econ.update_stats(main.working_parts())
	var pos: Vector2 = st.pos
	main.sim.build_vehicle(main._sim_parts(), pos + Vector2(0, 0.15), -float(st.get("angle", 0.0)))
	return "Turned round: the rig faces %s now (TURN or / again to face %s)" % ["west" if main.facing < 0.0 else "east", "east" if main.facing < 0.0 else "west"]

## the layout mirrored about its own middle column, in place: main.parts, main.welds and the logic wiring
static func mirror(main) -> void:
	var lo := 1 << 30
	var hi := -(1 << 30)
	for p in main.parts:
		for c in Parts.cells(p):
			lo = mini(lo, c.x)
			hi = maxi(hi, c.x)
	if lo > hi:
		return
	var S: int = lo + hi   # cell c goes to S - c
	var keys := {}         # old logic key -> new
	for i in main.parts.size():
		var p: Dictionary = main.parts[i]
		var old_key: String = "%s@%d,%d" % [p.t, p.x, p.y]
		var r: int = int(p.get("rot", 0)) % 4
		p["rot"] = (4 - r) % 4   # a mirror turns a rotation the other way
		# the footprint keeps its size (a half-turn of rot swaps nothing): its right edge becomes the left
		var w: int = Parts.dims(p).x
		p.x = S - (int(p.x) + w - 1)
		p["flip"] = not bool(p.get("flip", false))
		keys[old_key] = "%s@%d,%d" % [p.t, p.x, p.y]
	for wd in main.welds:
		wd.x = float(S) - float(wd.x)
		wd["a"] = -float(wd.get("a", 0.0))
		wd["flip"] = not bool(wd.get("flip", false))
		for k in ["arm", "shock"]:   # a wheel's suspension mounts (metres)
			if wd.has(k):
				wd[k] = Vector2(float(S) * Parts.PG - Vector2(wd[k]).x, Vector2(wd[k]).y)
	# the tube frame (FrameRig): its points, in metres (cell c sits at c * PG)
	var nodes: Array = main.frame.get("nodes", [])
	for k in nodes.size():
		nodes[k] = Vector2(float(S) * Parts.PG - Vector2(nodes[k]).x, Vector2(nodes[k]).y)
	for r in main.frame.get("drive", []):   # and its driveline
		for k in r.pts.size():
			r.pts[k] = Vector2(float(S) * Parts.PG - Vector2(r.pts[k]).x, Vector2(r.pts[k]).y)
	# logic: anything that names a part by its key follows it to its new place
	if not keys.is_empty():
		for p in main.parts:
			for k in p.keys():
				if k in ["t", "x", "y", "rot", "flip", "hp_left", "layer", "z", "drive"]:
					continue
				p[k] = _remap(p[k], keys)

static func _remap(v, keys: Dictionary):
	if v is String:
		var s: String = v
		for a in keys:
			if s.contains(a):
				s = s.replace(a, keys[a])
		return s
	if v is Array:
		var out := []
		for e in v:
			out.append(_remap(e, keys))
		return out
	if v is Dictionary:
		var d := {}
		for k in v:
			d[_remap(k, keys) if k is String else k] = _remap(v[k], keys)
		return d
	return v
