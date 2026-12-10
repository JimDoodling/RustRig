class_name Roost
extends MultiMeshInstance2D
## The dirt a spinning tyre throws: clods that fly, fall and vanish when they land. The physics has
## already moved the soil; this only shows it going. And the water a wheel throws up as it wades.

const MAX_CLODS := 1000
const GRAVITY := 9.81
const SPRAY := Color(0.9, 0.96, 1.0, 0.75)
const DROPS_PER_M := 16.0   # drops a wheel throws for each metre it wades, when it is a quarter under or more

var _sim: RigSim
var _space: ViewSpace
var _colours: Array[Color] = []
var _count := 0
var _x := PackedFloat64Array()
var _y := PackedFloat64Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _size := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _tint := PackedColorArray()
var _lands := PackedFloat32Array()   # the height at which it is gone once it is falling; NAN: the ground's own
var _shape := PackedFloat32Array()   # how much shorter than wide a clod is (soft look only), 0.55 to 1
var _soft := false                   # clods drawn as ragged lumps and drops as streaks; off on the low preset, square bits
var _rng := RandomNumberGenerator.new()
var _stream: GroundStream             # where the map gives the land a colour, the top of the ground is drawn in it: so are its clods
var _middles: Array[Color] = []       # each soil's colour halfway from light to dark, which the ground shader tints the land against


func setup(sim: RigSim, space: ViewSpace, soils: SoilTable, stream: GroundStream = null) -> void:
	_sim = sim
	_space = space
	_stream = stream
	for look in soils.looks:
		_colours.append(Color(String(look["light"])).lerp(Color(String(look["dark"])), 0.35))
		_middles.append(Color(String(look["light"])).lerp(Color(String(look["dark"])), 0.5))
	_x.resize(MAX_CLODS)
	_y.resize(MAX_CLODS)
	_vx.resize(MAX_CLODS)
	_vy.resize(MAX_CLODS)
	_size.resize(MAX_CLODS)
	_spin.resize(MAX_CLODS)
	_tint.resize(MAX_CLODS)
	_lands.resize(MAX_CLODS)
	_shape.resize(MAX_CLODS)
	_shape.fill(1.0)
	# The low preset (no ground detail) keeps the plain square bits, the quickest to draw; the others draw ragged,
	# shaded lumps of mud and streaking drops (Jim's 8:25 PM report: "mud spray is too cubic" on Ultra)
	var settings: GameSettings = GameSettings._shared
	_soft = settings == null or float(settings.values.get("ground_detail", 1.0)) > 0.0
	if _soft:
		texture = lump_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX_CLODS
	multimesh.visible_instance_count = 0


## throws: what RigSim.take_throws() returns.
func add_throws(throws: Array) -> void:
	for thrown: Dictionary in throws:
		if _count == MAX_CLODS:
			return
		var speed: float = thrown["speed"]
		var angle := _rng.randf_range(0.35, 1.0)
		var pace := absf(speed) * _rng.randf_range(0.45, 1.0)
		_x[_count] = thrown["x"]
		_y[_count] = thrown["y"] + 0.03
		_vx[_count] = signf(speed) * pace * cos(angle)
		_vy[_count] = pace * sin(angle)
		_size[_count] = sqrt(thrown["area"]) * _rng.randf_range(1.5, 3.5)
		_spin[_count] = _rng.randf_range(-12.0, 12.0)
		_tint[_count] = clod_colour(thrown["soil"], thrown["x"]).darkened(_rng.randf_range(0.0, 0.25))
		_lands[_count] = NAN
		_shape[_count] = _rng.randf_range(0.55, 1.0)
		_count += 1


## The colour of a clod of `soil` thrown up at x: the colour the top of the ground is drawn in there. Where the
## map gives the land a colour, the ground shader tints the soil by that colour against the soil's middle
## colour (ground.gdshader), and so is a clod tinted.
func clod_colour(soil: int, x: float) -> Color:
	var colour := _colours[soil]
	if _stream == null:
		return colour
	var land := _stream.land_colour(x)
	if land.a <= 0.0:
		return colour
	var middle := _middles[soil]
	return Color(colour.r * clampf(land.r / maxf(middle.r, 0.02), 0.25, 4.0), colour.g * clampf(land.g / maxf(middle.g, 0.02), 0.25, 4.0), colour.b * clampf(land.b / maxf(middle.b, 0.02), 0.25, 4.0))


## A wheel at x wading in water whose surface is at `level`: `under` is the share of its height under water,
## `speed` how fast it goes along (m/s), `slip` how fast its tread goes by the ground (m/s). The faster, the
## more spray and the higher.
func add_spray(x: float, level: float, under: float, speed: float, slip: float, delta: float) -> void:
	if under <= 0.0 or under >= 0.95:
		return
	var pace := absf(speed) + 0.5 * absf(slip)
	if pace < 0.4:
		return
	var drops := int(pace * DROPS_PER_M * minf(under * 4.0, 1.0) * delta + _rng.randf())
	for n in drops:
		if _count == MAX_CLODS:
			return
		# most goes up and forward off the front of the tyre as a bow wave, some is flung back off the tread
		var back := _rng.randf() < 0.35
		var angle := _rng.randf_range(0.5, 1.35)
		var thrown := pace * _rng.randf_range(0.25, 0.75)
		_x[_count] = x + (signf(speed) if not back else -signf(speed)) * _rng.randf_range(0.1, 0.45)
		_y[_count] = level + 0.02
		_vx[_count] = speed * 0.6 + (signf(speed) if not back else -signf(speed)) * thrown * cos(angle)
		_vy[_count] = minf(thrown * sin(angle), 6.0)
		_size[_count] = _rng.randf_range(0.015, 0.06)
		_spin[_count] = 0.0
		_tint[_count] = SPRAY
		_lands[_count] = level
		_shape[_count] = 1.0
		_count += 1


func _process(delta: float) -> void:
	var k := 0
	while k < _count:
		_vy[k] -= GRAVITY * delta
		_x[k] += _vx[k] * delta
		_y[k] += _vy[k] * delta
		var ground := _lands[k] if not is_nan(_lands[k]) else _sim.ground_height(_x[k])
		if _vy[k] < 0.0 and (is_nan(ground) or _y[k] < ground):
			_count -= 1  # landed: the last clod takes its place
			_x[k] = _x[_count]
			_y[k] = _y[_count]
			_vx[k] = _vx[_count]
			_vy[k] = _vy[_count]
			_size[k] = _size[_count]
			_spin[k] = _spin[_count]
			_tint[k] = _tint[_count]
			_lands[k] = _lands[_count]
			_shape[k] = _shape[_count]
			continue
		var px := _size[k] * ViewSpace.PIXELS_PER_METRE
		var at := _space.point(_x[k], _y[k])
		if not _soft:
			multimesh.set_instance_transform_2d(k, Transform2D(_spin[k] * _y[k], Vector2(px, px), 0.0, at))
		elif _spin[k] == 0.0 and _tint[k] == SPRAY:   # a drop: drawn out along the way it flies, the faster the longer
			var pace := Vector2(_vx[k], _vy[k]).length()
			multimesh.set_instance_transform_2d(k, Transform2D(atan2(-_vy[k], _vx[k]), Vector2(px * clampf(0.8 + pace * 0.12, 1.0, 2.6), px * 0.75), 0.0, at))
		else:   # a lump of mud: ragged, a little flattened, tumbling
			multimesh.set_instance_transform_2d(k, Transform2D(_spin[k] * _y[k], Vector2(px * 1.15, px * 1.15 * _shape[k]), 0.0, at))
		multimesh.set_instance_color(k, _tint[k])
		k += 1
	multimesh.visible_instance_count = _count


## The picture each clod and drop is drawn with on the better presets: a ragged lump, lit from above, soft at
## its edge, white so the clod's own colour tints it. Made once.
static var _lump: ImageTexture
static func lump_texture() -> ImageTexture:
	if _lump != null:
		return _lump
	const N := 48
	var image := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var waves: Array[Vector3] = []   # the ragged edge: a few waves round the lump, (how many, how big, where)
	for n in 5:
		waves.append(Vector3(float(n + 2), rng.randf_range(0.03, 0.09), rng.randf_range(0.0, TAU)))
	for y in N:
		for x in N:
			var d := (Vector2(x, y) + Vector2(0.5, 0.5)) / (N * 0.5) - Vector2.ONE
			var edge := 0.78
			for w in waves:
				edge += w.y * sin(w.x * d.angle() + w.z)
			var a := clampf((edge - d.length()) / 0.16, 0.0, 1.0)
			# lit from above and a little dimmer at the edge, with a speck of grain
			var light := clampf(1.0 - 0.32 * (d.y + 0.3) - 0.18 * d.length() + rng.randf_range(-0.06, 0.06), 0.45, 1.0)
			image.set_pixel(x, y, Color(light, light, light, a * a * (3.0 - 2.0 * a)))
	_lump = ImageTexture.create_from_image(image)
	return _lump
