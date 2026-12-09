class_name TrackArt
extends Node2D
## A crawler track's belt, link by link, round the loop the physics lays it in (or as it stands in the
## garage). Each link is a shoe with its bar across it standing out from the loop and the pins between
## links on the inside; a rubber band is one dark band with its lugs. The links run round as the belt does.
## Redrawn whenever the loop moves.

const STEEL := Color(0.25, 0.24, 0.23)
const STEEL_LIT := Color(0.42, 0.4, 0.37)
const RUBBER := Color(0.12, 0.12, 0.12)
const RUBBER_LIT := Color(0.22, 0.21, 0.2)
const PIN := Color(0.55, 0.54, 0.5)

var _loop := PackedVector2Array()  # the outside of the belt, canvas pixels
var _travel := 0.0                 # pixels the belt has run round
var _pitch := 15.0
var _thick := 6.0
var _grouser := 3.0
var _rubber := false


## link: the belt's entry in the track_links shelf.
func setup(link: Dictionary) -> void:
	_pitch = float(link["pitch"]) * ViewSpace.PIXELS_PER_METRE
	_thick = float(link["thickness"]) * ViewSpace.PIXELS_PER_METRE
	_grouser = float(link["grouser"]) * ViewSpace.PIXELS_PER_METRE
	_rubber = float(link["rubber"]) >= 0.99


## loop: the outside of the belt in canvas pixels, in the order the physics gives it; travel: metres the belt
## has run round (forward driving positive).
func show_loop(loop: PackedVector2Array, travel: float) -> void:
	_loop = loop
	_travel = travel * ViewSpace.PIXELS_PER_METRE
	visible = loop.size() >= 3
	queue_redraw()


func _draw() -> void:
	var n := _loop.size()
	if n < 3:
		return
	# which way is in: the loop runs one way round in the physics (y up), the other on the canvas (y down)
	var area := 0.0
	for k in n:
		area += _loop[k].cross(_loop[(k + 1) % n])
	var turn := 1.0 if area > 0.0 else -1.0
	# the middle of the belt, half its thickness in from the outside
	var middle := PackedVector2Array()
	for k in n:
		var a := _loop[(k + n - 1) % n]
		var b := _loop[k]
		var c := _loop[(k + 1) % n]
		var inward := ((b - a).orthogonal() * turn).normalized() + ((c - b).orthogonal() * turn).normalized()
		middle.append(b + inward.normalized() * _thick * 0.5)
	var closed := middle.duplicate()
	closed.append(middle[0])
	draw_polyline(closed, RUBBER if _rubber else STEEL.darkened(0.35), _thick, true)
	# the links: one every pitch round the loop, carried round as the belt runs (the bottom going back)
	var lengths := PackedFloat64Array([0.0])
	for k in n:
		lengths.append(lengths[k] + middle[k].distance_to(middle[(k + 1) % n]))
	var total: float = lengths[n]
	if total <= _pitch:
		return
	var count := maxi(1, int(total / _pitch))
	var pitch := total / count   # a whole number of links round the loop, as a real track has
	var start := fposmod(-_travel, pitch)
	var edge := 0
	for i in count:
		var s := start + i * pitch
		while edge < n - 1 and lengths[edge + 1] < s:
			edge += 1
		var a := middle[edge]
		var b := middle[(edge + 1) % n]
		var span: float = lengths[edge + 1] - lengths[edge]
		var at := a.lerp(b, (s - lengths[edge]) / span if span > 0.0 else 0.0)
		var along := (b - a).normalized()
		if along.is_zero_approx():  # two corners of the loop on one spot: no way to lay a shoe
			continue
		var out := -(along.orthogonal() * turn)
		_link(at, along, out, pitch)


# One link: its shoe, the bar across it (or a moulded lug) and the pin at its end.
func _link(at: Vector2, along: Vector2, out: Vector2, pitch: float) -> void:
	var half := pitch * 0.47
	var inner := -_thick * 0.5
	var outer := _thick * 0.5
	if _rubber:
		var lug := PackedVector2Array([at + along * -half * 0.45 + out * outer, at + along * half * 0.45 + out * outer,
				at + along * half * 0.3 + out * (outer + _grouser), at + along * -half * 0.3 + out * (outer + _grouser)])
		draw_colored_polygon(lug, RUBBER_LIT)
		return
	var shoe := PackedVector2Array([at + along * -half + out * inner, at + along * half + out * inner,
			at + along * half + out * outer, at + along * -half + out * outer])
	draw_colored_polygon(shoe, STEEL)
	draw_line(at + along * -half + out * outer, at + along * half + out * outer, STEEL_LIT, maxf(1.0, _thick * 0.18), true)
	var bar := PackedVector2Array([at + along * -pitch * 0.1 + out * outer, at + along * pitch * 0.1 + out * outer,
			at + along * pitch * 0.07 + out * (outer + _grouser), at + along * -pitch * 0.07 + out * (outer + _grouser)])
	if _grouser > 0.5:
		draw_colored_polygon(bar, STEEL_LIT)
	draw_circle(at + along * half + out * (inner * 0.4), maxf(1.2, _thick * 0.16), PIN, true, -1.0, true)
