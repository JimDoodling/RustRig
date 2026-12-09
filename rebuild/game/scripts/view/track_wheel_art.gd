class_name TrackWheelArt
extends Node2D
## A wheel of a crawler track bolted to the frame, drawn in its own frame about its axle: the drive sprocket
## with its teeth, the idler with its spokes, or a small return roller. It turns as the belt runs round it.

const IRON := Color(0.28, 0.27, 0.25)
const IRON_LIT := Color(0.46, 0.44, 0.4)
const DARK := Color(0.1, 0.1, 0.1)

var role := "sprocket"
var radius := 30.0   # canvas pixels, to where the links sit on it
var _teeth := 12


func setup(track_role: String, metres: float, pitch := 0.15) -> void:
	role = track_role
	radius = metres * ViewSpace.PIXELS_PER_METRE
	_teeth = maxi(6, roundi(TAU * metres / pitch))
	queue_redraw()


## The belt has run round this far (metres, forward positive): turn to match. (Canvas angles run clockwise.)
func turn_with(travel: float) -> void:
	rotation = travel / maxf(radius / ViewSpace.PIXELS_PER_METRE, 0.01)


func _draw() -> void:
	if radius < 1.0:  # not sized yet
		return
	match role:
		"sprocket":
			var points := PackedVector2Array()
			for k in _teeth * 4:
				var a := TAU * k / (_teeth * 4)
				var tooth := k % 4 == 1 or k % 4 == 2
				points.append(Vector2.from_angle(a) * radius * (1.1 if tooth else 0.88))
			draw_colored_polygon(points, IRON)
			var closed := points.duplicate()
			closed.append(points[0])
			draw_polyline(closed, DARK, 1.5, true)
			draw_circle(Vector2.ZERO, radius * 0.72, IRON_LIT.darkened(0.15), true, -1.0, true)
			for k in 8:
				draw_circle(Vector2.from_angle(TAU * k / 8.0) * radius * 0.5, radius * 0.06, DARK, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.3, IRON, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.14, IRON_LIT, true, -1.0, true)
		"idler":
			draw_circle(Vector2.ZERO, radius, DARK, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.95, IRON, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.82, IRON_LIT.darkened(0.25), true, -1.0, true)
			for k in 5:
				draw_circle(Vector2.from_angle(TAU * k / 5.0) * radius * 0.52, radius * 0.17, DARK.lightened(0.05), true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.26, IRON, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.12, IRON_LIT, true, -1.0, true)
		_:
			draw_circle(Vector2.ZERO, radius, DARK, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.85, IRON_LIT, true, -1.0, true)
			draw_circle(Vector2.ZERO, radius * 0.35, IRON, true, -1.0, true)
			draw_line(Vector2(-radius * 0.6, 0), Vector2(radius * 0.6, 0), IRON.darkened(0.3), 1.5, true)
