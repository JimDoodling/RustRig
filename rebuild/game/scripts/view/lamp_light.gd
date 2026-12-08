class_name LampLight
extends Node2D
## The light of a rig's lamps, when they are switched on. It rides on the rig's frame, so a rig nosing up
## a bank throws its beams up. The lamps light three things:
##   what is on the drive's own canvas (the driven ground, the rig, a person, flying dirt): each lamp's beam
##     leaves its own glass (RigLamps.shown: lamps bolted together shine as one), with two lights:
##     a fine picture of the beam for the first 28 m and a coarse one for the 224 m beyond, which take the
##     light over from one another smoothly. A light mixes a thing's colour from the night's tint toward
##     full lamplight, so two beams on one thing add their lux and never pass full lamplight;
##   the land beside the route and what stands on it: the rig's strongest beams (RigLamps.beams: every lamp
##     of a kind pointing one way as one) go to their shaders as shader globals (shaders/lamps.gdshaderinc),
##     with where the eye is;
##   the dust in the air before each lamp, and every lamp's own glass glows (shaders/lamp_glow.gdshader).

const GLOW := preload("res://shaders/lamp_glow.gdshader")
const TEXELS := 256      # across each picture of a beam's light
const FINE := 0.125      # metres to a texel of the near picture, which is so 32 m across,
const COARSE := 1.0      # and of the far one: 256 m
const BEHIND := 0.125    # the share of a picture that lies behind the glass
const HAND_OVER := 6.0   # metres inside the near picture's edge over which the far one takes the light over
const FADES := 24.0      # metres inside the far picture's edge over which the light is let go
const DUST := 12.0       # metres across the square a beam's lit dust is drawn on
const GLARE := 8.0       # glass heights across the square a lamp's glow is drawn on

static var _pictures := {}   # a beam's light as its two pictures, by its candela and spread

var lamps: Array[Dictionary] = []   # every lamp on the rig (RigLamps.of)
var beams: Array[Dictionary] = []   # the beams they make together, for the land beside the route
var shown: Array[Dictionary] = []   # and the beams drawn on the drive, each from its own lamp
var on := false                     # shining now
var to_land: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]   # what the land's shaders were last sent: lamp_1 to lamp_3,
var tight := Vector3.ONE                                                   # and lamp_tight
var warm := RigLamps.WARM           # what full lamplight makes of a thing's own colour at this time of day
var _space: ViewSpace
var _lights: Array[PointLight2D] = []
var _glows: Array[ShaderMaterial] = []


## Fit the lights to a rig's lamps. Call again after the rig has changed.
func setup(model: RigModel, space: ViewSpace) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_lights.clear()
	_glows.clear()
	_space = space
	lamps = RigLamps.of(model)
	beams = RigLamps.beams(lamps)
	shown = RigLamps.shown(lamps)
	tight = Vector3.ONE
	for n in beams.size():
		tight[n] = RigLamps.tightness(beams[n]["spread_deg"])
	for beam in shown:
		var shining := Node2D.new()
		shining.position = ViewSpace.local(beam["at"])
		shining.rotation = -beam["aim"].angle()
		add_child(shining)
		var pictures: Array = _beam_pictures(beam["candela"], beam["spread_deg"])
		for k in 2:
			var across: float = TEXELS * [FINE, COARSE][k] * ViewSpace.PIXELS_PER_METRE   # canvas pixels
			var light := PointLight2D.new()
			light.texture = pictures[k]
			light.texture_scale = across / TEXELS
			light.offset = Vector2((0.5 - BEHIND) * across, 0.0)
			light.blend_mode = Light2D.BLEND_MODE_MIX
			shining.add_child(light)
			_lights.append(light)
		var dust := _glow(DUST, Vector2(BEHIND, 0.5))
		dust.material.set_shader_parameter("candela", beam["candela"])
		dust.material.set_shader_parameter("tight", RigLamps.tightness(beam["spread_deg"]))
		shining.add_child(dust)
	for lamp in lamps:
		var glass := _glow(GLARE * lamp["lens_m"], Vector2(0.5, 0.5))
		glass.material.set_shader_parameter("glass", lamp["lens_m"])
		glass.position = ViewSpace.local(lamp["at"])
		glass.rotation = -lamp["aim"].angle()
		add_child(glass)
	visible = false
	on = false


## Whether the rig carries a lamp at all.
func any() -> bool:
	return not lamps.is_empty()


## Call every frame. bodies: RigSim.rig_bodies(). switched: the driver's switch. daylight: what the time of
## day makes of a thing's colour. eye_x: where along the drive the land's eye is (the middle of the screen).
func show_from(bodies: PackedFloat64Array, switched: bool, daylight: Color, eye_x: float) -> void:
	on = switched and not beams.is_empty() and not bodies.is_empty()
	visible = on
	to_land = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	if on:
		position = _space.point(bodies[0], bodies[1])
		rotation = -bodies[2]
		warm = RigLamps.full(daylight)
		var dark := 1.0 - smoothstep(0.3, 0.9, daylight.get_luminance())
		for light in _lights:
			light.color = warm
		for glow in _glows:
			glow.set_shader_parameter("warm", Vector3(warm.r, warm.g, warm.b))
			glow.set_shader_parameter("dark", dark)
		for n in beams.size():
			var from: Vector2 = beams[n]["at"].rotated(bodies[2])   # from the frame's own place, which may be a long way along
			var aim: Vector2 = beams[n]["aim"].rotated(bodies[2]) * beams[n]["candela"]
			to_land[n] = Vector4(bodies[0] - eye_x + from.x, bodies[1] + from.y, aim.x, aim.y)
	RenderingServer.global_shader_parameter_set("lamp_1", to_land[0])
	RenderingServer.global_shader_parameter_set("lamp_2", to_land[1])
	RenderingServer.global_shader_parameter_set("lamp_3", to_land[2])
	RenderingServer.global_shader_parameter_set("lamp_tight", tight)


## How far the beams lift a thing from the night's tint to full lamplight, 0 to 1, at a place on the land:
## metres along the route from the eye, metres high, metres out from the route. As the land's shaders
## work it out from what they were last sent.
func lit_at(place: Vector3) -> float:
	var lux := 0.0
	for n in to_land.size():
		var candela := Vector2(to_land[n].z, to_land[n].w).length()
		if candela > 0.0:
			var to := Vector3(place.x - to_land[n].x, place.y - to_land[n].y, place.z)
			var ahead := (to.x * to_land[n].z + to.y * to_land[n].w) / candela
			lux += RigLamps.lux(candela, tight[n], ahead, sqrt(maxf(to.length_squared() - ahead * ahead, 0.0)))
	return RigLamps.lit(lux)


# A square `metres` across that glows as lamp_glow.gdshader has it, its glass at `glass_at` (0 to 1 across it).
func _glow(metres: float, glass_at: Vector2) -> MeshInstance2D:
	var look := ShaderMaterial.new()
	look.shader = GLOW
	look.set_shader_parameter("span", metres)
	look.set_shader_parameter("glass_at", glass_at)
	_glows.append(look)
	var square := QuadMesh.new()
	square.size = Vector2.ONE * metres * ViewSpace.PIXELS_PER_METRE
	var made := MeshInstance2D.new()
	made.mesh = square
	made.material = look
	made.position = (Vector2(0.5, 0.5) - glass_at) * square.size
	return made


# The light of one beam as two pictures to hang on lights, the near one and the far one: in each the
# glass is BEHIND of the way across from the left, half way up, shining to the right, and a texel's alpha
# is how far the light there takes a thing to full lamplight. Where the two overlap they share the lux
# between them, so that both lights together light a thing as the whole beam would.
static func _beam_pictures(candela: float, spread_deg: float) -> Array:
	var key := "%d|%d" % [roundi(candela), roundi(spread_deg * 10.0)]
	if _pictures.has(key):
		return _pictures[key]
	var beam_tight := RigLamps.tightness(spread_deg)
	var near_ahead := (1.0 - BEHIND) * TEXELS * FINE   # metres from the glass to the near picture's far edge,
	var near_aside := 0.5 * TEXELS * FINE              # and to its top and bottom edges
	var made := []
	for metres: float in [FINE, COARSE]:
		var texels := PackedByteArray()
		texels.resize(TEXELS * TEXELS * 4)
		texels.fill(255)
		for row in TEXELS / 2:   # the top half; the bottom is the same, turned over
			var aside := (TEXELS * 0.5 - row - 0.5) * metres
			for column in TEXELS:
				var ahead := (column + 0.5 - BEHIND * TEXELS) * metres
				var value := 0
				if ahead > 0.0:
					var near := smoothstep(0.0, HAND_OVER, minf(near_ahead - ahead, near_aside - aside))   # the near picture's share
					var share := near
					if metres == COARSE:
						share = (1.0 - near) * smoothstep(0.0, FADES, minf((1.0 - BEHIND) * TEXELS * COARSE - ahead, 0.5 * TEXELS * COARSE - aside))
					value = roundi(255.0 * RigLamps.lit(RigLamps.lux(candela, beam_tight, ahead, aside) * share))
				texels[(row * TEXELS + column) * 4 + 3] = value
				texels[((TEXELS - 1 - row) * TEXELS + column) * 4 + 3] = value
		made.append(ImageTexture.create_from_image(Image.create_from_data(TEXELS, TEXELS, false, Image.FORMAT_RGBA8, texels)))
	_pictures[key] = made
	return made
