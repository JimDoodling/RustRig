class_name PodArt
extends Node2D
## A track pod on a wheel station's hub (TrackPods), drawn about the hub in the pod's own frame: the rubber band
## round it, the corner idlers and bogie wheels it runs on, the frame (a triangle from the hub down to the corner
## idlers, the lower rail, the bogie rockers) and the sprocket on the hub driving the band. The whole pod turns
## about the hub as the physics tips it; the band runs round and the wheels turn with it.

var _belt: TrackArt
var _sprocket: TrackWheelArt
var _wheels: Array[TrackWheelArt] = []
var _loop := PackedVector2Array()   # the outside of the band, canvas pixels in the pod's own frame
var _frame_points := PackedVector2Array()   # the frame drawn in code, when it has no painted picture
var _frame_picture: Texture2D
var _frame_at := Vector2.ZERO        # where the picture's top left goes, pixels from the hub


func setup(id: String, pod: Dictionary) -> void:
	var belt: Dictionary = pod["belt"]
	_belt = TrackArt.new()
	_belt.setup(TrackPods.link(pod), id)
	add_child(_belt)
	for point in TrackPods.loop(pod):
		_loop.append(ViewSpace.local(point))
	var xs := []
	for wheel: Array in pod["wheels"]:
		xs.append(float(wheel[0]))
	for wheel: Array in pod["wheels"]:
		var art := TrackWheelArt.new()
		art.part_id = id
		var corner: bool = float(wheel[0]) == float(xs.min()) or float(wheel[0]) == float(xs.max())
		art.setup("idler" if corner else "roller", float(wheel[2]), belt["pitch"], belt["thickness"], id)
		art.position = ViewSpace.local(Vector2(wheel[0], wheel[1]))
		add_child(art)
		_wheels.append(art)
	var file := TrackPods.PAINTED + "pod_frame_%s.png" % id
	_frame_picture = load(file) if ResourceLoader.exists(file) else null
	_frame_at = ViewSpace.local(TrackPods.frame_corner(pod))
	var frame := Node2D.new()   # drawn over the wheels, under the sprocket
	frame.draw.connect(_draw_frame.bind(frame, pod))
	add_child(frame)
	_sprocket = TrackWheelArt.new()
	_sprocket.part_id = id
	_sprocket.setup("sprocket", float(pod["sprocket_radius"]), belt["pitch"], belt["thickness"], id)
	add_child(_sprocket)
	show_travel(0.0)


## travel: metres the band has run round (forward positive).
func show_travel(travel: float) -> void:
	_belt.show_loop(_loop, travel)
	_sprocket.turn_with(travel)
	for wheel in _wheels:
		wheel.turn_with(travel)


func _draw_frame(on: Node2D, pod: Dictionary) -> void:
	if _frame_picture != null:
		var scale := ViewSpace.PIXELS_PER_METRE / TrackWheelArt.PAINTED_PX_PER_M
		on.draw_set_transform(_frame_at, 0.0, Vector2(scale, scale))
		on.draw_texture(_frame_picture, Vector2.ZERO)
		on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var corners := [Vector2.ZERO]
	for wheel: Array in pod["wheels"]:
		corners.append(Vector2(wheel[0], wheel[1]))
	var points := PackedVector2Array()
	for p: Vector2 in corners:
		points.append(ViewSpace.local(p))
	var hull := Geometry2D.convex_hull(points)
	on.draw_colored_polygon(hull, Color(0.3, 0.32, 0.33))
	on.draw_polyline(hull, Color(0.1, 0.1, 0.1), 2.0, true)
