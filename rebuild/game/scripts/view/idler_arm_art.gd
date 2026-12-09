class_name IdlerArmArt
extends Node2D
## The idler's arm, drawn on the frame under the idler: a crank hung from a pivot bracket above the idler,
## and the track adjuster pushing on it from inboard, a grease cylinder with the recoil spring round its rod.
## When the belt pulls hard enough the arm swings back toward the sprocket and the spring is squeezed.

const IRON := Color(0.3, 0.29, 0.27)
const IRON_LIT := Color(0.5, 0.48, 0.44)
const DARK := Color(0.1, 0.1, 0.1)
const SPRING := Color(0.62, 0.5, 0.18)

var _arm := {}   # RigTrack.idler_arm, metres in the rig's frame
var _crank: Texture2D = _painted("idler_arm.png")
var _barrel: Texture2D = _painted("adjuster.png")


static func _painted(file: String) -> Texture2D:
	var path := TrackWheelArt.PAINTED + file
	return load(path) if ResourceLoader.exists(path) else null


## arm: what RigTrack.idler_arm gives, with the idler where it is now.
func show_arm(arm: Dictionary) -> void:
	_arm = arm
	queue_redraw()


func _draw() -> void:
	if _arm.is_empty():
		return
	var pivot := ViewSpace.local(_arm["pivot"])
	var hub := ViewSpace.local(_arm["hub"])
	var bracket := ViewSpace.local(_arm["bracket"])
	var pushes := ViewSpace.local(_arm["pushes"])
	var thick := maxf(4.0, 0.07 * ViewSpace.PIXELS_PER_METRE)
	if _crank != null and _barrel != null:
		_draw_painted(pivot, hub, bracket, pushes, thick)
		return
	# the bracket the arm hangs from
	draw_circle(pivot, thick * 0.95, IRON, true, -1.0, true)
	# the crank
	draw_line(pivot, hub, DARK, thick + 2.0, true)
	draw_line(pivot, hub, IRON_LIT, thick, true)
	draw_circle(pivot, thick * 0.45, DARK, true, -1.0, true)
	# the adjuster: its cylinder on the frame, its rod to the arm, the recoil spring between
	var way := (pushes - bracket)
	var long := way.length()
	if long < 1.0:
		return
	var dir := way / long
	var side := dir.orthogonal()
	var barrel_end := bracket + dir * long * 0.45
	draw_line(bracket, barrel_end, DARK, thick * 1.3 + 2.0, true)
	draw_line(bracket, barrel_end, IRON, thick * 1.3, true)
	draw_line(barrel_end, pushes, IRON_LIT, thick * 0.4, true)
	var coils := 7
	var spring := PackedVector2Array()
	for k in coils * 2 + 1:
		var t := float(k) / (coils * 2)
		spring.append(barrel_end.lerp(pushes, t) + side * thick * 0.75 * (1.0 if k % 2 == 0 else -1.0))
	draw_polyline(spring, SPRING, maxf(1.5, thick * 0.25), true)
	draw_circle(bracket, thick * 0.5, DARK, true, -1.0, true)
	draw_circle(pushes, thick * 0.4, DARK, true, -1.0, true)


# The painted crank (make_track_art.py: pivot 0.08 m in from its left end, the idler's axle 0.6 m on) laid from the
# pivot to the hub, and the painted adjuster barrel from its mounting on the frame, its rod and spring on to the arm.
func _draw_painted(pivot: Vector2, hub: Vector2, bracket: Vector2, pushes: Vector2, thick: float) -> void:
	var px := TrackWheelArt.PAINTED_PX_PER_M
	var scale := ViewSpace.PIXELS_PER_METRE / px
	var way := pushes - bracket
	var long := way.length()
	if long > 1.0:
		var dir := way / long
		var barrel_end := bracket + dir * minf(0.27 * ViewSpace.PIXELS_PER_METRE, long * 0.6)
		draw_line(barrel_end, pushes, DARK, thick * 0.4 + 2.0, true)
		draw_line(barrel_end, pushes, IRON_LIT, thick * 0.4, true)
		var side := dir.orthogonal()
		var spring := PackedVector2Array()
		for k in 15:
			spring.append(barrel_end.lerp(pushes, k / 14.0) + side * thick * 0.7 * (1.0 if k % 2 == 0 else -1.0))
		draw_polyline(spring, DARK, maxf(2.5, thick * 0.32), true)
		draw_polyline(spring, SPRING, maxf(1.5, thick * 0.2), true)
		draw_set_transform_matrix(Transform2D(dir * scale, side * scale, bracket))
		draw_texture(_barrel, -Vector2(0.04, 0.06) * px)
	var reach := hub - pivot
	if reach.length() > 1.0:
		var along := reach / reach.length()
		var stretch := reach.length() / (0.6 * ViewSpace.PIXELS_PER_METRE)
		draw_set_transform_matrix(Transform2D(along * scale * stretch, along.orthogonal() * scale, pivot))
		draw_texture(_crank, -Vector2(0.08, 0.08) * px)
	draw_set_transform_matrix(Transform2D.IDENTITY)
