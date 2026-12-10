class_name TrackArt
extends Node2D
## A crawler track's belt, link by link, round the loop the physics lays it in (or as it stands in the
## garage), as real track is seen from the side: each link a steel shoe with its bar (grouser) standing out
## from the loop, a flat wheel path on the inside where the paired road wheels run, the end connectors over
## the pins at each joint (what the sprocket's teeth push on), and the centre guide horn standing up inside
## the loop between the pair of wheels, taller than the wheel path. A rubber band is one dark band with its
## lugs outside and its guide lugs inside. Drawn under the road wheels and the sprocket, idler and rollers, so
## the near wheel of each pair hides the guide it straddles. The links run round as the belt does.

const STEEL := Color(0.25, 0.24, 0.23)
const STEEL_LIT := Color(0.42, 0.4, 0.37)
const STEEL_DARK := Color(0.15, 0.145, 0.14)
const PATH := Color(0.5, 0.49, 0.46)      # the wheel path, polished by the road wheels
const RUBBER := Color(0.12, 0.12, 0.12)
const RUBBER_LIT := Color(0.22, 0.21, 0.2)
const PIN := Color(0.55, 0.54, 0.5)

var _loop := PackedVector2Array()  # the outside of the belt, canvas pixels
var _travel := 0.0                 # pixels the belt has run round
var _step := 0.0                   # pixels it ran round since the last picture (the links are smeared along it)
var _alpha := 1.0                  # how solid the links being drawn are (a smeared link is drawn several times faint)
var _pitch := 15.0
var _thick := 6.0
var _grouser := 3.0
var _guide := 10.0
var _rubber := false
var _padded := false
var _picture: Texture2D            # one link, painted by artmaker/make_track_art.py; drawn in code if there is none
var _picture_middle := Vector2.ZERO   # the middle of the link's band in that picture, its pixels


## link: the belt's entry in the track_links shelf; links: its id there.
func setup(link: Dictionary, links := "") -> void:
	var file := TrackWheelArt.PAINTED + "link_%s.png" % links
	_picture = load(file) if links != "" and ResourceLoader.exists(file) else null
	if _picture != null:   # as make_track_art.py lays a link out: 0.01 m spare above its guide, then the band
		_picture_middle = Vector2(_picture.get_width() * 0.5, (0.01 + float(link.get("guide", 0.1)) + 0.5 * float(link["thickness"])) * TrackWheelArt.PAINTED_PX_PER_M)
	_pitch = float(link["pitch"]) * ViewSpace.PIXELS_PER_METRE
	_thick = float(link["thickness"]) * ViewSpace.PIXELS_PER_METRE
	_grouser = float(link["grouser"]) * ViewSpace.PIXELS_PER_METRE
	_guide = float(link.get("guide", 0.1)) * ViewSpace.PIXELS_PER_METRE
	_rubber = float(link["rubber"]) >= 0.99
	_padded = not _rubber and float(link["rubber"]) > 0.5


## loop: the outside of the belt in canvas pixels, in the order the physics gives it; travel: metres the belt
## has run round (forward driving positive).
func show_loop(loop: PackedVector2Array, travel: float) -> void:
	_loop = loop
	var now := travel * ViewSpace.PIXELS_PER_METRE
	_step = now - _travel
	_travel = now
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
	var turn := -1.0 if area > 0.0 else 1.0   # on the canvas (y down) a loop with a positive area runs clockwise: in is to the right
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
	draw_polyline(closed, RUBBER if _rubber else STEEL_DARK, _thick if _rubber else _thick * 0.5, true)
	# the links: one every pitch round the loop, carried round as the belt runs (the bottom going back)
	var lengths := PackedFloat64Array([0.0])
	for k in n:
		lengths.append(lengths[k] + middle[k].distance_to(middle[(k + 1) % n]))
	var total: float = lengths[n]
	if total <= _pitch:
		return
	var count := maxi(1, int(total / _pitch))
	var pitch := total / count   # a whole number of links round the loop, as a real track has
	# Fast, the links would jump most of a pitch from one picture to the next, and the eye would see them
	# crawl backward or stand still on the ground while the rig drives on (a wagon wheel in a film). So past a
	# third of a pitch a picture they are smeared, drawn a few times faint over the way they came.
	var smear := signf(_step) * minf(absf(_step), pitch)
	var copies := 1 if absf(_step) < pitch * 0.3 else 4
	for c in copies:
		_alpha = 1.0 / (c + 1)   # each copy over the last, so all of them end up about as solid
		_lay(middle, lengths, count, pitch, turn, _travel - smear * c / copies)
	_alpha = 1.0


# The links laid round the middle of the belt, run round by travel (pixels).
func _lay(middle: PackedVector2Array, lengths: PackedFloat64Array, count: int, pitch: float, turn: float, travel: float) -> void:
	var n := middle.size()
	var start := fposmod(-travel, pitch)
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


# A colour as solid as the links being drawn.
func _c(colour: Color) -> Color:
	return Color(colour, colour.a * _alpha)


# One link, centred on at, its pins half a pitch either way along the loop, out pointing away from the loop.
func _link(at: Vector2, along: Vector2, out: Vector2, pitch: float) -> void:
	if _picture != null:
		var scale := ViewSpace.PIXELS_PER_METRE / TrackWheelArt.PAINTED_PX_PER_M
		var stretch := pitch / _pitch   # the links laid round a whole loop are a shade longer or shorter than a pitch
		draw_set_transform_matrix(Transform2D(along * scale * stretch, out * scale, at))
		draw_texture(_picture, -_picture_middle, Color(1, 1, 1, _alpha))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	var half := pitch * 0.5
	var inner := -_thick * 0.5
	var outer := _thick * 0.5
	if _rubber:
		var lug := PackedVector2Array([at + along * -half * 0.45 + out * outer, at + along * half * 0.45 + out * outer,
				at + along * half * 0.3 + out * (outer + _grouser), at + along * -half * 0.3 + out * (outer + _grouser)])
		draw_colored_polygon(lug, _c(RUBBER_LIT))
		var nub := PackedVector2Array([at + along * -half * 0.3 + out * inner, at + along * half * 0.3 + out * inner,
				at + along * half * 0.18 + out * (inner - _guide), at + along * -half * 0.18 + out * (inner - _guide)])
		draw_colored_polygon(nub, _c(RUBBER_LIT))
		return
	# the centre guide horn, standing up into the loop from the middle of the shoe
	var horn := PackedVector2Array([at + along * -half * 0.42 + out * inner, at + along * half * 0.42 + out * inner,
			at + along * half * 0.22 + out * (inner - _guide), at + along * -half * 0.22 + out * (inner - _guide)])
	draw_colored_polygon(horn, _c(STEEL))
	draw_line(at + along * -half * 0.22 + out * (inner - _guide), at + along * half * 0.22 + out * (inner - _guide), _c(STEEL_LIT), maxf(1.0, _thick * 0.12), true)
	# the shoe, a little short of the pins so the joints show
	var shoe := PackedVector2Array([at + along * -half * 0.9 + out * inner, at + along * half * 0.9 + out * inner,
			at + along * half * 0.9 + out * outer, at + along * -half * 0.9 + out * outer])
	draw_colored_polygon(shoe, _c(STEEL))
	# the flat wheel path on the inside, where the road wheels of a pair run either side of the horn
	draw_line(at + along * -half * 0.9 + out * (inner + _thick * 0.1), at + along * half * 0.9 + out * (inner + _thick * 0.1), _c(PATH), maxf(1.0, _thick * 0.2), true)
	if _padded:   # a rubber pad bolted under the shoe
		var pad := PackedVector2Array([at + along * -half * 0.85 + out * outer, at + along * half * 0.85 + out * outer,
				at + along * half * 0.8 + out * (outer + maxf(2.0, _grouser)), at + along * -half * 0.8 + out * (outer + maxf(2.0, _grouser))])
		draw_colored_polygon(pad, _c(RUBBER))
	else:
		draw_line(at + along * -half * 0.9 + out * outer, at + along * half * 0.9 + out * outer, _c(STEEL_LIT), maxf(1.0, _thick * 0.15), true)
		if _grouser > 0.5:
			var bar := PackedVector2Array([at + along * -pitch * 0.12 + out * outer, at + along * pitch * 0.12 + out * outer,
					at + along * pitch * 0.07 + out * (outer + _grouser), at + along * -pitch * 0.07 + out * (outer + _grouser)])
			draw_colored_polygon(bar, _c(STEEL_LIT))
	# the end connector over the pins at its joint with the next link
	var joint := at + along * half
	draw_circle(joint, maxf(1.5, _thick * 0.34), _c(STEEL_DARK), true, -1.0, true)
	draw_circle(joint, maxf(1.0, _thick * 0.16), _c(PIN), true, -1.0, true)
