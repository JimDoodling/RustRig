class_name BargeView
extends Node2D
## A river barge, drawn where BargeRide has it: a flat rusty steel hull, a post at each corner with a chain
## slung between, old tyres hung over the side, and a ramp at each end that lies down on the bank or stands
## up as a gate. This node goes behind the rig (the far side's posts and chain); `front` goes before it (the
## hull's side, the near posts, the ramps). Drawn by code, by eye from pictures of small cable ferries and
## the player's own sketches.

const SHADER := preload("res://shaders/barge.gdshader")
const OVERHANG := 0.25     # metres of hull beyond each end of the deck
const HULL := 1.05         # from the deck's edge to the hull's bottom
const RAKE := 0.9          # how far each end's bottom is cut back
const POST := 1.05         # how tall the corner posts stand
const RAISED_DEG := 52.0   # how far a ramp stands up as a gate
const STEEL := Color("6b6f72")
const STEEL_DARK := Color("3d4043")
const STEEL_PALE := Color("9a9ea0")
const RUST := Color("7a4322")
const RUST_DARK := Color("4a2614")
const RUBBER := Color("1c1b1a")

var front := Node2D.new()
var _trim := Node2D.new()   # what is drawn over the hull's side
var _space: ViewSpace
var _ramps: Array[Node2D] = [Node2D.new(), Node2D.new()]   # at its near-bank end, at its far-bank end
var _up := Vector2(-1.0, -1.0)


func setup(space: ViewSpace) -> void:
	_space = space
	var hull := Polygon2D.new()
	var m := ViewSpace.PIXELS_PER_METRE
	var long := RiverCrossing.deck_long + OVERHANG
	hull.polygon = PackedVector2Array([Vector2(-OVERHANG, 0.0) * m, Vector2(long, 0.0) * m, Vector2(long, 0.3) * m, Vector2(long - RAKE, HULL) * m,
			Vector2(-OVERHANG + RAKE, HULL) * m, Vector2(-OVERHANG, 0.3) * m])
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("per_m", m)
	material.set_shader_parameter("waterline", RiverCrossing.DECK_UP)
	hull.material = material
	front.add_child(hull)
	for end in 2:
		_ramps[end].position = Vector2(RiverCrossing.deck_long * m * end, 0.0)
		_ramps[end].draw.connect(_draw_ramp.bind(end))
		front.add_child(_ramps[end])
	front.add_child(_trim)
	_trim.draw.connect(_draw_front)
	visible = false
	front.visible = false


## Show the barge with the start of its deck at x and its deck `deck` high; `up` is how far up its two ramps
## are (0 down, 1 raised). Or hide it, with `shown` false, where no river is near.
func show_barge(shown: bool, x: float = 0.0, deck: float = 0.0, up: Vector2 = Vector2.ZERO) -> void:
	visible = shown
	front.visible = shown
	if not shown:
		return
	position = _space.point(x, deck)
	front.position = position
	if not up.is_equal_approx(_up):
		_up = up
		_ramps[0].rotation = deg_to_rad(RAISED_DEG) * up.x
		_ramps[1].rotation = -deg_to_rad(RAISED_DEG) * up.y
		queue_redraw()
		_trim.queue_redraw()


# Behind the rig: the far side's posts and chain, a little smaller and darker, and the far lip of the deck.
func _draw() -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	draw_rect(Rect2(-OVERHANG * m, -0.05 * m, (RiverCrossing.deck_long + 2.0 * OVERHANG) * m, 0.05 * m), STEEL_DARK)
	_rails(self, 0.9, -0.04 * m, 0.72)
	_hoists(self, 0.9, -0.04 * m, 0.72)


# Before the rig: a low coaming along the deck's edge, the near posts and chain, the tyres hung over the side.
func _draw_front() -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	_trim.draw_rect(Rect2(-OVERHANG * m, -0.07 * m, (RiverCrossing.deck_long + 2.0 * OVERHANG) * m, 0.07 * m), STEEL)
	_trim.draw_line(Vector2(-OVERHANG * m, -0.07 * m), Vector2((RiverCrossing.deck_long + OVERHANG) * m, -0.07 * m), STEEL_PALE, 2.0)
	for n in 4:   # old tyres as fenders, hung on a turn of chain
		var hung := Vector2((1.3 + n * 2.5 + 0.4 * sin(n * 5.1)) * m, (0.3 + 0.03 * sin(n * 2.3)) * m)
		_trim.draw_line(hung + Vector2(0.0, -0.3 * m), hung + Vector2(0.0, -0.1 * m), RUST_DARK, 3.0)
		_trim.draw_circle(hung, 0.2 * m, RUBBER)
		_trim.draw_arc(hung, 0.2 * m, 0.0, TAU, 32, Color(0.22, 0.21, 0.2), 3.0, true)
		_trim.draw_circle(hung, 0.09 * m, Color(0.09, 0.09, 0.09))
		_trim.draw_arc(hung, 0.14 * m, PI * 1.1, PI * 1.7, 12, Color(0.3, 0.29, 0.28), 2.0, true)
	_rails(_trim, 1.0, 0.0, 1.0)
	_hoists(_trim, 1.0, 0.0, 1.0)


# A post at each corner and one amidships, with a chain slung from post to post.
func _rails(on: Node2D, size: float, lift: float, light: float) -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	var tall := POST * size * m
	var posts := PackedFloat32Array([-0.08 * m, RiverCrossing.deck_long * 0.5 * m, (RiverCrossing.deck_long + 0.08) * m])
	for n in posts.size() - 1:   # the chain first, so the posts stand before it
		var points := PackedVector2Array()
		for k in 17:
			var t := k / 16.0
			points.append(Vector2(lerpf(posts[n], posts[n + 1], t), lift - tall * 0.86 + 4.0 * t * (1.0 - t) * 0.16 * m * size))
		on.draw_polyline(points, _lit(RUST_DARK, light), 3.0 * size, true)
		for k in range(0, 17, 2):
			on.draw_circle(points[k], 2.2 * size, _lit(RUST, light))
	for at in posts:
		on.draw_rect(Rect2(at - 0.035 * m * size, lift - tall, 0.07 * m * size, tall), _lit(STEEL, light))
		on.draw_line(Vector2(at - 0.015 * m * size, lift - tall), Vector2(at - 0.015 * m * size, lift), _lit(STEEL_PALE, light), 2.0)
		on.draw_rect(Rect2(at - 0.035 * m * size, lift - tall * 0.3, 0.07 * m * size, tall * 0.12), _lit(RUST, light))
		on.draw_circle(Vector2(at, lift - tall), 0.05 * m * size, _lit(STEEL_DARK, light))


# The wire from each end post's head to the tip of its ramp, which lifts it.
func _hoists(on: Node2D, size: float, lift: float, light: float) -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	for end in 2:
		var away := -1.0 if end == 0 else 1.0
		var angle := deg_to_rad(RAISED_DEG) * (_up.x if end == 0 else _up.y)
		var hinge := Vector2((RiverCrossing.deck_long * end + away * 0.08) * m, lift)
		var tip := Vector2(RiverCrossing.deck_long * end * m, 0.0) + Vector2(away * cos(angle), -sin(angle)) * RiverCrossing.RAMP * 0.92 * m
		on.draw_line(hinge + Vector2(0.0, -POST * size * m), tip, _lit(STEEL_DARK, light), 1.5)


# A ramp, drawn lying out flat from its hinge: a steel frame with a tread of slats, seen edge-on.
func _draw_ramp(end: int) -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	var away := -1.0 if end == 0 else 1.0
	var ramp := _ramps[end]
	var long := RiverCrossing.RAMP * m
	ramp.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(away * long, 0.0), Vector2(away * long, 0.03 * m), Vector2(away * 0.2 * m, 0.11 * m), Vector2(0.0, 0.11 * m)]), RUST_DARK)
	ramp.draw_line(Vector2.ZERO, Vector2(away * long, 0.0), STEEL, 3.0)
	for n in 10:   # the slats that give tyres a hold
		var along := away * (0.15 + n * 0.24) * m
		ramp.draw_rect(Rect2(along - 2.0, -3.0, 4.0, 5.0), STEEL_PALE if n % 3 == 0 else STEEL)
	ramp.draw_circle(Vector2.ZERO, 0.06 * m, STEEL_DARK)
	ramp.draw_circle(Vector2.ZERO, 0.025 * m, STEEL_PALE)


func _lit(colour: Color, light: float) -> Color:
	return Color(colour.r * light, colour.g * light, colour.b * light, colour.a)
