class_name GripArt
extends Node2D
## Studs or snow chains on a tyre, drawn over it and turning with it (data/parts.json tyre_grips). Chains: cross
## chains over the tread every so often, joined by the side chain along the shoulder; studs: a row of small steel
## heads round the tread.

const STEEL := Color(0.62, 0.63, 0.64)
const DARK := Color(0.2, 0.2, 0.21)

var _kind := ""
var _radius := 0.47      # m, the tyre's outside
var _sidewall := 0.2     # m


func setup(kind: String, radius: float, sidewall: float) -> void:
	_kind = kind
	_radius = radius
	_sidewall = sidewall
	queue_redraw()


func _draw() -> void:
	var px := ViewSpace.PIXELS_PER_METRE
	var outside := _radius * px
	if _kind == "studs":
		var count := roundi(TAU * _radius / 0.07)
		for k in count:
			var a := TAU * k / count
			var at := Vector2(cos(a), sin(a)) * (outside - 0.02 * px)
			draw_circle(at, 0.012 * px, DARK)
			draw_circle(at + Vector2(-0.003, -0.003) * px, 0.0065 * px, STEEL)
		return
	# chains: a side chain along the shoulder, a cross chain over the tread every so far
	var shoulder := outside - minf(_sidewall * 0.45, 0.09) * px
	var links := roundi(TAU * _radius / 0.05)
	for k in links:
		var a := TAU * k / links
		var b := TAU * (k + 0.8) / links
		draw_line(Vector2(cos(a), sin(a)) * shoulder, Vector2(cos(b), sin(b)) * shoulder, DARK, 0.03 * px)
		draw_line(Vector2(cos(a), sin(a)) * shoulder, Vector2(cos(b), sin(b)) * shoulder, STEEL, 0.013 * px)
	var crosses := maxi(8, roundi(TAU * _radius / 0.22))
	for k in crosses:
		var a := TAU * (k + 0.5) / crosses
		var way := Vector2(cos(a), sin(a))
		var along := Vector2(-way.y, way.x)
		var from := way * shoulder
		var to := way * (outside + 0.006 * px)
		for n in 5:   # links standing over the tread, turned this way and that
			var p := from.lerp(to, (n + 0.5) / 5.0) + along * (0.012 * px if n % 2 == 0 else -0.012 * px)
			draw_circle(p, 0.021 * px, DARK)
			draw_circle(p, 0.012 * px, STEEL)
