class_name StrapRatchet
extends Node2D
## The ratchet buckle that pulls a tie-down strap tight (CarriedRig's straps), drawn side on as one reads at a
## glance: a steel frame with the webbing wound on its spool, the handle lying back along the strap with a
## black grip, and the strap's end hooked onto the deck by a steel J hook. Drawn along +x (up the strap, from
## the deck toward the tyre), in pixels at ViewSpace.PIXELS_PER_METRE; set `hook_only` for the plain hook at
## the strap's other end.

const STEEL := Color("9aa0a6")
const STEEL_DARK := Color("4a4f55")
const STEEL_LIGHT := Color("d7dbe0")
const HANDLE := Color("c0392b")      # the handle's paint
const GRIP := Color("1d1d1f")
const WOUND := Color("b8871a")       # webbing wound on the spool: the strap's colour, in shade
const EDGE := Color("17181a")

var hook_only := false


func _draw() -> void:
	var m := ViewSpace.PIXELS_PER_METRE
	_hook(m)
	if hook_only:
		return
	var outline := 0.004 * m
	# the frame: two side plates seen as one, from the hook's eye up past the spool
	var frame := PackedVector2Array([Vector2(0.03, -0.014), Vector2(0.17, -0.02), Vector2(0.185, -0.012), Vector2(0.185, 0.012),
			Vector2(0.17, 0.02), Vector2(0.03, 0.014)])
	for i in frame.size():
		frame[i] *= m
	draw_colored_polygon(frame, STEEL)
	draw_polyline(frame + PackedVector2Array([frame[0]]), EDGE, outline, true)
	draw_line(Vector2(0.04, -0.007) * m, Vector2(0.17, -0.011) * m, STEEL_LIGHT, 0.003 * m, true)   # the plate's lit edge
	# the spool, with the strap wound round it
	var spool := Vector2(0.15, 0.0) * m
	draw_circle(spool, 0.026 * m, WOUND)
	draw_arc(spool, 0.026 * m, 0.0, TAU, 20, EDGE, outline, true)
	draw_arc(spool, 0.018 * m, 0.0, TAU, 16, WOUND.darkened(0.35), 0.002 * m, true)   # a turn of webbing
	draw_circle(spool, 0.009 * m, STEEL_DARK)
	draw_circle(spool, 0.004 * m, STEEL_LIGHT)
	# the handle: pivoted on the spool, lying back down the strap, raised a little off it
	var turn := Vector2.from_angle(deg_to_rad(-20.0))
	var along := func(x: float, y: float) -> Vector2: return spool + (turn * x + turn.orthogonal() * y) * m
	var handle := PackedVector2Array([along.call(0.0, -0.016), along.call(-0.12, -0.012), along.call(-0.12, 0.012), along.call(0.0, 0.016)])
	draw_colored_polygon(handle, HANDLE)
	draw_polyline(handle + PackedVector2Array([handle[0]]), EDGE, outline, true)
	var grip := PackedVector2Array([along.call(-0.08, -0.015), along.call(-0.15, -0.013), along.call(-0.155, 0.0), along.call(-0.15, 0.013), along.call(-0.08, 0.015)])
	draw_colored_polygon(grip, GRIP)
	for k in 3:   # ridges on the grip
		var x := -0.095 - 0.017 * k
		draw_line(along.call(x, -0.012), along.call(x, 0.012), GRIP.lightened(0.25), 0.002 * m, true)
	draw_circle(spool, 0.006 * m, STEEL_LIGHT)   # the pivot pin, over the handle
	# the release catch on top of the handle by the pivot
	draw_line(along.call(-0.02, -0.017), along.call(-0.045, -0.024), STEEL, 0.006 * m, true)


# The J hook at x = 0: a steel bar bent under the deck's edge, its eye taking the strap.
func _hook(m: float) -> void:
	var eye := Vector2(0.03, 0.0) * m
	var hook := PackedVector2Array()
	for step in 9:   # the bend, from the shank round under to the tip
		hook.append(Vector2.from_angle(lerpf(-PI * 0.5, PI * 0.75, step / 8.0)) * 0.018 * m + Vector2(-0.01, 0.0) * m)
	hook.insert(0, eye + Vector2(0.0, -0.0) * m)
	draw_polyline(hook, EDGE, 0.011 * m, true)
	draw_polyline(hook, STEEL, 0.007 * m, true)
	draw_circle(eye, 0.008 * m, STEEL_DARK)
	draw_circle(eye, 0.004 * m, STEEL_LIGHT)
