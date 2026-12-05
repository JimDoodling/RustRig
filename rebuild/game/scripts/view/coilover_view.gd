class_name CoiloverView
extends Node2D
## A coilover between its two eyes: body, shaft and a spring that really shortens. Redrawn as it moves.

const BODY := Color(0.34, 0.36, 0.4)
const SHAFT := Color(0.82, 0.84, 0.86)
const SPRING := Color(0.9, 0.7, 0.13)
const COILS := 9

var _top := Vector2.ZERO
var _bottom := Vector2.ZERO
var _body_length := 50.0


func setup(coilover: Dictionary) -> void:
	_body_length = coilover["compressed"] * 0.8 * ViewSpace.PIXELS_PER_METRE


## Both eyes in canvas pixels.
func show_between(top: Vector2, bottom: Vector2) -> void:
	if top.is_equal_approx(_top) and bottom.is_equal_approx(_bottom):
		return
	_top = top
	_bottom = bottom
	queue_redraw()


func _draw() -> void:
	var along := (_bottom - _top).normalized()
	var across := along.orthogonal()
	var px := ViewSpace.PIXELS_PER_METRE
	var body_end := _top + along * _body_length
	draw_line(body_end, _bottom, SHAFT.darkened(0.5), 0.028 * px, true)
	draw_line(body_end, _bottom, SHAFT, 0.018 * px, true)
	draw_line(_top, body_end, BODY.darkened(0.55), 0.07 * px, true)
	draw_line(_top, body_end, BODY, 0.055 * px, true)
	draw_line(_top + across * 0.012 * px, body_end + across * 0.012 * px, BODY.lightened(0.25), 0.012 * px, true)
	# The spring sits between the top hat and the lower seat on the shaft. Side-on, each coil shows as a
	# bar slanting one way across the front and, darker, back the other way behind.
	var from := _top + along * 0.07 * px
	var to := _bottom - along * 0.07 * px
	var half := across * 0.05 * px
	var pitch := (to - from) / COILS
	for k in COILS:
		var start := from + pitch * k
		draw_line(start + half, start + pitch * 0.5 - half, SPRING.darkened(0.5), 0.02 * px, true)
	for k in COILS:
		var start := from + pitch * (k + 0.5)
		draw_line(start - half, start + pitch * 0.5 + half, SPRING.darkened(0.6), 0.03 * px, true)
		draw_line(start - half, start + pitch * 0.5 + half, SPRING, 0.022 * px, true)
	TubeArt.bolt(self, _top, 0.03 * px)
	TubeArt.bolt(self, _bottom, 0.03 * px)
