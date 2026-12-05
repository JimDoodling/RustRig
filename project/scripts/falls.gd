class_name Falls
extends Node2D
## Waterfalls (and lava falls): sights along the road, only where the land really drops. The ground is scanned once
## per 100 m slot as the camera nears it, for ledges at least MIN_DROP high over 1.5 m; a ledge in water country
## gets a stream along its top that pours off the lip in an arc into a plunge pool, with mist rising at the foot;
## a ledge in volcanic country pours lava instead, glowing, with smoke. Dry country's ledges stay dry.
## Drawn just behind the rig (main adds it under the vehicle view).

var main
const SLOT := 100.0
const MIN_DROP := 2.0
const WET := ["mountains", "forest", "jungle", "grassland", "tundra", "ocean_shelf", "highway", "town", "ruins"]
var _slots := {}   # slot -> Array of {x lip, dir (+1 pours east), top, bottom, lava}
var _t := 0.0

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

## the falls in 100 m slot s (scanned once)
func falls_in(s: int) -> Array:
	if _slots.has(s):
		return _slots[s]
	var out := []
	var last := -1e9
	var x: float = float(s) * SLOT
	while x < float(s + 1) * SLOT:
		for dir in [1.0, -1.0]:
			var a: float = main.sim.surface_height(x)
			var b: float = main.sim.surface_height(x + dir * 1.5)
			if a - b >= MIN_DROP and x - last > 25.0 and _has_source(x, a, -dir):
				var bi: String = main.sim.biome_at(x)
				var lava: bool = bi == "volcanic"
				if lava or WET.has(bi):
					# the foot: where the ground stops falling
					var fx: float = x + dir * 1.5
					var bot: float = b
					for k in 6:
						var nb: float = main.sim.surface_height(fx + dir * 0.5)
						if nb < bot - 0.05:
							bot = nb
							fx += dir * 0.5
					out.append({"x": x, "dir": dir, "top": a, "bottom": bot, "foot": fx, "lava": lava})
					last = x
		x += 1.0
	_slots[s] = out
	return out

## water needs somewhere to come from: the land behind the lip runs back level or rising for a few metres (a shelf
## or a valley), not a lone spike or knife-edge ridge that falls away on both sides
func _has_source(x: float, top: float, up: float) -> bool:
	for k in range(1, 9):
		if main.sim.surface_height(x + up * float(k) * 0.5) < top - 0.4:
			return false
	return true

## every fall within r of x (tests, the map)
func falls_near(x: float, r: float) -> Array:
	var out := []
	for s in range(int(floor((x - r) / SLOT)), int(floor((x + r) / SLOT)) + 1):
		for fl in falls_in(s):
			if absf(float(fl.x) - x) <= r:
				out.append(fl)
	return out

func _draw() -> void:
	if main == null or main.camera == null or main.sim == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 12.0
	for fl in falls_near(cam.x, half):
		_draw_fall(fl)

func _draw_fall(fl: Dictionary) -> void:
	var lava: bool = fl.lava
	var dir: float = fl.dir
	var lip := Vector2(float(fl.x), float(fl.top))
	var foot := Vector2(float(fl.foot), float(fl.bottom))
	var drop: float = lip.y - foot.y
	var deep := Color(0.95, 0.35, 0.05) if lava else Color(0.42, 0.62, 0.78)
	var light := Color(1.0, 0.85, 0.35) if lava else Color(0.85, 0.94, 1.0)
	# the stream along the top, running to the lip
	var up: float = -dir
	# (only as far back as the ground stays level or falls toward the lip: water doesn't run uphill)
	var pts := PackedVector2Array()
	var run := 0.0
	var prev: float = lip.y
	for k in 13:
		var sx: float = lip.x + up * float(k) * 0.6
		var g: float = main.sim.surface_height(sx)
		if g < prev - 0.15:
			break   # the ground dips back down: the stream comes from no higher than this
		pts.append(Vector2(sx, g + 0.08))
		run = float(k) * 0.6
		prev = maxf(prev, g)
	if pts.size() >= 2:
		FastDraw.polyline(self, pts, Color(deep, 0.85), 0.16)
	for k in 6:
		var u: float = fmod(_t * 0.8 + float(k) / 6.0, 1.0)
		var sx2: float = lip.x + up * (1.0 - u) * run
		draw_line(Vector2(sx2, main.sim.surface_height(sx2) + 0.1), Vector2(sx2 - up * 0.35, main.sim.surface_height(sx2) + 0.1), Color(light, 0.7), 0.05)
	# the fall: water leaves the lip and falls freely, but never through the ground: where the face slopes it runs
	# down it instead, until it reaches a hollow. Streaked as it goes
	var path: Array = _path(lip, dir)
	if path.size() < 2:
		return
	var w0 := 0.42 if lava else 0.5
	var poly := PackedVector2Array()
	var back := PackedVector2Array()
	for k in path.size():
		var c: Vector2 = path[k][0]
		var w: float = w0 * (0.8 + 0.6 * float(k) / float(path.size()))
		if path[k][1]:
			w *= 0.75   # running down the face: a thinner sheet against the rock
		var tan_v: Vector2 = (Vector2(path[mini(k + 1, path.size() - 1)][0]) - Vector2(path[maxi(k - 1, 0)][0])).normalized()
		var n := Vector2(-tan_v.y, tan_v.x) * w * 0.5
		poly.append(c + n)
		back.append(c - n)
	back.reverse()
	poly.append_array(back)
	if poly.size() >= 3:
		draw_colored_polygon(poly, Color(deep, 0.72 if not lava else 0.9))
	for k in 16:
		var u2: float = fmod(_t * (0.9 if not lava else 0.35) + float(k) * 0.137, 1.0)
		var at: float = u2 * float(path.size() - 1)
		var i0: int = int(at)
		var i1: int = mini(i0 + 1, path.size() - 1)
		var c2: Vector2 = Vector2(path[i0][0]).lerp(Vector2(path[i1][0]), at - float(i0))
		var tv: Vector2 = (Vector2(path[i1][0]) - Vector2(path[i0][0])).normalized()
		var off: Vector2 = Vector2(-tv.y, tv.x) * (fmod(float(k) * 0.61, 1.0) - 0.5) * w0 * 0.8
		draw_line(c2 + off, c2 + off - tv * 0.35, Color(light, 0.75 * (1.0 - u2 * 0.4)), 0.05)
	# where it comes to rest: a pool filling the hollow (shaped by the ground, only where there is a hollow), else just
	# a splash
	var land: Vector2 = path[-1][0]
	var level: float = land.y + 0.22
	var l0: float = land.x
	var l1: float = land.x
	while l0 > land.x - 6.0 and main.sim.surface_height(l0 - 0.2) < level:
		l0 -= 0.2
	while l1 < land.x + 6.0 and main.sim.surface_height(l1 + 0.2) < level:
		l1 += 0.2
	var pool_ok: bool = l1 - l0 >= 0.8 and main.sim.surface_height(l0 - 0.2) >= level and main.sim.surface_height(l1 + 0.2) >= level
	if pool_ok:
		var pp := PackedVector2Array([Vector2(l0, level)])
		var sx: float = l0
		while sx <= l1:
			pp.append(Vector2(sx, minf(main.sim.surface_height(sx), level)))
			sx += 0.2
		pp.append(Vector2(l1, level))
		draw_colored_polygon(pp, Color(deep.darkened(0.25), 0.85))
		draw_line(Vector2(l0, level), Vector2(l1, level), Color(light, 0.5), 0.04)
	for k in 6:
		var a: float = _t * 4.0 + float(k) * 1.05
		draw_circle(land + Vector2(cos(a) * 0.35, 0.1 + absf(sin(a)) * 0.2), 0.09, Color(light, 0.55))
	# a little mist (smoke off lava), kept low and pale
	for k in 6:
		var u3: float = fmod(_t * 0.25 + float(k) / 6.0, 1.0)
		var mx: float = land.x + sin(_t * 0.7 + float(k) * 1.3) * (0.3 + u3 * 0.8)
		var col := Color(0.35, 0.3, 0.28, 0.22 * (1.0 - u3)) if lava else Color(0.95, 0.97, 1.0, 0.1 * (1.0 - u3))
		draw_circle(Vector2(mx, land.y + 0.25 + u3 * minf(drop * 0.5, 2.5)), 0.25 + u3 * 0.5, col)
	if lava:
		draw_circle(land + Vector2(0, 0.2), 1.0, Color(1.0, 0.4, 0.1, 0.12 + 0.05 * sin(_t * 3.0)))

## the water's way down from the lip: [point, on the ground] steps. It falls under gravity off the lip; meeting the
## ground it runs down along it; it stops in a hollow (the ground rises ahead) or after 30 m
func _path(lip: Vector2, dir: float) -> Array:
	var out: Array = [[lip + Vector2(0, 0.06), false]]
	var p := lip + Vector2(dir * 0.1, 0.06)
	var v := Vector2(dir * 1.4, 0.0)
	var dt := 0.04
	var on := false
	var travelled := 0.0
	for k in 400:
		var np: Vector2 = p + v * dt
		var g: float = main.sim.surface_height(np.x)
		if np.y <= g + 0.06:
			# on the ground: run downhill along it, or stop where it rises ahead (a hollow)
			var ahead: float = main.sim.surface_height(np.x + dir * 0.3)
			if on and ahead > g + 0.02:
				break
			np.y = g + 0.06
			v = Vector2(dir * maxf(1.2, absf(v.x)), 0.0)
			on = true
		else:
			v.y -= 9.8 * dt
			on = false
		travelled += np.distance_to(p)
		p = np
		if k % 2 == 0 or not on:
			out.append([p, on])
		if travelled > 30.0:
			break
	out.append([p, on])
	return out
