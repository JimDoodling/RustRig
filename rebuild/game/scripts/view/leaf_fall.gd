class_name LeafFall
extends Node2D
## Leaves drifting down from the trees beside the road in autumn, in their autumn colours (Jim's F2 report of
## 2026-12-11: "we need Fall, falling leaves color appropriate"). Drawn on the land behind the rig, a few hundred
## small turning flakes at most. How many fall goes by the stand of trees where the rig is (the share of its trees
## that shed their leaves, Flora.stand_shed) and how far into their fall the leaves are (Seasons.foliage): none in
## summer, winter or spring, most while the leaves are coming down. Worked out every LOOK_EVERY seconds, not each
## frame. The wind blows them along: a steady breeze with gusts.

const MOST := 260              # leaves in the air at once at most
const RATE := 55.0             # leaves a second that start falling across the screen at the height of the fall under a wood that sheds them all
const LOOK_EVERY := 2.0        # seconds between looks at the season and the trees where the rig is
const FALL_M_S := 0.9          # how fast a leaf comes down (m/s), flutter aside
const BREEZE_M_S := 1.2        # the breeze along the road, and its gusts on top
const GUSTS_M_S := 1.6
const LEAF_M := 0.09           # a leaf's length (m), drawn at least LEAST_PX long
const LEAST_PX := 3.0

var rate := 0.0                # leaves a second now (for tests and the readout)
var _land: LandBeside
var _flora: Flora
var _ground: GroundSource
var _grows := PackedFloat32Array()
var _colour := Color(0.8, 0.5, 0.2)
var _looked := INF
var _time := 0.0
var _owed := 0.0
var _last_x := NAN
var _px_per_m := 50.0
var light := Color.WHITE       # what the time of day makes of their colour (set by the drive)
var gust := 1.0               # the weather's wind: the breeze is this many times the calm's (set by the drive)
# each leaf: x, y (screen pixels), how near (0.35 far .. 1 near), turn phase, spin speed, colour r, g, b
var _leaves := PackedFloat32Array()
const EACH := 8


func setup(land: LandBeside, ground: GroundSource) -> void:
	_land = land
	_ground = ground
	_flora = Flora.shared(land.map()) if land != null else null
	_grows.resize(Flora.LOOK_ROOM)
	z_index = 10


## How many leaves are falling where the rig is at x (game metres along the route): a share of RATE.
func falling_at(x: float) -> float:
	if _land == null or _flora == null or not _land.has_seasons():
		return 0.0
	var place := _ground.on_map(x)
	if place.size() < 2:
		return 0.0
	var stand := _flora.look(place[0], place[1], _grows)
	if stand < 0:
		return 0.0
	var high := _land.height(place[0], place[1])
	var leaf := _land.foliage(place[0], place[1], high)
	_colour = _flora.stand_autumn[stand]
	# the leaves come down from when they have turned until the last is down: most when half are down
	var coming_down := smoothstep(0.3, 0.7, leaf.y) * clampf(4.0 * leaf.x * (1.0 - leaf.x) + 0.15 * float(leaf.x > 0.02 and leaf.x < 0.98), 0.0, 1.0)
	return _flora.stand_shed[stand] * coming_down


## Move the leaves on: the camera looks at x (game metres along the route) with `px_per_m` pixels to a metre.
func show_about(x: float, px_per_m: float, delta: float) -> void:
	_time += delta
	_px_per_m = px_per_m
	_looked += delta
	if _looked >= LOOK_EVERY:
		_looked = 0.0
		rate = RATE * falling_at(x)
	var screen := get_viewport_rect().size
	var moved := 0.0 if is_nan(_last_x) else x - _last_x
	_last_x = x
	if absf(moved) > 50.0:
		moved = 0.0   # a jump (a reset, a barge): the leaves are not swept across
	var wind := gust * BREEZE_M_S + gust * GUSTS_M_S * (0.5 + 0.5 * sin(_time * 0.7) * sin(_time * 0.23 + 1.0))
	_owed += rate * (1.0 + 0.3 * wind / (BREEZE_M_S + GUSTS_M_S)) * delta
	while _owed >= 1.0 and _leaves.size() < MOST * EACH:
		_owed -= 1.0
		var near := randf_range(0.35, 1.0)
		var tone := randf_range(1.0, 1.35)
		var colour := _colour.lerp(Color(0.62, 0.42, 0.22), randf() * randf() * 0.5)   # a few already brown
		_leaves.append_array(PackedFloat32Array([randf_range(-0.1, 1.1) * screen.x, randf_range(-0.15, 0.35) * screen.y, near, randf() * TAU,
				randf_range(2.0, 6.0), colour.r * tone, colour.g * tone, colour.b * tone]))
	_owed = minf(_owed, 1.0)
	var n := 0
	while n < _leaves.size():
		var near := _leaves[n + 2]
		var scale := px_per_m * near
		_leaves[n + 3] += _leaves[n + 4] * delta
		var flutter := sin(_leaves[n + 3]) * 0.8
		_leaves[n] += ((wind * (0.6 + 0.4 * near) + flutter) * delta - moved * near) * scale
		_leaves[n + 1] += (FALL_M_S * (0.7 + 0.5 * absf(cos(_leaves[n + 3]))) * delta) * scale
		if _leaves[n + 1] > screen.y * (0.55 + 0.45 * near) or _leaves[n] < -0.2 * screen.x or _leaves[n] > 1.2 * screen.x:
			for k in EACH:   # come down to the ground (the nearer the lower on the screen) or blown away
				_leaves[n + k] = _leaves[_leaves.size() - EACH + k]
			_leaves.resize(_leaves.size() - EACH)
			continue
		n += EACH
	queue_redraw()


func leaves_in_the_air() -> int:
	return _leaves.size() / EACH


func _draw() -> void:
	for n in range(0, _leaves.size(), EACH):
		var near := _leaves[n + 2]
		var long := maxf(LEAST_PX, LEAF_M * near * _px_per_m)
		var turn := _leaves[n + 3]
		var way := Vector2(cos(turn * 0.7), sin(turn * 0.7))
		var side := Vector2(-way.y, way.x) * long * 0.32 * (0.35 + 0.65 * absf(sin(turn)))   # seen edge-on as it turns
		var at := Vector2(_leaves[n], _leaves[n + 1])
		var colour := Color(_leaves[n + 5], _leaves[n + 6], _leaves[n + 7]) * (0.85 + 0.2 * sin(turn)) * light
		colour.a = 1.0
		draw_colored_polygon(PackedVector2Array([at - way * long * 0.5, at + side, at + way * long * 0.5, at - side]), colour)
