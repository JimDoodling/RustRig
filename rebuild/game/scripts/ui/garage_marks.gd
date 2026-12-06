class_name GarageMarks
extends Control
## The garage's pen. Draws marks over the rig (handles, lines being drawn, what is not held) at places
## given in rig metres. Whoever owns it sets `painter`, which is called with this pen whenever the marks
## need drawing again.

const INK := Color(0.93, 0.9, 0.84)
const GOOD := Color(0.45, 0.85, 0.4)
const WARN := Color(1.0, 0.72, 0.2)
const BAD := Color(0.95, 0.3, 0.22)

var painter := Callable()
var _view: GarageView
var _font: Font = ThemeDB.fallback_font


func _init(view: GarageView) -> void:
	_view = view
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)


func line(a: Vector2, b: Vector2, colour: Color, width := 2.0) -> void:
	draw_line(_view.to_screen(a), _view.to_screen(b), colour, width, true)


func path(points: PackedVector2Array, colour: Color, width := 2.0) -> void:
	for k in points.size() - 1:
		line(points[k], points[k + 1], colour, width)


## A ring a fixed number of pixels across, whatever the zoom: a handle.
func ring(at: Vector2, radius := 7.0, colour := INK, width := 2.0) -> void:
	draw_arc(_view.to_screen(at), radius, 0.0, TAU, 24, colour, width, true)


func dot(at: Vector2, radius := 4.0, colour := INK) -> void:
	draw_circle(_view.to_screen(at), radius, colour, true, -1.0, true)


## A circle of a real size, in metres.
func circle(at: Vector2, radius: float, colour: Color, width := 2.0) -> void:
	draw_arc(_view.to_screen(at), radius * _view.pixels_per_metre, 0.0, TAU, 48, colour, width, true)


## The outline of a box given in metres.
func box(rect: Rect2, colour: Color, width := 2.0) -> void:
	var a := _view.to_screen(Vector2(rect.position.x, rect.end.y))
	var b := _view.to_screen(Vector2(rect.end.x, rect.position.y))
	draw_rect(Rect2(a, b - a), colour, false, width)


func label(at: Vector2, text: String, colour := INK, nudge := Vector2(12.0, -12.0)) -> void:
	var where := _view.to_screen(at) + nudge
	draw_string_outline(_font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, 5, Color(0.07, 0.07, 0.08, 0.9))
	draw_string(_font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, colour)
