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
var _pools: Array[Dictionary] = []   # GroundSource.water
var _rng := RandomNumberGenerator.new()


func setup(sim: RigSim, space: ViewSpace, soils: SoilTable) -> void:
	_sim = sim
	_space = space
	for look in soils.looks:
		_colours.append(Color(String(look["light"])).lerp(Color(String(look["dark"])), 0.35))
	_x.resize(MAX_CLODS)
	_y.resize(MAX_CLODS)
	_vx.resize(MAX_CLODS)
	_vy.resize(MAX_CLODS)
	_size.resize(MAX_CLODS)
	_spin.resize(MAX_CLODS)
	_tint.resize(MAX_CLODS)
	_lands.resize(MAX_CLODS)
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
		_tint[_count] = _colours[thrown["soil"]].darkened(_rng.randf_range(0.0, 0.25))
		_lands[_count] = NAN
		_count += 1


## The pools of water on the drive (GroundSource.water): wheels wading in them throw spray.
func set_water(pools: Array[Dictionary]) -> void:
	_pools = pools


## A wheel at x wading: `under` is the share of its height under water, `speed` how fast it goes along (m/s),
## `slip` how fast its tread goes by the ground (m/s). The faster, the more spray and the higher.
func add_spray(x: float, under: float, speed: float, slip: float, delta: float) -> void:
	if under <= 0.0 or under >= 0.95:
		return
	var level := NAN
	for pool in _pools:
		if x >= pool["from"] and x <= pool["to"]:
			level = pool["level"]
	var pace := absf(speed) + 0.5 * absf(slip)
	if is_nan(level) or pace < 0.4:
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
			continue
		var px := _size[k] * ViewSpace.PIXELS_PER_METRE
		multimesh.set_instance_transform_2d(k, Transform2D(_spin[k] * _y[k], Vector2(px, px), 0.0, _space.point(_x[k], _y[k])))
		multimesh.set_instance_color(k, _tint[k])
		k += 1
	multimesh.visible_instance_count = _count
