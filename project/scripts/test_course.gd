extends Node2D
## Physics driving test course (dev): a raised, flat-based track of labelled suspension sections (bumps, waves,
## single hits, dips, a drop and a jump), so any rig can be driven over the same ground and its ride compared.
## The surface is a chain of static planks in the sim (Terrain-category, so wheels and the chassis collide with it);
## this node draws the embankment and the section signs. Telemetry per section is gathered while the rig drives it.

var main
var origin := Vector2.ZERO        # world position of the course's start (left end of the start pad, at track level)
var pts := PackedVector2Array()   # the surface, in world metres
var sections: Array = []          # {name, x0, x1} in world x
var planks: Array = []            # sim static ids
var active := false
# telemetry
var _sec := -1
var _rec := {}
var results: Array = []
var _t0 := 0.0
var _prev_vel := Vector2.ZERO
var rest_len := 0.0               # the struts' mount-to-hub length at rest (set when the run starts)

const INK := Color("1a110b")
const EARTH := Color("6b4a32")
const EARTH_DARK := Color("4a3222")
const TOP := Color("8a6a48")

## the course, as [name, length m, shape(u in 0..1, length) -> height m, advised speed km/h]. It is a suspension
## course: every section is something the springs and dampers have to soak up at a steady speed (small and large
## bumps, waves at different lengths, single hits, dips, a drop and a landing) plus one long smooth hill to climb,
## nothing that catches a long frame, so any rig gets across and the ride is what differs.
static func layout() -> Array:
	return [
		["Start pad", 14.0, func(_u, _l): return 0.0, 25.0],
		["Small bumps", 12.0, func(u, l): return _bumps(u * l, [3.0, 6.0, 9.0], 0.2, 1.2), 22.0],
		["Washboard", 12.0, func(u, l): return 0.05 * (1.0 - cos(u * l / 0.9 * TAU)) if u > 0.08 and u < 0.92 else 0.0, 20.0],
		["Short waves", 14.0, func(u, l): return 0.12 * (1.0 - cos(u * l / 2.2 * TAU)) if u > 0.06 and u < 0.94 else 0.0, 18.0],
		["Long waves", 20.0, func(u, l): return 0.22 * (1.0 - cos(u * l / 6.0 * TAU)) if u > 0.05 and u < 0.95 else 0.0, 22.0],
		["Single hit", 12.0, func(u, l): return _bumps(u * l, [6.0], 0.32, 0.9), 18.0],
		["Potholes", 14.0, func(u, l): return -_bumps(u * l, [3.5, 7.0, 10.5], 0.3, 0.8), 14.0],
		["Dip", 14.0, func(u, l): return -_bumps(u * l, [7.0], 0.45, 3.0), 20.0],
		["Rubble", 14.0, func(u, l): return _rubble(u * l) * 0.7 if u > 0.05 and u < 0.95 else 0.0, 12.0],
		["Hill climb", 32.0, func(u, l): return _hill(u * l, 2.4, 12.0, 4.0), 12.0],
		["Drop-off", 16.0, func(u, l): return 0.5 * clampf((u * l - 1.0) / 5.0, 0.0, 1.0) if u * l < 8.0 else 0.0, 16.0],
		["Jump", 18.0, func(u, l): return (u * l - 2.0) / 7.0 * 1.0 if u * l > 2.0 and u * l < 9.0 else 0.0, 26.0],
		["Finish", 18.0, func(_u, _l): return 0.0, 12.0],
	]

## a smooth hill: a rounded climb to `h` over `run` metres (steepest about h/run * 1.57), a flat crest `crest` long and
## the same way down, with no sharp edges to hang a long frame on
static func _hill(x: float, h: float, run: float, crest: float) -> float:
	var up := clampf((x - 1.0) / run, 0.0, 1.0)
	var down := clampf((x - 1.0 - run - crest) / run, 0.0, 1.0)
	return h * 0.5 * (1.0 - cos(up * PI)) - h * 0.5 * (1.0 - cos(down * PI))

static func _bumps(x: float, at: Array, h: float, half_w: float) -> float:
	var y := 0.0
	for c in at:
		var d: float = absf(x - c)
		if d < half_w:
			y = maxf(y, h * 0.5 * (1.0 + cos(d / half_w * PI)))
	return y

static func _ridges(x: float, at: Array, h: float, half_w: float) -> float:
	var y := 0.0
	for c in at:
		var d: float = absf(x - c)
		if d < half_w:
			y = maxf(y, h * (1.0 - d / half_w))
	return y

static func _rubble(x: float) -> float:
	# blocky random rocks, the same every run
	var k := int(floor(x / 0.5))
	var r := RandomNumberGenerator.new()
	r.seed = 9001 + k
	return r.randf_range(0.0, 0.3)

## lay the course with its start at x0, raised clear of the terrain under it
func build(x0: float) -> void:
	clear()
	var lay := layout()
	var total := 0.0
	for s in lay:
		total += s[1]
	var top := -INF
	var xx := x0 - 4.0
	while xx < x0 + total + 6.0:
		top = maxf(top, main.sim.surface_height(xx))
		xx += 1.0
	origin = Vector2(x0, top + 1.6)
	var x := x0
	pts = PackedVector2Array()
	pts.append(Vector2(x0 - 2.0, origin.y))
	for s in lay:
		var l: float = s[1]
		sections.append({"name": s[0], "x0": x, "x1": x + l, "kmh": float(s[3])})
		var n := maxi(1, int(ceil(l / 0.25)))
		var last_y := INF
		for i in n + 1:
			var u := float(i) / n
			var y: float = origin.y + float(s[2].call(u, l))
			if s[0] == "Square step" and absf(y - last_y) > 0.2:
				pts.append(Vector2(x + u * l - 0.01, last_y))   # a true vertical face
			pts.append(Vector2(x + u * l, y))
			last_y = y
		x += l
	# the jump's lip falls away to the landing in one drop; a wall closes off the end
	pts.append(Vector2(x + 0.01, origin.y + 3.0))
	pts.append(Vector2(x + 0.6, origin.y + 3.0))
	pts = _simplify(pts)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var nrm := (b - a).orthogonal().normalized()
		if nrm.y < 0:
			nrm = -nrm
		planks.append(main.sim.add_static_plank(a - nrm * 0.12, b - nrm * 0.12, 0.12))
	active = true
	results = []
	_sec = -1
	queue_redraw()

## drop points that lie on a straight run, so flat stretches are one plank
func _simplify(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size() - 1):
		var a: Vector2 = out[out.size() - 1]
		var b: Vector2 = p[i]
		var c: Vector2 = p[i + 1]
		if absf((b - a).cross(c - a)) > 0.0004 or (c - a).length() > 6.0:
			out.append(b)
	out.append(p[p.size() - 1])
	return out

func clear() -> void:
	for id in planks:
		main.sim.remove_static(id)
	planks = []
	sections = []
	pts = PackedVector2Array()
	active = false
	queue_redraw()

## the advised speed (km/h) at x: the slower of the section the rig is on and the one it is about to enter
func advised_kmh(x: float, look := 5.0) -> float:
	var v := INF
	for s in sections:
		if s.x1 > x and s.x0 < x + look:
			v = minf(v, s.kmh)
	return 15.0 if v == INF else v

func start_x() -> float:
	return origin.x + 4.0

## per section: time to cross, the most the rig pitched, its peak vertical jolt (g), and whether any wheel was lost
func _process(dt: float) -> void:
	if not active or main == null or main.sim == null:
		return
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return
	var x: float = st.com.x
	var k := -1
	for i in sections.size():
		if x >= sections[i].x0 and x < sections[i].x1:
			k = i
	var acc: Vector2 = (st.vel - _prev_vel) / maxf(dt, 1e-4)
	_prev_vel = st.vel
	if k != _sec:
		if _sec >= 0 and not _rec.is_empty():
			_finish_section()
		_sec = k
		_rec = {"name": sections[k].name, "t0": Time.get_ticks_msec(), "pitch": 0.0, "jolt": 0.0, "wheels0": st.wheels.size(), "air": 0.0} if k >= 0 else {}
	if not _rec.is_empty():
		for w in st.wheels:
			_rec.squash = maxf(_rec.get("squash", 0.0), rest_len - (w.mount - w.pos).length()) if rest_len > 0.0 else 0.0
			_rec["rebound"] = maxf(_rec.get("rebound", 0.0), (w.mount - w.pos).length() - rest_len) if rest_len > 0.0 else 0.0
		_rec.pitch = maxf(_rec.pitch, absf(rad_to_deg(st.angle)))
		_rec.jolt = maxf(_rec.jolt, absf(acc.y) / 9.8)
		_rec["wheels1"] = st.wheels.size()

func _finish_section() -> void:
	if _rec.is_empty():
		return
	var r := {"name": _rec.name, "secs": (Time.get_ticks_msec() - int(_rec.t0)) / 1000.0, "pitch": _rec.pitch,
		"jolt": _rec.jolt, "squash": _rec.get("squash", 0.0), "rebound": _rec.get("rebound", 0.0), "wheels_lost": int(_rec.wheels0) - int(_rec.get("wheels1", _rec.wheels0)), "stuck": _rec.get("stuck", false)}
	results.append(r)
	_rec = {}
	print("COURSE %-12s %5.1f s · max pitch %4.1f deg · peak jolt %4.1f g · squash %.2f m · rebound %.2f m%s%s" % [r.name, r.secs, r.pitch, r.jolt, r.squash, r.rebound,
		(" · %d wheel(s) lost" % r.wheels_lost) if r.wheels_lost > 0 else "", " · STUCK" if r.stuck else ""])
	if main.hud != null:
		main.hud.toast("%s: pitch %.0f deg, jolt %.1f g, squash %.2f m, rebound %.2f m" % [r.name, r.pitch, r.jolt, r.squash, r.rebound])

func _draw() -> void:
	if pts.size() < 2:
		return
	# embankment: the track surface filled down to well below the ground
	var bot := origin.y - 40.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		draw_colored_polygon(PackedVector2Array([a, b, Vector2(b.x, bot), Vector2(a.x, bot)]), EARTH)
	FastDraw.polyline(self, pts, TOP, 0.16)
	FastDraw.polyline(self, pts, INK, 0.04)
	# strata lines for depth
	for d in [0.6, 1.4, 2.6]:
		var line := PackedVector2Array()
		for p in pts:
			line.append(Vector2(p.x, minf(p.y, origin.y) - d))
		FastDraw.polyline(self, line, EARTH_DARK, 0.05)
	if _signs == null:
		_signs = Node2D.new()
		_signs.z_index = -1          # behind the rig, so a sign never covers the vehicle driving past it
		_signs.draw.connect(_draw_signs)
		add_child(_signs)
	_signs.queue_redraw()

var _signs: Node2D
## section signs: a post at each start with its name and advised speed
func _draw_signs() -> void:
	var font := ThemeDB.fallback_font
	for s in sections:
		var x: float = s.x0
		_signs.draw_rect(Rect2(x - 0.05, origin.y, 0.1, 2.2), Color("5a3a22"))
		var sign := Rect2(x - 0.1, origin.y + 1.6, 2.6, 0.6)
		_signs.draw_rect(sign, Color("c8b07a"))
		_signs.draw_rect(sign, INK, false, 0.04)
		_signs.draw_set_transform(Vector2(x + 1.2, origin.y + 1.78), 0.0, Vector2(0.02, -0.02))
		_signs.draw_string(font, Vector2(-62, 0), "%s  %d" % [String(s.name).to_upper(), int(s.kmh)], HORIZONTAL_ALIGNMENT_CENTER, 124, 14, INK)
		_signs.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
