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

## a thick polyline, as draw_polyline(pts, col, width): the same triangle strip Godot builds (mitred joints, clamped
## at 3x), sent as one quad primitive per segment so no vertex buffer is made. Thin or antialiased lines go to Godot.
static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, width := -1.0, aa := false) -> void:
	var n := pts.size()
	if width < 0.0 or aa or n < 2 or OS.get_environment("FD_LINE_OFF") != "":
		ci.draw_polyline(pts, col, width, aa)
		return
	var loop: bool = pts[0].is_equal_approx(pts[n - 1])
	var first := Vector2.ZERO
	for i in range(1, n):
		first = (pts[i] - pts[i - 1]).normalized()
		if not first.is_zero_approx():
			break
	var last := Vector2.ZERO
	for i in range(n - 1, 0, -1):
		last = (pts[i] - pts[i - 1]).normalized()
		if not last.is_zero_approx():
			break
	var hw := width * 0.5
	var cols := PackedColorArray([col])
	var uvs := PackedVector2Array()
	var prev := Vector2.ZERO
	var pl := Vector2.ZERO
	var pr := Vector2.ZERO
	for i in n:
		var seg: Vector2
		if i == n - 1:
			seg = prev
		else:
			seg = (pts[i + 1] - pts[i]).normalized()
			if seg.is_zero_approx():
				seg = prev
		if i == 0 and loop:
			prev = last
		elif i == n - 1 and loop:
			prev = first
		var off: Vector2
		if i == 0 and not loop:
			off = first.orthogonal()
		elif i == n - 1 and not loop:
			off = last.orthogonal()
		else:
			# Godot's compute_polyline_edge_offset_clamped
			var bis: Vector2 = (prev * seg.length() - seg * prev.length()).normalized()
			var ln := 1.0
			var s: float = sin(atan2(bis.cross(prev), bis.dot(prev)))
			if not is_zero_approx(s) and not seg.is_equal_approx(prev):
				ln = clampf(1.0 / s, -3.0, 3.0)
			else:
				bis = seg.orthogonal()
			if bis.is_zero_approx():
				bis = seg.orthogonal()
			off = bis * ln
		var l: Vector2 = pts[i] + off * hw
		var r: Vector2 = pts[i] - off * hw
		if i > 0:
			ci.draw_primitive(PackedVector2Array([pl, pr, r, l]), cols, uvs)
		pl = l
		pr = r
		prev = seg

## an arc, as draw_arc(c, r, a0, a1, n, col, width): the same points, then polyline() above
static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, width := -1.0, aa := false) -> void:
	if width < 0.0 or aa or n < 2:
		ci.draw_arc(c, r, a0, a1, n, col, width, aa)
		return
	var pts := PackedVector2Array()
	pts.resize(n)
	var da: float = clampf(a1 - a0, -TAU, TAU)
	for i in n:
		var th: float = (i / (n - 1.0)) * da + a0
		pts[i] = c + Vector2(cos(th), sin(th)) * r
	polyline(ci, pts, col, width, aa)
