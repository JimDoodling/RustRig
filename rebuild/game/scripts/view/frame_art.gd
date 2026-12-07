class_name FrameArt
extends Node2D
## A rig's welded tube frame, drawn once in the rig's own frame and then only moved.
##
## Each length of tube is one line from welded joint to welded joint, through whatever bends blows have
## put in it: a bow is rounded into a curve, a kink is a crisp fold with a crease where the wall has
## buckled in. The whole frame is laid down a coat at a time (outline, paint, shade, shine), so where
## tubes meet they run into one another like welded pipe: no knuckle at the joint, and the shade and shine
## of a tube stop short where it butts onto another.

const RUSTING := preload("res://shaders/tube.gdshader")
const LIGHT := Vector2(-0.33, -0.94)   # where the light comes from on the canvas: above, a little from the left
const STRAIGHT_ON := -0.94    # two tubes at a joint are one tube running through if their ways are this near opposite (cosine)
const WELD := 1.15            # tube radii from a joint's middle at which a tube's shade and shine stop
const KINK_EASED := 1.3       # tube radii each side of a kink that its fold is eased over
const CURVE_STEPS := 6

var _lines: Array[PackedVector2Array] = []    # each length of tube down its middle, canvas pixels
var _strips: Array[PackedVector2Array] = []   # the same, cut back at the welds: where shade and shine run
var _creases: Array[PackedVector2Array] = []  # each kink's crease: from the tube's middle to its inside edge
var _radius := 2.2
var _paint := Color.WHITE


func setup(model: RigModel, paint: Color) -> void:
	if model.rust > 0.0:
		var look := ShaderMaterial.new()
		look.shader = RUSTING
		look.set_shader_parameter("paint", paint)
		look.set_shader_parameter("wear", model.rust)
		material = look
	else:
		material = null
	_radius = model.tube_radius() * ViewSpace.PIXELS_PER_METRE
	_paint = paint
	_lines.clear()
	_strips.clear()
	_creases.clear()
	var metal := RigBend.steel(model)
	var runs := model.runs()
	var leaving := {}   # for each welded joint, the ways its tubes leave it
	for run in runs:
		for end: Array in [[run[0], run[1]], [run[run.size() - 1], run[run.size() - 2]]]:
			if not leaving.has(end[0]):
				leaving[end[0]] = PackedVector2Array()
			leaving[end[0]].append((model.nodes[end[1]] - model.nodes[end[0]]).normalized())
	for run in runs:
		var line := PackedVector2Array([ViewSpace.local(model.nodes[run[0]])])
		for k in range(1, run.size() - 1):
			var before := line[line.size() - 1]
			var at := ViewSpace.local(model.nodes[run[k]])
			var after := ViewSpace.local(model.nodes[run[k + 1]])
			var kinked := RigBend.is_kink(model, run[k], metal)
			# the bend is eased over half the tube each side of it; a kink, over no more than a tube's width or so
			var eased := 0.5 * minf(ViewSpace.local(model.nodes[run[k - 1]]).distance_to(at), at.distance_to(after))
			if kinked:
				eased = minf(eased, KINK_EASED * _radius)
			var from := at + (before - at).normalized() * minf(eased, before.distance_to(at))
			var to := at + (after - at).normalized() * eased
			for step in CURVE_STEPS + 1:
				var t := float(step) / CURVE_STEPS
				line.append(from.lerp(at, t).lerp(at.lerp(to, t), t))
			if kinked:
				var middle := (from + at * 2.0 + to) * 0.25
				var inside := ((before - at).normalized() + (after - at).normalized()).normalized()
				_creases.append(PackedVector2Array([middle - inside * _radius * 0.15, middle + inside * _radius]))
		line.append(ViewSpace.local(model.nodes[run[run.size() - 1]]))
		_lines.append(line)
		# shade and shine stop at a weld, unless the tube runs straight on through the joint
		var cut_back := [0.0, 0.0]
		for end in 2:
			var way: Vector2 = (model.nodes[run[1]] - model.nodes[run[0]]).normalized() if end == 0 else (model.nodes[run[run.size() - 2]] - model.nodes[run[run.size() - 1]]).normalized()
			var through := false
			for other: Vector2 in leaving[run[0] if end == 0 else run[run.size() - 1]]:
				through = through or other.dot(way) < STRAIGHT_ON
			cut_back[end] = 0.0 if through else WELD * _radius
		var strip := _cut_back(line, cut_back[0], cut_back[1])
		if strip.size() >= 2:
			_strips.append(strip)
	queue_redraw()


func _draw() -> void:
	var edge := _paint.darkened(0.6)
	for line in _lines:
		draw_polyline(line, edge, _radius * 2.0 + 2.5, true)
		draw_circle(line[0], _radius + 1.25, edge, true, -1.0, true)
		draw_circle(line[line.size() - 1], _radius + 1.25, edge, true, -1.0, true)
	for line in _lines:
		draw_polyline(line, _paint, _radius * 2.0, true)
		draw_circle(line[0], _radius, _paint, true, -1.0, true)
		draw_circle(line[line.size() - 1], _radius, _paint, true, -1.0, true)
	for strip in _strips:
		for piece in _beside(strip, -0.55 * _radius):
			draw_polyline(piece, _paint.darkened(0.28), _radius * 0.6, true)
		for piece in _beside(strip, 0.4 * _radius):
			draw_polyline(piece, _paint.lightened(0.3), _radius * 0.45, true)
	for crease in _creases:
		draw_line(crease[0], crease[1], _paint.darkened(0.7), maxf(1.0, _radius * 0.3), true)


# A line with a length taken off each end.
static func _cut_back(line: PackedVector2Array, from_start: float, from_end: float) -> PackedVector2Array:
	var whole := 0.0
	for k in line.size() - 1:
		whole += line[k].distance_to(line[k + 1])
	var out := PackedVector2Array()
	if whole <= from_start + from_end + 1.0:
		return out
	var gone := 0.0
	for k in line.size() - 1:
		var piece := line[k].distance_to(line[k + 1])
		var first := clampf(from_start - gone, 0.0, piece)
		var last := clampf(whole - from_end - gone, 0.0, piece)
		if last > first and piece > 0.0:
			if out.is_empty():
				out.append(line[k].lerp(line[k + 1], first / piece))
			out.append(line[k].lerp(line[k + 1], last / piece))
		gone += piece
	return out


# A line moved `by` pixels to its lit side (or, less than nothing, to its dark side). Where the line turns
# through the way the light falls, its lit side changes over, and the line is given back in pieces.
static func _beside(line: PackedVector2Array, by: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var piece := PackedVector2Array()
	var last := Vector2.ZERO
	for k in line.size():
		var lit := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized().orthogonal()
		if lit.dot(LIGHT) < 0.0:
			lit = -lit
		if not piece.is_empty() and lit.dot(last) < 0.0:
			if piece.size() >= 2:
				out.append(piece)
			piece = PackedVector2Array()
		piece.append(line[k] + lit * by)
		last = lit
	if piece.size() >= 2:
		out.append(piece)
	return out
