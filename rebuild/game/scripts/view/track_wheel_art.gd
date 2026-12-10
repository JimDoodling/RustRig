class_name TrackWheelArt
extends Node2D
## A wheel of a crawler track on the frame, drawn in its own frame about its axle over the track: the drive
## sprocket, whose teeth reach out from where the links sit on it only as far as the pins in the middle of the
## links (they push on the end connectors, inside the track, never past it); the idler with its spokes, at the
## end of its arm; or a small return roller under the top run. It turns as the belt runs round it.

const IRON := Color(0.28, 0.27, 0.25)
const IRON_LIT := Color(0.46, 0.44, 0.4)
const DARK := Color(0.1, 0.1, 0.1)

var role := "sprocket"
var radius := 30.0   # canvas pixels, to where the links sit on it
var _teeth := 12
var _pins := 33.0    # canvas pixels out to the pins in the middle of the links lying on it
var home := Vector2.ZERO   # where it is drawn on the frame with nothing pushing it (the idler's arm swings it back from there)
var part_id := ""          # the part it is (for its painted picture)
var _picture: Texture2D    # painted by artmaker/make_track_art.py; drawn in code if there is none

const PAINTED := "res://art/parts/tracks/"
const PAINTED_PX_PER_M := 400.0


## metres: out to where the links sit on it; pitch and thickness: the links'; links: the kind of track (its
## sprocket has a tooth for each of its links).
func setup(track_role: String, metres: float, pitch := 0.15, thickness := 0.06, links := "") -> void:
	role = track_role
	var file := PAINTED + ("sprocket_%s_%s.png" % [part_id, links] if role == "sprocket" else "%s_%s.png" % [role, part_id])
	_picture = load(file) if part_id != "" and ResourceLoader.exists(file) else null
	radius = metres * ViewSpace.PIXELS_PER_METRE
	_pins = (metres + 0.5 * thickness) * ViewSpace.PIXELS_PER_METRE
	_teeth = maxi(6, roundi(TAU * (metres + 0.5 * thickness) / pitch))   # one tooth for every link round it
	queue_redraw()


## The belt has run round this far (metres, forward positive): turn to match. (Canvas angles run clockwise.)
func turn_with(travel: float) -> void:
	rotation = travel / maxf(_pins / ViewSpace.PIXELS_PER_METRE, 0.01)


func _draw() -> void:
	if radius < 1.0:  # not sized yet
		return
	if _picture != null:
		var scale := ViewSpace.PIXELS_PER_METRE / PAINTED_PX_PER_M
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale, scale))
		draw_texture(_picture, -_picture.get_size() * 0.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	match role:
		"sprocket":
			# the teeth: from inside the wheel path out to the pins, rounded to sit between the end connectors
			var points := PackedVector2Array()
			var root := radius * 0.86
			for k in _teeth:
				var a := TAU * k / _teeth
				var w := TAU / _teeth
				points.append(Vector2.from_angle(a - w * 0.5) * root)
				points.append(Vector2.from_angle(a - w * 0.2) * (_pins - 1.0))
				points.append(Vector2.from_angle(a) * _pins)
				points.append(Vector2.from_angle(a + w * 0.2) * (_pins - 1.0))
			draw_colored_polygon(points, IRON)
			var closed := points.duplicate()
			closed.append(points[0])
			draw_polyline(closed, DARK, 1.5, true)
			draw_circle(Vector2.ZERO, radius * 0.8, IRON_LIT.darkened(0.15), true, -1.0, true)
			for k in 8:
				draw_circle(Vector2.from_angle(TAU * k / 8.0) * radius * 0.52, radius * 0.06, DARK, true, -1.0, true)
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
