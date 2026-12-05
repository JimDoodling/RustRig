class_name FrameView
extends Node2D
## Draws the tube frame (main.frame, FrameRig) on the rig: a child of the VehicleView, so it goes over the rig's body
## and driver but under the wheels and anything set in front of them, the way a buggy's cage sits between its seat and
## its outboard tyres. Rig-local metres (y up), moved with the chassis as the view draws it.

var main = null
const INK := Color("1a110b")

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if main == null or main.vehicle_view == null:
		return
	var f: Dictionary = main.frame
	if f.get("tubes", []).is_empty():
		return
	var st: Dictionary = main.vehicle_view.state
	if st.is_empty():
		return
	draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)), float(st.get("angle", 0.0)), Vector2.ONE)
	draw_tubes(self, f)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## the frame onto ci, already in rig-local metres: an inked outline, the tube, a light strip along its top (round
## stock catching the light), and a weld gusset at every point
static func draw_tubes(ci: CanvasItem, f: Dictionary) -> void:
	var thick := {}
	for tb in f.tubes:
		var e := FrameRig.ends(f, tb)
		var d: float = float(FrameRig.tube_def(String(tb.m)).d)
		ci.draw_line(e[0], e[1], INK, d + 0.035)
		for k in [int(tb.a), int(tb.b)]:
			thick[k] = maxf(float(thick.get(k, 0.0)), d)
	for k in thick:
		ci.draw_circle(Vector2(f.nodes[k]), float(thick[k]) * 0.5 + 0.03, INK)
	for tb in f.tubes:
		var e := FrameRig.ends(f, tb)
		var d: float = float(FrameRig.tube_def(String(tb.m)).d)
		var c := FrameRig.tube_color(f, tb)
		ci.draw_line(e[0], e[1], c, d)
		var dir: Vector2 = (Vector2(e[1]) - Vector2(e[0])).normalized()
		var up := Vector2(-dir.y, dir.x)
		if up.y < 0.0:
			up = -up
		ci.draw_line(Vector2(e[0]) + up * d * 0.22, Vector2(e[1]) + up * d * 0.22, c.lightened(0.35), d * 0.22)
		ci.draw_line(Vector2(e[0]) - up * d * 0.3, Vector2(e[1]) - up * d * 0.3, c.darkened(0.3), d * 0.18)
	for k in thick:
		var c := Color(String(f.get("paint", ""))) if String(f.get("paint", "")) != "" else Color("5d5f60")
		ci.draw_circle(Vector2(f.nodes[k]), float(thick[k]) * 0.5 + 0.008, c.darkened(0.15))
