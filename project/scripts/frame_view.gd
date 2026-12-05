class_name FrameView
extends Node2D
## Draws the tube frame (main.frame, FrameRig) on the rig: a child of the VehicleView, so it goes over the rig's body
## and driver but under the wheels and anything set in front of them, the way a buggy's cage sits between its seat and
## its outboard tyres. Rig-local metres (y up), moved with the chassis as the view draws it.

var main = null
const INK := Color("1a110b")

## the heavy-duty automatic bolted to the back of every engine on a tube frame (Blender: art_source/v8_engine,
## build_trans.py and trans_sprite.py). Its box and output yoke are in the engine sprite's own pixels (128 = the
## engine's width), from the renders that line its bellhousing up with each modelled big-block; any other engine
## takes the big-block's fit.
const TRANS_TEX := preload("res://art/parts/trans_th400.png")
const TRANS_FIT := {
	"eng_bbv8_74": {"box": [-122.71, 52.91, 150.93, 78.61], "yoke": [-122.71, 96.25]},
	"eng_blown_bbv8_74": {"box": [-96.05, 63.46, 129.08, 66.91], "yoke": [-96.05, 100.37]},
}
const ENGINE_PX := 128.0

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
		_draw_transmissions(st)
		draw_set_transform(Vector2(st.get("pos", Vector2.ZERO)), float(st.get("angle", 0.0)), Vector2.ONE)
		draw_tubes(self, f)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_driveline(st, f)
	_draw_suspension(st, f)   # the arms and coilovers outboard of the cage, inboard of the tyres

static func _trans_fit(t: String) -> Dictionary:
	return TRANS_FIT.get(t, TRANS_FIT.eng_bbv8_74)

## where an engine weld's transmission output yoke is, rig-local metres
static func trans_yoke(wd: Dictionary) -> Vector2:
	var sz: Vector2 = Parts.weld_size(String(wd.t)) * Parts.PG
	var y: Array = _trans_fit(String(wd.t)).yoke
	var l := Vector2((-0.5 + float(y[0]) / ENGINE_PX) * sz.x, (0.5 - float(y[1]) / ENGINE_PX) * sz.y)
	if wd.get("flip", false):
		l.x = -l.x
	return Parts.mount_center(wd) + l.rotated(deg_to_rad(float(wd.get("a", 0.0))))

## each engine's transmission, bolted to its bellhousing face, behind the cage tubes
func _draw_transmissions(st: Dictionary) -> void:
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	var ang: float = float(st.get("angle", 0.0))
	for wd in main.welds:
		if not FrameRig.is_engine(String(wd.t)):
			continue
		var sz: Vector2 = Parts.weld_size(String(wd.t)) * Parts.PG
		var b: Array = _trans_fit(String(wd.t)).box
		var c: Vector2 = Parts.mount_center(wd)
		draw_set_transform_matrix(Transform2D(ang + deg_to_rad(float(wd.get("a", 0.0))), Vector2(-1.0 if wd.get("flip", false) else 1.0, 1.0), 0.0, pos + c.rotated(ang)))
		var x0 := (-0.5 + float(b[0]) / ENGINE_PX) * sz.x
		var top := (0.5 - float(b[1]) / ENGINE_PX) * sz.y
		var w := float(b[2]) / ENGINE_PX * sz.x
		var h := float(b[3]) / ENGINE_PX * sz.y
		# (the way the rig view draws its art: a negative height stands the texture the right way up in y-up metres)
		draw_texture_rect(TRANS_TEX, Rect2(Vector2(x0, top - h), Vector2(w, -h)), false)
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

## the driveline, built like the real thing: each run is a turning steel prop shaft (its seam and balance weight roll
## round as it spins, so you can see it turn), with a turning U-joint (two yokes and the spider cross) at every bend,
## the transmission's output yoke at the engine end, a chain-case transfer case where a run branches, and a diff
## pumpkin with its pinion snout at the hub. Everything that spins turns with the wheel it drives (times the axle
## ratio); the last shaft follows the hub up and down. Runs whose engine doesn't reach every wheel are drawn rusty.
const AXLE_RATIO := 4.1
const PH_STEP := 0.7      # rad a frame at most, so a fast shaft never strobes backwards
var _wa := {}             # wheel weld -> [last raw angle, unwrapped angle against the chassis]
var _ph := {}             # run -> [last drawn wheel angle, shaft phase]

func _wheel_turn(k: int, raw: float, chassis: float) -> float:
	var rel := raw - chassis
	var e: Array = _wa.get(k, [rel, 0.0])
	e[1] = float(e[1]) + wrapf(rel - float(e[0]), -PI, PI)
	e[0] = rel
	_wa[k] = e
	return float(e[1])

func _run_phase(i: int, turn: float) -> float:
	var e: Array = _ph.get(i, [turn, 0.0])
	e[1] = float(e[1]) + clampf((turn - float(e[0])) * AXLE_RATIO, -PH_STEP, PH_STEP)
	e[0] = turn
	_ph[i] = e
	return float(e[1])

func _draw_driveline(st: Dictionary, f: Dictionary) -> void:
	var runs: Array = f.get("drive", [])
	if runs.is_empty():
		return
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	var ang: float = float(st.get("angle", 0.0))
	var hub_now := {}   # wheel weld -> [its hub (world) now, its turn]
	for w in st.get("wheels", []):
		var wd = main.sim_wheel_w.get(int(w.part), null)
		if wd != null:
			var k: int = main.welds.find(wd)
			hub_now[k] = [Vector2(w.pos), _wheel_turn(k, float(w.get("angle", 0.0)), ang)]
	var ds: Dictionary = FrameRig.drive_state(f, main.welds)
	var phases := []
	for i in runs.size():
		var pts: Array = runs[i].pts
		var wk := FrameRig.wheel_hub_at(main.welds, pts[-1]) if pts.size() >= 2 else -1
		phases.append(_run_phase(i, float(hub_now[wk][1]) if hub_now.has(wk) else 0.0))
	for i in runs.size():
		var pts: Array = runs[i].pts
		if pts.size() < 2:
			continue
		var live: bool = int(ds.root[i]) >= 0 and ds.engines.has(int(ds.root[i]))
		var steel := Color("8d9396") if live else Color("6a5444")
		var ph: float = phases[i]
		var wpts := []
		for p in pts:
			wpts.append(pos + Vector2(p).rotated(ang))
		var wk := FrameRig.wheel_hub_at(main.welds, pts[-1])
		if hub_now.has(wk):
			wpts[-1] = hub_now[wk][0]
		var ek: int = -1 if bool(runs[i].get("branch", false)) else FrameRig.engine_at(main.welds, pts[0])
		var from_engine: bool = ek >= 0
		if from_engine:
			wpts[0] = pos + trans_yoke(main.welds[ek]).rotated(ang)   # the shaft comes off the transmission's tail
		# the shaft ends stop short of the cases and joints they go into
		for k in range(1, wpts.size()):
			var a: Vector2 = wpts[k - 1]
			var b: Vector2 = wpts[k]
			var u: Vector2 = (b - a).normalized()
			var a_in := 0.07 if k > 1 else (0.03 if from_engine else 0.12)
			var b_in := 0.07 if k < wpts.size() - 1 else 0.2
			if a.distance_to(b) > a_in + b_in + 0.05:
				_shaft(a + u * a_in, b - u * b_in, ph + float(k) * 0.9, steel, k == 1 and from_engine)
		for k in range(1, wpts.size() - 1):
			_ujoint(wpts[k], (Vector2(wpts[k]) - Vector2(wpts[k - 1])).normalized(), (Vector2(wpts[k + 1]) - Vector2(wpts[k])).normalized(), ph, steel)
		_diff(wpts[-1], (Vector2(wpts[-2]) - Vector2(wpts[-1])).normalized(), ph, live)
		var u0: Vector2 = (Vector2(wpts[1]) - Vector2(wpts[0])).normalized()
		if from_engine:
			_flange(wpts[0] + u0 * 0.02, u0, ph, steel)
		elif bool(runs[i].get("branch", false)):
			_tcase(wpts[0], u0, ph, live)

## a prop shaft from a to b: steel tube, lit along its top and shaded below, a weld ring at each end, and its seam and
## balance weight rolling round (up over the top, out of sight underneath) as it turns; a splined slip yoke at the
## gearbox end, where the shaft telescopes as the wheel goes up and down
func _shaft(a: Vector2, b: Vector2, ph: float, steel: Color, slip: bool) -> void:
	var d := b - a
	var L := d.length()
	var u := d / L
	var n := Vector2(-u.y, u.x)
	if n.y < 0.0:
		n = -n   # n points up the screen side (y up)
	var r := 0.028
	draw_line(a, b, INK, r * 2.0 + 0.03)
	draw_line(a, b, steel, r * 2.0)
	draw_line(a + n * r * 0.45, b + n * r * 0.45, steel.lightened(0.4), r * 0.5)
	draw_line(a - n * r * 0.55, b - n * r * 0.55, steel.darkened(0.35), r * 0.45)
	# the seam: a dark line along the tube at its turned height, seen only on the near half of the turn
	var c := cos(ph)
	if c > 0.0:
		var off := n * r * 0.85 * sin(ph)
		draw_line(a + off + u * 0.03, b + off - u * 0.03, Color(INK, 0.35 + 0.45 * c), 0.012)
	# a balance weight a third of the way along, rolling round with it
	var c2 := cos(ph + 2.1)
	if c2 > -0.2:
		var wc := a + u * L * 0.36 + n * r * 0.9 * sin(ph + 2.1)
		draw_line(wc - u * 0.035, wc + u * 0.035, Color(steel.darkened(0.45), clampf(c2 + 0.4, 0.0, 1.0)), 0.026)
	for e: Vector2 in [a + u * 0.02, b - u * 0.02]:   # weld rings
		draw_line(e - n * (r + 0.01), e + n * (r + 0.01), INK, 0.022)
		draw_line(e - n * r, e + n * r, steel.darkened(0.15), 0.012)
	if slip and L > 0.3:
		var s0 := a + u * 0.02
		var s1 := a + u * minf(0.22, L * 0.4)
		draw_line(s0, s1, INK, r * 2.0 + 0.05)
		draw_line(s0, s1, steel.darkened(0.1), r * 2.0 + 0.02)
		var k := 0.0
		var sp := fmod(ph * 0.012, 0.03)   # the splines slide by as it turns
		while k < s0.distance_to(s1) - 0.01:
			var q := s0 + u * (k + sp)
			draw_line(q - n * (r + 0.008), q + n * (r + 0.008), steel.darkened(0.4), 0.007)
			k += 0.03

## a U-joint where the shaft bends: a yoke on each shaft (a collar and two ears either side of the spider), the
## spider's cross between them; the ears swing in and out of view as the joint turns (the second yoke a quarter turn
## behind the first)
func _ujoint(p: Vector2, u_in: Vector2, u_out: Vector2, ph: float, steel: Color) -> void:
	for side in [[-u_in, 0.0], [u_out, PI * 0.5]]:
		var u: Vector2 = side[0]
		var n := Vector2(-u.y, u.x)
		var reach: float = 0.05 * absf(cos(ph + float(side[1])))
		var collar := p + u * 0.065
		draw_line(collar - n * 0.04, collar + n * 0.04, INK, 0.05)
		draw_line(collar - n * 0.032, collar + n * 0.032, steel.darkened(0.1), 0.035)
		for sgn: float in [-1.0, 1.0]:
			var ear := p + n * sgn * maxf(reach, 0.012)
			draw_line(collar + n * sgn * 0.03, ear, INK, 0.03)
			draw_line(collar + n * sgn * 0.03, ear, steel, 0.016)
			draw_circle(ear, 0.017, INK)
			draw_circle(ear, 0.011, steel.lightened(0.2))
	draw_circle(p, 0.024, INK)
	draw_circle(p, 0.016, steel.darkened(0.2))

## a flange turning on its shaft: a disc with bolt heads going round
func _flange(p: Vector2, u: Vector2, ph: float, steel: Color, r := 0.055) -> void:
	var n := Vector2(-u.y, u.x)
	draw_line(p - n * r, p + n * r, INK, 0.05)
	draw_line(p - n * (r - 0.008), p + n * (r - 0.008), steel, 0.032)
	for k in 3:
		var a := ph + float(k) * TAU / 3.0
		if cos(a) > 0.0:   # the bolts on the near face
			draw_circle(p + n * r * 0.7 * sin(a), 0.01, INK)

## a transfer case where a run branches: a chain case standing across the shaft (input on top, output below), the
## branch's output flange turning
func _tcase(p: Vector2, u: Vector2, ph: float, live: bool) -> void:
	var n := Vector2(-u.y, u.x)
	if n.y < 0.0:
		n = -n
	var cast := Color("50565a") if live else Color("574538")
	var top := p + n * 0.07
	var bot := p - n * 0.07
	draw_line(top, bot, INK, 0.25)
	draw_circle(top, 0.125, INK)
	draw_circle(bot, 0.125, INK)
	draw_line(top, bot, cast, 0.2)
	draw_circle(top, 0.1, cast)
	draw_circle(bot, 0.1, cast)
	FastDraw.arc(self, top, 0.06, PI * 0.9, PI * 1.9, 10, cast.lightened(0.3), 0.012)
	for q: Vector2 in [top, bot]:   # case bolts
		for k in 4:
			draw_circle(q + Vector2.from_angle(float(k) * TAU / 4.0 + 0.4) * 0.085, 0.009, INK)
	_flange(p + u * 0.12, u, ph, cast.lightened(0.15))

## the diff at the hub: the pumpkin with its ribbed cover and bolt ring, its pinion snout reaching up the shaft, and
## the pinion's flange turning where the shaft comes in
func _diff(hub: Vector2, u: Vector2, ph: float, live: bool) -> void:
	var n := Vector2(-u.y, u.x)
	var cast := Color("4a4f52") if live else Color("524236")
	var snout := PackedVector2Array([hub + n * 0.07, hub + u * 0.17 + n * 0.035, hub + u * 0.17 - n * 0.035, hub - n * 0.07])
	draw_colored_polygon(snout, INK)
	var sn2 := PackedVector2Array([hub + n * 0.055, hub + u * 0.155 + n * 0.022, hub + u * 0.155 - n * 0.022, hub - n * 0.055])
	draw_colored_polygon(sn2, cast)
	draw_circle(hub, 0.13, INK)
	draw_circle(hub, 0.112, cast)
	draw_circle(hub, 0.082, cast.lightened(0.12))
	for k in 8:   # the cover's bolt ring
		draw_circle(hub + Vector2.from_angle(float(k) * TAU / 8.0) * 0.095, 0.008, INK)
	FastDraw.arc(self, hub, 0.05, PI * 0.6, PI * 1.4, 8, cast.lightened(0.35), 0.012)
	_flange(hub + u * 0.185, u, ph, cast.lightened(0.15), 0.045)
