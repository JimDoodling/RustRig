class_name ShaftView
extends Node2D
## A prop shaft from the transfer case to an axle. It follows the axle as the suspension moves and a
## seam along it shows it turning.

const STEEL := Color(0.4, 0.4, 0.42)
const RADIUS := 0.038  # metres

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _turn := 0.0


## Both ends in canvas pixels; turn is the shaft's angle in radians.
func show_between(from: Vector2, to: Vector2, turn: float) -> void:
	_from = from
	_to = to
	_turn = turn
	queue_redraw()


func _draw() -> void:
	var r := RADIUS * ViewSpace.PIXELS_PER_METRE
	var across := (_to - _from).normalized().orthogonal()
	draw_line(_from, _to, STEEL.darkened(0.6), r * 2.0 + 2.0, true)
	draw_line(_from, _to, STEEL, r * 2.0, true)
	for seam in 2:  # two seams half a turn apart; only the one facing us shows
		var angle := _turn + seam * PI
		if cos(angle) > 0.0:
			var offset := across * sin(angle) * r * 0.9
			draw_line(_from + offset, _to + offset, STEEL.lightened(0.45), maxf(1.0, r * 0.3 * cos(angle)), true)
	for end: Vector2 in [_from, _to]:  # universal joints
		draw_circle(end, r * 1.5, STEEL.darkened(0.6), true, -1.0, true)
		draw_circle(end, r * 1.15, STEEL.darkened(0.15), true, -1.0, true)
