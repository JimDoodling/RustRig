class_name Roost
extends MultiMeshInstance2D
## The dirt a spinning tyre throws: clods that fly, fall and vanish when they land. The physics has
## already moved the soil; this only shows it going.

const MAX_CLODS := 600
const GRAVITY := 9.81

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
		_count += 1


func _process(delta: float) -> void:
	var k := 0
	while k < _count:
		_vy[k] -= GRAVITY * delta
		_x[k] += _vx[k] * delta
		_y[k] += _vy[k] * delta
		var ground := _sim.ground_height(_x[k])
		if _vy[k] < 0.0 and (is_nan(ground) or _y[k] < ground):
			_count -= 1  # landed: the last clod takes its place
			_x[k] = _x[_count]
			_y[k] = _y[_count]
			_vx[k] = _vx[_count]
			_vy[k] = _vy[_count]
			_size[k] = _size[_count]
			_spin[k] = _spin[_count]
			_tint[k] = _tint[_count]
			continue
		var px := _size[k] * ViewSpace.PIXELS_PER_METRE
		multimesh.set_instance_transform_2d(k, Transform2D(_spin[k] * _y[k], Vector2(px, px), 0.0, _space.point(_x[k], _y[k])))
		multimesh.set_instance_color(k, _tint[k])
		k += 1
	multimesh.visible_instance_count = _count
