class_name Foreground
extends Node2D
## The foreground: things nearer the camera than the road, drawn over the world and under the HUD. Everything here is
## pinned to a place in the world and drawn through the same camera as the world (its smoothing, zoom and vertical
## moves included), so nothing slides or floats with the camera:
## - roadside trees (the painted foreground trees) stand in the world itself, on the ground by the road, in two rows:
##   one behind the rig (the far verge) and one in front of it (the near verge, in shade, faded wherever it would
##   hide the rig). They are world things like the props, so they move exactly with the road (main adds both nodes
##   to the world, either side of the rig);
## - atmospherics, by land and time of day: dust and grit blowing over dry country, seed fluff and drifting leaves in
##   green country, fireflies after dusk, light shafts through the canopy by day in the woods, and low ground mist
##   in wet country at dawn, dusk and night. The heat shimmer over hot country is the sky's (SkyView), since it
##   bends the distant land only.
## Settings > Visual detail: Flat turns it off. Grass and reeds along the ground line (in front of the rig's wheels)
## draw in the world from the `tufts` node.

var main
const NEAR := 1.3            # near-plane scale against the world (about the screen's centre)
const TREE_CELL := 34.0      # metres between near-verge tree slots
const BACK_CELL := 21.0      # metres between far-verge tree slots
var _t := 0.0
var _wind_x := 0.0
## 0..1: how far the near-verge trees over the rig have faded. They only fade when the rig stops or creeps (under
## REVEAL_SPEED) behind one; at driving speed they stay solid and the rig passes behind them
var _reveal := 0.0
const REVEAL_SPEED := 1.5   # m/s (about 5 km/h)
const REVEAL_RATE := 2.0    # per second, in and out

## how each land dresses the foreground: [near trees?, motes by day ("dust", "fluff", "ash", "snow" or ""),
## leaves?, light shafts?, ground mist?]
const LOOK := {
	"grassland": [true, "fluff", true, false, true], "forest": [true, "fluff", true, true, true],
	"jungle": [true, "fluff", true, true, true], "tundra": [false, "snow", false, false, true],
	"mountains": [true, "", false, false, true], "desert": [false, "dust", false, false, false],
	"salt_flats": [false, "dust", false, false, false], "volcanic": [false, "ash", false, false, false],
	"wreck_fields": [false, "dust", false, false, false], "ocean_shelf": [false, "", false, false, true],
	"deep_crust": [false, "dust", false, false, false],
	"highway": [true, "dust", true, false, false], "town": [true, "fluff", true, false, true], "ruins": [true, "dust", true, true, true],
}

## grass and reeds growing along the ground line, drawn in the world in front of the rig (main adds it to the world)
var tufts := Node2D.new()
## the roadside trees, in the world: behind the rig (main puts it under the rig) and in front of it
var trees_back := Node2D.new()
var trees_front := Node2D.new()

func _ready() -> void:
	tufts.z_as_relative = false
	tufts.z_index = 44
	tufts.draw.connect(_draw_tufts)
	trees_front.z_as_relative = false
	trees_front.z_index = 42
	trees_front.draw.connect(_draw_trees.bind(true))
	trees_back.draw.connect(_draw_trees.bind(false))

func _process(dt: float) -> void:
	_t += dt
	var slow := true
	if main != null and main.sim != null:
		var st: Dictionary = main.sim.vehicle_state()
		if not st.is_empty() and main.mode != "foot":
			slow = absf(Vector2(st.get("vel", Vector2.ZERO)).x) < REVEAL_SPEED
	_reveal = move_toward(_reveal, 1.0 if slow else 0.0, dt * REVEAL_RATE)
	_wind_x += dt * (0.6 + _wind() * 2.2)   # how far the air has carried the motes and leaves (m)
	queue_redraw()
	tufts.queue_redraw()
	trees_back.queue_redraw()
	trees_front.queue_redraw()

const TUFT_LANDS := ["grassland", "forest", "jungle", "ocean_shelf", "highway", "town", "ruins"]
const TUFT_GROUND := ["Topsoil", "Dirt", "Clay", "Mud", "Snow"]
func _draw_tufts() -> void:
	if main == null or main.camera == null or main.sky == null or not main.sky.detail or main.sim == null:
		return
	var biome: String = String(main.sky.biome)
	if not biome in TUFT_LANDS:
		return
	var dk: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 2.0
	# only generated art (art/world/fg clumps): grass, reeds and ferns in clumps along the ground line, in front of
	# the rig, with bare patches between
	var step := 0.45
	var k0: int = int(floor((cam.x - half) / step))
	for k in range(k0, k0 + int(half * 2.0 / step)):
		var r1: float = _hash(k, 41)
		var clump: float = 0.5 + 0.5 * sin(float(k) * 0.07 + _hash(k / 30, 43) * 6.0)
		if r1 > 0.25 + 0.65 * clump:
			continue
		var x: float = float(k) * step + (_hash(k, 44) - 0.5) * step
		var g: float = main.sim.surface_height(x)
		if main.sim.water_level(x) > g:
			continue
		if main.events != null and main.events.burned(x):
			continue   # a wildfire went through: ash, no grass
		if main.sim.rut_at(x) > 0.03:
			continue   # flattened by a tyre: it lies in the rut
		if not String(main.sim.ground_material(Vector2(x, g - 0.15))) in TUFT_GROUND:
			continue
		var r2: float = _hash(k, 42)
		var ct: Texture2D = WorldArt.tex("fg", "fgclump_%d" % (int(r2 * 8.0) % 8))
		if ct == null:
			continue
		var chh: float = 0.5 + 0.7 * r1 * clump
		var cw: float = chh * ct.get_width() / ct.get_height()
		var tc := Color(0.66, 0.7, 0.66).lerp(Color(0.18, 0.18, 0.24), dk * 0.7)
		var fl: float = -1.0 if r1 < 0.5 else 1.0
		tufts.draw_set_transform(Vector2(x, g - 0.12), 0.0, Vector2(fl, 1.0))
		tufts.draw_texture_rect(ct, Rect2(-cw * 0.5, 0.0, cw, -chh), false, tc)
		tufts.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _hash(i: int, s: int) -> float:
	var v: float = sin(float(i) * 127.1 + float(s) * 311.7) * 43758.5453
	return v - floorf(v)

func _wind() -> float:
	return float(main.events.wind) if main != null and main.get("events") != null else 0.0

## a world point (metres) on the near plane, in screen pixels: through the world's own camera, then spread out from
## the screen's centre by NEAR
func near_screen(w: Vector2, k := NEAR) -> Vector2:
	var c: Vector2 = get_viewport_rect().size * 0.5
	return c + (main.world_to_screen(w) - c) * k

## pixels per metre on a plane `k` times nearer than the world
func near_ppm(k := NEAR) -> float:
	return main.PPM * main.camera.zoom.x * k

## the world x range (metres) a plane `k` shows, with `pad` metres spare each side
func _span(k: float, pad: float) -> Vector2:
	var size: Vector2 = get_viewport_rect().size
	var half: float = size.x * 0.5 / near_ppm(k)
	var cx: float = _centre_m().x
	return Vector2(cx - half - pad, cx + half + pad)

## the world point (metres) at the screen's centre
func _centre_m() -> Vector2:
	var size: Vector2 = get_viewport_rect().size
	var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var p: Vector2 = inv * (size * 0.5)
	return Vector2(p.x / main.PPM, -p.y / main.PPM)

var dkn := 0.0
func _draw() -> void:
	if main == null or main.camera == null or main.sky == null or not main.sky.detail or main.sim == null:
		return
	var biome: String = String(main.sky.biome)
	var look: Array = LOOK.get(biome, [false, "", false, false, false])
	dkn = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	if look[4]:
		_mist(biome)
	if look[3] and dkn < 0.5:
		_shafts()
	if look[2]:
		_leaves(biome)
	_motes(String(look[1]), biome)

## the roadside trees and boulders: a seeded scatter of world slots along the road. A slot on ground trees grow in
## (not water, rock or burned land) in a land with trees takes a tree; a slot on bare or rocky ground takes a boulder
## now and then instead. `front`: the near verge, kept in shade and faded where it would cover a stopped rig; else
## the far verge, behind the rig, in the land's own light. Both are winch anchors (anchor_at)
const TREE_GROUND := ["Topsoil", "Dirt", "Clay", "Mud", "Snow", "Gravel"]
const ROCK_N := 8   # art/world/fg/fgrock_0..7

## the verge's pieces between x0 and x1 (m): [{x, g (ground y), name, h, w (m), flip, rock}], the same each time
func slots(front: bool, x0: float, x1: float) -> Array:
	var out := []
	if main == null or main.sim == null or main.sky == null:
		return out
	var look: Array = LOOK.get(String(main.sky.biome), [false])
	var cell: float = TREE_CELL if front else BACK_CELL
	var salt: int = 0 if front else 20
	for i in range(int(floor(x0 / cell)), int(floor(x1 / cell)) + 1):
		var keep: float = _hash(i, 3 + salt)
		if keep > (0.5 if front else 0.62):
			continue
		var x: float = (float(i) + 0.15 + 0.7 * _hash(i, 6 + salt)) * cell
		var g: float = main.sim.surface_height(x)
		if main.sim.water_level(x) > g:
			continue
		if main.events != null and main.events.burned(x) and look[0]:
			continue
		var gm := String(main.sim.ground_material(Vector2(x, g - 0.15)))
		var flip: bool = _hash(i, 7 + salt) < 0.5
		if look[0] and gm in TREE_GROUND:
			var name := "fgtree_%d" % (int(_hash(i, 4 + salt) * 4.0) % 4)
			var tex: Texture2D = WorldArt.tex("fg", name)
			if tex == null:
				continue
			var hm: float = (9.5 + 3.5 * _hash(i, 5 + salt)) if front else (7.0 + 4.0 * _hash(i, 5 + salt))
			out.append({"x": x, "g": g, "name": name, "h": hm, "w": hm * tex.get_width() / tex.get_height(), "flip": flip, "rock": false})
		elif gm != "Mud" and gm != "Ice" and keep < (0.3 if front else 0.38):
			# a boulder by the road: bare rock, sand, gravel, snow, or any ground in a treeless land
			var name := "fgrock_%d" % (int(_hash(i, 4 + salt) * ROCK_N) % ROCK_N)
			var tex: Texture2D = WorldArt.tex("fg", name)
			if tex == null:
				continue
			var hm: float = (1.5 + 1.3 * _hash(i, 5 + salt)) if front else (1.1 + 1.0 * _hash(i, 5 + salt))
			out.append({"x": x, "g": g, "name": name, "h": hm, "w": hm * tex.get_width() / tex.get_height(), "flip": flip, "rock": true})
	return out

## a winch anchor at world point p: a roadside tree's trunk (low on it, where a strap goes round) or a boulder's
## body, on either verge. Returns what it is ("tree", "boulder") or ""
func anchor_at(p: Vector2) -> String:
	if main == null or main.sky == null or not main.sky.detail:
		return ""
	for front in [true, false]:
		for s in slots(front, p.x - 8.0, p.x + 8.0):
			var foot: float = float(s.g) - (0.9 if front else 0.25)
			if s.rock:
				# the boulder's outline, roughly: an ellipse on its foot, a little inside the painted edge
				var c := Vector2(float(s.x), foot + float(s.h) * 0.45)
				var d := Vector2((p.x - c.x) / (float(s.w) * 0.45), (p.y - c.y) / (float(s.h) * 0.5))
				if d.length() <= 1.0:
					return "boulder"
			elif absf(p.x - float(s.x)) <= maxf(0.3, float(s.w) * 0.06) and p.y >= float(s.g) - 0.3 and p.y <= foot + float(s.h) * 0.45:
				return "tree"
	return ""

func _draw_trees(front: bool) -> void:
	var ci: Node2D = trees_front if front else trees_back
	if main == null or main.camera == null or main.sky == null or not main.sky.detail or main.sim == null:
		return
	var cell: float = TREE_CELL if front else BACK_CELL
	var sp: Vector2 = _span(1.0, cell)
	var rig_x: float = 1e9
	var st: Dictionary = main.sim.vehicle_state()
	if not st.is_empty():
		rig_x = Vector2(st.pos).x
	elif main.mode == "foot" and not main.sim.player_state().is_empty():
		rig_x = Vector2(main.sim.player_state().pos).x
	for s in slots(front, sp.x, sp.y):
		var x: float = s.x
		var w: float = s.w
		var c := Color.WHITE
		if front:
			# fades out where it would hide the rig (by the gap between it and the rig, in its widths), but only
			# once the rig has stopped or slowed to a crawl behind it: driving past, it stays solid
			var gap: float = absf(x - rig_x) / maxf(1.0, w)
			c = Color(0.5, 0.52, 0.56).lerp(Color(0.13, 0.13, 0.18), dkn)
			if s.rock:
				c = Color(0.62, 0.62, 0.64).lerp(Color(0.15, 0.15, 0.2), dkn)   # low: less shade than a tree's crown
			c.a = lerpf(1.0, smoothstep(0.28, 0.75, gap), smoothstep(0.0, 1.0, _reveal))
			if c.a <= 0.02:
				continue
		else:
			c = Color(0.86, 0.86, 0.88).lerp(Color(0.3, 0.3, 0.38), dkn)
		# the foot sinks into the verge: deeper on the near side, whose ground lies lower than the road's
		WorldArt.draw(ci, "fg", String(s.name), Vector2(x, float(s.g) - (0.9 if front else 0.25)), float(s.h), bool(s.flip), c)

## small things in the air, each pinned to a spot in the world that the wind carries along (they wrap round a box
## about the view, out of sight); drawn on a plane just in front of the road
func _air_spot(k: int, salt: int, box: float, kplane: float, drift: float, lo: float, hi: float) -> Vector2:
	var cx: float = _centre_m().x
	var x: float = fposmod(_hash(k, salt) * box + _wind_x * drift - (cx - box * 0.5), box) + cx - box * 0.5
	var g: float = main.sim.surface_height(x)
	var y: float = g + lo + (hi - lo) * _hash(k, salt + 1) + sin(_t * (0.4 + _hash(k, salt + 2)) + k) * 0.35
	return near_screen(Vector2(x, y), kplane)

func _motes(kind: String, biome: String) -> void:
	var box: float = 2.0 * get_viewport_rect().size.x / near_ppm(1.1) + 8.0
	var green: bool = biome in ["grassland", "forest", "jungle", "ocean_shelf", "town", "ruins", "highway"]
	if green and dkn > 0.35:
		# fireflies: blinking, wandering about their spot
		var a: float = clampf((dkn - 0.35) / 0.3, 0.0, 1.0)
		for k in 34:
			var p: Vector2 = _air_spot(k, 21, box, 1.08, 0.08, 0.4, 3.5) + Vector2(sin(_t * 0.5 + k) * 14.0, 0)
			var blink: float = 0.5 + 0.5 * sin(_t * (1.5 + _hash(k, 23) * 2.0) + k)
			FastDraw.circle(self, p, 2.2, Color(1.0, 0.92, 0.45, a * blink * 0.9))
			FastDraw.circle(self, p, 6.0, Color(1.0, 0.85, 0.3, a * blink * 0.18))
		return
	match kind:
		"dust":
			# grit blowing low over the ground, quicker when the wind is up
			for k in 46:
				var p: Vector2 = _air_spot(k, 31, box, 1.1, 1.0 + _hash(k, 34), 0.1, 2.4)
				# sizes and strengths vary a lot, and each grain is soft, so they read as blown dust, not dead pixels
				var r: float = 0.7 + 2.6 * _hash(k, 35) * _hash(k, 37)
				var al: float = (0.1 + 0.22 * _hash(k, 36)) * (1.0 - dkn * 0.7) * (0.6 + 0.4 * sin(_t * 0.9 + k))
				FastDraw.circle(self, p, r * 2.6, Color(1.0, 0.9, 0.72, al * 0.22))
				FastDraw.circle(self, p, r, Color(1.0, 0.9, 0.72, al))
		"ash":
			for k in 40:
				var p: Vector2 = _air_spot(k, 61, box, 1.1, 0.5, 0.5, 8.0)
				p.y += fposmod(_t * 9.0 + _hash(k, 64) * 300.0, 300.0) - 150.0   # settling slowly
				draw_rect(Rect2(p, Vector2(2.2, 1.6)), Color(0.28, 0.25, 0.24, 0.55))
		"fluff":
			if dkn < 0.4:
				for k in 26:
					var p: Vector2 = _air_spot(k, 71, box, 1.08, 0.5, 0.8, 5.0)
					FastDraw.circle(self, p, 1.6, Color(1.0, 1.0, 0.94, 0.55 * (1.0 - dkn)))
					FastDraw.circle(self, p, 3.6, Color(1.0, 1.0, 0.94, 0.12 * (1.0 - dkn)))
		"snow":
			for k in 60:
				var p: Vector2 = _air_spot(k, 81, box, 1.1, 0.7, 0.0, 9.0)
				p.y += fposmod(_t * 26.0 + _hash(k, 84) * 400.0, 400.0) - 200.0
				FastDraw.circle(self, p, 1.3 + _hash(k, 85), Color(0.96, 0.97, 1.0, 0.7))

## leaves drifting down and along on the wind, turning as they go
func _leaves(biome: String) -> void:
	var box: float = 2.0 * get_viewport_rect().size.x / near_ppm(1.15) + 8.0
	var n: int = 22 if biome in ["forest", "jungle"] else 9
	var autumn: bool = biome in ["forest", "town", "ruins"]
	for k in n:
		var p: Vector2 = _air_spot(k, 91, box, 1.15, 1.3, 1.0, 9.0)
		var fall: float = fposmod(_t * (22.0 + 14.0 * _hash(k, 94)) + _hash(k, 95) * 520.0, 520.0) - 260.0
		p.y += fall
		p.x += sin(_t * 1.7 + k * 2.1) * 16.0
		var ang: float = _t * (1.5 + 2.0 * _hash(k, 96)) + k
		var col: Color = Color(0.36, 0.48, 0.2) if not autumn or _hash(k, 97) < 0.4 else Color(0.72, 0.46, 0.16).lerp(Color(0.6, 0.22, 0.1), _hash(k, 98))
		col = col.lerp(Color(0.1, 0.1, 0.14), dkn * 0.7)
		var s: float = 4.0 + 3.0 * _hash(k, 99)
		var flip: float = cos(ang * 1.3)          # the leaf turning edge-on as it tumbles
		var u := Vector2(cos(ang), sin(ang)) * s
		var v := Vector2(-sin(ang), cos(ang)) * s * 0.45 * flip
		if absf(flip) < 0.08:
			draw_line(p - u, p + u, col, 1.2)      # edge-on: a sliver
		else:
			var cs := PackedColorArray([col, col, col])
			draw_primitive(PackedVector2Array([p - u, p + v, p + u]), cs, PackedVector2Array())
			draw_primitive(PackedVector2Array([p - u, p + u, p - v]), cs, PackedVector2Array())

## shafts of light slanting down through the canopy by day, pinned to world spots and breathing slowly
func _shafts() -> void:
	var sp: Vector2 = _span(1.0, 20.0)
	var ppm: float = near_ppm(1.0)
	var day: float = 1.0 - clampf(dkn * 2.0, 0.0, 1.0)
	for i in range(int(floor(sp.x / 23.0)), int(floor(sp.y / 23.0)) + 1):
		if _hash(i, 101) > 0.5:
			continue
		var x: float = (float(i) + _hash(i, 102)) * 23.0
		var g: float = main.sim.surface_height(x)
		var top: Vector2 = near_screen(Vector2(x, g + 16.0), 1.0)
		var foot: Vector2 = near_screen(Vector2(x - 5.0, g), 1.0)
		var w: float = (1.2 + 2.2 * _hash(i, 103)) * ppm
		var a: float = (0.045 + 0.035 * sin(_t * 0.3 + i)) * day
		# soft on every side: brightest down its middle, clear at both edges, fading out before the ground
		var lit := Color(1, 0.95, 0.75, a)
		var clear := Color(1, 0.95, 0.75, 0)
		var tm: Vector2 = top + Vector2(w * 0.5, 0)
		var fm: Vector2 = foot + Vector2(w * 0.8, 0)
		var mid_t: Vector2 = tm.lerp(fm, 0.25)
		for side in [0.0, 1.0]:
			var te: Vector2 = top + Vector2(w * side, 0)
			var fe: Vector2 = foot + Vector2(w * 1.6 * side, 0)
			draw_polygon(PackedVector2Array([te, tm, mid_t, te.lerp(fe, 0.25)]), PackedColorArray([clear, clear, lit, clear]))
			draw_polygon(PackedVector2Array([te.lerp(fe, 0.25), mid_t, fm, fe]), PackedColorArray([clear, lit, clear, clear]))

## low mist lying along the ground in wet country, thickest at dawn, dusk and night and after rain: soft banks pinned
## to world spots, drifting slowly with the wind
var _mist_tex: Texture2D
func _mist(biome: String) -> void:
	var soak: float = float(main.events.soak) if main.get("events") != null else 0.0
	var wet: bool = biome in ["jungle", "ocean_shelf"] or String(main.sky.theme) in ["marsh", "swamp", "glacier", "tundra"]
	var amount: float = clampf(dkn * 0.9 + soak * 0.8 + (0.35 if wet else 0.0), 0.0, 1.0)
	if amount < 0.12:
		return
	if _mist_tex == null:
		var gt := GradientTexture2D.new()
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gt.gradient = gr
		gt.width = 128
		gt.height = 64
		_mist_tex = gt
	var sp: Vector2 = _span(1.05, 30.0)
	var ppm: float = near_ppm(1.05)
	var drift: float = _wind_x * 0.25
	var col: Color = Color(0.86, 0.88, 0.92).lerp(Color(0.32, 0.36, 0.48), dkn)
	for i in range(int(floor((sp.x - drift) / 14.0)), int(floor((sp.y - drift) / 14.0)) + 1):
		if _hash(i, 111) > 0.7:
			continue
		var x: float = (float(i) + _hash(i, 112)) * 14.0 + drift
		var g: float = main.sim.surface_height(x)
		var c: Vector2 = near_screen(Vector2(x, g + 0.4), 1.05)
		var w: float = (16.0 + 14.0 * _hash(i, 113)) * ppm
		var h: float = (2.2 + 1.6 * _hash(i, 114)) * ppm
		var cc := col
		cc.a = amount * (0.16 + 0.1 * _hash(i, 115))
		draw_texture_rect(_mist_tex, Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h), false, cc)
