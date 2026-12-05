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
	var st: Dictionary = main.vehicle_view.state
	if st.is_empty():
		return
	if not f.get("tubes", []).is_empty():
		draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)), float(st.get("angle", 0.0)), Vector2.ONE)
		draw_tubes(self, f)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_suspension(st, f)   # the arms and coilovers outboard of the cage, inboard of the tyres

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

## every wheel on a swinging arm: the arm from its pivot to the hub, and the coilover from its low mount on the arm
## to its top mount on the frame, compressed as the wheel rides (world metres: the hub from the sim, the rest moved
## with the chassis and the arm's swing)
func _draw_suspension(st: Dictionary, f: Dictionary) -> void:
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	var ang: float = float(st.get("angle", 0.0))
	var paint := String(f.get("paint", ""))
	var arm_col: Color = Color(paint).darkened(0.25) if paint != "" else Color("4a4c4e")
	for w in st.get("wheels", []):
		var wd = main.sim_wheel_w.get(int(w.part), null)
		if wd == null or not FrameRig.has_arm(wd):
			continue
		var piv0: Vector2 = wd.arm
		var top0: Vector2 = wd.shock
		var hub0: Vector2 = Parts.mount_center(wd)
		var piv: Vector2 = pos + piv0.rotated(ang)
		var hub: Vector2 = w.pos
		var top: Vector2 = pos + top0.rotated(ang)
		var swing: float = (hub - piv).angle() - ((hub0 - piv0).rotated(ang)).angle()
		var low: Vector2 = piv + (FrameRig.shock_low(piv0, hub0, top0) - piv0).rotated(ang + swing)
		draw_shock(self, low, top, FrameRig.coil_def(String(wd.get("coil", "coil"))))
		draw_line(piv, hub, INK, 0.13)
		draw_line(piv, hub, arm_col, 0.09)
		draw_line(piv, hub, arm_col.lightened(0.3), 0.025)
		draw_circle(piv, 0.07, INK)
		draw_circle(piv, 0.045, Color("9a9c9e"))
		draw_circle(hub, 0.09, INK)

## a coilover from its low mount to its top: the shock body down from the top, the polished shaft up from the low
## mount, and the coil spring wound round both
static func draw_shock(ci: CanvasItem, low: Vector2, top: Vector2, cd: Dictionary) -> void:
	var d := top - low
	var L := d.length()
	if L < 0.05:
		return
	var u := d / L
	var n := Vector2(-u.y, u.x)
	var body_end := top - u * L * 0.55
	ci.draw_line(low, top, INK, 0.06)
	ci.draw_line(low, body_end, Color("d7dadc"), 0.035)         # shaft
	ci.draw_line(body_end, top, INK, 0.12)
	ci.draw_line(body_end, top, Color("2b2d2f"), 0.085)          # body
	var col := Color(String(cd.get("col", "d9a321")))
	var turns := 7
	var a := low + u * L * 0.12
	var b := top - u * L * 0.1
	var prev := a + n * 0.07
	for k in range(1, turns * 2 + 1):
		var q: Vector2 = a.lerp(b, float(k) / float(turns * 2)) + n * (0.07 if k % 2 == 0 else -0.07)
		ci.draw_line(prev, q, INK, 0.05)
		ci.draw_line(prev, q, col, 0.028)
		prev = q
	ci.draw_circle(low, 0.045, INK)
	ci.draw_circle(top, 0.045, INK)
