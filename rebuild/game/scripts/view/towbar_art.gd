class_name TowbarArt
extends Node2D
## A towbar seen side on: the bracket pinned to the towed vehicle's nose and the A-frame running from it to the
## coupler on the ball. Drawn in the vehicle's frame (ViewSpace pixels); aim() points it at the ball, wherever
## that is, since it pivots at both ends. Until aimed it lies level and forward.

const STEEL := Color("5c6166")
const STEEL_LIGHT := Color("a9afb5")
const PAINT := Color("d8b11e")   # the A-frame's arms, safety yellow
const EDGE := Color("17181a")

var pin := Vector2.ZERO   # m, in the vehicle's frame: where it is pinned to the vehicle
var long := 1.2           # m, pin to ball
var _ball := Vector2.ZERO # m, in the vehicle's frame


func setup(at: Vector2, length: float, heavy := false) -> void:
	pin = at
	long = length
	_ball = pin + Vector2(long, 0.0)
	if heavy:
		set_meta("heavy", true)


## Point the bar at the ball (m, in the vehicle's frame); it is drawn its own length from the pin.
func aim(ball: Vector2) -> void:
	var to := ball - pin
	_ball = pin + (to.normalized() * long if to.length() > 0.01 else Vector2(long, 0.0))
	queue_redraw()


func _draw() -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	var heavy: bool = get_meta("heavy", false)
	var a := ViewSpace.local(pin)
	var b := ViewSpace.local(_ball)
	var along := (b - a).normalized()
	var side := along.orthogonal()
	var thick := (0.06 if heavy else 0.045) * m
	# the bracket on the vehicle's nose
	draw_rect(Rect2(a - Vector2(0.05, 0.05) * m, Vector2(0.1, 0.1) * m), STEEL)
	draw_rect(Rect2(a - Vector2(0.05, 0.05) * m, Vector2(0.1, 0.1) * m), EDGE, false, 0.006 * m)
	# the arms: seen side on, the near arm over the far one, a little apart where they meet the brackets
	var far := -side * 0.012 * m
	draw_line(a + far, b - along * 0.08 * m, PAINT.darkened(0.35), thick, true)
	draw_line(a, b - along * 0.08 * m, EDGE, thick + 0.008 * m, true)
	draw_line(a, b - along * 0.08 * m, PAINT if not heavy else Color("4f5a3a"), thick, true)
	draw_line(a + side * thick * 0.25, b - along * 0.08 * m + side * thick * 0.25, Color(1, 1, 1, 0.25), 0.006 * m, true)   # the lit top of the tube
	# the coupler head over the ball, and a safety chain hanging under the bar
	var head := PackedVector2Array([b - along * 0.12 * m - side * 0.035 * m, b - side * 0.03 * m + along * 0.02 * m, b + side * 0.03 * m + along * 0.02 * m, b - along * 0.12 * m + side * 0.035 * m])
	draw_colored_polygon(head, STEEL)
	draw_polyline(head + PackedVector2Array([head[0]]), EDGE, 0.006 * m, true)
	var sag := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		sag.append(a.lerp(b, t) + Vector2(0.0, 0.09 * m * sin(PI * t)))
	draw_polyline(sag, STEEL_LIGHT.darkened(0.2), 0.008 * m, true)
	draw_circle(a, 0.022 * m, STEEL_LIGHT)   # the pin
	draw_circle(a, 0.01 * m, EDGE)
