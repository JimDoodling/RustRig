class_name FastDraw
## Cheaper stand-ins for CanvasItem drawing calls the rigs, raiders and effects make hundreds of times a frame.
## Godot 4.4 builds a fresh 64-segment polygon (with its own vertex buffers, freed again on the next redraw) for every
## draw_circle; here one shared circle mesh is drawn scaled instead: the same triangles, so it looks the same.

static var _circle: ArrayMesh

static func _circle_mesh() -> ArrayMesh:
	if _circle == null:
		# the same fan Godot's draw_circle makes: 64 segments round a centre point
		const SEG := 64
		var pts := PackedVector2Array()
		pts.resize(SEG + 2)
		for i in SEG + 1:
			var a: float = i * TAU / SEG
			pts[i] = Vector2(cos(a), sin(a))
		pts[SEG + 1] = Vector2.ZERO
		var idx := PackedInt32Array()
		for i in SEG:
			idx.append_array([SEG + 1, i, i + 1])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pts
		arr[Mesh.ARRAY_INDEX] = idx
		_circle = ArrayMesh.new()
		_circle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _circle

## a filled circle, as draw_circle(c, r, col)
static func circle(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if OS.get_environment("FD_OFF") != "":
		ci.draw_circle(c, r, col)
		return
	ci.draw_mesh(_circle_mesh(), null, Transform2D(0.0, Vector2(r, r), 0.0, c), col)
