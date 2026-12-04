class_name RigLights
extends Node2D
## The rig's lamps at night, in world metres (child of the y-flipped world node). Each light part gets a Godot 2D light
## shaped as a cone out of its front face, so under the dimmed world (main's CanvasModulate) it brightens the ground,
## the rig and the dust it falls on; this node also draws a faint additive shaft in the air and a glow at each lamp.
## Rendering only.

const COLOURS := {"warm": Color(1.0, 0.9, 0.7), "cool": Color(0.88, 0.95, 1.0), "amber": Color(1.0, 0.72, 0.25)}
var _lights: Array = []        # PointLight2D pool
var _halos: Array = []         # small round lights at the lamps
var _lamps: Array = []         # [world pos, direction angle, range, half spread (rad), colour, energy] this frame
var _cone_tex: Texture2D
var _halo_tex: Texture2D

func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	_cone_tex = _make_cone()
	_halo_tex = _make_halo()

## a cone of light pointing +x from the centre: bright at the lamp, fading with distance and towards its edges
func _make_cone() -> Texture2D:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := n / 2.0
	for y in n:
		for x in n:
			var dx := (x - c) / c
			var dy := (y - c) / c
			var v := 0.0
			if dx > 0.0:
				var ang := absf(atan2(dy, dx))
				var edge := clampf(1.0 - ang / 0.62, 0.0, 1.0)          # ~35 degree half cone at texture scale 1
				v = pow(edge, 0.8) * pow(clampf(1.0 - dx, 0.0, 1.0), 1.3)
			var near := clampf(1.0 - sqrt(dx * dx + dy * dy) * 5.0, 0.0, 1.0)  # a little spill round the lamp
			v = maxf(v, near * 0.6)
			img.set_pixel(x, y, Color(1, 1, 1, v))
	return ImageTexture.create_from_image(img)

func _make_halo() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t

## lamp list for this frame from the rig: `st` the (drawn) vehicle state, `on` whether the lamps are lit, `dark` 0..1
func update_lamps(st: Dictionary, parts: Array, part_body: Array, on: bool, dark: float, mounts: Array = []) -> void:
	_lamps = []
	if on and not st.is_empty():
		var bodies: Array = st.get("bodies", [])
		for i in parts.size():
			var d := Parts.def(parts[i].t)
			if d.role != "light":
				continue
			var b: int = part_body[i] if i < part_body.size() else 0
			var bp: Vector2 = st.pos
			var ba: float = st.angle
			if b > 0 and b < bodies.size():
				bp = bodies[b].pos
				ba = bodies[b].angle
			var p: Dictionary = parts[i]
			var face: float = PI if int(p.get("rot", 0)) == 2 else 0.0      # lamps face the rig's front, or its back when flipped
			var sz := Parts.dims(p)
			var local: Vector2 = Parts.center(p) + Vector2.from_angle(face) * sz.x * Parts.PG * 0.5
			var stt: Dictionary = d.stats
			var col: Color = COLOURS.get(String(stt.get("colour", "warm")), COLOURS.warm)
			var energy := 1.15 if String(stt.get("beam", "")) == "flood" else 1.0
			var aim := face - 0.07 * signf(cos(face)) if absf(cos(face)) > 0.5 else face   # aimed ~4 degrees down at the road
			_lamps.append([bp + local.rotated(ba), ba + aim, float(stt.get("range_m", 20.0)), deg_to_rad(float(stt.get("spread_deg", 30.0))) * 0.5, col, energy * clampf(dark * 1.4, 0.0, 1.0)])
		for m in mounts:
			var md := Parts.def(m.t)
			if md.role != "light":
				continue
			var mface: float = deg_to_rad(float(m.get("a", 0.0))) + (PI if m.get("flip", false) else 0.0)
			var mloc: Vector2 = Parts.mount_center(m) + Vector2.from_angle(mface) * md.w * Parts.PG * 0.5
			var mst: Dictionary = md.stats
			var mcol: Color = COLOURS.get(String(mst.get("colour", "warm")), COLOURS.warm)
			var men := 1.15 if String(mst.get("beam", "")) == "flood" else 1.0
			_lamps.append([st.pos + mloc.rotated(st.angle), st.angle + mface, float(mst.get("range_m", 20.0)), deg_to_rad(float(mst.get("spread_deg", 30.0))) * 0.5, mcol, men * clampf(dark * 1.4, 0.0, 1.0)])
	# keep one 2D light and one halo per lamp
	while _lights.size() < _lamps.size():
		var l := PointLight2D.new()
		l.texture = _cone_tex
		l.blend_mode = Light2D.BLEND_MODE_ADD
		add_child(l)
		_lights.append(l)
		var h := PointLight2D.new()
		h.texture = _halo_tex
		add_child(h)
		_halos.append(h)
	for k in _lights.size():
		var lit: bool = k < _lamps.size() and float(_lamps[k][5]) > 0.01
		_lights[k].visible = lit
		_halos[k].visible = lit
		if not lit:
			continue
		var lm: Array = _lamps[k]
		var l: PointLight2D = _lights[k]
		l.position = lm[0]
		l.rotation = lm[1]
		# texture is 256 px for 2 x range; the cone's own half angle is ~35 degrees, so squash it to the lamp's spread
		l.texture_scale = lm[2] / 128.0
		l.scale = Vector2(1.0, clampf(tan(lm[3]) / tan(0.62), 0.25, 2.0))
		l.color = lm[4]
		l.energy = lm[5] * 1.3
		var h: PointLight2D = _halos[k]
		h.position = lm[0]
		h.texture_scale = 2.2 / 64.0
		h.color = lm[4]
		h.energy = lm[5] * 1.6
	queue_redraw()

func _draw() -> void:
	# a faint shaft of light in the air along each beam (additive), and a bright glow at the lamp
	for lm in _lamps:
		var a: float = lm[5]
		if a <= 0.01:
			continue
		var o: Vector2 = lm[0]
		var dir := Vector2.from_angle(lm[1])
		var nrm := Vector2(-dir.y, dir.x)
		var col: Color = lm[4]
		# soft-edged shaft: three nested cones, narrower and brighter towards the middle, fading out along the beam
		for layer in 3:
			var f := 1.0 - layer * 0.3
			var reach: float = lm[2] * (0.5 - layer * 0.08)
			var spread: float = tan(lm[3]) * reach * f
			draw_polygon(PackedVector2Array([o + nrm * 0.05, o - nrm * 0.05, o + dir * reach - nrm * spread, o + dir * reach + nrm * spread]),
				PackedColorArray([Color(col, 0.045 * a), Color(col, 0.045 * a), Color(col, 0.0), Color(col, 0.0)]))
		draw_texture_rect(_halo_tex, Rect2(o - Vector2(0.35, 0.35), Vector2(0.7, 0.7)), false, Color(col, 0.9 * a))
