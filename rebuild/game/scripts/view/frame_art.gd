class_name FrameArt
extends Node2D
## A rig's welded tube frame, drawn once in the rig's own frame and then only moved.
##
## Each line of tube is drawn whole, as a frame is built: of the tubes that meet at a joint, the two most
## nearly in line are one tube bent there (an elbow), and the others butt onto it. A line runs on through
## whatever bends blows have put in it too: a bow is rounded into a curve, a kink is a crisp fold with a
## crease where the wall has buckled in. The whole frame is laid down a coat at a time (outline, paint,
## shade, shine), so where tubes meet they run into one another like welded pipe: no knuckle at the
## joint, and the shade and shine of a tube stop where it butts onto another.

const RUSTING := preload("res://shaders/tube.gdshader")
const LIGHT := Vector2(-0.33, -0.94)   # where the light comes from on the canvas: above, a little from the left
const WELD := 1.15            # tube radii from a joint's middle at which a butting tube's shade and shine stop, at the least
const LONGEST_WELD := 3.5     # and at the most, where it meets the tube it butts onto at a slant
const KINK_EASED := 1.3       # tube radii each side of a kink that its fold is eased over
const ELBOW := 2.5            # tube radii each side of a corner between two tubes that its elbow is eased over
const TIGHT_ELBOW := 1.0      # the same where other tubes butt onto the corner, which they must still cover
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
	var ends := {}   # for each welded joint, the lengths of tube that end there: each [which run, the way it leaves, the way it left as built]
	for k in runs.size():
		var run := runs[k]
		for end: Array in [[run[0], run[1], run[run.size() - 1]], [run[run.size() - 1], run[run.size() - 2], run[0]]]:
			if not ends.has(end[0]):
				ends[end[0]] = []
			ends[end[0]].append([k, (model.nodes[end[1]] - model.nodes[end[0]]).normalized(), (RigBend.built_at(model, end[2]) - RigBend.built_at(model, end[0])).normalized()])
	# the two at each joint that are one tube bent through it: the two most nearly in line as the rig was
	# built, so that no blow changes which they are
	var through := {}
	for joint: String in ends:
		var at: Array = ends[joint]
		var best := 2.0
		for i in at.size():
			for k in range(i + 1, at.size()):
				if (at[i][2] as Vector2).dot(at[k][2]) < best:
					best = (at[i][2] as Vector2).dot(at[k][2])
					through[joint] = [at[i], at[k]]
	for found: Array in _chains(runs, through):
		var chain: PackedStringArray = found[0]
		var closed: bool = found[1]
		var places := PackedVector2Array()
		for node in chain:
			places.append(ViewSpace.local(model.nodes[node]))
		# a ring of tube has no end to start from: it starts and ends half way along its first piece
		var line := PackedVector2Array([(places[0] + places[1]) * 0.5 if closed else places[0]])
		for k in range(1, places.size() if closed else places.size() - 1):
			var at := places[k]
			var before := places[k - 1]
			var after := places[1 if k == places.size() - 1 else k + 1]
			# a bend is eased over half the tube each side of it; a kink or an elbow, over no more than a tube's width or so
			var eased := 0.5 * minf(before.distance_to(at), at.distance_to(after))
			var kinked := model.is_bend(chain[k]) and RigBend.is_kink(model, chain[k], metal)
			if kinked:
				eased = minf(eased, KINK_EASED * _radius)
			elif not model.is_bend(chain[k]):
				eased = minf(eased, (ELBOW if ends[chain[k]].size() == 2 else TIGHT_ELBOW) * _radius)
			var from := at + (before - at).normalized() * eased
			var to := at + (after - at).normalized() * eased
			for step in CURVE_STEPS + 1:
				var t := float(step) / CURVE_STEPS
				line.append(from.lerp(at, t).lerp(at.lerp(to, t), t))
			if kinked:
				var middle := (from + at * 2.0 + to) * 0.25
				var inside := ((before - at).normalized() + (after - at).normalized()).normalized()
				_creases.append(PackedVector2Array([middle - inside * _radius * 0.15, middle + inside * _radius]))
		line.append(line[0] if closed else places[places.size() - 1])
		_lines.append(line)
		# shade and shine stop where the tube butts onto another: at that tube's skin, which is further out the more it slants
		var cut_back := [0.0, 0.0]
		for end in 0 if closed else 2:
			var joint := chain[0] if end == 0 else chain[chain.size() - 1]
			var way: Vector2 = (model.nodes[chain[1 if end == 0 else chain.size() - 2]] - model.nodes[joint]).normalized()
			cut_back[end] = WELD
			for onto: Array in through.get(joint, []):
				cut_back[end] = maxf(cut_back[end], minf(LONGEST_WELD, 1.0 / maxf(absf(way.cross(onto[1])), 0.01)))
			cut_back[end] *= _radius
		var strip := _cut_back(line, cut_back[0], cut_back[1])
		if strip.size() >= 2:
			_strips.append(strip)
	queue_redraw()


# The lengths of tube joined end to end at every joint that two of them run through as one (through: for
# such a joint, the two, each as [which run, ...]). Each line of tube comes back as [its points in order,
# whether it is a ring: a line that runs on into its own other end].
static func _chains(runs: Array[PackedStringArray], through: Dictionary) -> Array:
	var out := []
	var used := {}
	for first in runs.size():
		if used.has(first):
			continue
		used[first] = true
		var chain := runs[first].duplicate()
		var last := [first, first]   # the run at the chain's tail, and at its head
		var ring := false
		for forward: bool in [true, false]:
			while not ring:
				var end := chain[chain.size() - 1] if forward else chain[0]
				var next := -1
				for pair: Array in through.get(end, []):
					if pair[0] == last[0 if forward else 1]:
						for other: Array in through[end]:
							next = other[0] if other[0] != pair[0] else next
				if next >= 0 and used.has(next):
					ring = chain.size() > 2 and next == last[1 if forward else 0] and chain[0] == chain[chain.size() - 1]
					break
				if next < 0:
					break
				used[next] = true
				last[0 if forward else 1] = next
				var more := runs[next].duplicate()
				if (more[0] == end) != forward:
					more.reverse()
				if forward:
					chain.append_array(more.slice(1))
				else:
					chain = more.slice(0, more.size() - 1) + chain
		out.append([chain, ring])
	return out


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
