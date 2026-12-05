class_name VehicleView
extends Node2D
## Draws the player vehicle in metres (parent is scaled by PPM with y flipped).

const PG := 0.5
const INK := Color("1a110b")
var state: Dictionary = {}
var parts: Array = []
var driver_seat := -1           # the cab or seat (part index) the driver sits in: the one nearest the steering
var driver_pose := "recline"   # how he sits: "sit" (upright: box, crate, open seat), "recline" (bucket, cab), "stand" (no seat)
var driver_behind := false         # drawn behind his seat (its stats.seat_layer == "behind"), else in front of it
var driver_offset := Vector2.ZERO  # the seat's own nudge for where the hips sit (rig-local m; Parts.seat_info)
var driver_hand := Vector2.INF  # standing: the steering he holds (rig-local m)
var driver_at := Vector2.INF    # else where he sits (rig-local m), just behind the steering wheel or levers
var welds: Array = []           # weld parts (main.welds): placed off the grid at their own angle, front or back layer
var build_mode := false
var ghost: Dictionary = {}
var player: Dictionary = {}
var player_hidden := false      # crouched behind cover (Main.hiding): drawn low and dim
var drone: Dictionary = {}
var drone_beam = null
var drone_rbeam = null
var drone_docked := true
var thrusting := false
var rotor_on := false
var winch_sel := 0
var camp: Array = []
var sim_src: Array = []
var driveline_h := INF       # the driveline's height the player set in build mode (main.drivetrain.line), INF: auto
var sim_wheel_t := {}         # sim part index -> part id of a free-placed wheel (main.sim_wheel_t)
var sim_wheel_w := {}         # sim part index -> the weld dict of a free-placed wheel (its draw order)
var tire_sink := 0.0              # dev tyre sink: the physics tyre is this much smaller than the drawn one (soft_pile.gd
                                  # draws the mud, snow or sand piled round the tyre's foot)
var part_body: Array = []
var thumbs: Array = []        # set by BuildPanel: this view then draws build-menu thumbnails instead of the rig
var rig_occ: Dictionary = {}
var lamps_on := false
var _xf := Transform2D.IDENTITY   # the draw transform last set through _dxf (so a part can mirror itself and restore it)
var shield := {}               # {hp, max, radius, flash} from main: the shield bubble round the rig
var emp_t := 9.0               # seconds since the last EMP pulse (ring expands for 0.6 s)
var emp_r := 20.0
var engine_load := 0.0         # 0..1 throttle, for engine fire, smoke and fans          # rig lamps lit (lenses glow)
var detail := true             # surface finish on parts and wheels (Esc menu → Settings → Visual detail)   # rig grid cells -> part index, rebuilt each draw (half parts pick their side from it)
var build_target := "rig"
var t := 0.0
var _gait := {}        # hip part index -> {"foot": Vector2 sole point, "from": Vector2, "s": swing progress 0..1 or -1 planted}
var _leg_parts := {}   # part index -> leg (segments and feet are drawn stepping, not in the rig grid)
var _legs: Array = []
var _gait_t := 0.0
var _tread := {}       # track (rear road wheel part) -> [last wheel angle, belt travel drawn]
var bridges: Array = []   # laid bridges from main: [{"t", "a", "b"}] (world metres)
## static-art cache: parts that never animate (structure, storage, tanks, batteries, armour...) are drawn once into
## one layer per rig body (a VehicleView child in layer mode, moved by its transform each frame) and redrawn only when
## a part, its damage band or the detail setting changes; everything that moves or glows still draws every frame
const STATIC_ROLES := ["struct", "storage", "fluid_tank", "fuel_tank", "battery", "cockpit", "solar", "float", "digger", "grab",
	"anchor", "decoupler", "shield", "comms", "repair", "bridge", "gyro", "wing", "joint", "drone_frame", "drone_mod", "drone_brain",
	"reactor", "feeder", "pump"]
var layer_body := -1        # >= 0: this node is a static layer for that body
## crew cabs: the driver is the real figure (current outfit and model), clipped to the windscreen glass. A "mask" child
## draws each cab's windscreen and clips its own child, the "driver" layer, which draws the seated driver and the glass
## sheen and wire mesh over him. Armoured cabs have no windscreen mask, so nobody shows.
var cab_role := ""          # "mask" | "driver" for those two helper nodes
var still := false          # a rig standing in the world with no sim behind it (an abandoned rig, Derelicts): `parts`
                            # and `welds` drawn level where state.pos puts the layout's origin; `tint` darkens a burnt one
var tint := Color.WHITE
var _cab_mask = null
var _cab_driver = null
var _wheel_mask = null       # the tyres are drawn by a helper over the rig's parts, clipped by this mask at the ground line
var _wheel_drawer = null
var _front = null             # draws what goes over the wheels (fenders, shield, driver, drone, dust)
## the windscreen of each cab style: [u0, v0, u1, v1, wire mesh]
const CAB_SCREEN := {"sedan": [0.45, 0.55, 0.62, 0.88, true], "truck": [0.32, 0.6, 0.58, 0.88, true], "van": [0.66, 0.55, 0.86, 0.85, true],
	"tractor": [0.06, 0.45, 0.41, 0.92, false], "pickup": [0.42, 0.6, 0.62, 0.9, true], "cabover": [0.45, 0.6, 0.95, 0.88, false],
	"bus": [0.78, 0.5, 0.97, 0.88, false], "sleeper": [0.42, 0.6, 0.6, 0.84, true], "locomotive": [0.6, 0.7, 0.82, 0.92, false]}
var _layers: Array = []
var _layer_key := 0
var _static := {}           # part index -> true when a layer draws it

func _process(delta: float) -> void:
	# layers and the helper nodes (wheels, masks, front, cab crew) take t and the shared fx arrays from this view each
	# frame: stepping them again here would age the same particles several times a frame
	if layer_body >= 0 or cab_role != "":
		set_process(false)
		return
	t += delta
	_fx_step(delta)

func _draw() -> void:
	if still:
		_draw_still()
		return
	if layer_body >= 0:
		_draw_layer()
		return
	if cab_role == "wheels":
		_draw_wheels()
		return
	if cab_role == "wheel_mask":
		_draw_wheel_mask()
		return
	if cab_role == "front":
		_draw_front()
		_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if cab_role != "":
		_draw_cab_crew()
		return
	if not thumbs.is_empty():
		_draw_thumbs()
		return
	var _t0 := Time.get_ticks_usec()
	_draw_body()
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("prof_add"):
		m.prof_add("view_draw", Time.get_ticks_usec() - _t0)

func _draw_body() -> void:
	if state.is_empty():
		return
	var pos: Vector2 = state.pos
	var ang: float = state.angle
	# pistons: barrel from the mount to the pad
	for pz in state.get("pistons", []):
		draw_line(pz.base, pz.pad, Color("2a2d30"), 0.16)
		draw_line(pz.base, pz.pad, Color("b9c0c4"), 0.07)
		_dxf(pz.pad, pz.angle, Vector2.ONE)
		var r := Rect2(-.12, -.3, .24, .6) if not pz.vertical else Rect2(-.3, -.12, .6, .24)
		draw_rect(r, Color("6b6f73"))
		draw_rect(r, INK, false, 0.035)
		_dxf(Vector2.ZERO, 0, Vector2.ONE)
	# drill arms: a pickup-bed crane painted from one Krea sheet (art/parts/crane): a mast on a base plate, a yellow boom
	# with its winch pinned to the mast's top and braced by a hydraulic jack, and from the boom's pulley the drill motor
	# hangs on its drive shaft with the auger under it, point down, spinning as it bores (Parts.drill_geom)
	for p in parts + welds.filter(func(w): return Parts.live_weld(w)):
		if Parts.def(p.t).role != "drill" or p.get("ext", 0.0) <= 0.02:
			continue
		var g: Dictionary = Parts.drill_geom(p)
		var to_w := func(v: Vector2) -> Vector2: return state.pos + v.rotated(state.angle)
		var left: bool = float(g.dir) < 0.0
		var piv: Vector2 = to_w.call(g.piv)
		var mast: Vector2 = to_w.call(g.mast)
		var tip: Vector2 = to_w.call(g.tip)
		_draw_outriggers(g, float(p.ext))
		_crane_piece("mast", piv, mast)
		var yend: Vector2 = to_w.call(g.yend)
		_crane_piece("jack", piv.lerp(mast, 0.3), mast.lerp(yend, 0.6))
		# the inner tube telescoping out of the yellow boom (geometry), with the pulley sheave at its tip
		var inner0: Vector2 = yend - (tip - yend).normalized() * 0.1
		draw_line(inner0, tip, INK, 0.085)
		draw_line(inner0, tip, Color("3a3d40"), 0.055)
		draw_line(inner0, tip, Color(1, 1, 1, 0.12), 0.015)
		FastDraw.circle(self, tip, 0.075, INK)
		FastDraw.circle(self, tip, 0.055, Color("4a4e52"))
		FastDraw.circle(self, tip, 0.02, Color("8a8f93"))
		_crane_piece("boom_y_l" if left else "boom_y", mast, yend)
		# hanging straight down in the world from the pulley: the motor, the drive shaft as deep as the auger has gone,
		# and the auger itself, its flights mirrored back and forth as it spins
		var head_top := Vector2(tip.x, tip.y - 0.04)
		var head_bot := head_top - Vector2(0, Parts.CRANE_HEAD)
		_crane_piece("motor_l" if left else "motor", head_top, head_bot)
		var auger_top: Vector2 = head_bot - Vector2(0, float(p.get("len", 0.0)))
		if auger_top.y < head_bot.y - 0.02:
			_crane_piece("shaft", auger_top, head_bot, 0.05)
		var sp: float = p.get("spin", 0.0)
		_crane_piece("auger", auger_top - Vector2(0, Parts.CRANE_AUGER), auger_top, -1.0, int(sp * 3.0) % 2 == 1)
	# ropes, chains and springs between rig bodies
	for j in state.get("joints", []):
		if j.has("a"):
			draw_line(j.a, j.b, INK, 0.07)
			draw_line(j.a, j.b, Color("c8b080") if j.kind == 3 else Color("b0b8bc"), 0.035)
	_draw_bridges()
	# winch cables (a tractor beam draws a beam instead)
	var wi := 0
	for w in state.get("winches", []):
		var wsrc: int = sim_src[w.part] if w.part < sim_src.size() else -1
		if w.attached and wsrc >= 0 and wsrc < parts.size() and Parts.def(parts[wsrc].t).role == "tractor":
			var dv: Vector2 = w.anchor - w.origin
			var nv := dv.normalized().orthogonal()
			var pulse := 0.5 + 0.5 * sin(t * 9.0)
			_poly(PackedVector2Array([w.origin + nv * 0.12, w.origin - nv * 0.12, w.anchor - nv * 0.7, w.anchor + nv * 0.7]), Color(0.45, 0.95, 1.0, 0.16 + 0.08 * pulse))
			draw_line(w.origin, w.anchor, Color(0.75, 1.0, 1.0, 0.5), 0.04)
			var k := fmod(t * 1.6, 1.0)
			for q in 4:
				var u := fmod(k + q * 0.25, 1.0)
				var c: Vector2 = w.anchor.lerp(w.origin, u)
				FastDraw.arc(self, c, 0.12 + 0.5 * (1.0 - u), 0, TAU, 16, Color(0.6, 1.0, 1.0, 0.45 * (1.0 - u)), 0.03)
			wi += 1
			continue
		if w.attached:
			var c := Color("e2b030") if w.pull > 0.05 else Color("8a8070")
			draw_line(w.origin, w.anchor, INK, 0.07)
			draw_line(w.origin, w.anchor, c, 0.035)
			FastDraw.circle(self, w.anchor, 0.12, Color("c8a040"))
		if wi == winch_sel and state.get("winches", []).size() > 1:
			FastDraw.arc(self, w.origin, 0.4, 0, TAU, 20, Color(0.37, 0.94, 0.88, 0.7), 0.04)
		wi += 1
	# camp parts sit on the ground in world cells
	_gun_q = []
	_queue_guns = true
	_cur_xf = [Vector2.ZERO, 0.0]
	for p in camp:
		var sz: Vector2i = Parts.dims(p)
		_draw_part_rect(p, Rect2(p.x * PG, p.y * PG, sz.x * PG, sz.y * PG), 1.0, false)
	if not ghost.is_empty() and ghost.target == "ground":
		var c := Color(0.37, 0.94, 0.88, 0.45) if ghost.ok else Color(1, 0.3, 0.25, 0.45)
		draw_rect(Rect2(ghost.x * PG, ghost.y * PG, ghost.w * PG, ghost.h * PG), c)
	_draw_underbody()
	_draw_legs()   # (the struts are drawn with the wheels, over the body: _draw_wheels)
	# chassis parts
	_dxf(pos, ang, Vector2.ONE)
	if build_mode:
		for gx in range(-12, 13):
			draw_line(Vector2(gx * PG + .25, -6), Vector2(gx * PG + .25, 8), Color(0.37, 0.94, 0.88, 0.15), 0.02)
		for gy in range(-12, 17):
			draw_line(Vector2(-6, gy * PG + .25), Vector2(6.25, gy * PG + .25), Color(0.37, 0.94, 0.88, 0.15), 0.02)
	var bodies: Array = state.get("bodies", [])
	rig_occ = Parts.occupancy(parts)
	_pick_driver_seat()
	_sync_layers(bodies, pos, ang)
	_sync_cab_crew()
	# every part has a draw order (Parts.zof: its "z", else from its layer and kind); this pass draws everything
	# under the wheels' order, back to front, the driver among them; the wheels and what's over them follow
	_draw_items(_z_items(-INF, Parts.Z_WHEEL, true), bodies, pos, ang)
	# guns go on top of every part, each in its own body's frame
	_queue_guns = false
	for g in _gun_q:
		_dxf(g[0][0], g[0][1], Vector2.ONE)
		_draw_xf = g[0]
		_draw_gun(g[1])
	_draw_xf = []
	_gun_q = []
	_dxf(pos, ang, Vector2.ONE)
	if not ghost.is_empty() and ghost.get("weld", false):
		_draw_weld({"t": ghost.t, "x": ghost.cx, "y": ghost.cy, "a": ghost.a, "flip": ghost.flip}, pos, ang, 0.4 if ghost.get("layer", 1) == 0 else 0.75)
		_dxf(pos, ang, Vector2.ONE)
		FastDraw.arc(self, Vector2(ghost.cx, ghost.cy) * PG, 0.12, 0, TAU, 16, Color(0.37, 0.94, 0.88, 0.8) if ghost.ok else Color(1, 0.3, 0.25, 0.8), 0.03)
	elif not ghost.is_empty() and ghost.target == "rig":
		var d: Dictionary = Parts.def(ghost.t)
		var c := Color(0.37, 0.94, 0.88, 0.45) if ghost.ok else Color(1, 0.3, 0.25, 0.45)
		var r := Rect2((ghost.x + float(ghost.get("fx", 0.0))) * PG - .25, (ghost.y + float(ghost.get("fy", 0.0))) * PG - .25, ghost.w * PG, ghost.h * PG)
		if d.has("wheel_r"):
			FastDraw.circle(self, r.get_center(), d.wheel_r, c)
		else:
			draw_rect(r, c)
			if d.get("stats", {}).has("art"):
				# a painted part (a car body) shows its painting where it will go, not just its footprint
				var gp := {"t": ghost.t, "x": ghost.x, "y": ghost.y, "rot": ghost.rot, "flip": ghost.get("flip", false), "hp_left": d.hp}
				_flip_xf(gp, r)
				_draw_part_rect(gp, r, 0.6, false)
				_dxf(pos, ang, Vector2.ONE)
	_dxf(Vector2.ZERO, 0, Vector2.ONE)
	# tracks: a belt around each chain of road wheels
	var belts := {}
	for w in state.wheels:
		var src: int = sim_src[w.part] if w.part < sim_src.size() else -1
		if src >= 0 and src < parts.size() and Parts.def(parts[src].t).role == "track":
			if not belts.has(src):
				belts[src] = []
			belts[src].append(w)
	var track_up: Vector2 = Vector2(0, 1).rotated(state.angle)
	for src in belts:
		var tr: Rect2 = Parts.rig_rect(parts[src])
		var fb: int = part_body[src] if src < part_body.size() else 0
		var sbs: Array = state.get("bodies", [])
		var bxf: Array = [sbs[fb].pos, sbs[fb].angle] if fb > 0 and fb < sbs.size() else [state.pos, state.angle]
		var frame := PackedVector2Array([bxf[0] + Vector2(tr.position.x, tr.end.y).rotated(bxf[1]), bxf[0] + Vector2(tr.end.x, tr.end.y).rotated(bxf[1])])
		_draw_track(belts[src], track_up, String(parts[src].t).get_slice("_", String(parts[src].t).get_slice_count("_") - 1), frame)
	# wheels (track wheels were drawn with their track): drawn by _wheel_drawer over the rig's parts, clipped at the
	# ground; the fenders, shield, driver, drone and dust go on top of them, drawn by _front (see _sync_wheels)
	_sync_wheels()

## what's drawn over the wheels: fenders, shield, the player, the drone, the build-mode centre of mass, dust and fire
func _draw_front() -> void:
	_draw_fenders()
	_draw_shield()
	# parts in front of the wheels (and of a driver in a cab), and someone on foot among them at Z_WALKER
	var front: Array = _z_items(Parts.Z_WHEEL, INF, false) if not state.is_empty() else []
	if not player.is_empty():
		front.append([Parts.Z_WALKER, 0, "walker", null])
		front.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	_draw_items(front, state.get("bodies", []), state.get("pos", Vector2.ZERO), state.get("angle", 0.0))
	_draw_dying()
	if not drone.is_empty():
		_draw_drone()
	_draw_fx()
	# centre of mass marker in build mode
	if build_mode:
		var com: Vector2 = state.com
		FastDraw.circle(self, com, 0.22, Color.WHITE)
		FastDraw.arc(self, com, 0.22, 0, TAU, 24, INK, 0.04)
		draw_rect(Rect2(com.x, com.y, 0.22, 0.22).abs(), INK)
		draw_rect(Rect2(com.x - 0.22, com.y - 0.22, 0.22, 0.22), INK)

## build-menu thumbnails (BuildPanel): each part drawn at `s` pixels per metre with its footprint's bottom-left at
## `origin` (pixels, y down), y flipped so it looks as it does on the rig
## a still rig (Derelicts): every part in its draw order, level at state.pos, its wheels at rest and its welds
func _draw_still() -> void:
	if state.is_empty():
		return
	var pos: Vector2 = state.pos
	rig_occ = Parts.occupancy(parts)
	var items := []
	for i in parts.size():
		items.append([Parts.zof(parts[i], false), 0, i])
	for k in welds.size():
		items.append([Parts.zof(welds[k], true), 1, k])
	items.sort_custom(func(a, b): return a[0] < b[0])
	for it in items:
		if it[1] == 1:
			var wd: Dictionary = welds[it[2]]
			var dw := Parts.def(String(wd.t))
			if dw.has("wheel_r"):
				var wc: Vector2 = pos + Vector2(float(wd.x), float(wd.y)) * PG
				_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
				_draw_wheel_t(String(wd.t), wc, 0.0, float(dw.wheel_r))
			else:
				_draw_weld(wd, pos, 0.0, tint.a)
			continue
		var p: Dictionary = parts[it[2]]
		var d := Parts.def(String(p.t))
		var r: Rect2 = Parts.rig_rect(p)
		_dxf(pos, 0.0, Vector2.ONE)
		if d.has("wheel_r") and d.role != "track":
			_draw_wheel_t(String(p.t), r.get_center(), 0.0, minf(float(d.wheel_r), minf(r.size.x, r.size.y) * 0.5))
			continue
		if bool(p.get("flip", false)):
			_flip_xf(p, r)
		_draw_part_rect(p, r, tint.a)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_thumbs() -> void:
	for th in thumbs:
		var p := {"t": th.t, "x": 0, "y": 0, "rot": 0}
		var d: Dictionary = Parts.def(th.t)
		var wm: float = d.w * PG
		var hm: float = d.h * PG
		_dxf(th.origin, 0.0, Vector2(th.s, -th.s))
		if d.role == "track":
			var n: int = d.get("track_n", 3)
			var r: float = d.wheel_r
			var tws := []
			for k in n:
				tws.append({"pos": Vector2(lerpf(r, wm - r, float(k) / float(maxi(1, n - 1))), r), "r": r * 0.85, "angle": 0.0})
			_draw_track(tws, Vector2(0, 1), String(th.t).get_slice("_", String(th.t).get_slice_count("_") - 1), PackedVector2Array([Vector2(0, hm), Vector2(wm, hm)]))
		elif d.has("wheel_r"):
			_draw_wheel_t(String(th.t), Vector2(wm, hm) * 0.5, 0.0, minf(d.wheel_r, minf(wm, hm) * 0.5), 0.0, -PI * 0.5, 0.0, th.alpha)
		else:
			_draw_part_rect(p, Rect2(0, 0, wm, hm), th.alpha)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

## per-part random in 0..1, the same every frame for the same part and slot
func _rnd(p: Dictionary, k: int) -> float:
	var v: float = sin(float(p.get("x", 0)) * 73.13 + float(p.get("y", 0)) * 19.71 + float(k) * 7.37 + float(p.t.length()) * 3.1) * 43758.5453
	return v - floorf(v)

func _rivet(at: Vector2, c: Color) -> void:
	FastDraw.circle(self, at, 0.026, c.darkened(0.45))
	FastDraw.circle(self, at + Vector2(-0.006, 0.007), 0.014, c.lightened(0.3))

## surface finish of a box part (y up): top light and bottom shade, panel seams on the 0.5 m grid, corner rivets,
## grime flecks, scorch marks as it takes damage, and a bevel (light upper-left edges, dark lower-right)
func _surface(b: Rect2, c: Color, p: Dictionary, health: float) -> void:
	# batched: each colour and width is one draw_multiline call (this runs for every part, every frame)
	var a: float = c.a
	draw_rect(Rect2(b.position.x, b.end.y - b.size.y * 0.32, b.size.x, b.size.y * 0.32), Color(1, 1, 1, 0.07 * a))
	draw_rect(Rect2(b.position.x, b.position.y, b.size.x, b.size.y * 0.24), Color(0, 0, 0, 0.11 * a))
	var seam_d := PackedVector2Array()
	var seam_l := PackedVector2Array()
	for gx in range(1, int(round(b.size.x / PG))):
		var sx := b.position.x + gx * PG
		seam_d.append_array([Vector2(sx, b.position.y + 0.03), Vector2(sx, b.end.y - 0.03)])
		seam_l.append_array([Vector2(sx + 0.02, b.position.y + 0.03), Vector2(sx + 0.02, b.end.y - 0.03)])
	for gy in range(1, int(round(b.size.y / PG))):
		var sy := b.position.y + gy * PG
		seam_d.append_array([Vector2(b.position.x + 0.03, sy), Vector2(b.end.x - 0.03, sy)])
		seam_l.append_array([Vector2(b.position.x + 0.03, sy + 0.02), Vector2(b.end.x - 0.03, sy + 0.02)])
	# diamond plate on plates and half blocks: raised treads, alternating diagonals on a 7 cm grid
	var sub: String = Parts.def(p.t).sub
	if sub == "plate" or sub == "half":
		var dia := PackedVector2Array()
		var row := 0
		var gy := b.position.y + 0.04
		while gy < b.end.y - 0.02:
			var gx := b.position.x + 0.04 + (0.035 if row % 2 == 1 else 0.0)
			var col := 0
			while gx < b.end.x - 0.03:
				var dd := Vector2(0.014, 0.01) if (row + col) % 2 == 0 else Vector2(0.014, -0.01)
				dia.append_array([Vector2(gx, gy) - dd, Vector2(gx, gy) + dd])
				gx += 0.07
				col += 1
			gy += 0.06
			row += 1
		if not dia.is_empty():
			_ml(dia, Color(1, 1, 1, 0.13 * a), 0.012)
	if not seam_d.is_empty():
		_ml(seam_d, Color(0, 0, 0, 0.26 * a), 0.02)
		_ml(seam_l, Color(1, 1, 1, 0.07 * a), 0.012)
	# grime flecks: short thick strokes, dark and light
	var fd := PackedVector2Array()
	var fl := PackedVector2Array()
	for k in mini(8, int(b.get_area() / 0.0625 * 2.0)):
		var fp := b.position + Vector2(_rnd(p, k) * b.size.x, _rnd(p, k + 50) * b.size.y)
		if _rnd(p, k + 100) > 0.35:
			fd.append_array([fp, fp + Vector2(0.03, 0)])
		else:
			fl.append_array([fp, fp + Vector2(0.03, 0)])
	if not fd.is_empty():
		_ml(fd, Color(0, 0, 0, 0.13 * a), 0.022)
	if not fl.is_empty():
		_ml(fl, Color(1, 1, 1, 0.07 * a), 0.022)
	if health < 0.75:
		for k in 1 + int((0.75 - health) * 6.0):
			var sp := b.position + Vector2(_rnd(p, k + 200) * b.size.x, _rnd(p, k + 250) * b.size.y)
			var sr: float = minf(b.size.x, b.size.y) * (0.12 + _rnd(p, k + 300) * 0.18)
			FastDraw.circle(self, sp, sr, Color(0.08, 0.04, 0.02, (0.75 - health) * 0.5 * a))
	# corner rivets: small square dots in one call
	if minf(b.size.x, b.size.y) >= 0.2:
		var ins := 0.07
		var rv := PackedVector2Array()
		for q in [Vector2(b.position.x + ins, b.position.y + ins), Vector2(b.end.x - ins, b.position.y + ins), Vector2(b.position.x + ins, b.end.y - ins), Vector2(b.end.x - ins, b.end.y - ins)]:
			rv.append_array([q - Vector2(0.02, 0), q + Vector2(0.02, 0)])
		_ml(rv, c.darkened(0.45), 0.045)
	# bevel: light upper and left edges, dark lower and right
	_ml(PackedVector2Array([Vector2(b.position.x + 0.02, b.end.y - 0.018), Vector2(b.end.x - 0.02, b.end.y - 0.018), Vector2(b.position.x + 0.018, b.position.y + 0.02), Vector2(b.position.x + 0.018, b.end.y - 0.02)]), Color(1, 1, 1, 0.16 * a), 0.03)
	_ml(PackedVector2Array([Vector2(b.position.x + 0.02, b.position.y + 0.018), Vector2(b.end.x - 0.02, b.position.y + 0.018), Vector2(b.end.x - 0.018, b.position.y + 0.02), Vector2(b.end.x - 0.018, b.end.y - 0.02)]), Color(0, 0, 0, 0.26 * a), 0.03)

## one part drawn in its footprint rectangle (local metres for the rig, world metres for the camp)
static var _art_tex := {}
var _strut_side := {}   # (unused: the coilover stacks are centred on the hub)
var awd := true         # 4WD engaged (main.apply_drivetrain): in 2WD the front prop shaft stands still
## a painted part's sprite (Catalog art parts), cached; null when the file is missing
func _art(path: String) -> Texture2D:
	if not _art_tex.has(path):
		_art_tex[path] = load(path) if ResourceLoader.exists(path) else null
	return _art_tex[path]

## a painted weapon in three pieces: the low mount fixed to the footprint, the gun turned on its pivot to the weapon's
## aim (held to -7..43 degrees; a target behind mirrors it to face back) and kicked back along its own axis for a shot, and the
## round pivot hub over the joint, turning with the gun. `r` is the footprint rectangle (rig frame, y up)
func _draw_gun_rig(p: Dictionary, d: Dictionary, r: Rect2, alpha: float) -> void:
	var g: Dictionary = d.stats.gun_rig
	var health: float = clampf(p.get("hp_left", d.hp) / d.hp, 0.0, 1.0)
	var tint := Color.WHITE.lerp(Color(0.72, 0.42, 0.34), (1.0 - health) * 0.6)
	tint.a = alpha
	var pv: Vector2 = r.position + Vector2(float(g.pivot[0]), float(g.pivot[1])) * PG + Parts.gun_pivot_offset(d.stats)
	# facing: a target behind mirrors the whole weapon round its pivot; it only turns once the target is clearly on
	# the other side (held on the part) so it never flickers
	var aim: float = wrapf(float(p.get("aim", 0.0)), -PI, PI)
	var face: float = float(p.get("face", 1.0))
	if cos(aim) < -0.2:
		face = -1.0
	elif cos(aim) > 0.2:
		face = 1.0
	p["face"] = face
	var el: float = aim if face > 0.0 else wrapf(PI - aim, -PI, PI)
	el = clampf(el, deg_to_rad(-7.0), deg_to_rad(43.0))
	var kick: float = clampf(float(p.get("flash", 0.0)) / 0.05, 0.0, 1.0) * 0.07
	var keep := _xf
	var at_pivot: Transform2D = _xf * Transform2D(0.0, Vector2(face, 1.0), 0.0, pv)
	draw_set_transform_matrix(at_pivot)
	var m: Array = g.mount
	var mt := _art(String(g.art_mount))
	if mt != null:
		var mp: Vector2 = r.position + Vector2(float(m[0]), float(m[1])) * PG - pv
		draw_texture_rect(mt, Rect2(mp, Vector2(float(m[2]) * PG, -float(m[3]) * PG)), false, tint)
	draw_set_transform_matrix(at_pivot * Transform2D(el, Vector2.ZERO))
	var gr: Array = g.gun
	var gt := _art(String(g.art_gun))
	if gt != null:
		draw_texture_rect(gt, Rect2(Vector2(float(gr[0]) * PG - kick, float(gr[1]) * PG), Vector2(float(gr[2]) * PG, -float(gr[3]) * PG)), false, tint)
	var ht := _art(String(g.art_hub))
	if ht != null:
		var hr: float = float(g.hub) * PG
		draw_texture_rect(ht, Rect2(Vector2(-hr, -hr), Vector2(hr * 2.0, -hr * 2.0)), false, tint)
	draw_set_transform_matrix(keep)

## a panel's window (main.welds entry "win"): rolled up with clear glass, tinted dark, or rolled down open
const WIN_UP := 0
const WIN_TINT := 1
const WIN_DOWN := 2

## one welded panel `wd` ({t, x, y cell centre, a degrees, flip}) in the rig frame (pos, ang), at `alpha`
func _draw_weld(wd: Dictionary, pos: Vector2, ang: float, alpha: float) -> void:
	var d: Dictionary = Parts.def(String(wd.t))
	var c: Vector2 = Vector2(float(wd.x), float(wd.y)) * PG
	_dxf(pos + c.rotated(ang), ang + deg_to_rad(float(wd.get("a", 0.0))), Vector2(-1.0 if wd.get("flip", false) else 1.0, 1.0))
	var sz := Parts.weld_size(String(wd.t)) * PG
	if d.has("wheel_r"):
		# a free wheel: once set down it is a real wheel, drawn turning on its suspension with the others; only the
		# ghost on the cursor is drawn here
		if alpha < 0.99:
			_draw_wheel_t(String(wd.t), Vector2.ZERO, 0.0, float(d.wheel_r), 0.0, -PI * 0.5, 0.0, alpha)
		_dxf(pos, ang, Vector2.ONE)
		return
	if d.stats.has("gun_rig"):
		_draw_gun_rig(wd, d, Rect2(-sz * 0.5, sz), alpha)
		_dxf(pos, ang, Vector2.ONE)
		return
	if d.role == "drill" and float(wd.get("ext", 0.0)) > 0.02:
		_dxf(pos, ang, Vector2.ONE)   # its auger is out on the crane: nothing is left lying here (no slab)
		return
	if d.stats.has("art"):
		var tex := _art(String(d.stats["art"]))
		if tex != null:
			var health: float = clampf(float(wd.get("hp_left", d.hp)) / d.hp, 0.0, 1.0)
			var tint := Color.WHITE.lerp(Color(0.72, 0.42, 0.34), (1.0 - health) * 0.6)
			tint.a = alpha
			draw_texture_rect(tex, Rect2(-sz * 0.5, Vector2(sz.x, -sz.y)), false, tint)
			# its windows (stats.window, glass on its own): rolled up (clear), tinted, or rolled down (open)
			if d.stats.has("window"):
				var ws: int = int(wd.get("win", 0))
				if ws != WIN_DOWN:
					var gt := _art(String(d.stats["art"]).get_base_dir() + "/" + String(d.stats["window"]))
					if gt != null:
						draw_texture_rect(gt, Rect2(-sz * 0.5, Vector2(sz.x, -sz.y)), false, Color(1, 1, 1, alpha * (0.4 if ws == WIN_UP else 0.94)))
	else:
		# a procedural part (a catalog gun or lamp): the usual part drawing, centred on the mount
		# (a welded gun keeps its aim and muzzle flash, so it tracks and fires like one on the grid; it is drawn
		# here, in the weld's own frame, never queued with the grid guns, which would put it in another part's frame)
		var q_was: bool = _queue_guns
		_queue_guns = false
		_draw_part_rect({"t": wd.t, "x": 0, "y": 0, "rot": 0, "hp_left": wd.get("hp_left", d.hp), "aim": wd.get("aim", 0.0), "flash": wd.get("flash", 0.0)}, Rect2(-sz * 0.5, sz), alpha, false)
		_queue_guns = q_was
	_dxf(pos, ang, Vector2.ONE)

func _draw_part_rect(p: Dictionary, r: Rect2, alpha: float, on_rig := true) -> void:
	var d: Dictionary = Parts.def(p.t)
	if d.stats.has("gun_rig"):
		_draw_gun_rig(p, d, r, alpha)
		return
	var c: Color = d.color
	var health: float = clampf(p.get("hp_left", d.hp) / d.hp, 0.0, 1.0)
	if d.role == "drill" and float(p.get("ext", 0.0)) > 0.02:
		return   # its auger is out on the crane: nothing is left lying here (no slab)
	if d.stats.has("art"):
		var tex := _art(String(d.stats["art"]))
		if tex != null:
			# painted art over its art rect (cells from the footprint's corner; it may overhang, y up here)
			# turned a quarter turn or more on the grid: the painting turns with it, about the footprint's centre
			var qt: int = posmod(int(p.get("rot", 0)), 4)
			var fr := r
			if qt != 0:
				var c0: Vector2 = r.get_center()
				var us := Vector2(float(d.w), float(d.h)) * PG
				fr = Rect2(c0 - us * 0.5, us)   # its footprint unturned
			var ar: Array = d.stats.get("art_rect", [0, 0, fr.size.x / PG, fr.size.y / PG])
			var rr := Rect2(fr.position + Vector2(float(ar[0]), float(ar[1])) * PG, Vector2(float(ar[2]), float(ar[3])) * PG)
			var tint := Color.WHITE.lerp(Color(0.72, 0.42, 0.34), (1.0 - health) * 0.6)
			tint.a = alpha
			var keep := _xf
			if qt != 0:
				var c1: Vector2 = r.get_center()
				draw_set_transform_matrix(_xf * Transform2D(-qt * PI / 2.0, c1) * Transform2D(0.0, -c1))
			draw_texture_rect(tex, Rect2(rr.position, Vector2(rr.size.x, -rr.size.y)), false, tint)
			if qt != 0:
				draw_set_transform_matrix(keep)
			return
	c = c.lerp(Color("5a1e14"), (1.0 - health) * 0.7)
	c.a = alpha * (0.45 if d.get("sensor", false) else 1.0)
	var shape: String = d.get("shape", "box")
	if shape == "wedge":
		var cc: Vector2 = r.get_center()
		var hw: float = d.w * PG / 2.0
		var hh: float = d.h * PG / 2.0
		var pts := PackedVector2Array()
		for v in [Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(-hw, hh)]:
			pts.append(cc + v.rotated(-p.get("rot", 0) * PI / 2))
		_poly(pts, c)
		if detail:
			# light along the edges facing up, a rivet in the square corner
			for k in 3:
				var a: Vector2 = pts[k]
				var b: Vector2 = pts[(k + 1) % 3]
				var nrm := Vector2(-(b - a).y, (b - a).x).normalized()
				if nrm.y > 0.2:
					draw_line(a + (b - a) * 0.04, b - (b - a) * 0.04, Color(1, 1, 1, 0.14), 0.03)
			_rivet(pts[0] + (pts[1] - pts[0]).normalized() * 0.08 + (pts[2] - pts[0]).normalized() * 0.08, c)
		pts.append(pts[0])
		FastDraw.polyline(self, pts, INK, 0.035)
		return
	var body := r
	if shape == "half":
		# rig parts: the slab on the part's top side (flush with what stands on it); camp parts rest on the ground
		body = Parts.half_slab(r, Parts.half_side(p, rig_occ)) if on_rig else Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5))
	if detail and d.sub == "coupler":
		body = Rect2(r.get_center() - Vector2(0.01, 0.01), Vector2(0.02, 0.02))   # the hitch hardware is the part
	# no slab, strip or plinth under a part: what a part stands on is drawn by the part itself (a lamp's bracket, a
	# tank's feet, a gun's pedestal) and the rest of its cell stays empty, like the painted parts
	var no_slab := false
	if detail and d.sub == "grabber":
		no_slab = true
	if d.role == "light":
		no_slab = true
	if detail and (d.role == "fuel_tank" or d.role == "fluid_tank" or d.role == "solar" or String(p.t).begins_with("crate_") or String(p.t).begins_with("hopper_") or d.role == "smoke"):
		no_slab = true
	if detail and d.get("dozer", false):
		body = Rect2(r.position + Vector2(0, r.size.y * 0.38), Vector2(r.size.x * 0.4, r.size.y * 0.24))   # mount block for the push arms
	if detail and (d.sub == "radar" or d.sub == "lidar"):
		no_slab = true
	if detail and d.role == "machine" and _module_style(d) != "":
		no_slab = true
		c = Color("4a4e52")
	if detail and d.role == "weapon" and d.sub in DETAILED_GUNS:
		no_slab = true   # the gun's own pedestal, tripod or mount stands straight on what's under it
	if detail and d.sub in ["conveyor", "pipe", "inserter", "extractor"] or detail and (String(p.t) == "workbench_mk1" or String(p.t).begins_with("research_lab")):
		if _draw_industry(r, String(p.t), p):
			return
	if d.sub == "chassis":
		_draw_chassis(r, d, health, p if on_rig else {})
		return
	if detail and (d.sub == "glass" or d.sub == "girder" or d.sub == "truss"):
		_draw_frame_part(r, d, String(p.t), c)
		return
	if detail and (d.sub == "shield" or d.sub == "exotic"):
		_draw_defence(r, d)
		return
	if detail and d.sub in POW_DRAWN:
		_draw_pow(r, d, String(p.t))
		return
	if detail and d.sub in MOB_DRAWN:
		_draw_mob(r, d, String(p.t), p)
		return
	if detail and d.sub in TJ_DRAWN:
		_draw_tj(r, d, String(p.t), p)
		return
	if detail and d.sub == "habitation":
		_draw_room(r, String(p.t))
		return
	if detail and String(p.t).begins_with("drone_"):
		_draw_drone_part(r, String(p.t))
		return
	if detail and String(p.t) in SL_DRAWN:
		_draw_sl(r, String(p.t))
		return
	if d.role == "cockpit" and d.stats.has("style"):
		_draw_crew_cab(r, String(d.stats["style"]), health, p)
		return
	if detail and d.role == "cockpit" and "_seat" in String(p.t):
		_draw_seat(r, Parts.seat_info(String(p.t)).pose == "upright", health)
		return
	if detail and d.sub in ["leg_segment", "walker_joint", "foot", "lander_leg"]:
		_draw_walker_part(r, d, String(p.t), health)
		return
	if not no_slab:
		draw_rect(body, c)
		if detail:
			_surface(body, c, p, health)
	var x: float = r.position.x
	var y: float = r.position.y
	var w: float = r.size.x
	var h: float = r.size.y
	match d.role:
		"struct":
			if d.sub == "block" or d.sub == "armor":
				draw_line(body.position + Vector2(.05, .05), body.end - Vector2(.05, .05), Color(0, 0, 0, 0.25), 0.03)
				draw_line(Vector2(body.position.x + .05, body.end.y - .05), Vector2(body.end.x - .05, body.position.y + .05), Color(0, 0, 0, 0.25), 0.03)
			if d.sub == "glass":
				draw_rect(body.grow(-0.06), Color(0.6, 0.85, 1, 0.35))
		"cockpit":
			# seat: backrest at the rear, cushion along the bottom; the driver sits in it while aboard
			draw_rect(Rect2(x + w * .14, y + .06, .07, h * .72), Color("1c2a30"))
			draw_rect(Rect2(x + w * .14, y + .06, w * .58, .12), Color("1c2a30"))
			if _is_driver_seat(p) and not "_seat" in String(p.t):
				_draw_seated_driver(r, driver_pose)   # (a plain seat's driver is drawn live over the rig: _draw_body)
			if detail and not "_seat" in String(p.t):
				_draw_cab_glass(r)
			# (seats are just seats: no roll cage welded round them; a cage is its own cab part, Scout Roll Cage)
		"engine", "emotor", "generator":
			if detail:
				_draw_powerplant(body, p)
			else:
				for k in int(w / .12):
					draw_rect(Rect2(x + .06 + k * .12, y + h * .2, .05, h * .6), Color("262321"))
				if d.role == "engine":
					draw_rect(Rect2(x + w * .7, y + h, w * .12, .3), Color("2a2622"))
		"battery":
			if detail and d.sub == "battery":
				_draw_battery(body, String(p.t))
			else:
				draw_rect(Rect2(x + w * .2, y + h * .2, w * .6, h * .6), Color("1e2e1e"))
				draw_rect(Rect2(x + w * .4, y + h * .8, w * .2, h * .1), Color("c8a040"))
		"fuel_tank":
			if detail:
				_draw_fuel_tank(r, String(p.t))
				return
			FastDraw.circle(self, r.get_center(), minf(w, h) * .36, Color("5a2a1e"))
		"storage":
			if detail and String(p.t).begins_with("crate_"):
				_draw_crate(r, String(p.t))
				return
			if detail and String(p.t).begins_with("hopper_"):
				_draw_hopper(r, String(p.t))
				return
			if detail and d.sub == "storage":
				_draw_container(body, c)
			else:
				for k in range(1, int(w / .1)):
					draw_line(Vector2(x + k * .1, y + .04), Vector2(x + k * .1, y + h - .04), Color(0, 0, 0, 0.3), 0.02)
		"machine":
			if detail and _module_style(d) != "":
				_draw_module(r, d, p.get("recipe", "") != "" and p.get("blocked", "") == "")
				_module_cage(r, Color("4a4e52"))
			else:
				draw_rect(Rect2(x + .08, y + .08, w - .16, h - .16), Color("2a2a26"))
				var glow := Color(1, .5 + .2 * sin(t * 3.0), .15, .9) if p.get("recipe", "") != "" and p.get("blocked", "") == "" else Color("3a3a34")
				draw_rect(Rect2(x + w * .3, y + h * .3, w * .4, h * .3), glow)
		"lab":
			draw_rect(Rect2(x + .1, y + .1, w - .2, h - .2), Color("20303a"))
			for k in 3:
				FastDraw.circle(self, Vector2(x + w * (.25 + k * .25), y + h * .55), .08, Color(.4, .9, 1, .5 + .4 * sin(t * 2.0 + k)))
		"winch":
			FastDraw.circle(self, r.get_center(), minf(w, h) * .34, Color("3a2e1e"))
			FastDraw.arc(self, r.get_center(), minf(w, h) * .24, 0, TAU, 16, Color("c8a040"), .04)
		"drill":
			draw_rect(Rect2(x + .04, y + .04, w - .08, h - .08), Color("3a3634"))
			FastDraw.circle(self, Vector2(x + .2, y + h * .5), .07, Color("d9a520"))
		"light":
			_draw_lamp(r, d, p)
		"solar":
			if detail:
				_draw_solar(r)
		"smoke":
			if detail:
				_draw_smoke_launcher(r)
		"grab":
			if detail and d.sub == "grabber":
				_draw_grapple(r, p.get("latched", false))
		"radar", "gpr":
			if detail and d.sub == "radar":
				_draw_sensor(r, p.t)
			else:
				FastDraw.arc(self, Vector2(x + w * .5, y + h * .4), w * .35, 0.2, PI - 0.2, 12, Color("b0c8d0"), .05)
		"logic":
			if detail and d.sub == "lidar":
				_draw_sensor(r, p.t)
		"dronebay":
			draw_rect(Rect2(x + .05, y + h * .6, w - .1, h * .3), Color("2a3036"))
			FastDraw.circle(self, Vector2(x + w - .1, y + h * .25), .05, Color("6fe06f") if drone_docked else Color("5fc8ff"))
		"weapon":
			var cc := Vector2(x + w * .5, y + h * Parts.gun_pivot_h(String(p.t))) + Parts.gun_pivot_offset(d.stats)
			var aim: float = p.get("aim", 0.0)
			var big: bool = d.weapon.get("big", false)
			var blen: float = maxf(0.5, w * 0.45)
			var firing: bool = p.get("flash", 0.0) > 0.0
			if detail and d.sub in DETAILED_GUNS:
				var g := {"p": p, "r": Rect2(x, y, w, h), "cc": cc, "aim": aim, "blen": blen, "firing": firing, "sub": d.sub}
				if _queue_guns:
					_gun_q.append([_cur_xf, g])
				else:
					_draw_gun(g)
			else:
				draw_line(cc, cc + Vector2.from_angle(aim) * blen, INK, 0.16 if big else 0.09)
				FastDraw.circle(self, cc, .17 if big else .13, Color("2e3134"))
				if firing:
					FastDraw.circle(self, cc + Vector2.from_angle(aim) * (blen + .12), .14, Color(1, .85, .4, .9))
		"digger":
			if d.get("dozer", false):
				if detail:
					_draw_plow(r)
				else:
					draw_rect(Rect2(x + w - .12, y, .12, h), Color("c8a040"))
			else:
				_poly(PackedVector2Array([Vector2(x, y + h), Vector2(x + w, y + h), Vector2(x + w * .8, y), Vector2(x + w * .2, y)]), Color("5a5048"))
				for k in 3:
					draw_line(Vector2(x + w * (.25 + k * .25), y), Vector2(x + w * (.25 + k * .25), y - .12), INK, .05)
		"joint":
			if detail and d.sub == "coupler":
				_draw_hitch(r)
				return
			var cc := r.get_center()
			FastDraw.circle(self, cc, minf(w, h) * .32, Color("3a3d40"))
			FastDraw.circle(self, cc, minf(w, h) * .14, Color("c8a040") if p.get("on", false) else Color("8a8a8a"))
		"thruster":
			if thrusting:
				var dir := Vector2.from_angle(-p.get("rot", 0) * PI / 2)
				var cc := r.get_center()
				var fl := .5 + .25 * sin(t * 40.0)
				draw_line(cc - dir * w * .5, cc - dir * (w * .5 + fl), Color(1, .7, .2, .9), .22)
		"rotor":
			var hub := Vector2(x + w * .5, y + h + .1)
			var spread: float = w * .5 * absf(cos(t * (30.0 if rotor_on else 0.0)))
			draw_line(hub - Vector2(spread, 0), hub + Vector2(spread, 0), Color("2a2d30"), .07)
		"pump":
			draw_rect(Rect2(x + w * .35, y, w * .3, h * .8), Color("2a2d30"))
			var ph: float = sin(t * 3.0) * .15 if p.get("pumping", "") != "" else 0.0
			draw_line(Vector2(x + .1, y + h * .8 + ph), Vector2(x + w - .1, y + h * .8 - ph), Color("8a6a3a"), .1)
		"fluid_tank":
			if detail:
				_draw_fluid_tank(r, String(p.t))
				return
			draw_rect(Rect2(x + .08, y + .08, w - .16, h - .16), Color("2a3a4a"))
			draw_rect(Rect2(x + .1, y + .1, .06, h - .2), Color(.4, .7, 1, .6))
		"hover":
			draw_rect(Rect2(x + .05, y, w - .1, .1), Color(.4, .9, 1, .5 + .3 * sin(t * 6.0)))
	if not no_slab:
		draw_rect(body, INK, false, 0.035)

# ---------------- chassis: ladder frame, driveline, tanks, fenders ----------------
const FRAME := Color("3b3f42")
const FENDER := Color("57534d")

## wheels on the main chassis body: [rest centre (rig-local), radius, live hub (rig-local)]
func _chassis_wheels() -> Array:
	var out := []
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("tube_rig") and m.tube_rig():
		return out   # a tube-frame rig draws its own arms, shafts and diffs (FrameView): no ladder frame or fenders
	var pos: Vector2 = state.pos
	var ang: float = state.angle
	var line_y := -INF
	for w in state.wheels:
		var src: int = sim_src[w.part] if w.part < sim_src.size() else -1
		var free_t := String(sim_wheel_t.get(int(w.part), ""))
		if src < 0 and free_t != "" and Parts.def(free_t).role == "wheel":
			# a wheel set down off the grid: the driveline reaches it all the same. Its rest hub is the weld it came from
			var live: Vector2 = (Vector2(w.pos) - pos).rotated(-ang)
			var rest := live
			var bd := INF
			var drive := true
			for wd in welds:
				if String(wd.t) == free_t and Parts.mount_center(wd).distance_to(live) < bd:
					bd = Parts.mount_center(wd).distance_to(live)
					rest = Parts.mount_center(wd)
					drive = bool(wd.get("drive", true))
			# a stand-in part whose top is the deck's underside over it, so the frame rail sits there
			if line_y == -INF:
				line_y = driveline_h if driveline_h != INF else Parts.driveline_y(parts)   # once a frame, and only with a free wheel on
			var deck: float = line_y
			var top: float = deck if deck != INF else rest.y + float(w.r)
			out.append([rest, float(w.r), live, {"t": free_t, "x": rest.x / PG, "y": (top + 0.25) / PG - Parts.dims({"t": free_t, "x": 0, "y": 0, "rot": 0}).y, "rot": 0, "drive": drive}, int(w.part)])
			continue
		if src < 0 or src >= parts.size() or Parts.def(parts[src].t).role != "wheel":
			continue
		if src < part_body.size() and part_body[src] > 0:
			continue
		out.append([Parts.center(parts[src]), float(w.r), (Vector2(w.pos) - pos).rotated(-ang), parts[src], int(w.part)])
	return out

## how far a wheel's prop shaft has turned: the wheel's (unwrapped, drawn) turn times the axle ratio, stepped at
## most SHAFT_STEP a frame so a fast shaft never strobes backwards
const AXLE_RATIO := 4.1
const SHAFT_STEP := 0.7
var _shaft_ph := {}
func _shaft_phase(k: int) -> float:
	var wa: Array = _wheel_ang.get(k, [0.0, 0.0])
	var drawn: float = float(wa[1])
	var prev: Array = _shaft_ph.get(k, [drawn, 0.0])
	var ph: float = float(prev[1]) + clampf((drawn - float(prev[0])) * AXLE_RATIO, -SHAFT_STEP, SHAFT_STEP)
	_shaft_ph[k] = [drawn, ph]
	return ph

## a prop shaft as built: a splined slip yoke at the gearbox end (it telescopes as the suspension works, since a..b
## really changes length), a steel tube with weld rings, lit and shaded bands and a few rust specks, U-joint yokes
## with cross caps at both ends, and on a long run a two-piece shaft with a centre carrier bearing in a rubber boot,
## hung from the frame rail by a bolted bracket. a = gearbox end, b = differential end; rail_y = frame underside.
const SHAFT_STEEL := Color("4a4f53")
const SHAFT_LIT := Color("8e9498")
const SHAFT_DARK := Color("26292b")
## ph: how far the shaft has turned (rad), so its seam, balance weight, specks, splines and U-joint caps roll round
func _draw_driveshaft(a: Vector2, b: Vector2, sw: float, rail_y: float, ph := 0.0) -> void:
	var L := a.distance_to(b)
	if L < 0.05:
		return
	var d := (b - a) / L
	var n := d.orthogonal()
	if n.y < 0:
		n = -n                                   # n points up (the world is y-up), so "lit" is the top edge
	if L > 1.8:
		# two-piece: front and rear shafts meet at a carrier bearing under the frame
		var m := a.lerp(b, 0.5)
		var hang := Vector2(m.x, rail_y)
		draw_line(m, hang, INK, sw * 0.55)
		draw_line(m, hang, Color("5a5f63"), sw * 0.35)                     # hanger bracket up to the rail
		draw_rect(Rect2(hang.x - sw * 0.9, hang.y - sw * 0.25, sw * 1.8, sw * 0.25), Color("5a5f63"))   # bolted to it
		_shaft_run(a, m - d * sw * 0.9, sw, true, ph)
		_shaft_run(m + d * sw * 0.9, b, sw, false, ph + 1.3)
		# the bearing in its ribbed rubber boot
		FastDraw.circle(self, m, sw * 1.0, INK)
		FastDraw.circle(self, m, sw * 0.85, Color("1c1c1c"))
		for k in 4:
			var o := d * sw * (-0.6 + k * 0.4)
			draw_line(m + o - n * sw * 0.75, m + o + n * sw * 0.75, Color("3a3a3a"), sw * 0.12)
		FastDraw.circle(self, m, sw * 0.35, Color("6e7478"))
		return
	_shaft_run(a, b, sw, true, ph)

## a mark on the tube's surface at angle th round it: where it shows across the tube (-1..1 of the half width) and
## how visible it is (it fades as it turns away and is hidden on the far side)
static func _round(th: float) -> Vector2:
	return Vector2(sin(th), clampf(cos(th) * 1.6, 0.0, 1.0))

## one shaft between two U-joints; slip = it has the splined slip section at its a end; ph = how far it has turned
func _shaft_run(a: Vector2, b: Vector2, sw: float, slip: bool, ph := 0.0) -> void:
	var L := a.distance_to(b)
	var d := (b - a) / maxf(L, 0.001)
	var n := d.orthogonal()
	if n.y < 0:
		n = -n
	var yoke := sw * 1.1                       # length each U-joint takes at the ends
	var t0 := a + d * yoke
	var t1 := b - d * yoke
	if slip:
		# splined slip shaft: slimmer, bright, with spline grooves, then the slip yoke collar it slides into
		var sl := minf(L * 0.28, sw * 3.5)
		var s1 := t0 + d * sl
		draw_line(t0, s1, INK, sw * 0.78)
		draw_line(t0, s1, Color("7a8084"), sw * 0.62)
		for q in 6:   # spline ridges run along it and roll round as it turns
			var m := _round(ph + q * TAU / 6.0)
			if m.y > 0.05:
				var o := n * sw * 0.27 * m.x
				draw_line(t0 + o, s1 + o, Color(0, 0, 0, 0.4 * m.y), sw * 0.07)
		draw_line(s1 - d * sw * 0.1, s1 + d * sw * 0.45, INK, sw * 1.18)
		draw_line(s1 - d * sw * 0.1, s1 + d * sw * 0.45, Color("5a5f63"), sw * 1.02)   # slip yoke collar
		t0 = s1 + d * sw * 0.45
	# the tube: outline, body, shaded underside, lit top band, weld rings near its ends, a few rust specks
	draw_line(t0, t1, INK, sw + 0.045)
	draw_line(t0, t1, SHAFT_STEEL, sw)
	draw_line(t0 - n * sw * 0.3, t1 - n * sw * 0.3, SHAFT_DARK, sw * 0.28)
	draw_line(t0 + n * sw * 0.26, t1 + n * sw * 0.26, SHAFT_LIT, sw * 0.16)
	for e in [t0 + d * sw * 0.35, t1 - d * sw * 0.35]:
		draw_line(e - n * sw * 0.5, e + n * sw * 0.5, SHAFT_DARK, sw * 0.12)
	# what turns with it: a weld seam along the tube, a welded balance weight, and rust specks at fixed spots on its
	# surface, each rolling round from top to bottom (and out of sight behind) as the shaft spins
	var sm := _round(ph)
	if sm.y > 0.05:
		var o := n * sw * 0.42 * sm.x
		draw_line(t0.lerp(t1, 0.08) + o, t0.lerp(t1, 0.92) + o, Color(0.12, 0.12, 0.13, 0.7 * sm.y), sw * 0.07)
	var bw := _round(ph + 2.2)
	if bw.y > 0.05:
		var bc := t0.lerp(t1, 0.3) + n * sw * 0.4 * bw.x
		var bl := d * sw * 0.32
		var bn := n * sw * 0.13 * (0.4 + 0.6 * bw.y)
		draw_colored_polygon(PackedVector2Array([bc - bl - bn, bc + bl - bn, bc + bl + bn, bc - bl + bn]), Color(0.2, 0.21, 0.22, bw.y))
	for q in 3:
		var sp := _round(ph + 0.9 + q * 2.3)
		if sp.y > 0.05:
			FastDraw.circle(self, t0.lerp(t1, 0.2 + q * 0.27) + n * sw * 0.36 * sp.x, sw * 0.11, Color(0.5, 0.25, 0.1, 0.5 * sp.y))
	# U-joints: a yoke with two ears gripping a cross, its bearing caps showing, at both ends
	for e in [[a, d], [b, -d]]:
		var c: Vector2 = e[0] + e[1] * yoke * 0.55
		var dd: Vector2 = e[1]
		draw_line(c - dd * yoke * 0.5, c + dd * yoke * 0.5, INK, sw * 1.15)
		draw_line(c - dd * yoke * 0.5, c + dd * yoke * 0.5, Color("3e4246"), sw * 0.95)   # yoke body
		# the cross's four bearing caps turn with the shaft: each swings across the yoke, nearer ones drawn larger
		# and brighter, ones on the far side darker behind
		var caps := []
		for q in 4:
			var m := _round(ph + q * PI * 0.5)
			caps.append([cos(ph + q * PI * 0.5), m.x])
		caps.sort_custom(func(p, r): return p[0] < r[0])   # far side first
		for cp in caps:
			var near: float = (cp[0] + 1.0) * 0.5
			var ear: Vector2 = c + n * float(cp[1]) * sw * 0.55
			draw_line(c, ear, Color("8e9498").darkened(0.5 * (1.0 - near)), sw * 0.14)   # the cross arm
			FastDraw.circle(self, ear, sw * (0.22 + 0.1 * near), INK)
			FastDraw.circle(self, ear, sw * (0.15 + 0.08 * near), Color("6e7478").darkened(0.45 * (1.0 - near)))   # bearing cap
		FastDraw.circle(self, c, sw * 0.16, Color("2a2c2e"))

## under the deck, behind the parts: a ladder-frame rail along the wheelbase, a gearbox, prop shafts with U-joints to
## differentials at each (live, moving) hub, and a strapped fuel tank and an air tank between the axles
## suspension struts, drawn after the driveline so the shafts and pumpkins sit behind them and the parts drawn
## later still cover the strut tops
func _draw_struts() -> void:
	_dxf(Vector2.ZERO, 0, Vector2.ONE)   # world frame, as the wheels and mounts come from the sim
	var ang: float = state.angle
	var sbodies: Array = state.get("bodies", [])
	for w in state.wheels:
		var top: Vector2 = w.mount
		var src: int = sim_src[w.part] if w.part < sim_src.size() else -1
		if src >= 0 and src < parts.size() and Parts.def(parts[src].t).role == "wheel":
			var wp: Dictionary = parts[src]
			var b: int = part_body[src] if src < part_body.size() else 0
			var a: float = sbodies[b].angle if b > 0 and b < sbodies.size() else ang
			# the sim reports the mount 0.35 m above the wheel part's centre
			var reach: float = (wp.y + Parts.dims(wp).y) * PG - (Parts.center(wp).y + 0.35)
			top = w.mount + Vector2(0, reach).rotated(a)
		elif src < 0:
			# a free-placed wheel: its struts reach up to the underside of whatever is over it (a car body's painting,
			# a frame, a free part), so they show between the tyre and the body as they did on grid wheels
			var hub: Vector2 = (Vector2(w.pos) - Vector2(state.pos)).rotated(-ang)
			var under := _underside_over(hub, float(w.r))
			if under < INF:
				top = w.pos + Vector2(0, under - hub.y).rotated(ang)
		if detail:
			# the coilover stands upright: straight up the chassis' vertical from the hub to the frame, so its spring
			# squeezes and stretches with the real suspension travel right above the wheel
			var up := Vector2(0, 1).rotated(ang)
			if (top - w.pos).dot(up) < 0.0:
				up = -up
			var reach_up: float = maxf(w.r * 1.1, (top - w.pos).dot(up))
			# a stack of 2-4 upright coilovers centred on the hub, side by side, running from the axle up to the frame
			var right2 := Vector2.RIGHT.rotated(ang)
			var n := _springs_per_wheel(w.r)
			var gap: float = clampf(w.r * 0.3, 0.1, 0.24)
			var span: float = gap * (n - 1)
			# a bracket across the hub carries the spring feet
			draw_line(w.pos - right2 * (span * 0.5 + 0.07), w.pos + right2 * (span * 0.5 + 0.07), INK, 0.13)
			draw_line(w.pos - right2 * (span * 0.5 + 0.05), w.pos + right2 * (span * 0.5 + 0.05), Color("3b3f42"), 0.08)
			for k in n:
				var off: Vector2 = right2 * (-span * 0.5 + gap * k)
				_draw_coilover(w.pos + off + up * reach_up, w.pos + off, w.r * (0.8 if n > 2 else 0.9), false)
		else:
			draw_line(top, w.pos, Color("2a2d30"), 0.12)
			draw_line(top, w.pos, Color("e2b030"), 0.05)

## the lowest underside (rig-local m, y up) of the rig's parts over the hub at `hub` with tyre radius `r`: grid
## parts by their painting, free parts by their size. INF when nothing is over it
func _underside_over(hub: Vector2, r: float) -> float:
	var best := INF
	for p in parts:
		if Parts.is_wheel(String(p.t)):
			continue
		var rr: Rect2 = Parts.drawn_rect(p)
		if hub.x > rr.position.x and hub.x < rr.end.x and rr.position.y > hub.y + r * 0.5:
			best = minf(best, rr.position.y)
	for wd in welds:
		var d: Dictionary = Parts.def(String(wd.t))
		if d.has("wheel_r") or not Parts.live_weld(wd):
			continue
		var c: Vector2 = Parts.mount_center(wd)
		var hs: Vector2 = Parts.weld_size(String(wd.t)) * PG * 0.5
		if hub.x > c.x - hs.x and hub.x < c.x + hs.x and c.y - hs.y > hub.y + r * 0.5:
			best = minf(best, c.y - hs.y)
	return best

func _draw_underbody() -> void:
	if not detail:
		return
	# the shafts reach only the wheels connected to the driveline (the rest roll free on their own)
	var ws := _chassis_wheels().filter(func(w): return bool(w[3].get("drive", true)))
	if ws.is_empty():
		return
	_dxf(state.pos, state.angle, Vector2.ONE)
	var x0 := INF
	var x1 := -INF
	var top := -INF
	for w in ws:
		x0 = minf(x0, w[0].x - w[1])
		x1 = maxf(x1, w[0].x + w[1])
		var wp: Dictionary = w[3]
		top = maxf(top, (wp.y + Parts.dims(wp).y) * PG)   # bottom of the row above the wheels
	if driveline_h != INF:
		top = driveline_h + 0.25   # where the player put the driveline (the same +0.25 as a wheel's row top above)
	var rail := Rect2(x0, top - 0.12, x1 - x0, 0.12)
	# driveline, laid out like a truck's: the engine drives a transmission and transfer case hung under the frame at
	# the engine; from it a rear prop shaft runs to the nearest rear axle's differential and inter-axle shafts link
	# each axle behind it to the next (a tandem's through-drive), and a front prop shaft does the same forward. In
	# 2WD the front shaft stands still (part-time 4WD). It all sits inboard, behind the chassis: shafts and diffs
	# are drawn first, the frame rail and transfer case over them.
	var xs := []
	for w in ws:
		xs.append(w[0].x)
	var xm: float = (xs.min() + xs.max()) * 0.5
	var xt := xm
	var best := INF
	for i in parts.size():
		var p: Dictionary = parts[i]
		if Parts.def(p.t).role == "engine" and (i >= part_body.size() or part_body[i] == 0):
			var cx: float = Parts.center(p).x
			if absf(cx - xm) < best:
				best = absf(cx - xm)
				xt = cx
	xt = clampf(xt, xs.min() + 0.45, xs.max() - 0.45)
	var gb := Rect2(xt - 0.34, rail.position.y - 0.26, 0.68, 0.26)       # transmission + transfer case casing
	var sw: float = clampf(ws[0][1] * 0.22, 0.09, 0.2)       # shaft thickness, from the wheel size
	var out_y: float = gb.position.y + gb.size.y * 0.35
	var rear: Array = ws.filter(func(w): return w[0].x < xt)
	var front: Array = ws.filter(func(w): return w[0].x >= xt)
	rear.sort_custom(func(a, b): return a[0].x > b[0].x)      # nearest the transfer case first
	front.sort_custom(func(a, b): return a[0].x < b[0].x)
	# the interconnect runs straight along under the chassis, from the transfer case through a small differential
	# ("pumpkin") at each axle's station; from each pumpkin a half-shaft angles down to its wheel's hub and works
	# with the suspension
	var line_y: float = rail.position.y - sw * 1.3
	var diffs := []
	var halves := []
	var links := []
	for grp in [[rear, Vector2(gb.position.x, line_y), true, 1.0], [front, Vector2(gb.end.x, line_y), awd, -1.0]]:
		var prev: Vector2 = grp[1]
		var toward: float = grp[3]     # +1: the transfer case is ahead (+x) of this group's axles
		var ph_line := 0.0
		var first := true
		for w in grp[0]:
			var k: int = int(w[4])
			var ph: float = _shaft_phase(k) if grp[2] else float(_shaft_ph.get(k, [0.0, 0.0])[1])
			if first:
				ph_line = ph
				first = false
			# the pumpkin, fixed on the chassis just off the hub toward the transfer case, so its half-shaft angles up
			# to it through the gap beside the tyre
			var st := Vector2(w[0].x + toward * float(w[1]) * 0.9, line_y)
			var pr: float = clampf(float(w[1]) * 0.17, 0.09, 0.18)
			var dirx: float = signf(st.x - prev.x)
			links.append([prev, st - Vector2(dirx * pr, 0.0), ph_line])
			halves.append([st, w[2], ph, pr])
			diffs.append([st, pr])
			prev = st + Vector2(dirx * pr, 0.0)
	for hv in halves:                                                # half-shafts first: they sit furthest in
		var a: Vector2 = hv[0]
		var b: Vector2 = hv[1]
		_shaft_run(a + (b - a).normalized() * hv[3] * 0.8, b, sw * 0.8, false, hv[2])
	for lk in links:
		_draw_driveshaft(lk[0], lk[1], sw, rail.position.y, lk[2])
	for d in diffs:
		var c: Vector2 = d[0]
		var rr: float = d[1]                                             # a small pumpkin on the interconnect
		FastDraw.circle(self, c, rr + 0.03, INK)
		FastDraw.circle(self, c, rr, Color("3a3d40"))                               # differential housing
		FastDraw.circle(self, c, rr * 0.68, Color("4a4e52"))                        # cover plate
		for k in 8:
			FastDraw.circle(self, c + Vector2.from_angle(TAU * k / 8.0) * rr * 0.8, rr * 0.07, Color("8a8f92"))   # cover bolts
		FastDraw.circle(self, c + Vector2(-rr * 0.25, rr * 0.25), rr * 0.25, Color(1, 1, 1, 0.08))
	# the chassis layer over the driveline: frame rail along the wheelbase and the gearbox hung from it
	draw_rect(rail, FRAME)
	draw_rect(Rect2(rail.position.x, rail.end.y - 0.025, rail.size.x, 0.025), FRAME.lightened(0.18))   # top flange
	draw_rect(Rect2(rail.position.x, rail.position.y, rail.size.x, 0.025), FRAME.darkened(0.3))         # bottom flange
	var holes := PackedVector2Array()
	var rivets := PackedVector2Array()
	var hx := rail.position.x + 0.22
	while hx < rail.end.x - 0.15:
		holes.append_array([Vector2(hx - 0.04, rail.get_center().y), Vector2(hx + 0.04, rail.get_center().y)])
		hx += 0.42
	var rx := rail.position.x + 0.06
	while rx < rail.end.x - 0.03:
		rivets.append_array([Vector2(rx - 0.008, rail.end.y - 0.012), Vector2(rx + 0.008, rail.end.y - 0.012)])
		rx += 0.12
	_ml(holes, Color("232628"), 0.045)
	_ml(rivets, FRAME.darkened(0.45), 0.016)
	# transmission and transfer case: a ribbed casing with a bell housing toward the engine, hung by straps
	draw_rect(gb.grow(0.025), INK)
	draw_rect(gb, Color("4a4e50"))
	for k in 5:
		var rx2: float = gb.position.x + gb.size.x * (0.15 + k * 0.16)
		draw_line(Vector2(rx2, gb.position.y + 0.03), Vector2(rx2, gb.end.y - 0.03), Color("34383b"), 0.03)   # cooling ribs
	draw_rect(Rect2(gb.position.x, gb.end.y - 0.03, gb.size.x, 0.03), Color(1, 1, 1, 0.1))
	draw_rect(Rect2(gb.position.x + gb.size.x * 0.1, gb.position.y + gb.size.y * 0.55, gb.size.x * 0.8, gb.size.y * 0.4), Color("3e4246"))   # transfer case
	for sx in [gb.position.x + 0.08, gb.end.x - 0.08]:
		draw_line(Vector2(sx, gb.end.y), Vector2(sx, rail.position.y), Color("5a5f63"), 0.05)   # mounting straps
	# tanks between the axles, if the wheelbase leaves room
	var gap: float = xs.max() - xs.min() - 2.0 * ws[0][1]
	if gap > 1.0:
		var tl := minf(0.8, gap * 0.35)
		var tank := Rect2(xm + 0.2, rail.position.y - 0.32, tl, 0.2)
		draw_rect(Rect2(tank.position.x + 0.1, tank.position.y, tank.size.x - 0.2, tank.size.y), Color("4f5a3a"))
		FastDraw.circle(self, Vector2(tank.position.x + 0.1, tank.get_center().y), 0.1, Color("4f5a3a"))
		FastDraw.circle(self, Vector2(tank.end.x - 0.1, tank.get_center().y), 0.1, Color("4f5a3a"))
		draw_rect(Rect2(tank.position.x + 0.05, tank.end.y - 0.04, tank.size.x - 0.1, 0.03), Color(1, 1, 1, 0.1))
		_ml(PackedVector2Array([Vector2(tank.position.x + tl * 0.3, tank.position.y - 0.01), Vector2(tank.position.x + tl * 0.3, rail.position.y), Vector2(tank.position.x + tl * 0.7, tank.position.y - 0.01), Vector2(tank.position.x + tl * 0.7, rail.position.y)]), Color("2a2c2e"), 0.025)
		var ax := xm - 0.2 - 0.32
		draw_line(Vector2(ax, rail.position.y - 0.12), Vector2(ax + 0.32, rail.position.y - 0.12), Color("8a8f93"), 0.12)   # air tank
		draw_line(Vector2(ax + 0.02, rail.position.y - 0.09), Vector2(ax + 0.3, rail.position.y - 0.09), Color(1, 1, 1, 0.18), 0.02)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

## a slim ribbed mudguard on each wheel: mounted on the knuckle behind the tyre (not visible), so it rides up and down
## with the wheel and keeps a small constant gap over the tyre (it can't clip at any point of the travel), kept level
## with the chassis, with a mud flap on its rear end
func _draw_fenders() -> void:
	if not detail:
		return
	var ws := _chassis_wheels()
	if ws.is_empty():
		return
	_dxf(state.pos, state.angle, Vector2.ONE)
	for w in ws:
		var hub: Vector2 = w[2]
		var r: float = w[1]
		var mid := r + 0.065
		var a0 := PI * 0.08
		var a1 := PI * 0.92
		var line := PackedVector2Array()
		var outer := PackedVector2Array()
		for k in 17:
			var dv := Vector2.from_angle(lerpf(a0, a1, k / 16.0))
			line.append(hub + dv * mid)
			outer.append(hub + dv * (mid + 0.022))
		FastDraw.polyline(self, line, FENDER, 0.055)
		FastDraw.polyline(self, outer, FENDER.lightened(0.22), 0.014)   # lit outer edge
		var ribs := PackedVector2Array()
		for k in 9:
			var dv := Vector2.from_angle(lerpf(a0, a1, (k + 0.5) / 9.0))
			ribs.append_array([hub + dv * (mid - 0.022), hub + dv * (mid + 0.02)])
		_ml(ribs, FENDER.darkened(0.25), 0.014)
		var rear: Vector2 = line[line.size() - 1]
		draw_rect(Rect2(rear.x - 0.018, hub.y - r * 0.25, 0.03, rear.y - (hub.y - r * 0.25)), Color("1e1c1a"))
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------- shipping-container crates ----------------
## a crate drawn as a shipping container (rectangle `b`, y up): corrugated walls, top and bottom rails, corner castings;
## a one-cell crate shows its door end (two doors with locking bars and cam handles), bigger ones the side with stencils
func _draw_container(b: Rect2, c: Color) -> void:
	var door_end := b.size.x <= PG + 0.01
	if not door_end:
		var rib_d := PackedVector2Array()
		var rib_l := PackedVector2Array()
		var xx := b.position.x + 0.05
		while xx < b.end.x - 0.04:
			rib_d.append_array([Vector2(xx, b.position.y + 0.05), Vector2(xx, b.end.y - 0.05)])
			rib_l.append_array([Vector2(xx + 0.018, b.position.y + 0.05), Vector2(xx + 0.018, b.end.y - 0.05)])
			xx += 0.055
		_ml(rib_d, Color(0, 0, 0, 0.28), 0.014)
		_ml(rib_l, Color(1, 1, 1, 0.1), 0.01)
	draw_rect(Rect2(b.position.x, b.end.y - 0.04, b.size.x, 0.04), c.darkened(0.3))      # top rail
	draw_rect(Rect2(b.position.x, b.position.y, b.size.x, 0.045), c.darkened(0.4))        # bottom rail
	var castings := PackedVector2Array()
	for q in [b.position, Vector2(b.end.x - 0.05, b.position.y), Vector2(b.position.x, b.end.y - 0.045), b.end - Vector2(0.05, 0.045)]:
		castings.append_array([q + Vector2(0, 0.022), q + Vector2(0.05, 0.022)])
	_ml(castings, c.darkened(0.55), 0.045)
	if door_end:
		var mx := b.get_center().x
		draw_line(Vector2(mx, b.position.y + 0.05), Vector2(mx, b.end.y - 0.04), Color(0, 0, 0, 0.35), 0.012)   # door split
		var bars := PackedVector2Array()
		var handles := PackedVector2Array()
		for bx in [mx - 0.1, mx - 0.04, mx + 0.04, mx + 0.1]:
			bars.append_array([Vector2(bx, b.position.y + 0.055), Vector2(bx, b.end.y - 0.05)])
			handles.append_array([Vector2(bx, b.position.y + b.size.y * 0.42), Vector2(bx + 0.035, b.position.y + b.size.y * 0.42)])
		_ml(bars, Color("b8bcc0"), 0.014)                                          # locking bars
		_ml(handles, Color("d0d4d8"), 0.016)                                       # cam handles
		var hinges := PackedVector2Array()
		for hy in [0.25, 0.5, 0.75]:
			var yy: float = b.position.y + b.size.y * hy
			hinges.append_array([Vector2(b.position.x + 0.03, yy), Vector2(b.position.x + 0.06, yy), Vector2(b.end.x - 0.06, yy), Vector2(b.end.x - 0.03, yy)])
		_ml(hinges, c.darkened(0.5), 0.02)
	else:
		# stencilled marks near the right end: a code bar and a few small data lines (generic, no real codes)
		var sx := b.end.x - 0.32
		draw_rect(Rect2(sx, b.end.y - 0.12, 0.22, 0.03), Color(1, 1, 1, 0.55))
		for k in 3:
			draw_rect(Rect2(sx, b.end.y - 0.19 - k * 0.035, 0.12, 0.015), Color(1, 1, 1, 0.4))

# ---------------- industrial modules ----------------
const STEEL_DARK := Color("2f3235")
const CRANE_YELLOW := Color("e0b020")

## which module look a machine gets (by machine class); "" keeps the plain box (the workbench)
func _module_style(d: Dictionary) -> String:
	match String(d.get("stats", {}).get("machine_class", "")):
		"smelter", "arc_furnace", "exotic_forge":
			return "furnace"
		"crusher":
			return "drum"
		"refinery", "chem_plant", "centrifuge", "cryo_plant":
			return "tower"
		"electrolyzer":
			return "cells"
		"press", "assembler", "fab":
			return "gantry"
	return ""

## a braced steel frame from `base` to `top` across `r`: columns at each bay edge, top and mid beams, X bracing
func _module_frame(r: Rect2, base: float, top: float) -> void:
	var bays := maxi(1, int(round(r.size.x / 0.5)))
	var x0 := r.position.x + 0.04
	var bw := (r.size.x - 0.08) / bays
	var midy := base + (top - base) * 0.55
	var cols := PackedVector2Array()
	var braces := PackedVector2Array()
	for k in bays + 1:
		cols.append_array([Vector2(x0 + k * bw, base), Vector2(x0 + k * bw, top)])
	for k in bays:
		var a := x0 + k * bw
		braces.append_array([Vector2(a, base), Vector2(a + bw, midy), Vector2(a + bw, base), Vector2(a, midy)])
		braces.append_array([Vector2(a, midy), Vector2(a + bw, top), Vector2(a + bw, midy), Vector2(a, top)])
	_ml(braces, STEEL_DARK.lightened(0.12), 0.02)
	_ml(cols, STEEL_DARK, 0.05)
	_ml(PackedVector2Array([Vector2(x0, top), Vector2(x0 + bays * bw, top), Vector2(x0, midy), Vector2(x0 + bays * bw, midy)]), STEEL_DARK, 0.04)

## a vertical vessel: cylinder from y0 to y1 with a domed top and a conical bottom down to an outlet at `cone_to`
func _module_vessel(x0: float, x1: float, y0: float, y1: float, cone_to: float, c: Color) -> void:
	var cx := (x0 + x1) * 0.5
	var hw := (x1 - x0) * 0.5
	_poly(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(cx + 0.03, cone_to), Vector2(cx - 0.03, cone_to)]), c.darkened(0.15))
	draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), c)
	FastDraw.circle(self, Vector2(cx, y1), hw, c)
	draw_rect(Rect2(x0, y0, hw * 0.35, y1 - y0), Color(1, 1, 1, 0.12))                     # sheen
	draw_rect(Rect2(x1 - hw * 0.3, y0, hw * 0.3, y1 - y0), Color(0, 0, 0, 0.15))
	draw_line(Vector2(cx, cone_to), Vector2(cx, cone_to - 0.08), c.darkened(0.4), 0.04)       # outlet

## a machine drawn as an industrial module standing on its footing (rectangle `r`, y up); `running` animates it
func _draw_module(r: Rect2, d: Dictionary, running: bool) -> void:
	var base := r.position.y + 0.1
	var top := r.end.y - 0.04
	var H := top - base
	var w := r.size.x
	var cls := String(d.stats.get("machine_class", ""))
	match _module_style(d):
		"furnace":
			_furnace(r, base, top, H, w, cls, running)
		"drum":
			_drum_mill(r, base, top, H, w, running)
		"tower":
			_tower(r, base, top, H, w, cls, running)
		"cells":
			_cell_house(r, base, H, w, running)
		"gantry":
			_gantry(r, base, top, H, w, running)

## smelters and furnaces: a braced frame round a vessel that glows while running; big ones add a side tower with a
## hood and stack; the arc furnace has three electrodes down into the vessel
func _furnace(r: Rect2, base: float, top: float, H: float, w: float, cls: String, running: bool) -> void:
	_module_frame(r, base, top)
	var vx0 := r.position.x + w * (0.16 if w > 1.2 else 0.18)
	var vx1 := r.position.x + w * (0.62 if w > 1.2 else 0.82)
	var vy0 := base + H * 0.1
	var vy1 := base + H * 0.66
	var hot := Color("5a3a2a")
	if running:
		hot = Color("ff8a2a").lerp(Color("ffd27a"), 0.5 + 0.5 * sin(t * 7.0) * sin(t * 2.3))
		if cls == "exotic_forge":
			hot = Color("b070ff").lerp(Color("e0c0ff"), 0.5 + 0.5 * sin(t * 5.0))
		FastDraw.circle(self, Vector2((vx0 + vx1) * 0.5, (vy0 + vy1) * 0.5), (vx1 - vx0) * 0.75, Color(hot, 0.18))
	draw_rect(Rect2(vx0, vy0, vx1 - vx0, vy1 - vy0), hot.darkened(0.25))
	FastDraw.circle(self, Vector2((vx0 + vx1) * 0.5, vy1), (vx1 - vx0) * 0.5, hot.darkened(0.25))
	draw_rect(Rect2(vx0 + (vx1 - vx0) * 0.15, vy0 + 0.04, (vx1 - vx0) * 0.7, vy1 - vy0 - 0.04), hot)
	var shell := PackedVector2Array()
	for k in range(1, 5):
		var yy := vy0 + (vy1 - vy0) * k / 5.0
		shell.append_array([Vector2(vx0, yy), Vector2(vx1, yy)])
	_ml(shell, Color(0, 0, 0, 0.3), 0.015)                                      # shell bands
	if w > 1.2:
		var tx0 := r.position.x + w * 0.7
		var tx1 := r.end.x - 0.06
		var tcx := (tx0 + tx1) * 0.5
		draw_rect(Rect2(tx0, base, tx1 - tx0, H * 0.9), Color("4a4e52"))
		_poly(PackedVector2Array([Vector2(tx0 - 0.03, base + H * 0.9), Vector2(tx1 + 0.03, base + H * 0.9), Vector2(tcx + 0.05, top + 0.12), Vector2(tcx - 0.05, top + 0.12)]), Color("5a5f63"))
		draw_line(Vector2(tcx, top + 0.12), Vector2(tcx, top + 0.3), Color("3a3e41"), 0.06)
	if cls == "arc_furnace":
		var el := PackedVector2Array()
		for k in 3:
			var ex := vx0 + (vx1 - vx0) * (0.25 + k * 0.25)
			el.append_array([Vector2(ex, top + 0.1), Vector2(ex, vy1 - 0.05)])
			if running:
				FastDraw.circle(self, Vector2(ex, vy1 - 0.05), 0.05, Color(1, 0.95, 0.8, 0.8))
		_ml(el, Color("7a7f83"), 0.05)

## crushers: a rotary drum mill on yellow roller pedestals: shell, end cap, riding rings, a girth gear whose teeth and
## the shell's bolt rows turn while running, a drive motor and a feed hopper
func _drum_mill(r: Rect2, base: float, top: float, H: float, w: float, running: bool) -> void:
	var cy := base + H * 0.5
	var R := minf(H * 0.3, w * 0.2)
	var x0 := r.position.x + w * 0.08
	var x1 := r.position.x + w * 0.84
	var L := x1 - x0
	for px in [x0 + L * 0.22, x0 + L * 0.72]:
		draw_rect(Rect2(px - w * 0.08, base, w * 0.16, cy - R * 0.55 - base), CRANE_YELLOW)
		draw_rect(Rect2(px - w * 0.08, base, w * 0.16, 0.03), CRANE_YELLOW.darkened(0.35))
		FastDraw.circle(self, Vector2(px, cy - R * 0.62), R * 0.18, Color("3a3d40"))
	draw_rect(Rect2(x0, cy - R, L, 2.0 * R), Color("aeb3b7"))                             # shell
	draw_rect(Rect2(x0, cy + R * 0.45, L, R * 0.4), Color(1, 1, 1, 0.18))
	draw_rect(Rect2(x0, cy - R, L, R * 0.45), Color(0, 0, 0, 0.18))
	FastDraw.circle(self, Vector2(x0, cy), R, Color("9aa0a4"))                                     # end cap
	FastDraw.circle(self, Vector2(x0, cy), R * 0.35, Color("6a7074"))
	var ph := t * 1.6 if running else 0.0
	var lifters := PackedVector2Array()
	for k in 6:
		var a := ph + k * TAU / 6.0
		if cos(a) > 0.0:
			var yy := cy + R * sin(a) * 0.95
			lifters.append_array([Vector2(x0 + 0.04, yy), Vector2(x1, yy)])
	if not lifters.is_empty():
		_ml(lifters, Color(0, 0, 0, 0.22), 0.015)
	_ml(PackedVector2Array([Vector2(x0 + L * 0.22, cy - R - 0.02), Vector2(x0 + L * 0.22, cy + R + 0.02), Vector2(x0 + L * 0.72, cy - R - 0.02), Vector2(x0 + L * 0.72, cy + R + 0.02)]), Color("3a3d40"), 0.05)
	var gx := x0 + L * 0.5
	draw_line(Vector2(gx, cy - R - 0.04), Vector2(gx, cy + R + 0.04), Color("2a2c2e"), 0.08)   # girth gear
	var teeth := PackedVector2Array()
	for k in 10:
		var a := ph + k * TAU / 10.0
		if cos(a) > 0.0:
			var yy := cy + (R + 0.03) * sin(a)
			teeth.append_array([Vector2(gx - 0.05, yy), Vector2(gx + 0.05, yy)])
	if not teeth.is_empty():
		_ml(teeth, Color("5a5f63"), 0.014)
	var mh := cy - R - base - 0.02
	if mh > 0.05:
		draw_rect(Rect2(gx + 0.08, base, 0.16, mh), Color("3a5a8a"))                         # drive motor
		FastDraw.circle(self, Vector2(gx + 0.16, base + mh * 0.6), 0.025, Color(1, 0.3, 0.2) if running else Color("5a2020"))
	_poly(PackedVector2Array([Vector2(x1 - 0.05, cy + R * 0.3), Vector2(r.end.x - 0.02, cy + R * 0.3), Vector2(r.end.x + 0.04, top), Vector2(x1 - 0.12, top)]), Color("5a5f63"))   # feed hopper

## refineries and process plants: a braced frame holding a vessel with a conical bottom (two for the refinery), pipes
## and a status lamp; cryo plants are frosted, chemical plants green-grey
func _tower(r: Rect2, base: float, top: float, H: float, w: float, cls: String, running: bool) -> void:
	_module_frame(r, base, top)
	var col := Color("9aa0a4")
	if cls == "cryo_plant":
		col = Color("cfe3ea")
	elif cls == "chem_plant":
		col = Color("7d8a6a")
	var vx0 := r.position.x + w * 0.22
	var vx1 := r.position.x + w * (0.56 if cls == "refinery" else 0.66)
	_module_vessel(vx0, vx1, base + H * 0.4, base + H * 0.82, base + H * 0.15, col)
	if cls == "refinery":
		_module_vessel(r.position.x + w * 0.64, r.position.x + w * 0.84, base + H * 0.3, base + H * 0.95, base + H * 0.12, col.darkened(0.1))
	_ml(PackedVector2Array([Vector2(vx1, base + H * 0.7), Vector2(r.end.x - 0.06, base + H * 0.7), Vector2(r.end.x - 0.06, base + H * 0.7), Vector2(r.end.x - 0.06, base + 0.05), Vector2(vx0, base + H * 0.5), Vector2(r.position.x + 0.06, base + H * 0.5)]), Color("6a7074"), 0.035)
	FastDraw.circle(self, Vector2(vx0 + 0.06, base + H * 0.62), 0.025, Color(0.4, 1, 0.5) if running else Color("2a4a2a"))

## electrolyzers: a ribbed cell block with electrode columns and blinking cell lamps under a yellow gantry crane whose
## trolley travels while running
func _cell_house(r: Rect2, base: float, H: float, w: float, running: bool) -> void:
	var cell_top := base + H * 0.5
	draw_rect(Rect2(r.position.x + 0.04, base, w - 0.08, cell_top - base), Color("3a3e41"))
	var ribs := PackedVector2Array()
	var xx := r.position.x + 0.1
	while xx < r.end.x - 0.06:
		ribs.append_array([Vector2(xx, base + 0.03), Vector2(xx, cell_top - 0.03)])
		xx += 0.08
	_ml(ribs, Color(1, 1, 1, 0.12), 0.015)
	var n := maxi(2, int(w / 0.25))
	var el := PackedVector2Array()
	for k in n:
		var ex := r.position.x + 0.12 + k * (w - 0.24) / maxf(1.0, n - 1)
		el.append_array([Vector2(ex, cell_top), Vector2(ex, base + H * 0.78)])
		var lit := running and int(t * 3.0 + k) % 2 == 0
		FastDraw.circle(self, Vector2(ex, cell_top - 0.06), 0.02, Color(1, 0.3, 0.2) if lit else Color("5a2020"))
	_ml(el, Color("8a8f93"), 0.055)
	var gy := base + H * 0.92
	_ml(PackedVector2Array([Vector2(r.position.x + 0.04, base), Vector2(r.position.x + 0.04, gy), Vector2(r.end.x - 0.04, base), Vector2(r.end.x - 0.04, gy)]), CRANE_YELLOW.darkened(0.15), 0.04)
	draw_line(Vector2(r.position.x + 0.02, gy), Vector2(r.end.x - 0.02, gy), CRANE_YELLOW, 0.06)
	var tx := r.position.x + 0.15 + (w - 0.3) * (0.5 + 0.5 * sin(t * 0.8 if running else 0.0))
	draw_rect(Rect2(tx - 0.07, gy - 0.07, 0.14, 0.06), CRANE_YELLOW.darkened(0.25))
	draw_line(Vector2(tx, gy - 0.07), Vector2(tx, gy - 0.2), Color("2a2c2e"), 0.012)

## presses, assemblers and fabricators: a braced frame with a yellow gantry beam, a bed and a working head that strokes
## while running
func _gantry(r: Rect2, base: float, top: float, H: float, w: float, running: bool) -> void:
	_module_frame(r, base, top)
	draw_rect(Rect2(r.position.x + w * 0.3, base, w * 0.4, 0.08), Color("4a4e52"))         # bed
	var stroke := 0.12 * sin(t * 3.0) if running else 0.12
	var ram := base + H * (0.55 + stroke)
	draw_rect(Rect2(r.position.x + w * 0.36, ram, w * 0.28, H * 0.12), Color("5a5f63"))   # working head
	draw_line(Vector2(r.position.x + w * 0.5, ram + H * 0.12), Vector2(r.position.x + w * 0.5, top), Color("8a8f93"), 0.04)
	draw_line(Vector2(r.position.x + 0.02, top), Vector2(r.end.x - 0.02, top), CRANE_YELLOW, 0.06)
	FastDraw.circle(self, Vector2(r.position.x + w * 0.5, base + 0.12), 0.025, Color(0.4, 1, 0.5) if running else Color("2a4a2a"))

## a dozer blade drawn as a heavy plow (rectangle `r`, y up, the blade on the +x side): a curved rusty mouldboard,
## concave to the front, with a lit top lip and rust streaks; a back spine with ribs and push arms towards the mount;
## a bright toothed cutting edge; a cage rail on rods above the blade
func _draw_plow(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var steel := Color("2f3235")
	var spine_x := x + w * 0.45
	# push arms and spine
	_ml(PackedVector2Array([Vector2(x, y + h * 0.3), Vector2(spine_x, y + h * 0.12), Vector2(x, y + h * 0.55), Vector2(spine_x, y + h * 0.78), Vector2(spine_x, y + h * 0.08), Vector2(spine_x, y + h * 0.92)]), steel, 0.06)
	# mouldboard: front and back profiles, curving back by up to `dish` in the middle
	# side view shows the blade's end plate: solid between the curved face and a straight back
	var dish := minf(0.16, w * 0.25)
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	var n := 14
	var xb := x + w - 0.02 - dish - 0.1
	for k in n + 1:
		var f := float(k) / n
		var fx := x + w - 0.02 - dish * sin(PI * f)
		front.append(Vector2(fx, y + h * f))
		back.append(Vector2(xb, y + h * f))
	var plate := front.duplicate()
	for k in range(n, -1, -1):
		plate.append(back[k])
	_poly(plate, Color("6a5a48"))
	var ribs := PackedVector2Array()
	for k in range(1, 6):
		var q: Vector2 = back[k * n / 6]
		ribs.append_array([q, Vector2(spine_x, q.y)])
	_ml(ribs, steel.lightened(0.1), 0.035)
	var streaks := PackedVector2Array()
	for k in range(2, n - 1, 3):
		var q: Vector2 = front[k]
		streaks.append_array([q + Vector2(-0.02, 0), front[mini(k + 2, n)] + Vector2(-0.02, 0)])
	_ml(streaks, Color(0.55, 0.28, 0.15, 0.5), 0.02)
	FastDraw.polyline(self, front, Color("8a7a64"), 0.018)                                           # lit face edge
	draw_line(front[n] + Vector2(-0.07, 0), front[n] + Vector2(0.03, 0.02), Color("9a8a72"), 0.05)   # top lip
	# cutting edge with teeth
	var e := front[0]
	draw_line(e + Vector2(-0.07, 0.02), e + Vector2(0.03, 0.02), Color("a8acaf"), 0.05)
	for k in 3:
		var tx := e.x - 0.05 + k * 0.035
		_poly(PackedVector2Array([Vector2(tx, y + 0.04), Vector2(tx + 0.03, y + 0.04), Vector2(tx + 0.045, y - 0.05)]), Color("b8bcc0"))
	# cage rail on rods above the blade
	var top := front[n]
	_ml(PackedVector2Array([top + Vector2(-0.04, 0), top + Vector2(-0.04, 0.2), top + Vector2(-0.16, 0), top + Vector2(-0.16, 0.2), top + Vector2(-0.2, 0.2), top + Vector2(0.02, 0.2)]), steel, 0.03)

# ---------------- log grapple ----------------
## a claw drawn as a rotating log grapple hanging from its mount (rectangle `r`, y up): hydraulic rotator head with
## hoses, a yoke with pivot pins, and two opposing jaws of curved tines (three near, two far, interleaved) with steel
## tips; the jaws stand open, and close round a load while the claw has one latched
func _draw_grapple(r: Rect2, closed: bool) -> void:
	var k := r.size.x                      # 0.5, 1.0 or 1.5 m wide
	var cx := r.get_center().x
	var top := r.end.y - 0.05
	var steel := Color("3e2c22")
	var dark := Color("2a1e18")
	# rotator head and hoses
	var head := Rect2(cx - k * 0.16, top - k * 0.22, k * 0.32, k * 0.22)
	draw_rect(head, Color("4a4e52"))
	draw_rect(Rect2(head.position.x, head.end.y - k * 0.05, head.size.x, k * 0.05), Color("6a7074"))
	FastDraw.arc(self, Vector2(cx - k * 0.2, top - k * 0.05), k * 0.08, PI * 0.5, PI * 1.6, 8, Color("1a1a1a"), k * 0.03)
	FastDraw.arc(self, Vector2(cx + k * 0.2, top - k * 0.05), k * 0.08, -PI * 0.6, PI * 0.5, 8, Color("1a1a1a"), k * 0.03)
	# yoke with pivot pins
	var yt := head.position.y
	var yb := yt - k * 0.14
	_poly(PackedVector2Array([Vector2(cx - k * 0.2, yt), Vector2(cx + k * 0.2, yt), Vector2(cx + k * 0.3, yb), Vector2(cx - k * 0.3, yb)]), steel)
	var pins := [Vector2(cx - k * 0.26, yb + k * 0.02), Vector2(cx + k * 0.26, yb + k * 0.02)]
	# jaws: each tine a thick curve from its pivot out and round to a tip; open spreads the tips wide
	var open := 0.15 if closed else 1.0
	var reach := (yb - r.position.y) * 0.95          # tines end at the part's bottom edge
	for side in [-1.0, 1.0]:
		var pv: Vector2 = pins[0] if side < 0 else pins[1]
		var n := 3 if side < 0 else 2
		for t_i in n:
			var off := (t_i - (n - 1) * 0.5) * k * 0.06
			var tip := Vector2(cx + side * k * lerpf(0.04, 0.32, open) + off, yb - reach)   # own side: wide open, meeting closed
			var ctrl := Vector2(pv.x + side * k * (0.22 + 0.14 * open), yb - reach * 0.5)
			var pts := PackedVector2Array()
			for q in 9:
				var f := q / 8.0
				pts.append(pv.lerp(ctrl, f).lerp(ctrl.lerp(tip, f), f) + Vector2(off, 0))
			var col := steel if side < 0 else dark
			FastDraw.polyline(self, pts, col, k * 0.07)
			FastDraw.polyline(self, pts, Color(1, 1, 1, 0.08) if side < 0 else Color(0, 0, 0, 0), k * 0.02)
			var a: Vector2 = pts[7]
			var b: Vector2 = pts[8]
			var dirv := (b - a).normalized()
			var nv := Vector2(-dirv.y, dirv.x) * k * 0.035
			_poly(PackedVector2Array([a + nv, a - nv, b + dirv * k * 0.06]), Color("a8acaf"))   # steel tip
	for pv in pins:
		FastDraw.circle(self, pv, k * 0.045, Color("6a7074"))
		FastDraw.circle(self, pv, k * 0.02, dark)

# ---------------- batteries ----------------
## a battery drawn by chemistry (rectangle `b`, y up): salvaged ones a steel-framed crate of cells with straps and a
## hazard diamond; lead-acid a black traction box with blue cell caps and red and black cables; lithium a rugged case
## with a handle, terminal posts, a side panel with a charge display and vents; solid-state and exotic a pack of
## cylindrical cells in a black holder with a management board (exotic ones glow)
func _draw_battery(b: Rect2, t_id: String) -> void:
	var x := b.position.x
	var y := b.position.y
	var w := b.size.x
	var h := b.size.y
	var red := Color("c8281e")
	var blk := Color("151515")
	if t_id.ends_with("_salvaged"):
		draw_rect(b.grow(-0.02), Color("3a3d40"))                                            # cells inside
		var cells := PackedVector2Array()
		var cx := x + 0.1
		while cx < b.end.x - 0.05:
			cells.append_array([Vector2(cx, y + 0.06), Vector2(cx, b.end.y - 0.08)])
			cx += 0.14
		_ml(cells, Color("26282a"), 0.012)
		var frame := Color("8a8f93")
		_ml(PackedVector2Array([Vector2(x, y + 0.02), Vector2(b.end.x, y + 0.02), Vector2(x, b.end.y - 0.05), Vector2(b.end.x, b.end.y - 0.05),
			Vector2(x + 0.02, y), Vector2(x + 0.02, b.end.y), Vector2(b.end.x - 0.02, y), Vector2(b.end.x - 0.02, b.end.y)]), frame, 0.035)
		var straps := PackedVector2Array()
		for f in ([0.3, 0.7] if w > 0.6 else [0.5]):
			straps.append_array([Vector2(x + w * f, y), Vector2(x + w * f, b.end.y)])
		_ml(straps, blk, 0.03)
		var posts := PackedVector2Array()
		var px := x + 0.08
		while px < b.end.x - 0.05:
			posts.append_array([Vector2(px - 0.012, b.end.y + 0.012), Vector2(px + 0.012, b.end.y + 0.012)])
			px += 0.09
		_ml(posts, Color("a08a5a"), 0.03)
		var dc := Vector2(x + w * (0.5 if w <= 0.6 else 0.5), y + h * 0.45)
		var ds := minf(0.07, h * 0.16)
		_poly(PackedVector2Array([dc + Vector2(0, ds), dc + Vector2(ds, 0), dc + Vector2(0, -ds), dc + Vector2(-ds, 0)]), Color("eeeeee"))
		_poly(PackedVector2Array([dc + Vector2(0, ds * 0.5), dc + Vector2(ds * 0.35, -ds * 0.3), dc + Vector2(-ds * 0.35, -ds * 0.3)]), blk)
	elif t_id.ends_with("_acid"):
		draw_rect(b, Color("1c1d1f"))
		var caps := PackedVector2Array()
		var kx := x + 0.07
		while kx < b.end.x - 0.05:
			caps.append_array([Vector2(kx - 0.03, b.end.y - 0.03), Vector2(kx + 0.03, b.end.y - 0.03)])
			kx += 0.1
		_ml(caps, Color("2c4a9a"), 0.04)                                                    # blue cell caps
		draw_rect(Rect2(x + 0.05, y + h * 0.35, w - 0.1, 0.03), Color("3a3c40"))           # label band
		FastDraw.arc(self, Vector2(x + 0.02, b.end.y - 0.02), minf(0.14, w * 0.3), PI * 0.5, PI * 1.35, 10, red, 0.025)   # + cable
		FastDraw.arc(self, Vector2(x + 0.06, b.end.y - 0.04), minf(0.1, w * 0.25), PI * 0.55, PI * 1.3, 10, blk, 0.025)  # - cable
	elif t_id.ends_with("_lithium"):
		draw_rect(b, Color("1a1b1d"))
		draw_rect(Rect2(x + w * 0.3, b.end.y, w * 0.4, 0.035), Color("2a2c2e"))              # carry handle
		draw_line(Vector2(x + w * 0.3, b.end.y), Vector2(x + w * 0.3, b.end.y + 0.035), Color("2a2c2e"), 0.02)
		draw_line(Vector2(x + w * 0.7, b.end.y), Vector2(x + w * 0.7, b.end.y + 0.035), Color("2a2c2e"), 0.02)
		FastDraw.circle(self, Vector2(x + 0.06, b.end.y + 0.012), 0.022, red)                         # terminal posts
		FastDraw.circle(self, Vector2(b.end.x - 0.06, b.end.y + 0.012), 0.022, Color("3a3a3a"))
		var panel := Rect2(x + w * 0.18, y + h * 0.18, w * 0.64, h * 0.5)
		draw_rect(panel, Color("232528"))
		draw_rect(Rect2(panel.position.x + 0.03, panel.end.y - 0.07, minf(0.12, panel.size.x * 0.4), 0.04), Color("2f6f6a"))   # charge display
		var vents := PackedVector2Array()
		for k in 3:
			var vy := panel.position.y + 0.04 + k * 0.03
			vents.append_array([Vector2(panel.end.x - 0.12, vy), Vector2(panel.end.x - 0.03, vy)])
		_ml(vents, Color("0e0e0e"), 0.012)
	else:
		# cylindrical cells between black holder plates, with a management board
		var exotic := t_id.ends_with("_exotic")
		draw_rect(b, Color("101112"))
		var cells := PackedVector2Array()
		var shine := PackedVector2Array()
		var cx := x + 0.05
		while cx < b.end.x - 0.03:
			cells.append_array([Vector2(cx, y + 0.05), Vector2(cx, b.end.y - 0.05)])
			shine.append_array([Vector2(cx - 0.012, y + 0.06), Vector2(cx - 0.012, b.end.y - 0.06)])
			cx += 0.065
		var cell_col := Color("2a7fd4")
		if exotic:
			cell_col = Color("3fd8e8").lerp(Color("a0f4ff"), 0.5 + 0.5 * sin(t * 3.0))
		_ml(cells, cell_col, 0.05)
		_ml(shine, Color(1, 1, 1, 0.3), 0.01)
		draw_rect(Rect2(x, y, w, 0.05), Color("1a1a1a"))                                    # holder plates
		draw_rect(Rect2(x, b.end.y - 0.05, w, 0.05), Color("1a1a1a"))
		draw_rect(Rect2(b.end.x - 0.08, y + h * 0.3, 0.06, h * 0.4), Color("2f5a32"))      # management board
		draw_rect(Rect2(b.end.x - 0.07, y + h * 0.45, 0.03, 0.04), Color("1a1a1a"))

# ---------------- lamps ----------------
## draw_set_transform that remembers the matrix in _xf
func _dxf(pos: Vector2, ang: float, scl: Vector2) -> void:
	_xf = Transform2D(ang, scl, 0.0, pos)
	draw_set_transform_matrix(_xf)

## a flipped grid part (p.flip): its drawing mirrored left to right about its own footprint's centre (guns aim on
## their own and aren't mirrored)
func _flip_xf(p: Dictionary, r: Rect2) -> void:
	if not p.get("flip", false) or Parts.def(String(p.t)).role == "weapon":
		return
	var cx: float = r.position.x + r.size.x * 0.5
	_xf = _xf * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2.0 * cx, 0.0))
	draw_set_transform_matrix(_xf)

## a lamp on its mounting strip (rectangle `r`, y up, facing the rig's front, +x; flipped ones face the back): headlights
## are two round lenses in a housing, light bars a long bar of LEDs, fog lights a round amber lens, pods a square one;
## the lenses glow while the lamps are lit
func _draw_lamp(r: Rect2, d: Dictionary, p: Dictionary) -> void:
	# lamps face the front of the rig (+x), or the back when flipped (placed at 180 degrees): mirror the drawing
	if int(p.get("rot", 0)) == 2:
		var keep := _xf
		draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(-1.0, 1.0), 0.0, Vector2(r.get_center().x * 2.0, 0.0)))
		_draw_lamp_fwd(r, d, p)
		_xf = keep
		draw_set_transform_matrix(_xf)
	else:
		_draw_lamp_fwd(r, d, p)

func _draw_lamp_fwd(r: Rect2, d: Dictionary, p: Dictionary) -> void:
	var on := lamps_on
	var stt: Dictionary = d.stats
	var amber := String(stt.get("colour", "")) == "amber"
	var lens := Color(1.0, 0.8, 0.35) if amber else Color(0.92, 0.96, 1.0)
	var lit := lens if on else lens.darkened(0.55)
	var house := Color("26282a")
	var cy := r.position.y + 0.06 + r.size.y * 0.32
	var t_id := String(p.t)
	if t_id.begins_with("light_bar"):
		var bar := Rect2(r.position.x + 0.03, cy - 0.07, r.size.x - 0.06, 0.14)
		draw_rect(bar, house)
		draw_line(Vector2(r.position.x + 0.08, r.position.y + 0.06), Vector2(r.position.x + 0.08, cy - 0.07), house, 0.03)   # brackets
		draw_line(Vector2(r.end.x - 0.08, r.position.y + 0.06), Vector2(r.end.x - 0.08, cy - 0.07), house, 0.03)
		var leds := PackedVector2Array()
		var x := bar.position.x + 0.05
		while x < bar.end.x - 0.03:
			leds.append_array([Vector2(x - 0.014, cy), Vector2(x + 0.014, cy)])
			x += 0.055
		_ml(leds, lit, 0.06)
	elif t_id == "light_headlights":
		draw_rect(Rect2(r.position.x + 0.05, cy - 0.1, r.size.x - 0.1, 0.2), house)
		for k in 2:
			var lc := Vector2(r.position.x + r.size.x * (0.3 + k * 0.4), cy)
			FastDraw.circle(self, lc, 0.075, house.lightened(0.1))
			FastDraw.circle(self, lc, 0.058, lit)
	elif t_id == "light_fog":
		FastDraw.circle(self, Vector2(r.get_center().x, cy), 0.11, house)
		FastDraw.circle(self, Vector2(r.get_center().x, cy), 0.085, lit)
		draw_line(Vector2(r.get_center().x, r.position.y + 0.06), Vector2(r.get_center().x, cy - 0.1), house, 0.035)
	else:
		draw_rect(Rect2(r.get_center().x - 0.11, cy - 0.1, 0.22, 0.2), house)
		draw_rect(Rect2(r.get_center().x - 0.08, cy - 0.07, 0.16, 0.14), lit)
		draw_line(Vector2(r.get_center().x, r.position.y + 0.06), Vector2(r.get_center().x, cy - 0.1), house, 0.035)

# ---------------- sensors ----------------
## radars and lidars on their mount plate (rectangle `r`, y up): small and medium radars are a white radome on a
## raked pedestal; large ones an armoured phased-array panel that turns on its pedestal (grid face, edge, ribbed back
## as it swings round); lidars a white gimbal ball whose lens window pans
func _draw_sensor(r: Rect2, t_id: String) -> void:
	var base := r.position.y + 0.08
	var cx := r.get_center().x
	var w := r.size.x
	var white := Color("d8dcdc")
	if t_id.begins_with("lidar"):
		var R := minf(w * 0.32, 0.14)
		draw_rect(Rect2(cx - R * 0.8, base, R * 1.6, 0.1), white.darkened(0.08))           # pedestal
		draw_rect(Rect2(cx - R * 0.8, base + 0.05, R * 1.6, 0.025), Color("5a5f63"))       # grey band
		var hc := Vector2(cx, base + 0.1 + R)
		FastDraw.circle(self, hc, R, white)
		FastDraw.circle(self, hc + Vector2(-R * 0.3, R * 0.3), R * 0.45, Color(1, 1, 1, 0.35))          # sheen
		var pan := sin(t * 0.7) * R * 0.55
		draw_rect(Rect2(hc.x + pan - R * 0.28, hc.y - R * 0.22, R * 0.56, R * 0.44), Color("1c2a30"))   # lens window
		FastDraw.circle(self, Vector2(hc.x + pan, hc.y), R * 0.12, Color("3f8f8a"))
		return
	if t_id == "radar_s" or t_id == "radar_m":
		var dw := w * 0.86
		var post_top := base + r.size.y * 0.45
		_poly(PackedVector2Array([Vector2(cx - 0.05, base), Vector2(cx + 0.03, base), Vector2(cx + 0.06, post_top), Vector2(cx - 0.02, post_top)]), white.darkened(0.06))   # raked post
		var band := Rect2(cx - dw * 0.5, post_top, dw, 0.05)
		draw_rect(band, Color("2a2c2e"))                                                       # slotted base band
		var slots := PackedVector2Array()
		var sx := band.position.x + 0.03
		while sx < band.end.x - 0.02:
			slots.append_array([Vector2(sx, band.position.y + 0.012), Vector2(sx, band.end.y - 0.012)])
			sx += 0.03
		_ml(slots, Color("4a4e52"), 0.01)
		var dome := PackedVector2Array()
		var dh := minf(0.2, r.size.y * 0.4)
		for k in 17:
			var a := PI * k / 16.0
			dome.append(Vector2(cx + cos(a) * dw * 0.5, band.end.y + sin(a) * dh))
		_poly(dome, white)
		FastDraw.circle(self, Vector2(cx - dw * 0.18, band.end.y + dh * 0.55), dh * 0.3, Color(1, 1, 1, 0.4))
		FastDraw.circle(self, Vector2(cx + dw * 0.3, band.end.y + 0.02), 0.018, Color(0.4, 1, 0.5))       # status light
		return
	# phased array: pedestal drum and yoke, a tilted armoured panel whose apparent width follows its turn
	var ph := t * 0.6
	var cw := cos(ph)
	draw_rect(Rect2(cx - w * 0.16, base, w * 0.32, 0.12), Color("3a3e41"))                     # turntable drum
	draw_rect(Rect2(cx - w * 0.16, base + 0.1, w * 0.32, 0.02), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(cx - 0.05, base + 0.12, 0.1, 0.14), Color("4a4e52"))                        # yoke
	var ph_h := r.size.y * 0.62
	var pw := maxf(0.05, absf(cw) * w * 0.9)
	var pc := Vector2(cx, base + 0.26 + ph_h * 0.5)
	var tilt := 0.18 * signf(cw)
	var corners := [Vector2(-pw * 0.5, -ph_h * 0.5), Vector2(pw * 0.5, -ph_h * 0.5), Vector2(pw * 0.5, ph_h * 0.5), Vector2(-pw * 0.5, ph_h * 0.5)]
	var quad := PackedVector2Array()
	for q in corners:
		quad.append(pc + Vector2(q.x + q.y * tilt, q.y))
	_poly(quad, Color("5c6a74"))                                                 # armoured frame
	var inset := PackedVector2Array()
	for q in corners:
		var qi: Vector2 = q * Vector2(0.84, 0.82)
		inset.append(pc + Vector2(qi.x + qi.y * tilt, qi.y))
	if cw > 0.0:
		_poly(inset, Color("8a7a52"))                                           # array face
		var grid := PackedVector2Array()
		for k in range(1, 8):
			var f := k / 8.0
			grid.append_array([inset[0].lerp(inset[3], f), inset[1].lerp(inset[2], f)])
			grid.append_array([inset[0].lerp(inset[1], f), inset[3].lerp(inset[2], f)])
		_ml(grid, Color(0, 0, 0, 0.3), 0.008)
		_poly(PackedVector2Array([inset[3], inset[3].lerp(inset[2], 0.5), inset[0].lerp(inset[1], 0.3)]), Color(1, 1, 1, 0.12))
	else:
		_poly(inset, Color("4a565e"))                                           # ribbed back plate
		var ribs := PackedVector2Array()
		for k in range(1, 4):
			var f := k / 4.0
			ribs.append_array([inset[0].lerp(inset[1], f), inset[3].lerp(inset[2], f)])
		_ml(ribs, Color(0, 0, 0, 0.35), 0.02)
	quad.append(quad[0])
	FastDraw.polyline(self, quad, Color("2a3036"), 0.02)

# ---------------- tow hitch ----------------
## a tow hitch (rectangle `r`, y up), trailer on the side away from the cockpit: on the rig side a square receiver
## tube with its pin and a vertical mounting plate with bolts; at the pivot a pintle hook with its latch; on the trailer
## side the lunette ring and the start of the drawbar
func _draw_hitch(r: Rect2) -> void:
	var c := r.get_center()
	var cock_x := 0.0
	for q in parts:
		if Parts.def(q.t).role == "cockpit":
			cock_x = Parts.center(q).x
			break
	var tdir := -1.0 if c.x < cock_x else 1.0          # towards the trailer
	var steel := Color("26282a")
	var rig_edge := c.x - tdir * r.size.x * 0.5
	draw_rect(Rect2(minf(rig_edge, c.x - tdir * 0.06), c.y - 0.05, absf(c.x - tdir * 0.06 - rig_edge), 0.1), steel)   # receiver tube
	draw_rect(Rect2(minf(rig_edge, c.x - tdir * 0.06), c.y + 0.03, absf(c.x - tdir * 0.06 - rig_edge), 0.015), Color(1, 1, 1, 0.12))
	var pin := Vector2(lerpf(rig_edge, c.x, 0.4), c.y)
	draw_line(pin + Vector2(0, -0.08), pin + Vector2(0, 0.08), Color("8a8f93"), 0.02)            # hitch pin
	draw_rect(Rect2(c.x - tdir * 0.06 - 0.025, c.y - 0.16, 0.05, 0.26), Color("1e2022"))           # mounting plate
	var bolts := PackedVector2Array()
	for by in [-0.11, -0.04, 0.05]:
		var bp := Vector2(c.x - tdir * 0.06, c.y + by)
		bolts.append_array([bp - Vector2(0.012, 0), bp + Vector2(0.012, 0)])
	_ml(bolts, Color("6a6f73"), 0.024)
	# pintle hook: a jaw opening upward round the pivot, with its latch over the top
	var hook := Vector2(c.x, c.y)
	FastDraw.arc(self, hook, 0.055, PI * 0.05 if tdir > 0 else PI * 0.55, PI * 1.45 if tdir > 0 else PI * 1.95, 12, steel, 0.035)
	draw_line(hook + Vector2(-tdir * 0.05, 0.05), hook + Vector2(tdir * 0.04, 0.07), Color("8a8f93"), 0.02)   # latch
	# lunette ring on the drawbar
	FastDraw.arc(self, hook, 0.04, 0, TAU, 14, Color("3a3d40"), 0.022)
	draw_line(hook + Vector2(tdir * 0.04, 0), Vector2(c.x + tdir * r.size.x * 0.5, c.y), Color("33363a"), 0.06)   # drawbar

## a MacPherson-style coilover from the chassis mount `top` down to the wheel hub `hub` (world metres, y up): knuckle
## at the hub, damper body, chrome rod, top mount, and a red coil between the lower perch and the top mount that
## squeezes together as the suspension compresses. Drawn behind the wheel, so the tyre covers the lower part.
## how many coilovers a wheel carries in the drawing: its share of the rig's weight and its size pick 2, 3 or 4
func _springs_per_wheel(r: float) -> int:
	# 2 for most rigs, 3 for a heavy load per wheel or big wheels, 4 only for an extreme build (both at once)
	var nw: int = maxi(1, state.wheels.size())
	var load: float = float(state.get("mass", 1500.0)) / nw
	var score: float = load / 900.0 + r / 0.6
	return 2 if score < 3.2 else (3 if score < 5.0 else 4)

func _draw_coilover(top: Vector2, hub: Vector2, r: float, knuckle := true) -> void:
	var v := top - hub
	var length := v.length()
	if length < 0.05:
		return
	var ax := v / length                     # along the strut, up
	var px := Vector2(-ax.y, ax.x)           # across it
	var body_top := hub + ax * length * 0.55
	var perch := hub + ax * length * 0.45
	# knuckle: a wedge-ish block around the hub
	if knuckle:
		_poly(PackedVector2Array([hub - px * r * .32 - ax * r * .2, hub + px * r * .32 - ax * r * .2, hub + px * r * .18 + ax * r * .55, hub - px * r * .18 + ax * r * .55]), Color("3b3f42"))
	else:
		FastDraw.circle(self, hub, 0.05, Color("2a2d30"))   # an eye bolted to the link
	draw_line(hub, body_top, Color("1f2224"), 0.13)          # damper body
	draw_line(hub + px * 0.035, body_top + px * 0.035, Color(1, 1, 1, 0.12), 0.02)
	draw_line(body_top, top, Color("c9d0d4"), 0.04)           # piston rod
	draw_line(body_top - px * 0.08, body_top + px * 0.08, Color("2a2d30"), 0.035)   # damper cap
	draw_line(perch - px * 0.1, perch + px * 0.1, Color("2a2d30"), 0.04)           # lower spring perch
	draw_line(top - px * 0.13, top + px * 0.13, Color("3a3d40"), 0.06)             # top mount plate
	# the coil: a flattened helix, back strokes darker so it reads as wrapping round the strut
	var turns := 6
	var amp := 0.085
	var span := top - perch - ax * 0.03
	var pts := PackedVector2Array()
	var n := turns * 6
	for i in n + 1:
		var f := float(i) / n
		pts.append(perch + span * f + px * amp * sin(f * turns * TAU))
	var back := PackedVector2Array()
	var fore := PackedVector2Array()
	var shine := PackedVector2Array()
	for i in n:
		if cos((float(i) + 0.5) / n * turns * TAU) > 0.0:
			fore.append_array([pts[i], pts[i + 1]])
			shine.append_array([pts[i] + ax * 0.008, pts[i + 1] + ax * 0.008])
		else:
			back.append_array([pts[i], pts[i + 1]])
	_ml(back, Color("7a2018"), 0.03)
	_ml(fore, Color("d23a2a"), 0.034)
	_ml(shine, Color(1, 0.75, 0.7, 0.35), 0.01)

const TYRE_FLAT := 0.35   # half-angle (rad) of the loaded tyre's flat contact patch

## radius factor of a loaded tyre at angle `phi` from straight down: inside the contact patch the outline runs along
## the flat tangent line (so it still meets the ground where the round physics wheel does), easing back to round
## over the shoulders, which bulge out a little
func _tyre_k(phi: float, amt: float) -> float:
	if amt <= 0.001:
		return 1.0
	var f := absf(wrapf(phi, -PI, PI))
	var k := 1.0 / cos(f) if f <= TYRE_FLAT else lerpf(1.0 / cos(TYRE_FLAT), 1.0, smoothstep(TYRE_FLAT, TYRE_FLAT + 0.45, f))
	return lerpf(1.0, k, amt)

var _tyre_state := {}   # sim wheel index -> [flatten amount 0..1, contact direction angle, last time]

## how flat each tyre is drawn: eases towards 1 while it touches something and back to 0 in the air, with the flat
## facing the contact (the ground, a rock, a wall); returns [contact angle, amount]
func _tyre_flat_for(w: Dictionary) -> Array:
	var key: int = w.part
	var st: Array = _tyre_state.get(key, [0.0, -PI * 0.5, t])
	var dt: float = clampf(t - st[2], 0.0, 0.1)
	var touching: bool = w.get("contact", false)
	if touching:
		var cd: Vector2 = w.get("contact_dir", Vector2.ZERO)
		if cd != Vector2.ZERO:
			st[1] = cd.angle()
	st[0] = move_toward(st[0], 1.0 if touching else 0.0, dt * 12.0)
	st[2] = t
	_tyre_state[key] = st
	return [st[1], st[0]]

## the look of a wheel part: "salvage", "road", "offroad", "spiked", "balloon", "rail", "mesh", "airless",
## "hub_steel", "hub_alloy", "hub_composite"; "" for track road wheels and anything else
func _wheel_style(t: String) -> String:
	if t.begins_with("wheel_"):
		return t.split("_")[1]
	if t.begins_with("hub_motor"):
		return "hub_" + t.get_slice("_", t.get_slice_count("_") - 1)
	return ""

## a wheel at `c` turned to `a`, radius `r`; the tyre squashes flat by `flat` towards `flat_dir` where it touches the
## ground. `style` picks the tyre and rim (see _wheel_style), each from its reference look: salvage a patched tyre on a
## primer-red steel rim with a big hex hub nut; road a fine tread on an alloy split-spoke rim with a drilled disc and
## caliper; off-road deep chevron lugs on a yellow mining rim with a bolt ring; spiked ice blocks with steel studs;
## balloon a fat low-pressure tyre with paddle lugs on a small polished multi-hole rim; rail a flanged steel wheel;
## mesh a woven wire tyre with grousers; airless a tread band on honeycomb spokes; hub motors a drum motor in the hub.
func _draw_wheel(c: Vector2, a: float, r: float, body_a := 0.0, flat_dir := -PI * 0.5, flat := 0.0, style := "") -> void:
	var down: float = flat_dir
	if style == "rail":
		_draw_rail_wheel(c, a, r)
		return
	var tyre_col := Color("181615")
	var rim_f := 0.52
	if style == "balloon":
		rim_f = 0.36
	elif style == "offroad" or style == "spiked":
		rim_f = 0.5
	elif style == "mesh":
		tyre_col = Color("3a3e41")
	var tyre := PackedVector2Array()
	for k in 40:
		var an := k * TAU / 40.0
		tyre.append(c + Vector2.from_angle(an) * r * _tyre_k(an - down, flat))
	_poly(tyre, tyre_col)
	_wheel_tread(c, a, r, down, flat, style)
	_wheel_rim(c, a, r, rim_f, body_a, style)
	if detail and style != "mesh" and style != "airless":
		FastDraw.arc(self, c, r * (rim_f + 0.22), PI * 0.55, PI * 0.95, 10, Color(1, 1, 1, 0.08), r * .14)   # sidewall sheen
	tyre.append(tyre[0])
	FastDraw.polyline(self, tyre, INK, 0.035)

## the tread for a wheel style (batched), squashed with the tyre
func _wheel_tread(c: Vector2, a: float, r: float, down: float, flat: float, style: String) -> void:
	var tread := PackedVector2Array()
	match style:
		"road", "hub_steel", "hub_alloy", "hub_composite":
			for k in 26:
				var an: float = a + k * TAU / 26
				var dv := Vector2.from_angle(an)
				var kk := _tyre_k(an - down, flat)
				tread.append_array([c + dv * r * .9 * kk, c + dv * r * 1.0 * kk])
			_ml(tread, Color("2e2a27"), r * .07)
		"offroad", "spiked":
			var n := 12
			var chev := PackedVector2Array()
			for k in n:
				var an: float = a + k * TAU / n
				var kk := _tyre_k(an - down, flat)
				var dv := Vector2.from_angle(an)
				var dv2 := Vector2.from_angle(an + 0.12)
				tread.append_array([c + dv * r * .84 * kk, c + dv * r * 1.06 * kk])
				chev.append_array([c + dv * r * .78 * kk, c + dv2 * r * .9 * kk])
			_ml(tread, Color("1e1c1a"), r * .26)
			_ml(chev, Color("2e2a27"), r * .05)
			if style == "spiked" and detail:
				var studs := PackedVector2Array()
				for k in 24:
					var an: float = a + (k + 0.5) * TAU / 24
					var kk := _tyre_k(an - down, flat)
					var dv := Vector2.from_angle(an)
					studs.append_array([c + dv * r * 1.0 * kk, c + dv * r * 1.1 * kk])
				_ml(studs, Color("c8ccd0"), r * .035)
		"balloon":
			var paddles := PackedVector2Array()
			for k in 10:
				var an: float = a + k * TAU / 10
				var kk := _tyre_k(an - down, flat)
				var dv := Vector2.from_angle(an)
				paddles.append_array([c + dv * r * .8 * kk, c + dv * r * 1.1 * kk])
			_ml(paddles, Color("121110"), r * .09)
			if detail:
				FastDraw.arc(self, c, r * .62, 0, TAU, 28, Color(1, 1, 1, 0.05), r * .2)       # fat soft sidewall
		"mesh":
			var weave := PackedVector2Array()
			for k in 24:
				var an: float = a + k * TAU / 24
				weave.append_array([c + Vector2.from_angle(an) * r * .55, c + Vector2.from_angle(an + 0.45) * r * .98 * _tyre_k(an + 0.45 - down, flat)])
				weave.append_array([c + Vector2.from_angle(an) * r * .55, c + Vector2.from_angle(an - 0.45) * r * .98 * _tyre_k(an - 0.45 - down, flat)])
			_ml(weave, Color("a8adb1"), r * .025)
			for k in 10:
				var an: float = a + k * TAU / 10
				var kk := _tyre_k(an - down, flat)
				var dv := Vector2.from_angle(an)
				tread.append_array([c + dv * r * .9 * kk - dv.orthogonal() * r * .1, c + dv * r * 1.02 * kk + dv.orthogonal() * r * .1])
			_ml(tread, Color("6a7074"), r * .05)                                          # grousers
			FastDraw.arc(self, c, r * .97, 0, TAU, 32, Color("8a9094"), r * .04)
		"airless":
			FastDraw.arc(self, c, r * .93, 0, TAU, 36, Color("232120"), r * .14)                   # tread band
			for k in 20:
				var an: float = a + k * TAU / 20
				var kk := _tyre_k(an - down, flat)
				var dv := Vector2.from_angle(an)
				tread.append_array([c + dv * r * .9 * kk, c + dv * r * 1.0 * kk])
			_ml(tread, Color("33302d"), r * .08)
			FastDraw.circle(self, c, r * .85, Color("151515"))
			var cells := PackedVector2Array()
			for k in 16:
				var a0: float = a + k * TAU / 16
				var a1: float = a + (k + 0.5) * TAU / 16
				cells.append_array([c + Vector2.from_angle(a0) * r * .45, c + Vector2.from_angle(a1) * r * .65,
					c + Vector2.from_angle(a1) * r * .65, c + Vector2.from_angle(a0) * r * .85,
					c + Vector2.from_angle(a0) * r * .85, c + Vector2.from_angle(a0 + TAU / 16) * r * .85])
			_ml(cells, Color("3c5f8a"), r * .045)                                         # honeycomb spokes
			FastDraw.arc(self, c, r * .45, 0, TAU, 24, Color("3c5f8a"), r * .05)
		_:
			for k in 14:
				var an: float = a + k * TAU / 14
				var dv := Vector2.from_angle(an)
				var kk := _tyre_k(an - down, flat)
				var wear := 1.02 if style != "salvage" else 0.96 + 0.05 * _hf(k + 3.0)
				tread.append_array([c + dv * r * .86 * kk, c + dv * r * wear * kk])
			_ml(tread, Color("2e2a27"), r * .18)
			if style == "salvage" and detail:
				FastDraw.arc(self, c, r * .72, a + 1.0, a + 1.6, 6, Color("3a3430"), r * .14)       # vulcanised patch
				FastDraw.arc(self, c, r * .72, a + 1.0, a + 1.6, 6, Color(0, 0, 0, 0.5), r * .02)

## the rim and hub for a wheel style
func _wheel_rim(c: Vector2, a: float, r: float, rim_f: float, body_a: float, style: String) -> void:
	var rr := r * rim_f
	match style:
		"salvage":
			FastDraw.circle(self, c, rr, Color("6a2a1e"))
			FastDraw.arc(self, c, rr * .92, 0, TAU, 20, Color("4a1c14"), r * .04)
			var holes := PackedVector2Array()
			for k in 4:
				var hp := c + Vector2.from_angle(a + k * TAU / 4 + 0.4) * rr * .62
				holes.append_array([hp - Vector2(r * .04, 0), hp + Vector2(r * .04, 0)])
			_ml(holes, Color("141210"), r * .08)
			_hex(c, r * .14, a, Color("c8a040"))                                          # big hub nut
			_hex(c, r * .07, a, Color("8a6a20"))
		"offroad":
			FastDraw.circle(self, c, rr, Color("d8a020"))
			FastDraw.circle(self, c, rr * .7, Color("c08e18"))
			var bolts := PackedVector2Array()
			for k in 16:
				var bp := c + Vector2.from_angle(a + k * TAU / 16) * rr * .82
				bolts.append_array([bp - Vector2(r * .018, 0), bp + Vector2(r * .018, 0)])
			_ml(bolts, Color("3a3020"), r * .035)
			FastDraw.circle(self, c, rr * .32, Color("a07810"))
			FastDraw.circle(self, c, rr * .14, Color("3a3020"))
			FastDraw.arc(self, c, rr, PI * 0.5, PI * 1.0, 10, Color(1, 1, 1, 0.25), r * .04)
		"spiked":
			FastDraw.circle(self, c, rr, Color("5a5f63"))
			var holes := PackedVector2Array()
			for k in 8:
				var hp := c + Vector2.from_angle(a + k * TAU / 8) * rr * .62
				holes.append_array([hp - Vector2(r * .035, 0), hp + Vector2(r * .035, 0)])
			_ml(holes, Color("1e1e1e"), r * .07)
			FastDraw.circle(self, c, rr * .3, Color("8a9094"))
			FastDraw.circle(self, c, rr * .12, Color("2a2c2e"))
		"balloon":
			FastDraw.circle(self, c, rr, Color("d8dcdf"))
			FastDraw.circle(self, c, rr * .86, Color("b8bdc1"))
			var holes := PackedVector2Array()
			for k in 10:
				var hp := c + Vector2.from_angle(a + k * TAU / 10) * rr * .66
				holes.append_array([hp - Vector2(r * .025, 0), hp + Vector2(r * .025, 0)])
			_ml(holes, Color("1e1e1e"), r * .06)
			FastDraw.circle(self, c, rr * .38, Color("2a2c2e"))
			FastDraw.arc(self, c, rr * .9, PI * 0.5, PI * 1.0, 10, Color(1, 1, 1, 0.5), r * .03)
		"mesh":
			FastDraw.circle(self, c, rr * .5, Color("8a9094"))
			var sp := PackedVector2Array()
			for k in 8:
				var dv := Vector2.from_angle(a + k * TAU / 8)
				sp.append_array([c + dv * rr * .45, c + dv * r * .58])
			_ml(sp, Color("6a7074"), r * .04)
			FastDraw.circle(self, c, rr * .2, Color("c8a040"))
		"airless":
			FastDraw.circle(self, c, r * .42, Color("2a2c2e"))
			var lugs := PackedVector2Array()
			for k in 6:
				var bp := c + Vector2.from_angle(a + k * TAU / 6) * r * .25
				lugs.append_array([bp - Vector2(r * .025, 0), bp + Vector2(r * .025, 0)])
			_ml(lugs, Color("8a9094"), r * .05)
			FastDraw.circle(self, c, r * .12, Color("e07020"))
		"hub_steel", "hub_alloy", "hub_composite":
			var rim_col := Color("1e1e1e") if style == "hub_steel" else (Color("c3c8cc") if style == "hub_alloy" else Color("141414"))
			FastDraw.circle(self, c, rr, rim_col)
			if style == "hub_composite":
				var sp := PackedVector2Array()
				for k in 12:
					var dv := Vector2.from_angle(a + k * TAU / 12)
					sp.append_array([c + dv * rr * .35, c + dv * rr * .92])
				_ml(sp, Color("2e2e2e"), r * .05)
			FastDraw.circle(self, c, rr * .62, Color("3a5a7a"))                                       # motor drum
			var fins := PackedVector2Array()
			for k in 12:
				var dv := Vector2.from_angle(a + k * TAU / 12)
				fins.append_array([c + dv * rr * .4, c + dv * rr * .6])
			_ml(fins, Color("2a4058"), r * .03)
			FastDraw.circle(self, c, rr * .3, Color("c8281e") if style == "hub_composite" else Color("8a9094"))
			FastDraw.arc(self, c, rr * .7, body_a + PI * 1.1, body_a + PI * 1.4, 6, Color("e07020"), r * .04)   # power cable
		_:
			# road wheels: drilled disc, caliper and an alloy split-spoke rim
			FastDraw.circle(self, c, rr, Color("7d8488"))
			if detail:
				FastDraw.circle(self, c, r * .47, Color("9aa0a4"))
				FastDraw.arc(self, c, r * .47, 0, TAU, 24, Color("5f6569"), r * .03)
				FastDraw.circle(self, c, r * .27, Color("6c7276"))
				var holes := PackedVector2Array()
				for k in 10:
					var hp := c + Vector2.from_angle(a + k * TAU / 10) * r * 0.37
					holes.append_array([hp - Vector2(r * .02, 0), hp + Vector2(r * .02, 0)])
				_ml(holes, Color("3a3e41"), r * .045)
				var ca: float = body_a + PI * 0.72
				FastDraw.arc(self, c, r * .41, ca - 0.42, ca + 0.42, 8, Color("8a1d16"), r * .17)
				FastDraw.arc(self, c, r * .43, ca - 0.36, ca + 0.36, 8, Color("d2352a"), r * .1)
			var spokes := PackedVector2Array()
			for k in 5:
				for off: float in ([-0.09, 0.09] if style == "road" else [0.0]):
					var dv := Vector2.from_angle(a + k * TAU / 5 + off)
					spokes.append_array([c + dv * r * .12, c + dv * r * .48])
			_ml(spokes, Color("c3c8cc") if style == "road" else Color("33383a"), r * (.05 if style == "road" else .08))
			FastDraw.circle(self, c, r * .14, Color("c3c8cc") if style == "road" else Color("c8a040"))
			if detail:
				FastDraw.arc(self, c, r * .5, PI * 0.5, PI * 1.0, 10, Color(1, 1, 1, 0.22), r * .05)
				FastDraw.arc(self, c, r * .5, PI * 1.5, PI * 2.0, 10, Color(0, 0, 0, 0.3), r * .05)
				var bolts := PackedVector2Array()
				for k in 5:
					var bp := c + Vector2.from_angle(a + (k + 0.5) * TAU / 5) * r * .25
					bolts.append_array([bp - Vector2(r * .03, 0), bp + Vector2(r * .03, 0)])
				_ml(bolts, Color("3a3528"), r * .06)

## a flanged steel rail wheel: tread ring, a raised flange, a dished web with lightening holes and an axle box
func _draw_rail_wheel(c: Vector2, a: float, r: float) -> void:
	FastDraw.circle(self, c, r * 1.06, Color("4a4e52"))                                             # flange
	FastDraw.circle(self, c, r, Color("6a7074"))
	FastDraw.arc(self, c, r * .97, 0, TAU, 32, Color("b8bcc0"), r * .05)                           # polished tread
	FastDraw.circle(self, c, r * .78, Color("5a5f63"))
	var holes := PackedVector2Array()
	for k in 6:
		var hp := c + Vector2.from_angle(a + k * TAU / 6) * r * .5
		holes.append_array([hp - Vector2(r * .07, 0), hp + Vector2(r * .07, 0)])
	_ml(holes, Color("2a2c2e"), r * .14)
	FastDraw.circle(self, c, r * .22, Color("3a3e41"))
	FastDraw.circle(self, c, r * .1, Color("c8a040"))
	FastDraw.arc(self, c, r * 1.06, 0, TAU, 36, INK, 0.035)

## a hexagon nut of circumradius `s` at `c`, turned by `a`
## draw_colored_polygon, but a polygon the engine can't triangulate (tiny bolt heads far from the origin lose float
## precision) is drawn as a triangle fan from its first point instead of failing with an error every frame
func _poly(pts: PackedVector2Array, col: Color) -> void:
	if pts.size() < 3:
		return
	# triangles and convex quads go down as one primitive: draw_colored_polygon would triangulate them and build
	# (and next frame free) a vertex buffer for each, and _poly is called a few hundred times a frame
	if pts.size() == 3 or (pts.size() == 4 and _convex4(pts)):
		draw_primitive(pts, PackedColorArray([col]), PackedVector2Array())
		return
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
	if not tri.is_empty() and OS.get_environment("FD_POLY_OFF") == "":
		# Godot would triangulate it again and build a vertex buffer: send its triangles as primitives instead
		var cols := PackedColorArray([col])
		var uvs := PackedVector2Array()
		for k in range(0, tri.size(), 3):
			draw_primitive(PackedVector2Array([pts[tri[k]], pts[tri[k + 1]], pts[tri[k + 2]]]), cols, uvs)
		return
	if pts.size() > 3 and tri.is_empty():
		var idx := PackedInt32Array()
		for k in range(1, pts.size() - 1):
			idx.append_array([0, k, k + 1])
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(col)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
		return
	draw_colored_polygon(pts, col)

## four points that make a convex quad (all corners turn the same way): two fan triangles from the first cover it
static func _convex4(q: PackedVector2Array) -> bool:
	var c0: float = (q[1] - q[0]).cross(q[2] - q[1])
	var c1: float = (q[2] - q[1]).cross(q[3] - q[2])
	var c2: float = (q[3] - q[2]).cross(q[0] - q[3])
	var c3: float = (q[0] - q[3]).cross(q[1] - q[0])
	return (c0 > 0.0 and c1 > 0.0 and c2 > 0.0 and c3 > 0.0) or (c0 < 0.0 and c1 < 0.0 and c2 < 0.0 and c3 < 0.0)

func _hex(c: Vector2, s: float, a: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 6:
		pts.append(c + Vector2.from_angle(a + k * TAU / 6) * s)
	_poly(pts, col)

# ---------------- guns ----------------
# Guns are drawn in their own aiming frame: x along the barrel from the pivot `cc`, y up, rotated by the aim angle
# (rig-local). Aiming backwards mirrors y, so feeds and grips stay underneath instead of turning upside down.
const GUNMETAL := Color("2a2c2e")
const GUN_GREY := Color("5a5f63")
const AMMO_GREEN := Color("556b2f")
const BRASS_RND := Color("c9a23e")
var _g_cc := Vector2.ZERO
var _g_aim := 0.0
var _g_fl := 1.0
var _gun_spin := {}
const DETAILED_GUNS := ["gun", "autocannon", "missile", "railgun", "cannon", "flak", "flamer", "laser", "artillery"]
var _gun_q: Array = []        # [[body transform, gun], ...] drawn after all parts
var _queue_guns := false
var _cur_xf: Array = [Vector2.ZERO, 0.0]

var _cur_gun_part: Dictionary = {}

func _draw_gun(g: Dictionary) -> void:
	_cur_gun_part = g.p
	if g.sub == "cage":
		_draw_cage(g.r)
		return
	var gid := String(g.p.t)
	if g.sub == "gun":
		if gid == "mg_light":
			_draw_lmg(g.cc, g.aim, g.blen, g.r.position.y, g.firing)
		else:
			_draw_tripod(g.cc, g.r.position.y)
			_draw_pintle_mg(g.p, g.cc, g.aim, g.blen, g.r.position.y, g.firing, false)
	elif g.sub == "missile":
		if gid.begins_with("missile_pod"):
			_draw_rocket_pod(g.r, g.cc, g.aim, g.firing, gid)
		elif gid == "sam_launcher":
			_draw_sam(g.r, g.cc, g.aim, g.firing)
		else:
			_draw_launcher(g.r, g.cc, g.aim, g.firing)
	elif gid == "autocannon_30mm":
		_draw_rws(g.r, g.cc, g.aim, g.blen, g.firing)
	elif gid == "autocannon_40mm":
		_draw_bofors(g.r, g.cc, g.aim, g.blen, g.firing)
	elif g.sub == "railgun":
		_draw_railgun(g.r, g.cc, g.aim, g.blen, g.firing)
	elif g.sub == "cannon":
		_draw_field_gun(g.r, g.cc, g.aim, g.blen, g.firing, gid)
	elif g.sub == "flak":
		_draw_flak(g.r, g.cc, g.aim, g.blen, g.firing, gid)
	elif g.sub == "flamer":
		_draw_flamer(g.r, g.cc, g.aim, g.blen, g.firing)
	elif g.sub == "laser":
		_draw_laser(g.r, g.cc, g.aim, g.blen, g.firing, String(g.p.t))
	elif g.sub == "artillery":
		_draw_mortar(g.r, g.firing)
	else:
		_draw_rotary(g.p, g.r, g.cc, g.aim, g.blen, g.firing)           # rotary cannons: barrel phase per part position, so the cluster spins up and down

func _g_frame(cc: Vector2, aim: float) -> void:
	_g_cc = cc
	_g_aim = aim
	_g_fl = -1.0 if cos(aim) < 0.0 else 1.0

func _gp(v: Vector2) -> Vector2:
	return _g_cc + Vector2(v.x, v.y * _g_fl).rotated(_g_aim)

func _grect(r: Rect2, c: Color) -> void:
	_poly(PackedVector2Array([_gp(r.position), _gp(Vector2(r.end.x, r.position.y)), _gp(r.end), _gp(Vector2(r.position.x, r.end.y))]), c)

func _gline(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	draw_line(_gp(a), _gp(b), c, w)

# ---------------- launch and muzzle effects ----------------
# Flame and smoke puffs in world metres, independent of the rig once spawned: each is
# [pos, vel, age, life, r0, r1, flame]. Spawned by _fx_burst on each new shot; stepped in _process; drawn last.
var _fx: Array = []
var _draw_xf: Array = []      # the body transform the current gun is drawn in (empty: not on the rig, no effects)
var _last_flash := {}         # weapon position key -> flash value last frame, to catch each new shot once
var _fx_seed := 0

func _new_shot(r: Rect2) -> bool:
	if _draw_xf.is_empty() or not detail:
		return false
	var key := Vector2i(int(r.position.x * 100.0), int(r.position.y * 100.0))
	var p: Dictionary = _cur_gun_part
	var fl: float = p.get("flash", 0.0)
	var was: float = _last_flash.get(key, 0.0)
	_last_flash[key] = fl
	return fl > was + 0.001

func _rand() -> float:
	_fx_seed = (_fx_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_fx_seed) / float(0x7fffffff)

## one burst at rig-local point `at`, blowing along rig-local direction `dir`; size 1 = a missile launch
## particle kinds in _fx: [pos, vel, age, life, r0, r1, kind, colour]
const FX_SMOKE := 0
const FX_FLAME := 1
const FX_DUST := 2
const FX_DEBRIS := 3
const FX_MAX := 700

func _fx_burst(at: Vector2, dir: Vector2, size: float) -> void:
	var wp: Vector2 = _draw_xf[0] + at.rotated(_draw_xf[1])
	var wd: Vector2 = dir.rotated(_draw_xf[1]).normalized()
	var flames := int(6 * size) + 1
	var smokes := int(14 * size) + 2
	for k in flames:
		var v := wd * (6.0 + _rand() * 8.0) * size + Vector2(_rand() - 0.5, _rand() - 0.5) * 2.0
		_fx.append([wp, v, 0.0, 0.18 + _rand() * 0.2 * size, 0.08 * size + 0.04, 0.35 * size + 0.08, FX_FLAME, Color.WHITE])
	for k in smokes:
		var v := wd * (1.0 + _rand() * 3.5) * size + Vector2((_rand() - 0.5) * 1.2, _rand() * 0.6)
		_fx.append([wp + wd * _rand() * 0.6 * size, v, 0.0, 1.2 + _rand() * 1.8 * size, 0.1 * size + 0.04, (0.5 + _rand() * 0.5) * size + 0.12, FX_SMOKE, Color(0.78, 0.74, 0.68)])
	_fx_trim()

var _puff_tex: GradientTexture2D

## a soft round puff: white, opaque in the middle fading to clear at the edge (tinted per particle)
func _puff_texture() -> GradientTexture2D:
	if _puff_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.75))
		_puff_tex = GradientTexture2D.new()
		_puff_tex.gradient = g
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(1.0, 0.5)
		_puff_tex.width = 64
		_puff_tex.height = 64
	return _puff_tex

func _fx_trim() -> void:
	if _fx.size() > FX_MAX:
		_fx = _fx.slice(_fx.size() - FX_MAX)

# ---------------- wheel dust and thrown dirt ----------------
# Each wheel touching the ground stirs dust from its contact patch in proportion to its speed, and much more when it
# spins (the contact patch sliding over the ground, v + omega*r): soft puffs that roll back off the tyre, billow and
# hang, plus clods and stones flung back and up that fall under gravity. Colour follows the biome. Rendering only.
var _wheel_track := {}       # sim wheel index -> [angle, position]
var _dust_acc := {}          # sim wheel index -> [dust owed, debris owed]
var _biome_col := {}         # 8 m column -> dust colour

const DUST_BIOME := {
	"desert": Color("d8c08a"), "salt_flats": Color("e2dccc"), "grassland": Color("a8885a"), "forest": Color("8a6e4e"),
	"jungle": Color("7a6244"), "tundra": Color("b8b4aa"), "mountains": Color("9a9086"), "volcanic": Color("6a625c"),
	"wreck_fields": Color("9a8466"),
}

func _dust_colour(x: float) -> Color:
	var key := int(floor(x / 8.0))
	if not _biome_col.has(key):
		var m = Engine.get_main_loop().root.get_node_or_null("Main")
		var biome := "grassland"
		if m != null and m.sim != null:
			biome = m.sim.biome_at(x)
			if m.sim.zone_at(x) == 3:
				biome = "badlands" if biome == "grassland" else biome
		if _biome_col.size() > 200:
			_biome_col.clear()
		_biome_col[key] = DUST_BIOME.get(biome, Color("b0703e") if biome == "badlands" else Color("a8885a"))
	return _biome_col[key]

func _wheel_dust(dt: float) -> void:
	if not detail or state.is_empty() or dt <= 0.0:
		return
	for w in state.get("wheels", []):
		var key: int = w.part
		var tr: Array = _wheel_track.get(key, [w.angle, w.pos])
		var omega: float = wrapf(float(w.angle) - float(tr[0]), -PI, PI) / dt
		var vel: Vector2 = (Vector2(w.pos) - Vector2(tr[1])) / dt
		_wheel_track[key] = [w.angle, w.pos]
		if not w.get("contact", false) or vel.length() > 60.0:   # airborne, or a teleport (recovery, rebuild)
			continue
		var cd: Vector2 = w.get("contact_dir", Vector2(0, -1))
		if cd == Vector2.ZERO:
			cd = Vector2(0, -1)
		var tang := Vector2(-cd.y, cd.x)                       # along the ground, +x when the ground is below
		var r: float = w.r
		var v_t := vel.dot(tang)
		var patch := v_t + omega * r                            # contact patch speed over the ground
		var slip := absf(patch)
		var roll := absf(v_t)
		var acc: Array = _dust_acc.get(key, [0.0, 0.0])
		# soft ground (mud, sand, snow, soil) is thrown for real by the sim (clods, drawn in _draw_clods): no drawn
		# specks there, and wet mud and snow raise no dust
		var g := String(w.get("ground", ""))
		var soft: bool = g in SIM_THROWN
		if not (g == "Mud" or g == "Snow"):
			acc[0] += minf(18.0, roll * 1.0 + slip * 3.0) * dt
		if not soft:
			acc[1] += minf(30.0, maxf(0.0, slip - 0.5) * 5.0 + maxf(0.0, roll - 4.0) * 0.6) * dt
		var at: Vector2 = Vector2(w.pos) + cd * r * 0.92
		var colour := _dust_colour(at.x)
		var back := -signf(v_t) if roll > 0.3 else signf(patch)
		var heavy := clampf((slip + roll * 0.3) / 6.0, 0.2, 1.4)
		while acc[0] >= 1.0:
			acc[0] -= 1.0
			var v := tang * (patch * 0.3 + back * minf(roll, 8.0) * 0.18 + (_rand() - 0.5) * 0.8) + Vector2(0, 0.3 + _rand() * 0.9)
			var c := colour.lerp(Color.WHITE, (_rand() - 0.3) * 0.25)
			_fx.append([at + tang * back * r * 0.25 + Vector2(0, _rand() * 0.1), v, 0.0, 1.5 + _rand() * 2.0, 0.12 + _rand() * 0.1, (1.0 + _rand() * 0.9) * heavy + 0.35, FX_DUST, c])
		while acc[1] >= 1.0:
			acc[1] -= 1.0
			var v := tang * (patch * (0.4 + _rand() * 0.5) + (_rand() - 0.5) * 1.0) + Vector2(0, 1.0 + _rand() * 3.0) * (0.5 + heavy * 0.5)
			var c := colour.darkened(0.35 + _rand() * 0.3)
			_fx.append([at, v, 0.0, 0.5 + _rand() * 0.7, 0.015 + _rand() * 0.03, 0.0, FX_DEBRIS, c])
		_dust_acc[key] = acc
	_fx_trim()

func _fx_step(dt: float) -> void:
	_wheel_dust(dt)
	_clod_crumbs(dt)
	var keep := []
	for f in _fx:
		f[2] += dt
		if f[2] >= f[3]:
			continue
		match f[6]:
			FX_FLAME:
				f[1] *= pow(0.12, dt)
			FX_SMOKE:
				f[1] *= pow(0.35, dt)
				f[1].y += 0.35 * dt                   # warm smoke rises
			FX_DUST:
				f[1] *= pow(0.3, dt)                  # dust slows fast, then hangs and drifts
				f[1].y += 0.12 * dt
				f[1].x += 0.15 * dt                   # a light breeze
			FX_DEBRIS:
				f[1] *= pow(0.75, dt)
				f[1].y -= 9.8 * dt
		f[0] += f[1] * dt
		keep.append(f)
	_fx = keep

const SIM_THROWN := ["Mud", "Sand", "Snow", "Topsoil", "Dirt", "Clay"]
## the sim's clods by ground material id (terrain.h Mat), a shade under the ground's own colour
const CLOD_COL := {1: Color("8a5e34"), 2: Color("70482b"), 3: Color("9a784e"), 4: Color("7a3f27"), 5: Color("4a4650"), 7: Color("35303c"), 8: Color("7a746e"), 9: Color("3e2f22"), 10: Color("c9a668"), 11: Color("e4ecf6"), 12: Color("8a5034"), 13: Color("78706a"), 14: Color("b0a688"), 15: Color("867874"), 16: Color("45484e"), 17: Color("7a6856"), 18: Color("dcd0b4"), 19: Color("5e5a58"), 20: Color("a4c2d4"), 21: Color("1a1614")}
## thrown ground (a spinning tyre's mud, a blast's or a bullet's dirt): each clod a real lump of the ground in flight
## (the sim scooped it out and puts it back where it lands), drawn as an irregular clump: a rough outline of its own
## (from its id), turning with the tumbling body, lit on top and shadowed underneath, with a crumb or two beside it
## clod outlines are fixed per id: built once (the sin/cos and hashes ran for every clod every frame)
static var _clod_cache := {}
func _clod_shape(id: int) -> PackedVector2Array:
	if _clod_cache.has(id):
		return _clod_cache[id]
	if _clod_cache.size() > 512:
		_clod_cache.clear()
	var pts := PackedVector2Array()
	var n := 7 + id % 3
	for k in n:
		var a := TAU * (float(k) + 0.35 * _hashf(id, k)) / n
		var r := 0.62 + 0.55 * _hashf(id, k + 17)
		pts.append(Vector2(cos(a), sin(a)) * r)
	_clod_cache[id] = pts
	return pts

func _hashf(i: int, s: int) -> float:
	var x: float = sin(float(i) * 12.9898 + float(s) * 78.233) * 43758.5453
	return x - floorf(x)

func _draw_clods() -> void:
	var cl = state.get("clods", null)
	if cl == null or cl.is_empty():
		return
	var cm: PackedByteArray = state.get("clod_mats", PackedByteArray())
	var ids: PackedInt32Array = state.get("clod_ids", PackedInt32Array())
	var angs: PackedFloat32Array = state.get("clod_angles", PackedFloat32Array())
	for i in cl.size():
		var k: Vector3 = cl[i]
		var col: Color = CLOD_COL.get(int(cm[i]) if i < cm.size() else 9, Color("3e2f22"))
		var id: int = ids[i] if i < ids.size() else i
		var rot: float = angs[i] if i < angs.size() else 0.0
		var p := Vector2(k.x, k.y)
		var s: float = k.z * (1.3 + 0.5 * _hashf(id, 3))
		var shape := _clod_shape(id)
		var body := PackedVector2Array()
		var lit := PackedVector2Array()
		for q in shape:
			var w: Vector2 = p + q.rotated(rot) * s
			body.append(w)
			lit.append(p + Vector2(0, s * 0.12) + (q.rotated(rot) * s - Vector2(0, s * 0.12)) * 0.72)   # the lit upper face
		draw_colored_polygon(body, col.darkened(0.2))      # the shadowed underside shows as a dark rim below
		draw_colored_polygon(lit, col.lightened(0.16))
		# a crumb or two riding along beside it
		for c in id % 3:
			var off := Vector2(_hashf(id, 40 + c) - 0.5, _hashf(id, 50 + c) - 0.5) * s * 4.0
			draw_rect(Rect2(p + off, Vector2(s * 0.28, s * 0.22)), col.darkened(0.2))

## a blast's dust: a burst of soft earth-coloured puffs thrown up out of the bowl, that billow and hang (with the clods
## the sim throws, the look of dirt blown out of the ground)
func blast_dust(at: Vector2, R: float) -> void:
	var colour := _dust_colour(at.x)
	for k in int(10 + R * 6.0):
		var a := PI * (0.2 + 0.6 * _rand())
		var sp := R * (1.5 + 3.5 * _rand())
		var c := colour.darkened(0.1 + _rand() * 0.25)
		_fx.append([at + Vector2((_rand() - 0.5) * R * 0.8, 0.1), Vector2(cos(a), sin(a)) * sp, 0.0, 1.8 + _rand() * 2.2, 0.2 + _rand() * 0.2, R * (0.5 + _rand() * 0.6), FX_DUST, c])
	_fx_trim()

## crumbs shed by clods in flight: small specks that fall on their own (render only, the clod keeps its mass)
func _clod_crumbs(dt: float) -> void:
	var cl = state.get("clods", null)
	if cl == null or cl.is_empty():
		return
	var cv: PackedVector2Array = state.get("clod_vels", PackedVector2Array())
	var cm: PackedByteArray = state.get("clod_mats", PackedByteArray())
	for i in cl.size():
		var v: Vector2 = cv[i] if i < cv.size() else Vector2.ZERO
		if v.length() < 2.0 or _rand() > dt * 10.0:
			continue
		var k: Vector3 = cl[i]
		var col: Color = CLOD_COL.get(int(cm[i]) if i < cm.size() else 9, Color("3e2f22"))
		_fx.append([Vector2(k.x, k.y), v * (0.6 + _rand() * 0.3) + Vector2((_rand() - 0.5) * 1.5, (_rand() - 0.5) * 1.5), 0.0, 0.6 + _rand() * 0.6, 0.012 + _rand() * 0.02, 0.0, FX_DEBRIS, col.darkened(0.25)])

func _draw_fx() -> void:
	_draw_clods()
	if _fx.is_empty():
		return
	# dust and smoke first (one soft sprite each, batched on one texture), then thrown dirt, flame on top
	var tex := _puff_texture()
	for f in _fx:
		if f[6] == FX_DUST or f[6] == FX_SMOKE:
			var k: float = f[2] / f[3]
			var rad: float = lerpf(f[4], f[5], sqrt(k))
			var c: Color = f[7]
			if f[6] == FX_SMOKE:
				c = c.lerp(Color(0.5, 0.47, 0.44), k)
				c.a = 0.6 * (1.0 - k) * minf(1.0, f[2] * 8.0)
			else:
				c = c.lerp(c.lightened(0.15), k)
				c.a = 0.85 * (1.0 - k * 0.8) * (1.0 - k * 0.4) * minf(1.0, f[2] * 5.0)
			draw_texture_rect(tex, Rect2(f[0] - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false, c)
	for f in _fx:
		if f[6] == FX_DEBRIS:
			var c: Color = f[7]
			c.a = minf(1.0, (f[3] - f[2]) * 4.0)
			FastDraw.circle(self, f[0], f[4], c)
	for f in _fx:
		if f[6] == FX_FLAME:
			var k: float = f[2] / f[3]
			var c := Color(1.0, 0.92, 0.6).lerp(Color(0.95, 0.42, 0.12), k)
			c.a = 0.9 * (1.0 - k)
			FastDraw.circle(self, f[0], lerpf(f[4], f[5], k), c)

# ---------------- power plants ----------------
## engines, motors and generators by type (rectangle `b`, y up): diesels (the scrap ones included) a block with valve cover, turbo, intake and a fan with belt; gas turbines a nacelle
## with intake cone and nozzle; electric motors a finned drum with an end bell and orange power cables; gensets an
## engine block with an alternator drum; alternators a striped drum. Exhausts smoke while the rig drives.
func _draw_powerplant(b: Rect2, p: Dictionary) -> void:
	var id := String(p.t)
	var x := b.position.x
	var y := b.position.y
	var w := b.size.x
	var h := b.size.y
	var eload := engine_load
	if "diesel_engine" in id or "diesel_genset" in id or "_genset" in id and not "turbine" in id:
		var blk := Rect2(x + 0.04, y + 0.04, w * (0.6 if "genset" in id else 0.82), h * 0.7)
		draw_rect(blk, Color("40403c"))
		draw_rect(Rect2(blk.position.x, blk.end.y - 0.02, blk.size.x, h * 0.16), Color("8a2a20"))          # valve cover
		var fins := PackedVector2Array()
		var fx := blk.position.x + 0.05
		while fx < blk.end.x - 0.03:
			fins.append_array([Vector2(fx, blk.end.y + 0.01), Vector2(fx, blk.end.y + h * 0.13)])
			fx += 0.06
		_ml(fins, Color("5a1a14"), 0.015)
		FastDraw.circle(self, Vector2(blk.end.x - 0.06, blk.position.y + h * 0.25), minf(0.09, h * 0.18), Color("6a6f73"))   # turbo
		FastDraw.circle(self, Vector2(blk.position.x + 0.08, blk.position.y + h * 0.3), minf(0.1, h * 0.2), Color("2a2a2a"))  # fan
		draw_line(Vector2(blk.position.x + 0.08, blk.position.y + h * 0.3), Vector2(blk.position.x + 0.08, blk.position.y + h * 0.3) + Vector2.from_angle(t * 20.0 * eload) * minf(0.09, h * 0.18), Color("8a8f93"), 0.02)
		if "genset" in id:
			var alt := Rect2(blk.end.x + 0.02, y + 0.06, b.end.x - blk.end.x - 0.06, h * 0.55)
			draw_rect(alt, Color("c8a040"))
			var ribs := PackedVector2Array()
			for k in range(1, 4):
				var ax := alt.position.x + alt.size.x * k / 4.0
				ribs.append_array([Vector2(ax, alt.position.y), Vector2(ax, alt.end.y)])
			_ml(ribs, Color("8a6a20"), 0.015)
		draw_line(Vector2(b.end.x - 0.1, b.end.y - 0.05), Vector2(b.end.x - 0.1, b.end.y + 0.25), Color("2a2622"), 0.05)   # stack
		_engine_smoke(Vector2(b.end.x - 0.1, b.end.y + 0.25), eload, 0.7)
	elif "gas_turbine" in id or "turbine_genset" in id:
		var cy := y + h * 0.45
		var rr := h * 0.32
		draw_rect(Rect2(x + w * 0.15, cy - rr, w * 0.6, 2.0 * rr), Color("9aa0a4"))                        # nacelle
		_poly(PackedVector2Array([Vector2(x + w * 0.15, cy - rr), Vector2(x + w * 0.04, cy - rr * 0.6), Vector2(x + w * 0.04, cy + rr * 0.6), Vector2(x + w * 0.15, cy + rr)]), Color("6a7074"))   # intake
		_poly(PackedVector2Array([Vector2(x + w * 0.75, cy - rr), Vector2(x + w * 0.95, cy - rr * 0.7), Vector2(x + w * 0.95, cy + rr * 0.7), Vector2(x + w * 0.75, cy + rr)]), Color("5a4a40"))   # nozzle
		draw_rect(Rect2(x + w * 0.15, cy + rr * 0.4, w * 0.6, rr * 0.3), Color(1, 1, 1, 0.15))
		var rings := PackedVector2Array()
		for k in range(1, 4):
			var rx := x + w * (0.15 + 0.15 * k)
			rings.append_array([Vector2(rx, cy - rr), Vector2(rx, cy + rr)])
		_ml(rings, Color("6a7074"), 0.02)
		if eload > 0.05:
			FastDraw.circle(self, Vector2(x + w * 0.97, cy), rr * 0.5, Color(1.0, 0.6, 0.25, 0.35 * eload))
		draw_rect(Rect2(x + w * 0.3, y + 0.03, w * 0.4, cy - rr - y - 0.03), Color("3a3e41"))              # mount
	else:
		# electric motors and alternators: a finned drum with an end bell, terminal box and cables
		var cy := y + h * 0.5
		var rr := h * 0.36
		var alt := id.begins_with("alternator")
		draw_rect(Rect2(x + w * 0.1, cy - rr, w * 0.7, 2.0 * rr), Color("c8a040") if alt else Color("3a5a7a"))
		var fins := PackedVector2Array()
		var fy := cy - rr + 0.04
		while fy < cy + rr - 0.02:
			fins.append_array([Vector2(x + w * 0.12, fy), Vector2(x + w * 0.78, fy)])
			fy += 0.05
		_ml(fins, Color(0, 0, 0, 0.3), 0.012)
		draw_rect(Rect2(x + w * 0.8, cy - rr * 0.8, w * 0.08, rr * 1.6), Color("5a5f63"))                   # end bell
		draw_line(Vector2(x + w * 0.88, cy), Vector2(b.end.x - 0.02, cy), Color("b8bcc0"), 0.04)            # shaft
		draw_rect(Rect2(x + w * 0.35, cy + rr, w * 0.2, 0.06), Color("2a2c2e"))                             # terminal box
		FastDraw.arc(self, Vector2(x + w * 0.35, cy + rr + 0.06), 0.08, PI * 0.5, PI * 1.2, 8, Color("e07020"), 0.025)   # orange HV cable
		draw_rect(Rect2(x + 0.03, y + 0.03, w * 0.86, 0.05), Color("2a2c2e"))                               # foot

## smoke puffs from an exhaust at rig-local `at` while the engine works (only on the rig, not in thumbnails)
func _engine_smoke(at: Vector2, eload: float, size: float) -> void:
	if not detail or not thumbs.is_empty() or eload < 0.05 or _cur_xf.is_empty():
		return
	if _rand() > eload * 0.25:
		return
	var wp: Vector2 = _cur_xf[0] + at.rotated(_cur_xf[1])
	var v := Vector2((_rand() - 0.5) * 0.4, 0.6 + _rand() * 0.6)
	_fx.append([wp, v, 0.0, 1.2 + _rand() * 1.2, 0.08 * size, (0.3 + _rand() * 0.25) * size, FX_SMOKE, Color(0.36, 0.34, 0.32)])

# ---------------- tanks ----------------
## fuel stores (rectangle `b`, y up): coal bunkers an open steel hopper heaped with coal; fuel tanks a horizontal drum
## on saddles with straps, a filler cap and a hazard band; cryogenic tanks a white insulated tank with frost and a vent
func _draw_fuel_tank(b: Rect2, id: String) -> void:
	var x := b.position.x
	var y := b.position.y
	var w := b.size.x
	var h := b.size.y
	if "coal_bunker" in id:
		_poly(PackedVector2Array([Vector2(x + 0.03, b.end.y - 0.05), Vector2(b.end.x - 0.03, b.end.y - 0.05), Vector2(b.end.x - w * 0.2, y + 0.04), Vector2(x + w * 0.2, y + 0.04)]), Color("4a4440"))
		var lumps := PackedVector2Array()
		for k in int(w / 0.07):
			var lx := x + 0.06 + k * 0.07
			lumps.append_array([Vector2(lx - 0.02, b.end.y - 0.03 + _rnd({"t": id, "x": k, "y": 0}, 1) * 0.04), Vector2(lx + 0.02, b.end.y - 0.02)])
		_ml(lumps, Color("161414"), 0.06)
		draw_line(Vector2(x + 0.03, b.end.y - 0.05), Vector2(b.end.x - 0.03, b.end.y - 0.05), Color("6a6460"), 0.03)
	elif "cryogenic" in id:
		draw_rect(Rect2(x + 0.05, y + 0.06, w - 0.1, h - 0.1), Color("dfe6ea"))
		FastDraw.circle(self, Vector2(b.get_center().x, b.end.y - 0.04), (w - 0.1) * 0.5, Color("dfe6ea"))
		draw_rect(Rect2(x + 0.05, y + 0.06, (w - 0.1) * 0.25, h - 0.1), Color(1, 1, 1, 0.3))
		var frost := PackedVector2Array()
		for k in 5:
			var fx := x + 0.08 + k * (w - 0.16) / 4.0
			frost.append_array([Vector2(fx, y + 0.08), Vector2(fx + 0.02, y + 0.16)])
		_ml(frost, Color(0.85, 0.95, 1.0, 0.7), 0.015)
		draw_rect(Rect2(x + 0.05, y + h * 0.4, w - 0.1, 0.04), Color("3a6a9a"))                            # blue band
		draw_line(Vector2(b.end.x - 0.1, b.end.y), Vector2(b.end.x - 0.1, b.end.y + 0.12), Color("8a8f93"), 0.025)   # vent
	else:
		var cy := y + h * 0.55
		var rr := minf(h * 0.4, 0.45)
		var tank := Rect2(x + 0.06 + rr * 0.3, cy - rr, w - 0.12 - rr * 0.6, 2.0 * rr)
		draw_rect(tank, Color("8a3a2a"))
		FastDraw.circle(self, Vector2(tank.position.x, cy), rr, Color("8a3a2a"))
		FastDraw.circle(self, Vector2(tank.end.x, cy), rr, Color("8a3a2a"))
		draw_rect(Rect2(tank.position.x, cy + rr * 0.35, tank.size.x, rr * 0.3), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(tank.position.x, cy - rr * 0.15, tank.size.x, rr * 0.2), Color("d8a020"))         # hazard band
		var straps := PackedVector2Array()
		for f: float in [0.25, 0.75]:
			var sx := x + w * f
			straps.append_array([Vector2(sx, cy - rr), Vector2(sx, cy + rr)])
		_ml(straps, Color("1e1e1e"), 0.035)
		for f: float in [0.25, 0.75]:
			draw_rect(Rect2(x + w * f - 0.07, y + 0.02, 0.14, cy - rr - y), Color("3a3e41"))                 # saddles
		draw_rect(Rect2(tank.get_center().x - 0.03, cy + rr, 0.06, 0.05), Color("2a2a2a"))                 # filler cap

# ---------------- sensors, logic and controls ----------------
const SL_DRAWN := ["gate_and", "gate_or", "gate_not", "gate_xor", "gate_nand", "gate_nor", "sr_latch", "comparator", "math_unit",
	"pid_controller", "timer", "counter", "item_counter", "delay", "controller_mk1", "controller_mk2", "controller_mk3", "key_input",
	"axis_input", "button_panel", "display_s", "display_l", "accelerometer", "altimeter", "speed_sensor", "tilt_sensor", "proximity_s",
	"proximity_l", "fluid_level_sensor", "seismic_sensor", "camera", "thermal_camera", "gpr_s", "gpr_l", "radio_s", "radio_l",
	"gyro_s", "gyro_m", "gyro_l"]

## a sensor, logic or control part (rectangle `r`, y up), each after its reference look. Logic modules are small
## potted boxes with their gate symbol printed on the face and pins either side; controllers range from a keypad box
## (Mk1) and a grid of lit keys on a stand (Mk2) to a bare controller board with terminal blocks (Mk3); sensors are the
## real hardware: a threaded proximity barrel, a hall-effect speed pickup, a geophone spike, a brass level probe, a
## CCTV camera on its bracket, a ground radar cart, gimbal and IMU stabilisers, whip and Yagi antennas.
func _draw_sl(r: Rect2, id: String) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	var ink := Color("6fe06f")
	if id.begins_with("gate_") or id == "sr_latch":
		var b := _sl_box(Rect2(x + 0.08, y + 0.1, w - 0.16, h - 0.2), Color("232a24"))
		_sl_pins(b, 2, 1)
		if id == "sr_latch":
			_gate_symbol(Vector2(c.x, b.position.y + b.size.y * 0.7), b.size.x * 0.22, "nor", ink)
			_gate_symbol(Vector2(c.x, b.position.y + b.size.y * 0.3), b.size.x * 0.22, "nor", ink)
			draw_line(Vector2(c.x + b.size.x * 0.24, b.position.y + b.size.y * 0.7), Vector2(c.x - b.size.x * 0.2, b.position.y + b.size.y * 0.38), Color(ink, 0.6), 0.008)
			draw_line(Vector2(c.x + b.size.x * 0.24, b.position.y + b.size.y * 0.3), Vector2(c.x - b.size.x * 0.2, b.position.y + b.size.y * 0.62), Color(ink, 0.6), 0.008)
		else:
			_gate_symbol(c, b.size.x * 0.3, id.substr(5), ink)
		_sl_led(Vector2(b.end.x - 0.04, b.end.y - 0.04), 1.3)
		return
	match id:
		"comparator":
			var b := _sl_box(Rect2(x + 0.08, y + 0.1, w - 0.16, h - 0.2), Color("232a30"))
			_sl_pins(b, 2, 1)
			_ml(PackedVector2Array([c + Vector2(-0.06, 0.06), c + Vector2(0.04, 0.0), c + Vector2(0.04, 0.0), c + Vector2(-0.06, -0.06)]), Color("5fc8ff"), 0.025)
			_sl_led(Vector2(b.end.x - 0.04, b.end.y - 0.04), 0.9)
		"math_unit":
			var b := _sl_box(Rect2(x + 0.08, y + 0.1, w - 0.16, h - 0.2), Color("2a2630"))
			_sl_pins(b, 2, 1)
			var q := b.size.x * 0.22
			var g := PackedVector2Array([c + Vector2(-q - 0.04, q), c + Vector2(-q + 0.04, q), c + Vector2(-q, q - 0.04), c + Vector2(-q, q + 0.04),   # +
				c + Vector2(q - 0.04, q), c + Vector2(q + 0.04, q),                                                                                  # -
				c + Vector2(-q - 0.03, -q - 0.03), c + Vector2(-q + 0.03, -q + 0.03), c + Vector2(-q - 0.03, -q + 0.03), c + Vector2(-q + 0.03, -q - 0.03),   # x
				c + Vector2(q - 0.04, -q), c + Vector2(q + 0.04, -q)])                                                                              # ÷ bar
			_ml(g, Color("ffb347"), 0.014)
			FastDraw.circle(self, c + Vector2(q, -q + 0.025), 0.01, Color("ffb347"))
			FastDraw.circle(self, c + Vector2(q, -q - 0.025), 0.01, Color("ffb347"))
		"pid_controller":
			var b := _sl_box(Rect2(x + 0.05, y + 0.08, w - 0.1, h - 0.16), Color("1e2226"))
			_sl_pins(b, 2, 1)
			var cols := [Color("e0c040"), Color("6fc06f"), Color("e08a3a")]
			for k in 3:
				draw_rect(Rect2(b.position.x + 0.05, b.end.y - 0.09 - k * 0.075, b.size.x * 0.35, 0.055), cols[k])
			draw_rect(Rect2(b.end.x - b.size.x * 0.45, b.position.y + 0.05, b.size.x * 0.38, b.size.y * 0.5), Color("0e2420"))
			var tr := PackedVector2Array()
			for k in 8:
				tr.append(Vector2(b.end.x - b.size.x * 0.43 + k * b.size.x * 0.05, b.position.y + 0.1 + 0.06 * exp(-k * 0.4) * cos(k * 1.4 + t)))
			FastDraw.polyline(self, tr, ink, 0.008)
		"timer":
			draw_rect(Rect2(c.x - 0.03, c.y + w * 0.36, 0.06, 0.05), Color("8a9094"))                   # crown
			FastDraw.circle(self, c, w * 0.38, Color("3a4a8a"))
			FastDraw.circle(self, c, w * 0.32, Color("eef0f2"))
			var ticks := PackedVector2Array()
			for k in 12:
				var dv := Vector2.from_angle(k * TAU / 12.0)
				ticks.append_array([c + dv * w * 0.27, c + dv * w * 0.31])
			_ml(ticks, Color("2a2c2e"), 0.01)
			draw_line(c, c + Vector2.from_angle(PI * 0.5 - t * 1.0) * w * 0.28, Color("c8281e"), 0.014)
			draw_line(c, c + Vector2.from_angle(PI * 0.5 - t * 0.08) * w * 0.18, Color("2a2c2e"), 0.018)
			FastDraw.circle(self, c, 0.015, Color("2a2c2e"))
		"counter", "item_counter":
			var b := _sl_box(Rect2(x + 0.05, y + 0.08, w - 0.1, h - 0.16), Color("1e2226"))
			if id == "item_counter":
				draw_rect(Rect2(x + 0.03, b.end.y - 0.01, w - 0.06, 0.04), Color("a8adb1"))           # weigh plate
			var disp := Rect2(b.position.x + 0.04, b.end.y - 0.17, b.size.x - 0.08, 0.11)
			draw_rect(disp, Color("120c04"))
			var n := int(t * 2.0) % 100
			_seg_digit(Vector2(disp.position.x + disp.size.x * 0.3, disp.get_center().y), 0.08, n / 10, Color("ffb347"))
			_seg_digit(Vector2(disp.position.x + disp.size.x * 0.7, disp.get_center().y), 0.08, n % 10, Color("ffb347"))
			FastDraw.circle(self, Vector2(b.position.x + b.size.x * 0.3, b.position.y + 0.07), 0.03, Color("c8281e"))
			FastDraw.circle(self, Vector2(b.position.x + b.size.x * 0.7, b.position.y + 0.07), 0.03, Color("3a9a3a"))
		"delay":
			var b := Rect2(x + 0.08, y + 0.15, w - 0.16, h - 0.3)
			draw_rect(b, Color("c8a040"))                                                           # gold box
			draw_rect(Rect2(b.position.x, b.end.y - 0.03, b.size.x, 0.03), Color("e0c060"))
			draw_rect(Rect2(b.position.x + 0.04, b.position.y + 0.04, b.size.x - 0.08, b.size.y * 0.35), Color("2a2c2e"))   # label
			for sx: float in [b.position.x - 0.05, b.end.x]:
				draw_rect(Rect2(sx, c.y - 0.02, 0.05, 0.04), Color("d0d4d7"))                        # connectors
			FastDraw.arc(self, Vector2(c.x, b.position.y + 0.08), 0.05, 0, PI, 6, Color("8a6a20"), 0.01)
		"controller_mk1":
			var b := _sl_box(Rect2(x + 0.04, y + 0.06, w - 0.08, h - 0.12), Color("5a5f63"))
			draw_rect(Rect2(b.position.x + 0.04, b.end.y - 0.1, b.size.x - 0.08, 0.06), Color("4a8a3a"))   # LCD
			draw_rect(Rect2(b.position.x + 0.06, b.end.y - 0.085, (b.size.x - 0.12) * (0.5 + 0.5 * sin(t)), 0.03), Color("a0e080"))
			for k in 9:
				var kp := Vector2(b.position.x + 0.07 + (k % 3) * 0.06, b.position.y + 0.07 + (k / 3) * 0.055)
				draw_rect(Rect2(kp - Vector2(0.02, 0.018), Vector2(0.04, 0.036)), Color("e8e8e2"))
			FastDraw.circle(self, Vector2(b.end.x - 0.08, b.position.y + 0.14), 0.03, Color("c8281e"))
			FastDraw.circle(self, Vector2(b.end.x - 0.08, b.position.y + 0.06), 0.025, Color("2f5fc0"))
		"controller_mk2":
			_poly(PackedVector2Array([Vector2(x + 0.1, y + 0.04), Vector2(r.end.x - 0.06, y + 0.04), Vector2(r.end.x - 0.1, y + 0.12), Vector2(x + 0.14, y + 0.12)]), Color("1a1a1a"))   # stand
			var b := _sl_box(Rect2(x + 0.04, y + 0.1, w - 0.08, h - 0.2), Color("141414"))
			var kc := [Color("5fc8ff"), Color("c050e0"), Color("6fe06f"), Color("ffb347"), Color("ff6060")]
			for k in 15:
				var kp := Vector2(b.position.x + 0.05 + (k % 5) * (b.size.x - 0.1) / 4.0, b.position.y + 0.06 + (k / 5) * (b.size.y - 0.12) / 2.0)
				var lit := 0.6 + 0.4 * sin(t * 2.0 + k)
				draw_rect(Rect2(kp - Vector2(0.025, 0.025), Vector2(0.05, 0.05)), Color(kc[(k * 3) % 5], lit))
		"controller_mk3":
			var b := Rect2(x + 0.03, y + 0.06, w - 0.06, h - 0.12)
			draw_rect(b, Color("1e5a32"))                                                         # board
			draw_rect(Rect2(b.position.x, b.position.y, b.size.x, 0.07), Color("3a7a4a"))         # terminal strip
			var terms := PackedVector2Array()
			for k in 8:
				var tx := b.position.x + 0.03 + k * (b.size.x - 0.06) / 7.0
				terms.append_array([Vector2(tx, b.position.y + 0.02), Vector2(tx, b.position.y + 0.05)])
			_ml(terms, Color("b8bcc0"), 0.02)
			draw_rect(Rect2(c.x - 0.08, c.y - 0.02, 0.16, 0.12), Color("141414"))                 # main chip
			draw_rect(Rect2(b.position.x + 0.05, c.y + 0.02, 0.06, 0.06), Color("141414"))
			for k in 3:
				FastDraw.circle(self, Vector2(b.end.x - 0.05, b.end.y - 0.05 - k * 0.04), 0.012, Color(0.3, 1.0, 0.3) if int(t * 3.0 + k) % 2 == 0 else Color("2a4a2a"))
		"key_input":
			var b := _sl_box(Rect2(x + 0.03, y + 0.12, w - 0.06, h * 0.45), Color("2a2c30"))
			var keys := PackedVector2Array()
			for row in 3:
				var kx := b.position.x + 0.04 + row * 0.01
				while kx < b.end.x - 0.04:
					var ky := b.position.y + 0.05 + row * 0.06
					keys.append_array([Vector2(kx, ky), Vector2(kx + 0.03, ky)])
					kx += 0.05
			_ml(keys, Color("8a8f93"), 0.035)
			var lit_k := int(t * 2.0) % 6
			draw_rect(Rect2(b.position.x + 0.04 + lit_k * 0.05, b.position.y + 0.035, 0.03, 0.035), Color("ffb347"))
		"axis_input":
			var b := Rect2(x + 0.06, y + 0.06, w - 0.12, h * 0.4)
			draw_rect(b, Color("2a8a8a"))                                                        # board
			draw_rect(Rect2(c.x - 0.1, b.end.y, 0.2, 0.06), Color("1e1f21"))                      # gimbal housing
			var tip := Vector2(c.x + 0.06 * sin(t * 1.3), b.end.y + 0.2)
			draw_line(Vector2(c.x, b.end.y + 0.04), tip, Color("2a2c2e"), 0.03)
			FastDraw.circle(self, tip, 0.05, Color("1a1a1a"))                                              # thumb cap
			FastDraw.arc(self, tip, 0.035, 0, TAU, 10, Color("3a3c40"), 0.01)
		"button_panel":
			var b := _sl_box(Rect2(x + 0.04, y + 0.08, w - 0.08, h - 0.16), Color("3a3e44"))
			var bc := [Color("c8281e"), Color("e0b020"), Color("3a9a3a"), Color("2f5fc0")]
			for k in 4:
				var bp := Vector2(b.position.x + 0.1 + k * (b.size.x - 0.3) / 3.0, c.y + 0.03)
				FastDraw.circle(self, bp, 0.045, Color("1a1a1a"))
				FastDraw.circle(self, bp, 0.035, bc[k])
			for k in 2:
				var sp := Vector2(b.end.x - 0.08 - k * 0.06, b.position.y + 0.06)
				draw_line(sp, sp + Vector2(0.02, 0.05), Color("d0d4d7"), 0.015)                    # toggles
				FastDraw.circle(self, sp, 0.018, Color("1a1a1a"))
		"display_s", "display_l":
			var b := Rect2(x + 0.04, y + 0.08, w - 0.08, h - 0.12)
			draw_rect(b, Color("1a1a1c"))
			var scr := b.grow(-0.03)
			draw_rect(scr, Color("0a2a3a"))
			draw_rect(Rect2(scr.position.x, scr.position.y + scr.size.y * 0.5, scr.size.x, scr.size.y * 0.5), Color("0c3a4a"))
			var gl := PackedVector2Array()
			for k in 12:
				gl.append(Vector2(scr.position.x + scr.size.x * k / 11.0, scr.position.y + scr.size.y * (0.45 + 0.25 * sin(k * 0.8 + t * 1.5))))
			FastDraw.polyline(self, gl, Color("5fe0ff"), 0.012)
			var scan := PackedVector2Array()
			var sy := scr.position.y + 0.02
			while sy < scr.end.y:
				scan.append_array([Vector2(scr.position.x, sy), Vector2(scr.end.x, sy)])
				sy += 0.03
			_ml(scan, Color(0, 0, 0, 0.18), 0.008)
			draw_rect(Rect2(c.x - 0.05, y + 0.02, 0.1, 0.06), Color("1a1a1c"))                   # stand
		"accelerometer":
			draw_rect(Rect2(c.x - 0.1, y + 0.08, 0.2, 0.05), Color("8a9094"))                       # hex base
			draw_rect(Rect2(c.x - 0.07, y + 0.13, 0.14, 0.2), Color("c8ccd0"))
			draw_rect(Rect2(c.x - 0.05, y + 0.13, 0.03, 0.2), Color(1, 1, 1, 0.4))
			draw_rect(Rect2(c.x - 0.03, y + 0.33, 0.06, 0.04), Color("8a9094"))                   # connector
			FastDraw.polyline(self, PackedVector2Array([Vector2(c.x, y + 0.37), Vector2(c.x + 0.05, r.end.y - 0.04), Vector2(r.end.x - 0.03, r.end.y - 0.08)]), Color("1a1a1a"), 0.018)
		"altimeter":
			draw_rect(Rect2(x + 0.05, y + 0.05, w - 0.1, h - 0.1), Color("1a1a1a"))
			FastDraw.circle(self, c, w * 0.38, Color("2a2c2e"))
			FastDraw.circle(self, c, w * 0.34, Color("101010"))
			var ticks := PackedVector2Array()
			for k in 10:
				var dv := Vector2.from_angle(PI * 0.5 - k * TAU / 10.0)
				ticks.append_array([c + dv * w * 0.27, c + dv * w * 0.32])
			_ml(ticks, Color("eeeeee"), 0.01)
			draw_line(c, c + Vector2.from_angle(PI * 0.5 - t * 0.3) * w * 0.28, Color("eeeeee"), 0.012)
			draw_line(c, c + Vector2.from_angle(PI * 0.5 - t * 0.03) * w * 0.18, Color("eeeeee"), 0.02)
			draw_rect(Rect2(c.x - 0.05, c.y - 0.08, 0.1, 0.03), Color("2a2a2a"))
		"speed_sensor":
			draw_rect(Rect2(x + 0.06, c.y - 0.06, w * 0.5, 0.12), Color("1a1a1a"))                   # sensor body
			draw_rect(Rect2(x + 0.06, c.y - 0.065, 0.03, 0.13), Color("e07020"))                    # o-ring
			draw_rect(Rect2(x + 0.06 + w * 0.5, c.y - 0.09, 0.12, 0.18), Color("2a2a2a"))         # connector
			draw_rect(Rect2(x + 0.06 + w * 0.5, c.y - 0.02, 0.1, 0.12), Color("3a3a3a"))
			draw_rect(Rect2(x + 0.1, c.y + 0.03, w * 0.4, 0.015), Color(1, 1, 1, 0.15))
		"tilt_sensor":
			var b := _sl_box(Rect2(x + 0.06, y + 0.1, w - 0.12, h - 0.25), Color("2f5fc0"))
			var vial := Rect2(c.x - 0.13, c.y - 0.03, 0.26, 0.06)
			draw_rect(vial, Color("d8f0a0"))
			FastDraw.circle(self, Vector2(c.x + 0.08 * sin(t * 0.7), c.y), 0.022, Color(1, 1, 1, 0.9))       # bubble
			draw_rect(vial, Color("1a1a1a"), false, 0.008)
			FastDraw.polyline(self, PackedVector2Array([Vector2(b.end.x - 0.04, b.position.y), Vector2(b.end.x, y + 0.03), Vector2(r.end.x - 0.02, y + 0.03)]), Color("1a1a1a"), 0.015)
		"proximity_s":
			var by := c.y
			draw_rect(Rect2(x + 0.05, by - 0.045, w * 0.62, 0.09), Color("b8bcc0"))                   # threaded barrel
			var th := PackedVector2Array()
			var tx := x + 0.08
			while tx < x + 0.05 + w * 0.62:
				th.append_array([Vector2(tx, by - 0.045), Vector2(tx + 0.01, by + 0.045)])
				tx += 0.02
			_ml(th, Color("6a7074"), 0.006)
			for nx: float in [x + 0.12, x + 0.05 + w * 0.45]:
				draw_rect(Rect2(nx, by - 0.065, 0.03, 0.13), Color("8a9094"))                      # lock nuts
			draw_rect(Rect2(x + 0.03, by - 0.04, 0.03, 0.08), Color("2a8ad8"))                       # sensing face
			draw_line(Vector2(x + 0.05 + w * 0.62, by), Vector2(r.end.x - 0.02, by + 0.08), Color("1a1a1a"), 0.02)   # cable
			_sl_led(Vector2(x + 0.05 + w * 0.6, by + 0.06), 2.0)
		"proximity_l":
			var b := _sl_box(Rect2(x + 0.1, y + 0.08, w - 0.2, h - 0.16), Color("2a9a8a"))
			draw_rect(Rect2(b.position.x, b.end.y - 0.08, b.size.x, 0.08), Color("1e1f21"))         # sensing head
			draw_rect(Rect2(b.position.x + 0.04, b.position.y + 0.04, b.size.x - 0.08, 0.06), Color("1e1f21"))
			_sl_led(Vector2(b.end.x - 0.04, b.position.y + 0.15), 2.0)
		"fluid_level_sensor":
			draw_rect(Rect2(c.x - 0.08, r.end.y - 0.14, 0.16, 0.1), Color("c8a040"))                 # brass head
			draw_rect(Rect2(c.x - 0.05, r.end.y - 0.18, 0.1, 0.05), Color("b08a30"))                 # thread
			draw_line(Vector2(c.x, r.end.y - 0.18), Vector2(c.x, y + 0.04), Color("c8ccd0"), 0.03)   # probe rod
			var fy := y + 0.1 + 0.08 * (0.5 + 0.5 * sin(t * 0.6))
			draw_rect(Rect2(c.x - 0.05, fy, 0.1, 0.06), Color("e07020"))                            # float
			draw_line(Vector2(c.x + 0.08, r.end.y - 0.09), Vector2(r.end.x - 0.02, r.end.y - 0.04), Color("1a1a1a"), 0.018)
		"seismic_sensor":
			_poly(PackedVector2Array([Vector2(c.x - 0.02, y + 0.12), Vector2(c.x + 0.02, y + 0.12), Vector2(c.x, y)]), Color("8a9094"))   # spike
			draw_rect(Rect2(c.x - 0.08, y + 0.12, 0.16, 0.2), Color("e07020"))                       # geophone
			draw_rect(Rect2(c.x - 0.08, y + 0.28, 0.16, 0.04), Color("1a1a1a"))
			draw_rect(Rect2(c.x - 0.06, y + 0.14, 0.03, 0.14), Color(1, 1, 1, 0.25))
			FastDraw.polyline(self, PackedVector2Array([Vector2(c.x, y + 0.32), Vector2(c.x + 0.06, r.end.y - 0.06), Vector2(r.end.x - 0.02, r.end.y - 0.1)]), Color("1a1a1a"), 0.018)
		"camera", "thermal_camera":
			var base := Vector2(x + 0.06, y + 0.05)
			draw_rect(Rect2(base.x - 0.03, base.y - 0.02, 0.1, 0.05), Color("8a9094"))               # wall plate
			FastDraw.polyline(self, PackedVector2Array([base + Vector2(0.02, 0.02), base + Vector2(0.02, 0.15), base + Vector2(0.1, 0.2)]), Color("c8ccd0"), 0.03)   # bracket
			var hb := Rect2(x + 0.1, y + 0.18, w * 0.7, 0.14)
			var body := Color("e8eaec") if id == "camera" else Color("c8281e")
			draw_rect(hb, body)                                                                    # housing
			draw_rect(Rect2(hb.position.x - 0.02, hb.end.y, hb.size.x + 0.06, 0.03), body.darkened(0.1))   # sun shield
			draw_rect(Rect2(hb.end.x, hb.position.y + 0.02, 0.05, hb.size.y - 0.04), Color("1a1a1a"))   # lens bezel
			FastDraw.circle(self, Vector2(hb.end.x + 0.025, hb.get_center().y), 0.035, Color("101820"))
			FastDraw.circle(self, Vector2(hb.end.x + 0.03, hb.get_center().y + 0.012), 0.01, Color(1, 1, 1, 0.5))
			if id == "thermal_camera":
				var grad := [Color("2a1a6a"), Color("c8281e"), Color("ffb347"), Color("fff0a0")]
				for k in 4:
					draw_rect(Rect2(hb.position.x + 0.03 + k * (hb.size.x - 0.1) / 4.0, hb.position.y + 0.03, (hb.size.x - 0.1) / 4.0, hb.size.y - 0.06), grad[k])   # thermal screen
			else:
				_sl_led(Vector2(hb.position.x + 0.04, hb.position.y + 0.04), 1.0)
		"gpr_s", "gpr_l":
			var big := id == "gpr_l"
			var cart := Rect2(x + 0.06, y + (0.14 if big else 0.05), w * (0.55 if big else 0.8), h * 0.3)
			if big:
				for f: float in [0.15, 0.6]:
					var wc := Vector2(x + 0.06 + w * f, y + 0.08)
					FastDraw.circle(self, wc, 0.07, Color("1a1a1a"))
					FastDraw.circle(self, wc, 0.03, Color("8a9094"))
				draw_line(Vector2(cart.end.x, cart.end.y), Vector2(r.end.x - 0.04, r.end.y - 0.04), Color("2a2c2e"), 0.03)   # push handle
				draw_rect(Rect2(r.end.x - 0.18, r.end.y - 0.2, 0.12, 0.09), Color("1a1a1a"))      # screen
				draw_rect(Rect2(r.end.x - 0.17, r.end.y - 0.19, 0.1, 0.07), Color("2a5a7a"))
			draw_rect(cart, Color("d8a020"))                                                       # antenna box
			draw_rect(Rect2(cart.position.x, cart.position.y, cart.size.x, 0.04), Color("c8281e"))
			draw_rect(Rect2(cart.position.x + 0.04, cart.end.y - 0.05, cart.size.x * 0.4, 0.03), Color("1a1a1a"))
			var pulse := fposmod(t * 0.8, 1.0)
			FastDraw.arc(self, Vector2(cart.get_center().x, cart.position.y), 0.06 + pulse * 0.25, PI * 1.15, PI * 1.85, 10, Color(0.4, 0.9, 1.0, 0.5 * (1.0 - pulse)), 0.015)
		"radio_s":
			draw_rect(Rect2(c.x - 0.06, y + 0.03, 0.12, 0.06), Color("3a3e41"))                       # base
			draw_line(Vector2(c.x, y + 0.08), Vector2(c.x, r.end.y - 0.05), Color("b8bcc0"), 0.025)   # mast
			var boom_y := r.end.y - 0.22
			draw_line(Vector2(x + 0.04, boom_y), Vector2(r.end.x - 0.04, boom_y), Color("8a9094"), 0.02)   # Yagi boom
			var el := PackedVector2Array()
			for k in 4:
				var ex := x + 0.07 + k * (w - 0.14) / 3.0
				var half := 0.1 - k * 0.015
				el.append_array([Vector2(ex, boom_y - half), Vector2(ex, boom_y + half)])
			_ml(el, Color("c8ccd0"), 0.012)
		"radio_l":
			draw_rect(Rect2(c.x - 0.08, y + 0.03, 0.16, 0.08), Color("1a1a1a"))                       # magnetic base
			draw_rect(Rect2(c.x - 0.03, y + 0.11, 0.06, 0.18), Color("2a2c2e"))                       # loading coil
			var coil := PackedVector2Array()
			for k in 6:
				var cy := y + 0.13 + k * 0.025
				coil.append_array([Vector2(c.x - 0.035, cy), Vector2(c.x + 0.035, cy + 0.01)])
			_ml(coil, Color("c8a040"), 0.008)
			var sway := sin(t * 1.7) * 0.04
			var whip := PackedVector2Array()
			for k in 9:
				var f := k / 8.0
				whip.append(Vector2(c.x + sway * f * f, lerpf(y + 0.29, r.end.y - 0.05, f)))
			FastDraw.polyline(self, whip, Color("1a1a1a"), 0.012)
			FastDraw.circle(self, whip[8], 0.018, Color("e07020"))
		"gyro_s", "gyro_m":
			var b := Rect2(x + 0.06, y + 0.06, w - 0.12, (h - 0.12) * (0.7 if id == "gyro_s" else 0.75))
			draw_rect(b, Color("e8eaec"))                                                         # white IMU box
			draw_rect(Rect2(b.position.x, b.position.y, b.size.x, 0.04), Color("8a9094"))
			draw_rect(Rect2(b.position.x + 0.04, b.end.y - b.size.y * 0.35, b.size.x * 0.4, 0.03), Color("2f5fc0"))   # stripe
			draw_rect(Rect2(b.end.x - 0.03, b.get_center().y - 0.04, 0.05, 0.08), Color("2a2c2e"))  # connector
			if id == "gyro_m":
				var dc := Vector2(b.get_center().x, b.end.y)
				_dome(dc, b.size.x * 0.3, b.size.x * 0.22, Color("d0d4d7"), false)
				draw_line(dc, dc + Vector2.from_angle(t * 4.0) * b.size.x * 0.2 * Vector2(1.0, 0.4), Color(0.3, 0.6, 1.0, 0.7), 0.012)
		"gyro_l":
			var gc := Vector2(c.x, c.y + 0.05)
			var R := minf(w, h) * 0.38
			draw_line(Vector2(gc.x, y + 0.05), Vector2(gc.x, gc.y - R), Color("1a1a1a"), 0.06)          # mount column
			draw_rect(Rect2(gc.x - 0.15, y + 0.03, 0.3, 0.05), Color("1a1a1a"))
			var sp := t * 1.2
			FastDraw.arc(self, gc, R, 0, TAU, 32, Color("1e1f21"), 0.06)                                     # outer ring
			_ml(PackedVector2Array([gc + Vector2(-R * absf(cos(sp)), 0), gc + Vector2(R * absf(cos(sp)), 0)]), Color("2a2c2e"), 0.05)
			FastDraw.arc(self, gc, R * 0.62, 0, TAU, 28, Color("3a3c40"), 0.045)                              # inner ring
			_ml(PackedVector2Array([gc + Vector2(0, -R * 0.62 * absf(cos(sp * 1.3))), gc + Vector2(0, R * 0.62 * absf(cos(sp * 1.3)))]), Color("4a4c50"), 0.04)
			for m: Vector2 in [gc + Vector2(R, 0), gc + Vector2(-R, 0), gc + Vector2(0, R * 0.62)]:
				FastDraw.circle(self, m, 0.07, Color("141414"))                                                # gimbal motors
				FastDraw.circle(self, m, 0.03, Color("8a9094"))
			FastDraw.circle(self, gc, 0.09, Color("2a2c2e"))
			FastDraw.circle(self, gc, 0.05, Color("5fc8ff"))

## a small potted module box with a raised edge and corner screws; returns the face rectangle
func _sl_box(b: Rect2, col: Color) -> Rect2:
	draw_rect(b, col)
	draw_rect(b, col.lightened(0.25), false, 0.012)
	draw_rect(Rect2(b.position.x, b.end.y - 0.025, b.size.x, 0.025), col.lightened(0.12))
	var sc := PackedVector2Array()
	for q: Vector2 in [b.position + Vector2(0.025, 0.025), Vector2(b.end.x - 0.025, b.position.y + 0.025), Vector2(b.position.x + 0.025, b.end.y - 0.04), b.end - Vector2(0.025, 0.04)]:
		sc.append_array([q - Vector2(0.007, 0), q + Vector2(0.007, 0)])
	_ml(sc, Color("8a9094"), 0.014)
	return b

## input pins on the left side and output pins on the right of a module box
func _sl_pins(b: Rect2, n_in: int, n_out: int) -> void:
	var pins := PackedVector2Array()
	for k in n_in:
		var py := b.position.y + b.size.y * (k + 1) / (n_in + 1)
		pins.append_array([Vector2(b.position.x - 0.05, py), Vector2(b.position.x, py)])
	for k in n_out:
		var py := b.position.y + b.size.y * (k + 1) / (n_out + 1)
		pins.append_array([Vector2(b.end.x, py), Vector2(b.end.x + 0.05, py)])
	_ml(pins, Color("c8a040"), 0.02)

## a status LED that blinks at `rate` Hz
func _sl_led(at: Vector2, rate: float) -> void:
	var on := int(t * rate * 2.0) % 2 == 0
	FastDraw.circle(self, at, 0.016, Color(0.3, 1.0, 0.35) if on else Color("1e3a1e"))

## a logic gate symbol (and, or, not, xor, nand, nor) of half-size `s` centred at `c`
func _gate_symbol(c: Vector2, s: float, kind: String, col: Color) -> void:
	var lw := maxf(0.008, s * 0.12)
	var body := PackedVector2Array()
	var out_x := c.x + s
	if kind == "and" or kind == "nand":
		body.append_array([Vector2(c.x - s, c.y + s * 0.8), Vector2(c.x, c.y + s * 0.8)])
		for k in 9:
			var a := PI * 0.5 - PI * k / 8.0
			body.append(Vector2(c.x + cos(a) * s * 0.8, c.y + sin(a) * s * 0.8))
		body.append_array([Vector2(c.x - s, c.y - s * 0.8), Vector2(c.x - s, c.y + s * 0.8)])
		out_x = c.x + s * 0.8
	elif kind == "not":
		body.append_array([Vector2(c.x - s * 0.8, c.y + s * 0.7), Vector2(c.x + s * 0.5, c.y), Vector2(c.x - s * 0.8, c.y - s * 0.7), Vector2(c.x - s * 0.8, c.y + s * 0.7)])
		out_x = c.x + s * 0.5
	else:
		for k in 9:
			var f := k / 8.0
			body.append(Vector2(c.x - s + s * 1.9 * f, c.y + s * 0.8 * (1.0 - f * f)))
		for k in 9:
			var f := 1.0 - k / 8.0
			body.append(Vector2(c.x - s + s * 1.9 * f, c.y - s * 0.8 * (1.0 - f * f)))
		for k in 7:
			var f := k / 6.0
			body.append(Vector2(c.x - s + s * 0.35 * sin(f * PI), c.y - s * 0.8 + s * 1.6 * f))
		out_x = c.x + s * 0.9
		if kind == "xor":
			var back := PackedVector2Array()
			for k in 7:
				var f := k / 6.0
				back.append(Vector2(c.x - s * 1.25 + s * 0.35 * sin(f * PI), c.y - s * 0.8 + s * 1.6 * f))
			FastDraw.polyline(self, back, col, lw)
	FastDraw.polyline(self, body, col, lw)
	var bubble := kind == "not" or kind == "nand" or kind == "nor"
	if bubble:
		FastDraw.arc(self, Vector2(out_x + s * 0.15, c.y), s * 0.15, 0, TAU, 10, col, lw)
		out_x += s * 0.3
	var leads := PackedVector2Array([Vector2(out_x, c.y), Vector2(c.x + s * 1.3, c.y)])
	if kind == "not":
		leads.append_array([Vector2(c.x - s * 1.3, c.y), Vector2(c.x - s * 0.8, c.y)])
	else:
		leads.append_array([Vector2(c.x - s * 1.3, c.y + s * 0.4), Vector2(c.x - s * 0.8, c.y + s * 0.4), Vector2(c.x - s * 1.3, c.y - s * 0.4), Vector2(c.x - s * 0.8, c.y - s * 0.4)])
	_ml(leads, col, lw)

## a seven-segment digit `n` of height `hgt` centred at `c`
func _seg_digit(c: Vector2, hgt: float, n: int, col: Color) -> void:
	const SEGS := [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f]
	var m: int = SEGS[clampi(n, 0, 9)]
	var hw := hgt * 0.3
	var hh := hgt * 0.5
	var pts := [[Vector2(-hw, hh), Vector2(hw, hh)], [Vector2(hw, hh), Vector2(hw, 0)], [Vector2(hw, 0), Vector2(hw, -hh)],
		[Vector2(-hw, -hh), Vector2(hw, -hh)], [Vector2(-hw, 0), Vector2(-hw, -hh)], [Vector2(-hw, hh), Vector2(-hw, 0)], [Vector2(-hw, 0), Vector2(hw, 0)]]
	var segs := PackedVector2Array()
	for k in 7:
		if m & (1 << k):
			segs.append_array([c + pts[k][0], c + pts[k][1]])
	_ml(segs, col, hgt * 0.12)

# ---------------- drone parts ----------------
## drone frames, modules, brains, batteries, docks and the relay (rectangle `r`, y up), after the drone reference set:
## multirotor frames seen side-on (centre plate stack, arms out to motors with spinning prop discs, landing gear),
## tracked crawler chassis, a caged hover frame, a float-equipped aquatic frame; payload modules as the real kit
## (a mini MG, a rocket, a winch drum, a welding torch and gas bottle, a suppressant canister, a solar wing); brains as
## flight-controller boards; LiPo and smart batteries; white clamshell docks with a landing pad.
func _draw_drone_part(r: Rect2, id: String) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	match id:
		"drone_frame_quad_s":
			_quad_side(Vector2(c.x, y + h * 0.45), w * 0.42, Color("c8281e"), Color("1a1a1a"), 1, w * 0.18)
		"drone_frame_quad_m":
			_quad_side(Vector2(c.x, y + h * 0.5), w * 0.44, Color("e8e8e2"), Color("1a1a1a"), 2, w * 0.13)
		"drone_frame_quad_l":
			_quad_side(Vector2(c.x, y + h * 0.55), w * 0.44, Color("c8281e"), Color("1a1a1a"), 2, w * 0.15)
		"drone_frame_heavy_lift":
			_quad_side(Vector2(c.x, y + h * 0.6), w * 0.46, Color("2a2c2e"), Color("8a9094"), 3, w * 0.09)
			_quad_side(Vector2(c.x, y + h * 0.66), w * 0.28, Color("3a3c40"), Color("8a9094"), 0, w * 0.08)   # inner arm pair
		"drone_frame_walker":
			_quad_side(Vector2(c.x, y + h * 0.62), w * 0.42, Color("e8eaec"), Color("2a2c2e"), 0, w * 0.14)
			for s: float in [-1.0, 1.0]:
				var hip := Vector2(c.x + s * 0.1, y + h * 0.58)
				var knee := Vector2(c.x + s * 0.32, y + h * 0.32)
				var ft := Vector2(c.x + s * 0.24, y + 0.03)
				FastDraw.polyline(self, PackedVector2Array([hip, knee, ft]), Color("e8eaec"), 0.04)              # articulated legs
				FastDraw.circle(self, knee, 0.03, Color("2a2c2e"))
				draw_line(ft - Vector2(0.06, 0), ft + Vector2(0.06, 0), Color("1a1a1a"), 0.03)
		"drone_frame_grav":
			_quad_side(Vector2(c.x, y + h * 0.5), w * 0.42, Color("1a1a1a"), Color("c8281e"), 1, w * 0.12)
			FastDraw.arc(self, Vector2(c.x, y + h * 0.5), w * 0.2, 0, TAU, 24, Color(0.7, 0.4, 1.0, 0.5 + 0.3 * sin(t * 3.0)), 0.03)   # graviton ring
		"drone_frame_hover":
			var b := Rect2(x + 0.05, y + h * 0.3, w - 0.1, h * 0.4)
			draw_rect(b, Color("e8eaec"))
			var cage := PackedVector2Array()
			var cx := b.position.x + 0.04
			while cx < b.end.x - 0.02:
				cage.append_array([Vector2(cx, b.position.y), Vector2(cx + 0.04, b.end.y)])
				cage.append_array([Vector2(cx + 0.04, b.position.y), Vector2(cx, b.end.y)])
				cx += 0.08
			_ml(cage, Color("9aa0a4"), 0.01)                                                         # prop cage lattice
			draw_rect(Rect2(c.x - 0.08, b.position.y - 0.02, 0.16, b.size.y + 0.04), Color("1a1a1a"))   # body
			FastDraw.circle(self, Vector2(c.x + 0.05, c.y), 0.02, Color("101820"))
		"drone_frame_aquatic":
			_quad_side(Vector2(c.x, y + h * 0.62), w * 0.42, Color("e8eaec"), Color("2a2c2e"), 0, w * 0.13)
			for s: float in [-1.0, 1.0]:
				var fp := Vector2(c.x + s * w * 0.3, y + 0.08)
				draw_line(Vector2(fp.x, y + h * 0.58), fp, Color("8a9094"), 0.02)
				draw_rect(Rect2(fp.x - 0.12, fp.y - 0.05, 0.24, 0.08), Color("e8a020"))              # floats
				FastDraw.circle(self, Vector2(fp.x + 0.12, fp.y - 0.01), 0.04, Color("e8a020"))
			FastDraw.circle(self, Vector2(c.x, y + h * 0.46), 0.05, Color("dfe4e8"))                             # camera ball
			FastDraw.circle(self, Vector2(c.x + 0.02, y + h * 0.46), 0.02, Color("101820"))
		"drone_frame_crawler_s", "drone_frame_crawler_m":
			var tr := Rect2(x + 0.04, y + 0.03, w - 0.08, h * 0.42)
			draw_rect(tr.grow_individual(-tr.size.y * 0.5, 0, -tr.size.y * 0.5, 0), Color("1a1a1a"))
			FastDraw.circle(self, Vector2(tr.position.x + tr.size.y * 0.5, tr.get_center().y), tr.size.y * 0.5, Color("1a1a1a"))
			FastDraw.circle(self, Vector2(tr.end.x - tr.size.y * 0.5, tr.get_center().y), tr.size.y * 0.5, Color("1a1a1a"))
			var lugs := PackedVector2Array()
			var lx := tr.position.x + 0.03
			while lx < tr.end.x - 0.02:
				lugs.append_array([Vector2(lx, tr.position.y), Vector2(lx, tr.position.y + 0.025), Vector2(lx, tr.end.y - 0.025), Vector2(lx, tr.end.y)])
				lx += 0.04
			_ml(lugs, Color("3a3a3a"), 0.018)
			var n := 3 if id.ends_with("_s") else 5
			for k in n:
				var wc := Vector2(lerpf(tr.position.x + tr.size.y * 0.5, tr.end.x - tr.size.y * 0.5, float(k) / (n - 1)), tr.get_center().y)
				FastDraw.circle(self, wc, tr.size.y * 0.32, Color("8a9094"))
				FastDraw.circle(self, wc, tr.size.y * 0.12, Color("2a2c2e"))
			draw_rect(Rect2(x + 0.08, tr.end.y, w - 0.16, h * 0.14), Color("b8bdc1"))               # alloy deck
			draw_rect(Rect2(x + 0.08, tr.end.y + h * 0.1, w - 0.16, h * 0.04), Color("d8dcdf"))
			draw_rect(Rect2(c.x - 0.06, tr.end.y + h * 0.14, 0.12, h * 0.12), Color("2a2c2e"))       # electronics box
		"drone_mod_repair_arm":
			draw_rect(Rect2(x + 0.06, y + 0.04, 0.14, 0.06), Color("e8eaec"))
			var j1 := Vector2(x + 0.13, y + 0.1)
			var j2 := Vector2(x + 0.2, y + 0.33)
			var tip := Vector2(r.end.x - 0.08, y + 0.3)
			FastDraw.polyline(self, PackedVector2Array([j1, j2, tip]), Color("e8eaec"), 0.05)
			for j: Vector2 in [j1, j2]:
				FastDraw.circle(self, j, 0.035, Color("2a2c2e"))
			var op := 0.02 + 0.015 * sin(t * 3.0)
			draw_line(tip, tip + Vector2(0.06, op + 0.02), Color("5a5f63"), 0.02)                   # gripper
			draw_line(tip, tip + Vector2(0.06, -op - 0.02), Color("5a5f63"), 0.02)
		"drone_mod_mining_drill", "drone_mod_heavy_drill":
			var heavy := id == "drone_mod_heavy_drill"
			var mast := Rect2(c.x - 0.05, y + 0.15, 0.1, h - 0.2)
			if heavy:
				draw_rect(Rect2(c.x - 0.07, y + 0.12, 0.14, h - 0.16), Color("d8a020"))              # mast lattice
				var lat := PackedVector2Array()
				var ly := y + 0.14
				while ly < r.end.y - 0.06:
					lat.append_array([Vector2(c.x - 0.07, ly), Vector2(c.x + 0.07, ly + 0.05)])
					ly += 0.06
				_ml(lat, Color("8a6a10"), 0.01)
			else:
				draw_rect(mast, Color("3a3e41"))                                                       # motor housing
				draw_rect(Rect2(mast.position.x, mast.end.y - 0.08, mast.size.x, 0.08), Color("c8281e"))
			var bit_top := y + 0.15
			var spin := fmod(t * 6.0, 1.0)
			_poly(PackedVector2Array([Vector2(c.x - 0.035, bit_top), Vector2(c.x + 0.035, bit_top), Vector2(c.x, y + 0.01)]), Color("a8adb1"))
			var fl := PackedVector2Array()
			for k in 3:
				var fy := bit_top - (k + spin) * 0.04
				fl.append_array([Vector2(c.x - 0.03 + k * 0.008, fy), Vector2(c.x + 0.03 - k * 0.008, fy - 0.02)])
			_ml(fl, Color("5a5f63"), 0.01)
		"drone_mod_mining_laser":
			draw_rect(Rect2(x + 0.06, c.y - 0.08, w * 0.55, 0.16), Color("3a3e44"))
			var fins := PackedVector2Array()
			for k in 5:
				var fx := x + 0.1 + k * 0.045
				fins.append_array([Vector2(fx, c.y - 0.1), Vector2(fx, c.y + 0.1)])
			_ml(fins, Color("1e2226"), 0.015)
			draw_rect(Rect2(x + 0.06 + w * 0.55, c.y - 0.04, 0.1, 0.08), Color("1a1a1a"))
			FastDraw.circle(self, Vector2(x + 0.06 + w * 0.55 + 0.1, c.y), 0.03, Color(1.0, 0.35, 0.2, 0.6 + 0.4 * sin(t * 5.0)))
		"drone_mod_combat_mg":
			draw_line(Vector2(x + 0.08, c.y + 0.02), Vector2(r.end.x - 0.03, c.y + 0.02), Color("1a1a1a"), 0.025)   # barrel
			draw_rect(Rect2(x + 0.06, c.y - 0.03, w * 0.4, 0.1), Color("2a2c2e"))                    # receiver
			draw_rect(Rect2(x + 0.1, c.y - 0.13, 0.1, 0.1), Color("556b2f"))                          # ammo box
			draw_line(Vector2(x + 0.06, c.y), Vector2(x + 0.02, c.y - 0.06), Color("2a2c2e"), 0.03)   # stock
			draw_rect(Rect2(c.x - 0.04, c.y + 0.07, 0.08, 0.1), Color("3a3e41"))                      # mount
		"drone_mod_rocket_pod":
			var rb := Rect2(c.x - 0.06, y + 0.08, 0.12, h * 0.6)
			draw_rect(rb, Color("1e1f21"))
			_poly(PackedVector2Array([Vector2(rb.position.x, rb.end.y), Vector2(rb.end.x, rb.end.y), Vector2(c.x, rb.end.y + 0.1)]), Color("1e1f21"))   # nose
			draw_rect(Rect2(rb.position.x, rb.end.y - 0.06, rb.size.x, 0.03), Color("c8281e"))
			for s: float in [-1.0, 1.0]:
				_poly(PackedVector2Array([Vector2(c.x + s * 0.06, rb.position.y), Vector2(c.x + s * 0.13, rb.position.y - 0.04), Vector2(c.x + s * 0.06, rb.position.y + 0.08)]), Color("2a2c2e"))   # fins
		"drone_mod_cargo_s":
			var b := Rect2(x + 0.06, y + 0.06, w - 0.12, h - 0.16)
			draw_rect(b, Color("e8eaec"))
			draw_rect(Rect2(b.position.x + 0.03, b.position.y + 0.03, b.size.x * 0.55, b.size.y - 0.06), Color("2a4a9a"))   # blue doors
			draw_line(Vector2(b.position.x + 0.03 + b.size.x * 0.275, b.position.y + 0.03), Vector2(b.position.x + 0.03 + b.size.x * 0.275, b.end.y - 0.03), Color("1a2a5a"), 0.01)
			draw_rect(Rect2(b.end.x - 0.1, b.end.y - 0.14, 0.06, 0.1), Color("c8281e"))
		"drone_mod_cargo_l":
			var b := Rect2(x + 0.04, y + 0.1, w - 0.08, h * 0.55)
			draw_rect(b.grow_individual(-0.05, 0, -0.05, 0), Color("3a3e41"))
			FastDraw.circle(self, Vector2(b.position.x + 0.05, b.get_center().y), b.size.y * 0.5, Color("3a3e41"))
			FastDraw.circle(self, Vector2(b.end.x - 0.05, b.get_center().y), b.size.y * 0.5, Color("3a3e41"))
			draw_rect(Rect2(b.position.x, b.get_center().y - 0.01, b.size.x, 0.02), Color("1a1a1a"))   # seam
			for f: float in [0.3, 0.7]:
				draw_line(Vector2(b.position.x + b.size.x * f, b.position.y - 0.02), Vector2(b.position.x + b.size.x * f, b.end.y + 0.02), Color("1a1a1a"), 0.025)   # straps
		"drone_mod_scanner":
			var b := _sl_box(Rect2(x + 0.08, y + 0.1, w - 0.16, h - 0.25), Color("1e1f21"))
			draw_rect(Rect2(b.position.x + 0.04, b.position.y + 0.04, b.size.x - 0.08, b.size.y * 0.4), Color("101418"))   # window
			var sweep := b.position.x + 0.04 + (b.size.x - 0.08) * (0.5 + 0.5 * sin(t * 2.0))
			draw_line(Vector2(sweep, b.position.y + 0.04), Vector2(sweep, b.position.y + 0.04 + b.size.y * 0.4), Color(1.0, 0.25, 0.2, 0.8), 0.01)
		"drone_mod_tow_cable":
			var dc := Vector2(c.x, c.y + 0.04)
			draw_rect(Rect2(dc.x - 0.15, y + 0.05, 0.3, 0.05), Color("3a3e41"))
			FastDraw.circle(self, dc, 0.13, Color("5a5f63"))                                                  # drum flanges
			FastDraw.circle(self, dc, 0.1, Color("c8281e"))                                                   # red cable wraps
			var wraps := PackedVector2Array()
			for k in 5:
				wraps.append_array([dc + Vector2(-0.1, -0.08 + k * 0.04), dc + Vector2(0.1, -0.06 + k * 0.04)])
			_ml(wraps, Color("8a1d16"), 0.008)
			FastDraw.circle(self, dc, 0.035, Color("2a2c2e"))
			draw_line(dc + Vector2(0.1, -0.05), Vector2(dc.x + 0.12, y + 0.12), Color("c8281e"), 0.015)
			FastDraw.arc(self, Vector2(dc.x + 0.12, y + 0.09), 0.03, 0, PI * 1.5, 8, Color("8a9094"), 0.014)   # hook
		"drone_mod_welder":
			draw_rect(Rect2(x + 0.06, y + 0.04, 0.1, h * 0.7), Color("2a5aa8"))                      # gas bottle
			FastDraw.circle(self, Vector2(x + 0.11, y + 0.04 + h * 0.7), 0.05, Color("2a5aa8"))
			draw_rect(Rect2(x + 0.09, y + h * 0.78, 0.04, 0.05), Color("8a9094"))                     # valve
			FastDraw.polyline(self, PackedVector2Array([Vector2(x + 0.13, y + h * 0.8), Vector2(c.x + 0.06, y + h * 0.7), Vector2(r.end.x - 0.1, y + h * 0.4)]), Color("1a1a1a"), 0.015)   # hose
			draw_line(Vector2(r.end.x - 0.1, y + h * 0.4), Vector2(r.end.x - 0.04, y + h * 0.22), Color("5a5f63"), 0.03)   # torch
			var arc_on := int(t * 8.0) % 3 != 0
			if arc_on:
				FastDraw.circle(self, Vector2(r.end.x - 0.04, y + h * 0.2), 0.03, Color(0.7, 0.9, 1.0, 0.85))
		"drone_mod_fire_suppressor":
			var b := Rect2(c.x - 0.09, y + 0.06, 0.18, h * 0.72)
			draw_rect(b, Color("d0d4d7"))                                                          # canister
			draw_rect(Rect2(b.position.x + 0.02, b.position.y, 0.04, b.size.y), Color(1, 1, 1, 0.4))
			draw_rect(Rect2(b.position.x, b.get_center().y - 0.05, b.size.x, 0.1), Color("c8281e"))  # label
			draw_rect(Rect2(c.x - 0.04, b.end.y, 0.08, 0.04), Color("2a2c2e"))                       # valve head
			draw_line(Vector2(c.x + 0.04, b.end.y + 0.02), Vector2(r.end.x - 0.04, b.end.y - 0.02), Color("2a2c2e"), 0.02)   # nozzle
		"drone_mod_solar_wing":
			var a := Vector2(x + 0.03, y + 0.1)
			var b2 := Vector2(r.end.x - 0.03, r.end.y - 0.12)
			draw_line(a, b2, Color("1e2a44"), 0.1)
			var cells := PackedVector2Array()
			for k in 6:
				var q := a.lerp(b2, (k + 0.5) / 6.0)
				cells.append_array([q + Vector2(-0.03, 0.04), q + Vector2(0.03, -0.04)])
			_ml(cells, Color("4a6aa0"), 0.008)
			draw_line(c, Vector2(c.x, y + 0.04), Color("8a9094"), 0.02)
		"drone_brain_mk1":
			var b := _sl_box(Rect2(x + 0.08, y + 0.08, w - 0.16, h * 0.5), Color("5a5f63"))
			draw_line(Vector2(b.end.x - 0.06, b.end.y), Vector2(b.end.x - 0.06, r.end.y - 0.04), Color("1a1a1a"), 0.015)   # antenna
			_sl_led(Vector2(b.position.x + 0.05, b.end.y - 0.05), 1.0)
		"drone_brain_mk2":
			for k in 3:
				var by := y + 0.08 + k * 0.1
				draw_rect(Rect2(x + 0.08, by, w - 0.16, 0.035), [Color("3a2a5a"), Color("5a3a8a"), Color("2a2a2a")][k])   # stacked boards
			var posts := PackedVector2Array([Vector2(x + 0.1, y + 0.06), Vector2(x + 0.1, y + 0.32), Vector2(r.end.x - 0.1, y + 0.06), Vector2(r.end.x - 0.1, y + 0.32)])
			_ml(posts, Color("c8a040"), 0.015)                                                     # standoffs
			draw_rect(Rect2(c.x - 0.04, y + 0.24, 0.08, 0.05), Color("141414"))
		"drone_brain_mk3", "drone_brain_mk4":
			var gold := id == "drone_brain_mk4"
			var b := Rect2(x + 0.06, y + 0.08, w - 0.12, h - 0.2)
			draw_rect(b, Color("c8a040") if gold else Color("1e5a32"))
			var traces := PackedVector2Array()
			for k in 5:
				var ty := b.position.y + 0.04 + k * (b.size.y - 0.08) / 4.0
				traces.append_array([Vector2(b.position.x + 0.03, ty), Vector2(b.end.x - 0.03, ty)])
			_ml(traces, Color(0, 0, 0, 0.2), 0.006)
			draw_rect(Rect2(c.x - 0.07, c.y - 0.07, 0.14, 0.14), Color("141414"))
			if gold:
				FastDraw.circle(self, c, 0.035, Color(0.4, 0.9, 1.0, 0.6 + 0.4 * sin(t * 3.0)))
			else:
				var wires := [Color("c8281e"), Color("e0c040"), Color("2f5fc0")]
				for k in 3:
					FastDraw.polyline(self, PackedVector2Array([Vector2(b.end.x - 0.04, b.position.y + 0.05 + k * 0.04), Vector2(r.end.x - 0.02, b.position.y + 0.02 + k * 0.05)]), wires[k], 0.012)
		"drone_battery_s":
			var b := Rect2(x + 0.05, y + 0.1, w - 0.14, h * 0.45)
			draw_rect(b, Color("2a4a9a"))                                                          # LiPo wrap
			draw_rect(Rect2(b.position.x, b.position.y + b.size.y * 0.35, b.size.x, b.size.y * 0.3), Color("e0c040"))
			draw_rect(Rect2(b.position.x + 0.03, b.position.y + b.size.y * 0.4, b.size.x * 0.5, b.size.y * 0.2), Color("1a1a1a"))
			FastDraw.polyline(self, PackedVector2Array([Vector2(b.end.x, b.end.y - 0.04), Vector2(r.end.x - 0.04, b.end.y + 0.02), Vector2(r.end.x - 0.03, b.end.y + 0.08)]), Color("c8281e"), 0.014)   # leads
			draw_rect(Rect2(r.end.x - 0.06, b.end.y + 0.08, 0.05, 0.04), Color("e0c040"))               # plug
		"drone_battery_l":
			var b := Rect2(x + 0.1, y + 0.06, w - 0.2, h - 0.14)
			draw_rect(b, Color("e8eaec"))
			draw_rect(Rect2(b.position.x, b.end.y - 0.06, b.size.x, 0.06), Color("2a2c2e"))
			for k in 4:
				FastDraw.circle(self, Vector2(b.position.x + 0.05 + k * 0.035, b.position.y + 0.06), 0.01, Color(0.3, 1.0, 0.4) if k < 3 else Color("1e3a1e"))   # charge LEDs
			draw_rect(Rect2(b.position.x + 0.04, b.position.y + 0.12, b.size.x - 0.08, b.size.y * 0.35), Color("b8bdc1"))
		"drone_dock_s", "drone_dock_m", "drone_dock_l":
			var base := Rect2(x + 0.05, y + 0.03, w - 0.1, h * 0.42)
			draw_rect(base, Color("e8eaec"))                                                       # white hangar box
			draw_rect(Rect2(base.position.x, base.end.y - 0.04, base.size.x, 0.04), Color("d0d4d7"))
			draw_rect(Rect2(base.position.x + 0.05, base.position.y + 0.06, base.size.x * 0.2, 0.05), Color("e07020"))   # orange accent
			for s: float in [-1.0, 1.0]:
				var hinge := Vector2(c.x + s * base.size.x * 0.5, base.end.y)
				_poly(PackedVector2Array([hinge, hinge + Vector2(s * 0.04, 0), hinge + Vector2(s * 0.22, -0.18), hinge + Vector2(s * 0.18, -0.2)]), Color("d8dcdf"))   # open clamshell lids
				draw_line(Vector2(c.x + s * base.size.x * 0.35, base.position.y + 0.1), Vector2(c.x + s * base.size.x * 0.48, base.end.y + 0.12), Color("2a2c2e"), 0.035)   # gimbal arms
			draw_rect(Rect2(c.x - base.size.x * 0.3, base.end.y, base.size.x * 0.6, 0.03), Color("3a3e41"))   # landing pad
			FastDraw.circle(self, Vector2(base.end.x - 0.08, base.position.y + 0.1), 0.03, Color("6fe06f") if drone_docked else Color("5fc8ff"))
		"drone_recharge_pad":
			draw_rect(Rect2(x + 0.04, y + 0.03, w - 0.08, 0.1), Color("c8a878"))                       # deck
			draw_rect(Rect2(x + 0.08, y + 0.13, w - 0.16, 0.03), Color("e8eaec"))                     # pad
			var hh2 := PackedVector2Array([Vector2(c.x - 0.1, y + 0.145), Vector2(c.x - 0.04, y + 0.145), Vector2(c.x + 0.04, y + 0.145), Vector2(c.x + 0.1, y + 0.145)])
			_ml(hh2, Color("2a2c2e"), 0.01)
			for s: float in [-1.0, 1.0]:
				draw_rect(Rect2(c.x + s * w * 0.32 - 0.03, y + 0.16, 0.06, 0.02), Color("c8a040"))      # charge contacts
			FastDraw.arc(self, Vector2(c.x, y + 0.16), w * 0.38, 0, PI, 16, Color(0.4, 0.9, 1.0, 0.25 + 0.2 * sin(t * 2.0)), 0.015)
		"drone_relay":
			var top := r.end.y - 0.1
			var legs := PackedVector2Array([Vector2(c.x, y + h * 0.3), Vector2(x + 0.04, y + 0.03), Vector2(c.x, y + h * 0.3), Vector2(r.end.x - 0.04, y + 0.03)])
			_ml(legs, Color("2a2c2e"), 0.025)                                                      # tripod
			draw_line(Vector2(c.x, y + 0.03), Vector2(c.x, top), Color("8a9094"), 0.03)             # mast
			var gr := Rect2(c.x - 0.18, top - 0.3, 0.12, 0.3)
			draw_rect(gr, Color("3a3e41"))                                                          # grid antenna
			var grid := PackedVector2Array()
			for k in 5:
				grid.append_array([Vector2(gr.position.x, gr.position.y + k * 0.07), Vector2(gr.end.x, gr.position.y + k * 0.07)])
			_ml(grid, Color("8a9094"), 0.008)
			for s: float in [0.06, 0.14]:
				draw_rect(Rect2(c.x + s - 0.02, top - 0.12, 0.04, 0.16), Color("1a1a1a"))           # paddle antennas
			_sl_led(Vector2(c.x, top + 0.04), 1.0)

## a multirotor seen side-on: centre plate stack at `c`, arms of half-span `span` to motors with spinning prop
## discs of radius `pr`; legs 0 = none, 1 = short skids, 2 = curved landing gear, 3 = tall gear
func _quad_side(c: Vector2, span: float, arm: Color, plate: Color, legs: int, pr: float) -> void:
	if legs > 0:
		var lh: float = [0.0, 0.08, 0.2, 0.32][legs]
		for s: float in [-1.0, 1.0]:
			var top := c + Vector2(s * span * 0.25, -0.02)
			var ft := c + Vector2(s * span * 0.45, -lh)
			FastDraw.polyline(self, PackedVector2Array([top, top.lerp(ft, 0.5) + Vector2(s * 0.03, 0.01), ft]), Color("1a1a1a"), 0.025)
			draw_line(ft - Vector2(0.04, 0), ft + Vector2(0.04, 0), Color("1a1a1a"), 0.02)
	draw_line(c - Vector2(span, 0), c + Vector2(span, 0), arm, 0.04)                                  # arms
	draw_rect(Rect2(c.x - span * 0.28, c.y - 0.03, span * 0.56, 0.06), plate)                        # plate stack
	draw_rect(Rect2(c.x - span * 0.2, c.y + 0.03, span * 0.4, 0.04), plate.lightened(0.15))
	for s: float in [-1.0, 1.0]:
		var m := c + Vector2(s * span, 0)
		draw_rect(Rect2(m.x - 0.03, m.y, 0.06, 0.07), Color("2a2c2e"))                               # motor bell
		var blur := 0.6 + 0.4 * absf(sin(t * 40.0 + s))
		draw_line(m + Vector2(-pr, 0.08), m + Vector2(pr, 0.08), Color(0.8, 0.8, 0.8, 0.35 * blur), 0.025)   # prop disc
		draw_line(m + Vector2(-pr * 0.6 * absf(cos(t * 30.0)), 0.08), m + Vector2(pr * 0.6 * absf(cos(t * 30.0)), 0.08), Color("1a1a1a"), 0.015)

# ---------------- crew rooms ----------------
## habitation parts (rectangle `r`, y up) as cut-away rooms in a steel shell: a frame, a lit back wall and a floor
## plate, then the fittings from the reference set: two-tier bunks with a ladder; quarters with bunks, a locker and a
## desk lamp; a galley with base cabinets, a stove, a hood and shelves of pots; a med bay with a bed, an IV stand, a
## monitor and a cross-marked cabinet; a workshop bench with a vice, a tool board and a drill press. Hab modules are
## ribbed cylinders with portholes, the airlock a round hatch with a wheel, life support tanks and a fan scrubber, the
## observation dome a glazed dome, and the escape pod a capsule with a hatch and thrusters.
func _draw_room(r: Rect2, id: String) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var steel := Color("4a4e52")
	match id:
		"crew_hab_s", "crew_hab_l":
			var b := Rect2(x + 0.05, y + 0.12, w - 0.1, h - 0.24)
			var rr := b.size.y * 0.5
			draw_rect(b.grow_individual(-rr * 0.5, 0, -rr * 0.5, 0), Color("d8dcdf"))
			_dome_side(Vector2(b.position.x + rr * 0.5, b.get_center().y), rr * 0.5, rr, Color("c8ccd0"), true)
			_dome_side(Vector2(b.end.x - rr * 0.5, b.get_center().y), rr * 0.5, rr, Color("c8ccd0"), false)
			var ribs := PackedVector2Array()
			var rx := b.position.x + rr * 0.5 + 0.3
			while rx < b.end.x - rr * 0.5:
				ribs.append_array([Vector2(rx, b.position.y), Vector2(rx, b.end.y)])
				rx += 0.5
			_ml(ribs, Color("8a9094"), 0.04)
			draw_rect(Rect2(b.position.x + rr * 0.5, b.end.y - b.size.y * 0.3, b.size.x - rr, b.size.y * 0.1), Color(1, 1, 1, 0.3))
			var px := b.position.x + rr * 0.5 + 0.55
			while px < b.end.x - rr * 0.5 - 0.2:
				FastDraw.circle(self, Vector2(px, b.get_center().y + 0.05), 0.13, Color("6a7074"))           # portholes
				FastDraw.circle(self, Vector2(px, b.get_center().y + 0.05), 0.1, Color(1.0, 0.85, 0.55) if lamps_on else Color("2a3a4a"))
				px += 1.0
			for f: float in [0.2, 0.8]:
				draw_line(Vector2(x + w * f, y + 0.03), Vector2(x + w * f, b.position.y + 0.05), Color("8a9094"), 0.06)   # legs
				draw_rect(Rect2(x + w * f - 0.1, y, 0.2, 0.04), Color("5a5f63"))
			draw_rect(Rect2(b.position.x + rr * 0.5, b.position.y + 0.05, 0.5, 0.06), Color("d8a020"))   # stripe
		"crew_airlock":
			var b := Rect2(x + 0.04, y + 0.04, w - 0.08, h - 0.08)
			draw_rect(b, Color("6a7074"))
			var hz := PackedVector2Array()
			var hx := b.position.x
			while hx < b.end.x:
				hz.append_array([Vector2(hx, b.position.y), Vector2(hx + 0.08, b.position.y + 0.08)])
				hx += 0.12
			draw_rect(Rect2(b.position.x, b.position.y, b.size.x, 0.08), Color("d8a020"))
			_ml(hz, Color("1a1a1a"), 0.04)                                                       # hazard sill
			var hc := Vector2(b.get_center().x, b.get_center().y + 0.08)
			var hr := minf(b.size.x, b.size.y) * 0.38
			FastDraw.circle(self, hc, hr + 0.05, Color("3a3e41"))
			FastDraw.circle(self, hc, hr, Color("8a9094"))                                                 # hatch
			FastDraw.arc(self, hc, hr * 0.85, 0, TAU, 24, Color("5a5f63"), 0.03)
			FastDraw.circle(self, hc + Vector2(0, hr * 0.45), hr * 0.22, Color("2a3a4a"))                  # hatch window
			FastDraw.arc(self, hc, hr * 0.32, 0, TAU, 16, Color("c8281e"), 0.035)                         # wheel
			var sp := PackedVector2Array()
			for k in 4:
				var dv := Vector2.from_angle(k * PI * 0.5 + 0.4)
				sp.append_array([hc, hc + dv * hr * 0.32])
			_ml(sp, Color("c8281e"), 0.025)
			FastDraw.circle(self, Vector2(b.end.x - 0.1, b.end.y - 0.1), 0.035, Color(0.3, 1.0, 0.35) if int(t) % 2 == 0 else Color(1.0, 0.3, 0.2))
		"crew_observation_dome":
			draw_rect(Rect2(x + 0.05, y + 0.04, w - 0.1, h * 0.35), steel)                       # drum base
			draw_rect(Rect2(x + 0.05, y + 0.04 + h * 0.33, w - 0.1, 0.04), Color("8a9094"))
			var dc := Vector2(r.get_center().x, y + 0.04 + h * 0.37)
			var dw := (w - 0.2) * 0.5
			_dome(dc, dw, h * 0.58, Color(0.55, 0.75, 0.85, 0.55), false)                      # glazing
			var H := h * 0.58
			for k in range(1, 6):
				var a := PI * k / 6.0
				var mer := PackedVector2Array()
				for q in 9:
					var ph := PI * 0.5 * q / 8.0
					mer.append(dc + Vector2(cos(a) * dw * cos(ph), H * sin(ph)))
				FastDraw.polyline(self, mer, Color("3a3e41"), 0.025)                                        # glazing bars
			draw_line(dc + Vector2(-dw * 0.87, H * 0.5), dc + Vector2(dw * 0.87, H * 0.5), Color("3a3e41"), 0.025)
			var rim := PackedVector2Array()
			for q in 17:
				var a3 := PI * q / 16.0
				rim.append(dc + Vector2(cos(a3) * dw, sin(a3) * H))
			FastDraw.polyline(self, rim, Color("3a3e41"), 0.04)
			draw_line(dc + Vector2(-0.05, 0.02), dc + Vector2(0.18, 0.22), Color("2a2c2e"), 0.07)  # telescope inside
		"crew_escape_pod":
			var c := Vector2(r.get_center().x, y + h * 0.45)
			var pts := PackedVector2Array([Vector2(c.x - w * 0.4, y + 0.08), Vector2(c.x + w * 0.4, y + 0.08), Vector2(c.x + w * 0.22, r.end.y - 0.12), Vector2(c.x - w * 0.22, r.end.y - 0.12)])
			_poly(pts, Color("e8eaec"))                                             # capsule cone
			draw_line(pts[3], pts[2], Color("8a9094"), 0.06)
			draw_rect(Rect2(c.x - w * 0.42, y + 0.03, w * 0.84, 0.06), Color("3a2a20"))           # heat shield
			FastDraw.circle(self, Vector2(c.x, c.y + 0.05), 0.12, Color("6a7074"))
			FastDraw.circle(self, Vector2(c.x, c.y + 0.05), 0.09, Color("2a3a4a"))                          # hatch window
			draw_rect(Rect2(c.x - w * 0.3, c.y - 0.2, w * 0.6, 0.04), Color("e07020"))             # stripe
			for s: float in [-1.0, 1.0]:
				draw_rect(Rect2(c.x + s * w * 0.3 - 0.03, c.y + 0.15, 0.06, 0.06), Color("3a3e41"))   # thrusters
		"crew_life_support_s", "crew_life_support_l":
			_room_shell(r)
			var fl := y + 0.1
			var n := 2 if id.ends_with("_s") else 3
			for k in n:
				var tx := x + 0.15 + k * 0.28
				draw_rect(Rect2(tx, fl, 0.2, h * 0.55), Color("3a6aa8") if k % 2 == 0 else Color("e8eaec"))   # gas tanks
				_dome(Vector2(tx + 0.1, fl + h * 0.55), 0.1, 0.06, Color("3a6aa8") if k % 2 == 0 else Color("e8eaec"), false)
				draw_rect(Rect2(tx + 0.07, fl + h * 0.55 + 0.05, 0.06, 0.05), Color("8a9094"))
			var sc := Rect2(r.end.x - w * 0.42, fl, w * 0.34, h * 0.6)
			draw_rect(sc, Color("8a9094"))                                                       # scrubber unit
			var fc := Vector2(sc.get_center().x, sc.end.y - sc.size.y * 0.32)
			FastDraw.circle(self, fc, sc.size.x * 0.32, Color("2a2c2e"))
			for k in 3:
				var dv := Vector2.from_angle(t * 6.0 + k * TAU / 3.0)
				draw_line(fc, fc + dv * sc.size.x * 0.28, Color("8a9094"), 0.04)                  # fan
			draw_rect(Rect2(sc.position.x + 0.05, sc.position.y + 0.05, sc.size.x - 0.1, 0.08), Color("1e3a1e"))
			draw_rect(Rect2(sc.position.x + 0.06, sc.position.y + 0.06, (sc.size.x - 0.12) * 0.7, 0.06), Color("6fe06f"))   # O2 readout
			draw_line(Vector2(x + 0.25, fl + h * 0.7), Vector2(sc.position.x, fl + h * 0.5), Color("c8ccd0"), 0.03)   # pipe
		_:
			_room_shell(r)
			var fl := y + 0.1
			match id:
				"crew_bunk":
					for k in 2:
						var by := fl + 0.05 + k * h * 0.4
						draw_rect(Rect2(x + 0.12, by, w - 0.3, 0.06), Color("5a3a22"))           # frame
						draw_rect(Rect2(x + 0.14, by + 0.06, w - 0.34, 0.06), Color("3a5a8a"))   # mattress
						draw_rect(Rect2(x + 0.14, by + 0.06, 0.16, 0.08), Color("e8e8e2"))       # pillow
					draw_line(Vector2(r.end.x - 0.15, fl), Vector2(r.end.x - 0.15, fl + h * 0.6), Color("5a3a22"), 0.03)   # ladder
					for k in 4:
						var ly := fl + 0.08 + k * 0.1
						draw_line(Vector2(r.end.x - 0.15, ly), Vector2(r.end.x - 0.08, ly), Color("5a3a22"), 0.02)
				"crew_crew_quarters":
					for k in 2:
						var by := fl + 0.05 + k * h * 0.4
						draw_rect(Rect2(x + 0.12, by, w * 0.45, 0.06), Color("3a3e41"))
						draw_rect(Rect2(x + 0.14, by + 0.06, w * 0.45 - 0.04, 0.07), Color("6a5a3a"))
					var lk := Rect2(x + w * 0.62, fl, w * 0.14, h * 0.7)
					draw_rect(lk, Color("5a6a5a"))                                               # locker
					draw_line(Vector2(lk.get_center().x, lk.position.y + 0.04), Vector2(lk.get_center().x, lk.end.y - 0.04), Color("3a4a3a"), 0.01)
					draw_rect(Rect2(r.end.x - w * 0.2, fl + h * 0.3, w * 0.16, 0.04), Color("5a3a22"))   # desk
					draw_line(Vector2(r.end.x - w * 0.08, fl + h * 0.34), Vector2(r.end.x - w * 0.1, fl + h * 0.5), Color("2a2c2e"), 0.015)   # lamp
					FastDraw.circle(self, Vector2(r.end.x - w * 0.1, fl + h * 0.5), 0.04, Color(1.0, 0.85, 0.5))
				"crew_galley":
					draw_rect(Rect2(x + 0.1, fl, w - 0.2, h * 0.32), Color("b8bdc1"))            # base cabinets
					var dl := PackedVector2Array()
					for k in range(1, 4):
						var dx := x + 0.1 + (w - 0.2) * k / 4.0
						dl.append_array([Vector2(dx, fl + 0.02), Vector2(dx, fl + h * 0.3)])
					_ml(dl, Color("6a7074"), 0.01)
					draw_rect(Rect2(x + 0.08, fl + h * 0.32, w - 0.16, 0.04), Color("d8dcdf"))   # worktop
					draw_rect(Rect2(x + 0.2, fl + h * 0.36, 0.25, 0.03), Color("1a1a1a"))         # stove
					FastDraw.circle(self, Vector2(x + 0.32, fl + h * 0.4 + 0.05), 0.06, Color("6a7074"))   # pot
					_poly(PackedVector2Array([Vector2(x + 0.14, r.end.y - 0.2), Vector2(x + 0.52, r.end.y - 0.2), Vector2(x + 0.44, r.end.y - 0.32), Vector2(x + 0.22, r.end.y - 0.32)]), Color("a8adb1"))   # hood
					draw_rect(Rect2(r.end.x - w * 0.45, r.end.y - 0.32, w * 0.35, 0.03), Color("8a9094"))   # shelf
					for k in 3:
						draw_rect(Rect2(r.end.x - w * 0.43 + k * 0.1, r.end.y - 0.29, 0.07, 0.06), Color("c8ccd0"))
				"crew_med_bay":
					draw_rect(Rect2(x + 0.15, fl + 0.18, w * 0.45, 0.06), Color("e8eaec"))       # bed
					draw_rect(Rect2(x + 0.15, fl + 0.24, w * 0.45, 0.05), Color("8ab0d0"))
					draw_line(Vector2(x + 0.2, fl), Vector2(x + 0.2, fl + 0.18), Color("8a9094"), 0.02)
					draw_line(Vector2(x + 0.15 + w * 0.42, fl), Vector2(x + 0.15 + w * 0.42, fl + 0.18), Color("8a9094"), 0.02)
					var iv := x + 0.15 + w * 0.5
					draw_line(Vector2(iv, fl), Vector2(iv, fl + h * 0.65), Color("c8ccd0"), 0.015)   # IV stand
					draw_rect(Rect2(iv - 0.04, fl + h * 0.55, 0.08, 0.1), Color(0.7, 0.85, 1.0, 0.7))
					var mon := Rect2(r.end.x - w * 0.32, fl + h * 0.35, w * 0.18, h * 0.2)
					draw_rect(mon, Color("1a1a1a"))
					var ecg := PackedVector2Array()
					for k in 10:
						var f := k / 9.0
						var spike := 0.06 if fmod(f * 3.0 + t, 1.0) < 0.1 else 0.0
						ecg.append(Vector2(mon.position.x + 0.02 + f * (mon.size.x - 0.04), mon.get_center().y + spike))
					FastDraw.polyline(self, ecg, Color("6fe06f"), 0.01)
					var cab := Rect2(r.end.x - w * 0.3, fl, w * 0.2, h * 0.28)
					draw_rect(cab, Color("e8eaec"))
					draw_rect(Rect2(cab.get_center().x - 0.04, cab.get_center().y - 0.012, 0.08, 0.025), Color("c8281e"))   # cross
					draw_rect(Rect2(cab.get_center().x - 0.012, cab.get_center().y - 0.04, 0.025, 0.08), Color("c8281e"))
				_:
					# workshop: bench with a vice, a tool board and a drill press
					draw_rect(Rect2(x + 0.1, fl + h * 0.28, w * 0.55, 0.06), Color("6a4e30"))    # bench top
					for f: float in [0.03, 0.5]:
						draw_line(Vector2(x + 0.12 + w * f, fl), Vector2(x + 0.12 + w * f, fl + h * 0.28), Color("3a3e41"), 0.04)
					draw_rect(Rect2(x + 0.15, fl + h * 0.34, 0.12, 0.08), Color("3a5a8a"))      # vice
					var board := Rect2(x + 0.12, fl + h * 0.48, w * 0.5, h * 0.28)
					draw_rect(board, Color("8a7a5a"))                                            # pegboard
					var tools := PackedVector2Array()
					for k in 5:
						var tx := board.position.x + 0.06 + k * (board.size.x - 0.1) / 4.0
						tools.append_array([Vector2(tx, board.end.y - 0.04), Vector2(tx, board.position.y + 0.06)])
					_ml(tools, Color("c8281e"), 0.025)
					var dp := r.end.x - w * 0.22
					draw_rect(Rect2(dp - 0.08, fl, 0.16, 0.04), Color("3a3e41"))                 # drill press
					draw_line(Vector2(dp, fl), Vector2(dp, fl + h * 0.7), Color("3a3e41"), 0.05)
					draw_rect(Rect2(dp - 0.12, fl + h * 0.5, 0.18, 0.14), Color("2a6a3a"))
					draw_line(Vector2(dp - 0.06, fl + h * 0.5), Vector2(dp - 0.06, fl + h * 0.4), Color("c8ccd0"), 0.02)

## a room's steel shell: outer frame, a lit back wall with panel seams, a floor plate and a ceiling lamp
func _room_shell(r: Rect2) -> void:
	draw_rect(r.grow(-0.03), Color("3a3e41"))
	var wall := Rect2(r.position.x + 0.07, r.position.y + 0.1, r.size.x - 0.14, r.size.y - 0.17)
	draw_rect(wall, Color("7a7468"))
	var seams := PackedVector2Array()
	var sx := wall.position.x + 0.5
	while sx < wall.end.x:
		seams.append_array([Vector2(sx, wall.position.y), Vector2(sx, wall.end.y)])
		sx += 0.5
	_ml(seams, Color(0, 0, 0, 0.18), 0.01)
	draw_rect(Rect2(wall.position.x, wall.position.y, wall.size.x, wall.size.y * 0.25), Color(0, 0, 0, 0.12))
	draw_rect(Rect2(r.position.x + 0.05, r.position.y + 0.05, r.size.x - 0.1, 0.05), Color("5a5f63"))   # floor plate
	var lc := Vector2(r.get_center().x, wall.end.y - 0.02)
	draw_rect(Rect2(lc.x - 0.12, lc.y - 0.02, 0.24, 0.03), Color(1.0, 0.92, 0.75))                   # ceiling lamp
	_poly(PackedVector2Array([lc + Vector2(-0.12, -0.02), lc + Vector2(0.12, -0.02), lc + Vector2(0.4, -r.size.y * 0.6), lc + Vector2(-0.4, -r.size.y * 0.6)]), Color(1.0, 0.9, 0.7, 0.07))

## half an end cap (a semi-ellipse of half-width `a`, half-height `b`) to the left or right of `c`
func _dome_side(c: Vector2, a: float, b: float, col: Color, left: bool) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var ang := PI * 0.5 + PI * i / 12.0
		var v := Vector2(cos(ang) * a, sin(ang) * b)
		pts.append(c + (v if left else Vector2(-v.x, v.y)))
	_poly(pts, col)

# ---------------- belts, pipes, extractors, bench and labs ----------------
## conveyors, pipework, inserter arms, extractors, the workbench and research labs (rectangle `r`, y up), after the
## industry reference set. Belts are a rubber belt over end rollers on a railed frame (material-coloured: rusty scrap,
## painted steel, bright alloy) with cleats that move; the incline climbs on legs, the bucket lift is a cased elevator
## with buckets rising past a window, the splitter a diverter box with a flapping gate. Pipes are flanged runs, elbows
## and tees; valves gate valves with a handwheel; inline pumps a pump body under a motor. Extractors are a pumpjack
## with a nodding horsehead, a volute water pump, a triplex brine pump on a skid and an air compressor with a receiver.
func _draw_industry(r: Rect2, id: String, p: Dictionary) -> bool:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	var mat := id.get_slice("_", id.get_slice_count("_") - 1)
	var mc := Color("7a4a2a") if mat == "scrap" else (Color("5a6068") if mat == "steel" else Color("c3c8cc"))
	var run := fmod(t * 0.6, 1.0)
	if id.begins_with("conveyor_straight") or id.begins_with("conveyor_corner"):
		var ty := y + h * 0.55
		var rr := 0.08
		var x0 := x + 0.1
		var x1 := r.end.x - (0.1 if id.begins_with("conveyor_straight") else 0.25)
		var legs := PackedVector2Array([Vector2(x0 + 0.05, y + 0.02), Vector2(x0 + 0.05, ty - rr), Vector2(x1 - 0.05, y + 0.02), Vector2(x1 - 0.05, ty - rr)])
		_ml(legs, mc.darkened(0.3), 0.04)
		draw_line(Vector2(x0, ty), Vector2(x1, ty), Color("1a1a1a"), rr * 2.0)                       # belt
		for e: float in [x0, x1]:
			FastDraw.circle(self, Vector2(e, ty), rr, Color("1a1a1a"))
			FastDraw.circle(self, Vector2(e, ty), rr * 0.6, Color("8a9094"))                                   # rollers
			draw_line(Vector2(e, ty), Vector2(e, ty) + Vector2.from_angle(-t * 6.0) * rr * 0.55, Color("3a3e41"), 0.015)
		var cleats := PackedVector2Array()
		var span := x1 - x0
		for k in int(span / 0.12) + 1:
			var cx := x0 + fmod(k * 0.12 + run * 0.12, span)
			cleats.append_array([Vector2(cx, ty + rr), Vector2(cx, ty + rr + 0.025)])
		_ml(cleats, Color("3a3a3a"), 0.02)
		draw_line(Vector2(x0 - 0.02, ty + rr + 0.04), Vector2(x1 + 0.02, ty + rr + 0.04), mc, 0.03)   # side rail
		if id.begins_with("conveyor_corner"):
			var ch := PackedVector2Array([Vector2(x1 + 0.05, ty + 0.12), Vector2(r.end.x - 0.03, ty + 0.12), Vector2(r.end.x - 0.03, y + 0.06), Vector2(x1 + 0.1, y + 0.06)])
			_poly(ch, mc)                                                                # transfer chute
			draw_line(ch[0], ch[3], mc.darkened(0.3), 0.02)
		return true
	if id.begins_with("conveyor_incline"):
		var a := Vector2(x + 0.12, y + 0.2)
		var b := Vector2(r.end.x - 0.12, r.end.y - 0.12)
		_ml(PackedVector2Array([a + Vector2(0.05, -0.02), Vector2(a.x + 0.05, y + 0.02), a.lerp(b, 0.5) + Vector2(0, -0.05), Vector2(a.lerp(b, 0.5).x, y + 0.02),
			b + Vector2(-0.05, -0.05), Vector2(b.x - 0.05, y + 0.02)]), mc.darkened(0.3), 0.04)          # legs
		draw_line(a, b, Color("1a1a1a"), 0.14)
		var dirv := (b - a).normalized()
		var nv := dirv.orthogonal()
		var L := a.distance_to(b)
		var cleats := PackedVector2Array()
		for k in int(L / 0.14) + 1:
			var q := a + dirv * fmod(k * 0.14 + run * 0.14, L)
			cleats.append_array([q - nv * 0.07, q - nv * 0.12])
		_ml(cleats, Color("3a3a3a"), 0.025)
		draw_line(a - nv * 0.1, b - nv * 0.1, mc, 0.03)                                               # rail
		for e: Vector2 in [a, b]:
			FastDraw.circle(self, e, 0.07, Color("8a9094"))
		return true
	if id.begins_with("conveyor_lift"):
		var cs := Rect2(c.x - w * 0.3, y + 0.15, w * 0.6, h - 0.35)
		draw_rect(cs, mc)                                                                                 # casing
		var win := Rect2(cs.position.x + 0.05, cs.position.y + 0.2, cs.size.x - 0.1, cs.size.y - 0.4)
		draw_rect(win, Color("1a1c1e"))
		var bk := PackedVector2Array()
		for k in int(win.size.y / 0.14) + 1:
			var by := win.position.y + fmod(k * 0.14 + run * 0.14, win.size.y)
			bk.append_array([Vector2(win.position.x + 0.03, by), Vector2(win.end.x - 0.03, by)])
		_ml(bk, Color("d8a020"), 0.05)                                                                    # buckets rising
		draw_rect(Rect2(cs.position.x - 0.04, cs.end.y, cs.size.x + 0.08, 0.14), mc.darkened(0.15))      # head
		FastDraw.circle(self, Vector2(c.x, cs.end.y + 0.07), 0.05, Color("3a3e41"))
		_poly(PackedVector2Array([Vector2(cs.end.x, cs.end.y + 0.08), Vector2(r.end.x - 0.02, cs.end.y - 0.04), Vector2(r.end.x - 0.02, cs.end.y - 0.12), Vector2(cs.end.x, cs.end.y)]), mc.darkened(0.1))   # spout
		draw_rect(Rect2(cs.position.x - 0.04, y + 0.03, cs.size.x + 0.08, 0.14), mc.darkened(0.15))     # boot
		return true
	if id.begins_with("conveyor_splitter"):
		var b := Rect2(x + 0.06, y + h * 0.3, w - 0.12, h * 0.45)
		draw_rect(b, mc)
		draw_rect(Rect2(c.x - 0.08, b.end.y, 0.16, 0.1), mc.darkened(0.2))                               # inlet
		var flap := sin(t * 2.0) * 0.5
		draw_line(Vector2(c.x, b.end.y - 0.05), Vector2(c.x, b.end.y - 0.05) + Vector2.from_angle(-PI * 0.5 + flap) * b.size.y * 0.7, Color("d8a020"), 0.03)   # diverter gate
		for s: float in [-1.0, 1.0]:
			_poly(PackedVector2Array([Vector2(c.x + s * 0.02, b.position.y), Vector2(c.x + s * (b.size.x * 0.5 - 0.02), b.position.y), Vector2(c.x + s * b.size.x * 0.4, y + 0.04), Vector2(c.x + s * 0.08, y + 0.04)]), mc.darkened(0.25))   # outlets
		return true
	if id.begins_with("inserter"):
		draw_rect(Rect2(c.x - 0.14, y + 0.03, 0.28, 0.07), Color("2a2c2e"))                               # base
		var sh := Vector2(c.x, y + 0.14)
		var sw := sin(t * 1.5) * 0.6
		var el := sh + Vector2.from_angle(PI * 0.5 + sw * 0.5) * h * 0.4
		var wr := el + Vector2.from_angle(-0.2 - sw) * w * 0.35
		var arm := Color("e07020") if mat != "scrap" else Color("8a5a2a")
		FastDraw.circle(self, sh, 0.07, arm.darkened(0.2))
		draw_line(sh, el, arm, 0.07)
		draw_line(el, wr, arm, 0.05)
		FastDraw.circle(self, el, 0.045, Color("2a2c2e"))
		draw_line(wr, wr + Vector2(0.03, -0.06), Color("5a5f63"), 0.02)                                  # gripper
		draw_line(wr, wr + Vector2(-0.03, -0.06), Color("5a5f63"), 0.02)
		return true
	if id.begins_with("pipe_"):
		var pc := Color("5a6068") if mat == "steel" else Color("c3c8cc")
		var pr := 0.07
		if id.begins_with("pipe_straight"):
			draw_line(Vector2(x, c.y), Vector2(r.end.x, c.y), pc, pr * 2.0)
			draw_line(Vector2(x, c.y + pr * 0.5), Vector2(r.end.x, c.y + pr * 0.5), Color(1, 1, 1, 0.25), 0.01)
			for fx: float in [x + 0.03, r.end.x - 0.03]:
				_flange(Vector2(fx, c.y), pr, pc, true)
		elif id.begins_with("pipe_corner"):
			var pts := PackedVector2Array()
			for k in 9:
				var a := PI * 0.5 * k / 8.0
				pts.append(Vector2(x, y) + Vector2(cos(a), sin(a)) * w * 0.5)
			draw_line(Vector2(x, c.y), Vector2(x + 0.03, c.y), pc, pr * 2.0)
			FastDraw.polyline(self, pts, pc, pr * 2.0)
			_flange(Vector2(x + 0.03, c.y), pr, pc, true)
			_flange(Vector2(c.x, y + 0.03), pr, pc, false)
		elif id.begins_with("pipe_junction"):
			draw_line(Vector2(x, c.y), Vector2(r.end.x, c.y), pc, pr * 2.0)
			draw_line(Vector2(c.x, c.y), Vector2(c.x, y), pc, pr * 2.0)
			FastDraw.circle(self, c, pr * 1.3, pc.darkened(0.1))
			_flange(Vector2(x + 0.03, c.y), pr, pc, true)
			_flange(Vector2(r.end.x - 0.03, c.y), pr, pc, true)
			_flange(Vector2(c.x, y + 0.03), pr, pc, false)
		elif id.begins_with("pipe_valve"):
			draw_line(Vector2(x, y + 0.15), Vector2(r.end.x, y + 0.15), pc, pr * 2.0)
			draw_rect(Rect2(c.x - 0.09, y + 0.07, 0.18, 0.16), pc.darkened(0.15))                            # valve body
			draw_rect(Rect2(c.x - 0.05, y + 0.23, 0.1, 0.1), pc.darkened(0.05))                              # bonnet
			draw_line(Vector2(c.x, y + 0.33), Vector2(c.x, y + 0.4), Color("b8bcc0"), 0.02)                   # stem
			var hw := Color("c8281e") if mat == "steel" else Color("2f5fc0")
			draw_line(Vector2(c.x - 0.12, y + 0.41), Vector2(c.x + 0.12, y + 0.41), hw, 0.04)                # handwheel
			FastDraw.circle(self, Vector2(c.x, y + 0.41), 0.025, hw.darkened(0.2))
			for fx: float in [c.x - 0.1, c.x + 0.1]:
				_flange(Vector2(fx, y + 0.15), pr, pc, true)
		else:
			# inline pump: pump body on the pipe with a motor stood on top
			draw_line(Vector2(x, y + 0.12), Vector2(r.end.x, y + 0.12), pc, pr * 2.0)
			draw_rect(Rect2(c.x - 0.1, y + 0.04, 0.2, 0.16), Color("3a5a8a") if mat == "steel" else Color("8a9094"))   # pump body
			draw_rect(Rect2(c.x - 0.07, y + 0.2, 0.14, 0.2), Color("1e1f21"))                                 # motor
			var fins := PackedVector2Array()
			for k in 4:
				var fy := y + 0.23 + k * 0.04
				fins.append_array([Vector2(c.x - 0.08, fy), Vector2(c.x + 0.08, fy)])
			_ml(fins, Color("3a3c40"), 0.012)
			draw_rect(Rect2(c.x + 0.07, y + 0.3, 0.04, 0.05), Color("2a2c2e"))
		return true
	match id:
		"pumpjack":
			var pumping: bool = p.get("pumping", "") != ""
			var ang := sin(t * 1.6) * 0.25 if pumping else 0.0
			var post := Vector2(c.x - 0.05, y + h * 0.62)
			_ml(PackedVector2Array([Vector2(post.x - 0.2, y + 0.04), post, Vector2(post.x + 0.18, y + 0.04), post]), Color("3a3e41"), 0.05)   # samson post
			draw_rect(Rect2(x + 0.04, y + 0.02, w - 0.08, 0.05), Color("5a5f63"))                            # skid
			var dirv := Vector2.from_angle(ang)
			var head := post + dirv * w * 0.42
			var tail := post - dirv * w * 0.35
			draw_line(tail, head, Color("2a2c2e"), 0.07)                                                     # walking beam
			_poly(PackedVector2Array([head + dirv.orthogonal() * 0.14, head + dirv * 0.08 + dirv.orthogonal() * 0.06, head + dirv * 0.08 - dirv.orthogonal() * 0.12, head - dirv.orthogonal() * 0.12]), Color("c8a020"))   # horsehead
			draw_line(head + dirv * 0.08, Vector2(head.x + 0.08, y + 0.04), Color("8a9094"), 0.015)           # polished rod
			var crank := Vector2(tail.x + 0.02, y + 0.2)
			draw_line(tail, crank + Vector2.from_angle(t * 1.6 if pumping else 0.0) * 0.12, Color("3a3e41"), 0.03)   # pitman
			FastDraw.circle(self, crank, 0.12, Color("c8281e"))                                                       # counterweight
			FastDraw.circle(self, crank, 0.03, Color("2a2c2e"))
			draw_rect(Rect2(x + 0.04, y + 0.07, 0.14, 0.12), Color("3a6a3a"))                                 # motor
			FastDraw.circle(self, post, 0.035, Color("8a9094"))
		"water_pump":
			draw_rect(Rect2(x + 0.04, y + 0.02, w - 0.08, 0.06), Color("3a3e41"))                            # base
			var vc := Vector2(c.x - 0.08, y + 0.3)
			FastDraw.circle(self, vc, 0.2, Color("8a9094"))                                                            # volute
			FastDraw.circle(self, vc, 0.12, Color("6a7074"))
			for k in 6:
				draw_line(vc, vc + Vector2.from_angle(k * TAU / 6.0 + (t * 8.0 if p.get("pumping", "") != "" else 0.0)) * 0.1, Color("3a3e41"), 0.02)   # impeller
			draw_rect(Rect2(vc.x - 0.05, vc.y + 0.18, 0.1, 0.25), Color("8a9094"))                             # discharge
			_flange(Vector2(vc.x, vc.y + 0.42), 0.05, Color("8a9094"), false)
			draw_rect(Rect2(vc.x + 0.18, vc.y - 0.1, 0.26, 0.2), Color("2f5fc0"))                             # motor
			draw_line(vc, Vector2(vc.x + 0.18, vc.y), Color("b8bcc0"), 0.03)
		"brine_pump":
			draw_rect(Rect2(x + 0.04, y + 0.02, w - 0.08, 0.07), Color("2a2c2e"))                            # skid
			var pb := Rect2(x + 0.1, y + 0.09, w * 0.45, h * 0.35)
			draw_rect(pb, Color("c8281e"))                                                                   # triplex pump
			for k in 3:
				var px := pb.position.x + 0.06 + k * (pb.size.x - 0.12) / 2.0
				var stroke := sin(t * 3.0 + k * 2.1) * 0.03 if p.get("pumping", "") != "" else 0.0
				draw_rect(Rect2(px - 0.03, pb.end.y, 0.06, 0.1 + stroke), Color("8a9094"))                     # plungers
			draw_rect(Rect2(pb.end.x + 0.04, y + 0.12, w * 0.3, h * 0.25), Color("2f5fc0"))                   # motor
			draw_line(Vector2(pb.position.x, pb.end.y + 0.14), Vector2(pb.position.x, r.end.y - 0.08), Color("b8bcc0"), 0.06)   # riser
		"atmo_compressor":
			var b := Rect2(x + 0.06, y + 0.04, w - 0.12, h * 0.6)
			draw_rect(b, Color("3a8a4a"))                                                                    # cabinet
			draw_rect(Rect2(b.position.x, b.end.y - 0.04, b.size.x, 0.04), Color("4a9a5a"))
			var gc := Vector2(b.position.x + b.size.x * 0.32, b.get_center().y)
			FastDraw.circle(self, gc, b.size.y * 0.3, Color("1a1a1a"))                                                   # fan grille
			for k in 4:
				draw_line(gc, gc + Vector2.from_angle(t * 5.0 + k * PI * 0.5) * b.size.y * 0.26, Color("5a5f63"), 0.03)
			FastDraw.arc(self, gc, b.size.y * 0.3, 0, TAU, 20, Color("2a2c2e"), 0.02)
			draw_rect(Rect2(b.end.x - b.size.x * 0.3, b.position.y + 0.06, b.size.x * 0.22, b.size.y * 0.3), Color("1e3a1e"))   # panel
			_sl_led(Vector2(b.end.x - b.size.x * 0.2, b.position.y + b.size.y * 0.5), 1.0)
			var tk := Rect2(x + 0.12, b.end.y, w * 0.5, h * 0.22)
			draw_rect(tk, Color("c8ccd0"))                                                                   # air receiver
			FastDraw.circle(self, Vector2(tk.end.x, tk.get_center().y), tk.size.y * 0.5, Color("c8ccd0"))
			FastDraw.circle(self, Vector2(tk.position.x + 0.1, tk.end.y + 0.04), 0.04, Color("e8e8e2"))                  # gauge
		"workbench_mk1", "research_lab_mk1", "research_lab_mk2", "research_lab_mk3":
			_draw_container_room(r, id)
		_:
			return false
	return true

## a pipe flange at `at` across a pipe of radius `pr` (`horiz` = the pipe runs horizontally), with bolt heads
func _flange(at: Vector2, pr: float, col: Color, horiz: bool) -> void:
	if horiz:
		draw_rect(Rect2(at.x - 0.02, at.y - pr * 1.5, 0.04, pr * 3.0), col.darkened(0.2))
		FastDraw.circle(self, at + Vector2(0, pr * 1.2), 0.012, Color("2a2c2e"))
		FastDraw.circle(self, at - Vector2(0, pr * 1.2), 0.012, Color("2a2c2e"))
	else:
		draw_rect(Rect2(at.x - pr * 1.5, at.y - 0.02, pr * 3.0, 0.04), col.darkened(0.2))
		FastDraw.circle(self, at + Vector2(pr * 1.2, 0), 0.012, Color("2a2c2e"))
		FastDraw.circle(self, at - Vector2(pr * 1.2, 0), 0.012, Color("2a2c2e"))

# ---------------- tools and joints ----------------
const TJ_DRAWN := ["hinge", "rotator", "piston", "hydraulic_cylinder", "suspension_strut", "spring", "rope", "chain", "docking_clamp",
	"decoupler", "drill", "excavator_boom", "excavator_bucket", "digging_beam", "bucket_wheel", "mining_laser", "tunnel_boring_head",
	"winch", "crane", "magnet", "bridge", "ramp", "anchor", "outrigger", "repair", "tractor_beam"]

## tools and joints (rectangle `r`, y up), after the tool and joint reference sets; long parts are drawn along their
## long side so they read right whichever way they are placed. Joints: hinge leaves on a knuckle and pin, a slewing
## ring or a motorised rotator, an electric linear actuator, a hydraulic ram with clevis eyes and hose ports, a coilover
## strut, coil springs by rate, rope hanks and a cable drum, chain, clamp jaws on a rail, and bolted or charge-banded
## decouplers. Tools: a drill motor with a spinning bit, a yellow excavator boom with its ram, a toothed bucket, a
## trencher chain beam, a bucket wheel, a laser emitter, a tunnel-boring cutterhead, a cable winch, a lattice crane boom
## and hook block, a lifting magnet, a truss bridge, a ribbed ramp, a screw anchor, an outrigger jack, a welder rig and
## a tractor-beam projector.
func _draw_tj(r: Rect2, d: Dictionary, id: String, p: Dictionary) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	var mat := id.get_slice("_", id.get_slice_count("_") - 1)
	var mc := Color("7a4a2a") if mat == "scrap" else (Color("5a6068") if mat == "steel" else (Color("c3c8cc") if mat == "alloy" else (Color("2a2c30") if mat == "composite" else Color("e4e8ec"))))
	var vert := h > w
	var a := Vector2(c.x, y + 0.08) if vert else Vector2(x + 0.08, c.y)
	var b := Vector2(c.x, r.end.y - 0.08) if vert else Vector2(r.end.x - 0.08, c.y)
	var hw := (w if vert else h) * 0.5
	var ax := (b - a).normalized()
	var nv := ax.orthogonal()
	var L := a.distance_to(b)
	var yel := Color("d8a020")
	match d.sub:
		"hinge":
			var s := minf(w, h)
			var leaf := Color("c8ccd0") if mat != "composite" else Color("1e1f21")
			draw_rect(Rect2(c.x - s * 0.42, c.y - s * 0.3, s * 0.36, s * 0.6), leaf)                    # leaves
			draw_rect(Rect2(c.x + s * 0.06, c.y - s * 0.3, s * 0.36, s * 0.6), leaf.darkened(0.15))
			draw_rect(Rect2(c.x - s * 0.08, c.y - s * 0.36, s * 0.16, s * 0.72), leaf.darkened(0.3))   # knuckle
			draw_line(Vector2(c.x, c.y - s * 0.4), Vector2(c.x, c.y + s * 0.4), Color("8a9094"), s * 0.04)   # pin
			var sc := PackedVector2Array()
			for q: Vector2 in [Vector2(-0.3, 0.18), Vector2(-0.3, -0.18), Vector2(0.24, 0.18), Vector2(0.24, -0.18)]:
				var sp := c + q * s
				sc.append_array([sp - Vector2(s * 0.03, 0), sp + Vector2(s * 0.03, 0)])
			_ml(sc, Color("3a3e41"), s * 0.05)
			FastDraw.circle(self, c, s * 0.06, Color("c8a040") if p.get("on", false) else Color("6a6a6a"))
		"rotator":
			if id.begins_with("rotator_l"):
				var ry := c.y
				draw_rect(Rect2(x + 0.04, ry - 0.12, w - 0.08, 0.08), mc)                                   # lower ring
				draw_rect(Rect2(x + 0.08, ry + 0.04, w - 0.16, 0.08), mc.lightened(0.15))                   # upper ring
				var balls := PackedVector2Array()
				var bx := x + 0.1
				while bx < r.end.x - 0.08:
					balls.append_array([Vector2(bx - 0.015, ry), Vector2(bx + 0.015, ry)])
					bx += 0.06
				_ml(balls, Color("e8eaec"), 0.06)                                                         # bearing balls
				var bolts := PackedVector2Array()
				bx = x + 0.12
				while bx < r.end.x - 0.1:
					bolts.append_array([Vector2(bx, ry + 0.12), Vector2(bx, ry + 0.15), Vector2(bx, ry - 0.12), Vector2(bx, ry - 0.15)])
					bx += 0.25
				_ml(bolts, Color("2a2c2e"), 0.025)
			else:
				var s := minf(w, h)
				var dc := Vector2(x + s * 0.5, c.y)
				FastDraw.circle(self, dc, s * 0.4, mc)                                                                # slew disc
				var bc := PackedVector2Array()
				for k in 8:
					var bp := dc + Vector2.from_angle(k * TAU / 8.0 + t * (1.0 if p.get("on", false) else 0.0)) * s * 0.3
					bc.append_array([bp - Vector2(s * 0.025, 0), bp + Vector2(s * 0.025, 0)])
				_ml(bc, Color("2a2c2e"), s * 0.05)
				FastDraw.circle(self, dc, s * 0.14, mc.darkened(0.3))
				if w > h:
					draw_rect(Rect2(dc.x + s * 0.35, c.y - s * 0.18, w - s * 0.9, s * 0.36), Color("2a2c2e"))   # drive motor
				FastDraw.circle(self, dc, s * 0.05, Color("c8a040") if p.get("on", false) else Color("6a6a6a"))
		"piston":
			var body := Color("b8bdc1") if mat != "composite" else Color("2a2c30")
			_leg_bar(a, a + ax * L * 0.6, hw * 0.28, body)                                                  # actuator tube
			_leg_bar(a + ax * L * 0.55, b, hw * 0.1, Color("e0e4e6"))                                       # rod
			draw_rect(Rect2((a + nv * hw * 0.32 - Vector2(hw * 0.22, hw * 0.22)), Vector2(hw * 0.44, hw * 0.44)), Color("1e1f21"))   # motor box
			draw_line(a + nv * hw * 0.32, a + nv * hw * 0.32 + ax * L * 0.35, Color("2a2c2e"), hw * 0.3)   # motor housing along the tube
			FastDraw.circle(self, a, hw * 0.16, Color("3a3e41"))                                                      # clevis eyes
			FastDraw.circle(self, b, hw * 0.16, Color("3a3e41"))
			FastDraw.circle(self, b, hw * 0.06, Color("8a9094"))
		"hydraulic_cylinder":
			var red := Color("b8341e") if mat in ["steel", "scrap"] else (Color("d8cfb8") if mat == "alloy" else mc)
			_leg_bar(a, a + ax * L * 0.62, hw * 0.34, red)                                                  # barrel
			_leg_bar(a + ax * L * 0.58, b, hw * 0.14, Color("e8eaec"))                                      # chrome rod
			draw_line(a + ax * L * 0.58 + nv * hw * 0.05, b - ax * 0.04 + nv * hw * 0.05, Color(1, 1, 1, 0.6), 0.008)
			for u: float in [0.04, L * 0.6]:
				draw_line(a + ax * (u - 0.03) - nv * hw * 0.42, a + ax * (u - 0.03) + nv * hw * 0.42, red.darkened(0.3), 0.06)   # end caps
			for u: float in [0.12, L * 0.5]:
				draw_rect(Rect2(a + ax * u + nv * hw * 0.34 - Vector2(0.025, 0.025), Vector2(0.05, 0.05)), Color("c8a040"))   # hose ports
			FastDraw.circle(self, a, hw * 0.22, Color("3a3e41"))
			FastDraw.circle(self, b, hw * 0.2, Color("3a3e41"))
			FastDraw.circle(self, b, hw * 0.08, Color("8a9094"))
		"suspension_strut":
			_leg_bar(a, a + ax * L * 0.55, hw * 0.16, Color("1e1f21"))                                     # damper body
			_leg_bar(a + ax * L * 0.5, b, hw * 0.07, Color("d0d4d7"))                                       # shaft
			var coil := PackedVector2Array()
			var n := 9
			for k in n * 2 + 1:
				var f := k / float(n * 2)
				coil.append(a + ax * (L * 0.2 + L * 0.7 * f) + nv * hw * (0.38 if k % 2 == 0 else -0.38))
			FastDraw.polyline(self, coil, Color("3a6aa8") if mat != "scrap" else Color("8a5a2a"), hw * 0.09)           # coil spring
			draw_line(b - nv * hw * 0.45, b + nv * hw * 0.45, Color("8a9094"), 0.04)                         # top mount
			draw_line(a + ax * L * 0.2 - nv * hw * 0.45, a + ax * L * 0.2 + nv * hw * 0.45, Color("8a9094"), 0.03)
			FastDraw.circle(self, a, hw * 0.16, Color("3a3e41"))
		"spring":
			var stiff := "stiff" in id
			var soft := "soft" in id
			var turns := 6 if stiff else (4 if soft else 5)
			var col := Color("6a7074") if stiff else (Color("4a9a4a") if soft else Color("d8a020"))
			var coil := PackedVector2Array()
			for k in turns * 2 + 1:
				var f := k / float(turns * 2)
				coil.append(a + ax * (0.06 + (L - 0.12) * f) + nv * hw * (0.42 if k % 2 == 0 else -0.42))
			FastDraw.polyline(self, coil, col, hw * (0.16 if stiff else (0.07 if soft else 0.11)))
			for e: Vector2 in [a, b]:
				draw_line(e - nv * hw * 0.45, e + nv * hw * 0.45, Color("3a3e41"), 0.04)                    # end plates
		"rope", "chain":
			var s := minf(w, h)
			var col := Color("e07020") if "fiber" in id else (Color("8a9094") if "steel" in id else (Color("c8a040") if "aramid" in id else Color("9aa0a4")))
			if d.sub == "chain":
				col = Color("8a8f93") if "steel" in id else Color("7a5a3a")
				var links := PackedVector2Array()
				for k in 7:
					var lp := Vector2(x + 0.1 + (k % 4) * (w - 0.2) / 3.0, c.y + (0.08 if k < 4 else -0.08))
					links.append_array([lp - Vector2(0.04, 0.02), lp + Vector2(0.04, 0.02)])
				_ml(links, col, 0.035)
				for k in 4:
					FastDraw.arc(self, Vector2(x + 0.1 + k * (w - 0.2) / 3.0, c.y), 0.05, 0, TAU, 8, col.darkened(0.2), 0.015)
			else:
				var spool := "steel" in id
				if spool:
					FastDraw.circle(self, c, s * 0.4, Color("3a3e41"))                                                 # cable drum
					for k in 4:
						FastDraw.arc(self, c, s * (0.18 + k * 0.05), 0, TAU, 18, col.lightened(0.1 * (k % 2)), s * 0.04)
					FastDraw.circle(self, c, s * 0.12, Color("2a2c2e"))
				else:
					for k in 4:
						FastDraw.arc(self, c + Vector2((k - 1.5) * s * 0.04, 0), s * (0.3 - k * 0.02), 0, TAU, 18, col.darkened(0.08 * k), s * 0.06)   # rope hank
					draw_line(c + Vector2(s * 0.25, -s * 0.2), c + Vector2(s * 0.4, -s * 0.38), col, s * 0.06)       # loose end
		"docking_clamp":
			draw_rect(Rect2(x + 0.03, y + 0.04, w - 0.06, h * 0.35), mc)                                    # rail
			draw_rect(Rect2(x + 0.03, y + 0.04 + h * 0.3, w - 0.06, 0.03), mc.lightened(0.2))
			var close := 0.0 if p.get("on", false) else 0.08
			for s: float in [-1.0, 1.0]:
				var jx := c.x + s * (w * 0.12 + close)
				_poly(PackedVector2Array([Vector2(jx, y + h * 0.39), Vector2(jx + s * 0.14, y + h * 0.39), Vector2(jx + s * 0.14, r.end.y - 0.06), Vector2(jx + s * 0.02, r.end.y - 0.06), Vector2(jx - s * 0.04, r.end.y - 0.14)]), mc.darkened(0.15))   # jaws
			_sl_led(Vector2(x + 0.1, y + h * 0.2), 0.5 if p.get("on", false) else 0.0)
		"decoupler":
			draw_rect(Rect2(x + 0.03, c.y - h * 0.3, w - 0.06, h * 0.6), Color("5a5f63"))
			draw_line(Vector2(c.x, c.y - h * 0.32), Vector2(c.x, c.y + h * 0.32), Color("1a1a1a"), 0.02)    # split line
			var bolts := PackedVector2Array()
			var bx := x + 0.12
			while bx < r.end.x - 0.08:
				bolts.append_array([Vector2(bx, c.y + h * 0.18), Vector2(bx + 0.02, c.y + h * 0.18), Vector2(bx, c.y - h * 0.18), Vector2(bx + 0.02, c.y - h * 0.18)])
				bx += 0.25
			_ml(bolts, Color("2a2c2e"), 0.03)
			if "explosive" in id:
				var band := Rect2(c.x - 0.12, c.y - h * 0.3, 0.24, h * 0.6)
				draw_rect(band, Color("d8a020"))
				var st := PackedVector2Array()
				for k in 4:
					st.append_array([Vector2(band.position.x + k * 0.07, band.position.y), Vector2(band.position.x + k * 0.07 + 0.05, band.end.y)])
				_ml(st, Color("c8281e"), 0.025)
				draw_line(Vector2(c.x + 0.12, c.y), Vector2(r.end.x - 0.05, c.y + h * 0.2), Color("c8281e"), 0.012)   # det cord
			else:
				draw_line(Vector2(c.x - 0.1, c.y + h * 0.3), Vector2(c.x + 0.15, c.y + h * 0.45), Color("c8281e"), 0.03)   # release lever
		"drill":
			_leg_bar(a, a + ax * L * 0.35, hw * 0.4, mc)                                                    # motor body
			draw_line(a - ax * 0.02, a + ax * 0.08, Color("c8281e"), hw * 0.85)                             # end cap
			_leg_bar(a + ax * L * 0.35, a + ax * L * 0.48, hw * 0.28, Color("8a9094"))                     # gearbox
			draw_line(a + ax * L * 0.48, a + ax * L * 0.56, Color("3a3e41"), hw * 0.4)                      # chuck
			var tip := b
			var fl := PackedVector2Array()
			var u := L * 0.56
			var ph := fmod(t * 5.0, 1.0) * 0.08
			while u < L - 0.06:
				fl.append_array([a + ax * (u + ph) - nv * hw * 0.16, a + ax * (u + ph + 0.04) + nv * hw * 0.16])
				u += 0.08
			draw_line(a + ax * L * 0.56, tip - ax * 0.05, Color("a8adb1"), hw * 0.32)                      # bit
			_ml(fl, Color("5a5f63"), 0.012)
			_poly(PackedVector2Array([tip - ax * 0.06 - nv * hw * 0.16, tip - ax * 0.06 + nv * hw * 0.16, tip]), Color("a8adb1"))
		"excavator_boom":
			var bend := a.lerp(b, 0.45) + nv * hw * 0.35
			FastDraw.polyline(self, PackedVector2Array([a, bend, b]), Color("d8a020"), hw * 0.9)                    # banana boom
			FastDraw.polyline(self, PackedVector2Array([a, bend, b]), Color(1, 1, 1, 0.15), hw * 0.15)
			_leg_bar(a + ax * L * 0.12 + nv * hw * 0.55, bend + nv * hw * 0.5, hw * 0.16, Color("3a3e41"))   # boom ram
			_leg_bar(bend + nv * hw * 0.5 - (bend - a).normalized() * 0.15, bend + nv * hw * 0.5, hw * 0.07, Color("e0e4e6"))
			for e: Vector2 in [a, bend + nv * hw * 0.2, b]:
				FastDraw.circle(self, e, hw * 0.25, Color("2a2c2e"))
				FastDraw.circle(self, e, hw * 0.1, Color("8a9094"))
		"excavator_bucket":
			var col := Color("c8281e") if mat == "steel" else (Color("d8a020") if mat == "alloy" else Color("2a2c30"))
			var pts := PackedVector2Array([Vector2(x + 0.06, r.end.y - 0.05), Vector2(r.end.x - w * 0.2, r.end.y - 0.05), Vector2(r.end.x - 0.06, y + h * 0.45), Vector2(r.end.x - w * 0.25, y + 0.06), Vector2(x + w * 0.2, y + 0.06)])
			_poly(pts, col)                                                                    # bucket shell
			FastDraw.polyline(self, PackedVector2Array([pts[0], pts[4], pts[3]]), col.darkened(0.3), 0.03)
			var teeth := PackedVector2Array()
			for k in 4:
				var tx := x + w * 0.24 + k * (w * 0.5) / 3.0
				_poly(PackedVector2Array([Vector2(tx - 0.04, y + 0.08), Vector2(tx + 0.04, y + 0.08), Vector2(tx + 0.01, y - 0.04)]), Color("8a9094"))   # teeth
			FastDraw.circle(self, Vector2(x + w * 0.3, r.end.y - 0.1), 0.05, Color("2a2c2e"))                          # pin ears
			FastDraw.circle(self, Vector2(x + w * 0.55, r.end.y - 0.1), 0.05, Color("2a2c2e"))
		"digging_beam":
			_leg_bar(a, b, hw * 0.3, mc)                                                                      # beam
			var teeth := PackedVector2Array()
			var u := fmod(t * 0.8, 1.0) * 0.2
			while u < L:
				var q := a + ax * u
				teeth.append_array([q + nv * hw * 0.3, q + nv * hw * 0.55, q - nv * hw * 0.3, q - nv * hw * 0.55])
				u += 0.2
			_ml(teeth, Color("2a2c2e"), 0.035)                                                                # digging chain
			FastDraw.circle(self, a, hw * 0.4, Color("3a3e41"))                                                         # drive sprocket
			FastDraw.circle(self, b, hw * 0.32, Color("3a3e41"))
		"bucket_wheel":
			var R := minf(w, h) * 0.44
			var sp := t * 0.6
			var spokes := PackedVector2Array()
			for k in 8:
				spokes.append_array([c, c + Vector2.from_angle(sp + k * TAU / 8.0) * R * 0.9])
			_ml(spokes, Color("5a5f63"), R * 0.05)
			FastDraw.arc(self, c, R * 0.9, 0, TAU, 36, Color("d8a020"), R * 0.08)                                     # rim
			for k in 10:
				var an := sp + k * TAU / 10.0
				var bp := c + Vector2.from_angle(an) * R
				var dv := Vector2.from_angle(an)
				_poly(PackedVector2Array([bp - dv.orthogonal() * R * 0.14, bp + dv * R * 0.12 - dv.orthogonal() * R * 0.1, bp + dv * R * 0.12 + dv.orthogonal() * R * 0.12, bp + dv.orthogonal() * R * 0.12]), Color("c8a040"))   # buckets
			FastDraw.circle(self, c, R * 0.15, Color("3a3e41"))
		"mining_laser":
			_leg_bar(a, a + ax * L * 0.7, hw * 0.45, Color("2a2c30"))                                        # housing
			var fins := PackedVector2Array()
			var u := 0.1
			while u < L * 0.6:
				fins.append_array([a + ax * u - nv * hw * 0.55, a + ax * u + nv * hw * 0.55])
				u += 0.08
			_ml(fins, Color("141414"), 0.02)
			_leg_bar(a + ax * L * 0.7, b - ax * 0.05, hw * 0.25, Color("5a5f63"))                          # lens barrel
			var glow := 0.6 + 0.4 * sin(t * 6.0)
			FastDraw.circle(self, b - ax * 0.05, hw * 0.2, Color(1.0, 0.3, 0.2, glow))
			FastDraw.circle(self, a + ax * L * 0.35 + nv * hw * 0.2, hw * 0.08, Color(1.0, 0.3, 0.2, glow))           # status light
		"tunnel_boring_head":
			var sh := Rect2(x + 0.04, y + 0.04, w * 0.62, h - 0.08)
			draw_rect(sh, Color("d8a020") if mat != "exotic" else Color("3aa8a0"))                           # shield
			var rings := PackedVector2Array()
			var ry := sh.position.y + 0.3
			while ry < sh.end.y:
				rings.append_array([Vector2(sh.position.x, ry), Vector2(sh.end.x, ry)])
				ry += 0.5
			_ml(rings, Color(0, 0, 0, 0.2), 0.03)
			var face := Rect2(sh.end.x, y + 0.02, w - sh.size.x - 0.06, h - 0.04)
			draw_rect(face, Color("c8281e"))                                                                  # cutterhead
			var cut := PackedVector2Array()
			var cy := face.position.y + fmod(t * 0.5, 1.0) * 0.3
			while cy < face.end.y:
				cut.append_array([Vector2(face.end.x - 0.02, cy), Vector2(face.end.x + 0.05, cy)])
				cy += 0.3
			_ml(cut, Color("8a9094"), 0.08)                                                                  # disc cutters
		"winch":
			var s := minf(w, h)
			var dc := Vector2(c.x, c.y + s * 0.04)
			draw_rect(Rect2(c.x - s * 0.42, y + 0.04, s * 0.84, s * 0.12), mc.darkened(0.2))                # frame
			for sx: float in [-0.36, 0.36]:
				draw_rect(Rect2(c.x + s * sx - s * 0.04, y + 0.04, s * 0.08, s * 0.7), mc)                   # side plates
			FastDraw.circle(self, dc, s * 0.3, Color("2a2c2e"))                                                        # drum
			var wraps := PackedVector2Array()
			for k in 5:
				wraps.append_array([dc + Vector2(-s * 0.28, -s * 0.2 + k * s * 0.1), dc + Vector2(s * 0.28, -s * 0.16 + k * s * 0.1)])
			_ml(wraps, Color("8a9094"), s * 0.03)                                                            # cable wraps
			FastDraw.circle(self, dc, s * 0.08, Color("3a3e41"))
			var hnd := dc + Vector2.from_angle(-t * 2.0) * s * 0.22
			draw_line(dc, hnd, Color("2a2c2e"), s * 0.05)                                                     # crank handle
			FastDraw.circle(self, hnd, s * 0.05, Color("1a1a1a"))
		"crane":
			if "hook" in id:
				var blk := Rect2(c.x - w * 0.3, r.end.y - h * 0.45, w * 0.6, h * 0.4)
				draw_rect(blk, yel)                                                                         # hook block
				FastDraw.circle(self, Vector2(c.x, blk.get_center().y + 0.02), blk.size.x * 0.32, Color("2a2c2e"))   # sheave
				FastDraw.circle(self, Vector2(c.x, blk.get_center().y + 0.02), blk.size.x * 0.12, Color("8a9094"))
				draw_line(Vector2(c.x, blk.position.y), Vector2(c.x, blk.position.y - 0.06), Color("3a3e41"), 0.04)
				FastDraw.arc(self, Vector2(c.x, blk.position.y - 0.12), 0.07, -PI * 0.1, PI * 1.25, 10, Color("2a2c2e"), 0.045)   # hook
				draw_line(Vector2(c.x, r.end.y - 0.05), Vector2(c.x, blk.end.y), Color("8a9094"), 0.02)
			else:
				var lat := PackedVector2Array([a + nv * hw * 0.55, b + nv * hw * 0.3, a - nv * hw * 0.55, b - nv * hw * 0.3])
				var u := 0.0
				var up := true
				while u < L:
					var u2 := minf(L, u + 0.2)
					var w1 := lerpf(0.55, 0.3, u / L)
					var w2 := lerpf(0.55, 0.3, u2 / L)
					lat.append_array([a + ax * u + nv * hw * (w1 if up else -w1), a + ax * u2 + nv * hw * (-w2 if up else w2)])
					up = not up
					u = u2
				_ml(lat, yel, 0.03)                                                                          # lattice boom
				FastDraw.circle(self, a, hw * 0.3, Color("2a2c2e"))
				FastDraw.circle(self, b, hw * 0.25, Color("3a3e41"))                                                    # head sheave
		"magnet":
			var s := minf(w, h)
			var top := r.end.y - 0.06
			var mg := Rect2(c.x - w * 0.42, y + 0.06, w * 0.84, h * 0.4)
			draw_line(Vector2(mg.position.x + 0.05, mg.end.y), Vector2(c.x, top - 0.06), Color("8a9094"), 0.02)   # lifting chains
			draw_line(Vector2(mg.end.x - 0.05, mg.end.y), Vector2(c.x, top - 0.06), Color("8a9094"), 0.02)
			FastDraw.arc(self, Vector2(c.x, top - 0.02), 0.04, 0, TAU, 8, Color("5a5f63"), 0.02)                         # lift eye
			draw_rect(mg, Color("3a3e44"))                                                                   # magnet body
			draw_rect(Rect2(mg.position.x, mg.position.y, mg.size.x, 0.04), Color("8a9094"))                 # pole face
			draw_rect(Rect2(c.x - 0.06, mg.end.y - 0.02, 0.12, 0.06), yel)                                   # terminal box
			if p.get("latched", false) or p.get("on", false):
				draw_rect(Rect2(mg.position.x, mg.position.y - 0.03, mg.size.x, 0.03), Color(0.4, 0.8, 1.0, 0.5 + 0.3 * sin(t * 8.0)))
			var fins := PackedVector2Array()
			var fx := mg.position.x + 0.06
			while fx < mg.end.x - 0.04:
				fins.append_array([Vector2(fx, mg.position.y + 0.06), Vector2(fx, mg.end.y - 0.04)])
				fx += 0.08
			_ml(fins, Color("2a2c30"), 0.015)
		"bridge":
			var dy := y + h * 0.25
			draw_rect(Rect2(x + 0.02, dy - 0.06, w - 0.04, 0.08), mc)                                       # deck
			var rail := r.end.y - 0.06
			draw_line(Vector2(x + 0.04, rail), Vector2(r.end.x - 0.04, rail), mc, 0.03)                     # top chord
			var truss := PackedVector2Array()
			var tx := x + 0.04
			var up := true
			while tx < r.end.x - 0.05:
				var tx2 := minf(r.end.x - 0.04, tx + 0.25)
				truss.append_array([Vector2(tx, dy if up else rail), Vector2(tx2, rail if up else dy)])
				truss.append_array([Vector2(tx, dy), Vector2(tx, rail)])
				up = not up
				tx = tx2
			_ml(truss, mc.darkened(0.15), 0.02)
		"ramp":
			var surf := PackedVector2Array([Vector2(x + 0.02, y + 0.03), Vector2(r.end.x - 0.02, y + 0.03), Vector2(r.end.x - 0.02, r.end.y - 0.06), Vector2(r.end.x - 0.08, r.end.y - 0.06)])
			_poly(surf, mc)                                                                    # ramp plate
			var ribs := PackedVector2Array()
			for k in 12:
				var f := (k + 0.5) / 12.0
				var px := x + 0.02 + (w - 0.1) * f
				var py := y + 0.03 + (r.end.y - 0.09 - y) * f
				ribs.append_array([Vector2(px - 0.03, py + 0.01), Vector2(px + 0.03, py + 0.03)])
			_ml(ribs, Color(1, 1, 1, 0.3), 0.012)                                                             # grip ribs
			draw_line(Vector2(x + 0.02, y + 0.03), Vector2(r.end.x - 0.08, r.end.y - 0.06), mc.lightened(0.25), 0.02)
		"anchor":
			var top := r.end.y - 0.05
			FastDraw.arc(self, Vector2(c.x, top - 0.04), 0.05, 0, TAU, 10, Color("3a3e41"), 0.025)                       # eye
			draw_line(Vector2(c.x, top - 0.09), Vector2(c.x, y + 0.05), mc, 0.04)                             # shaft
			var helix := PackedVector2Array()
			for k in 16:
				var hy := y + 0.08 + k * (h * 0.5) / 15.0
				helix.append(Vector2(c.x + sin(k * 1.2) * 0.1, hy))
			FastDraw.polyline(self, helix, mc.lightened(0.15), 0.025)                                                   # screw flights
			_poly(PackedVector2Array([Vector2(c.x - 0.03, y + 0.06), Vector2(c.x + 0.03, y + 0.06), Vector2(c.x, y)]), mc)
		"outrigger":
			draw_rect(Rect2(x + 0.04, r.end.y - 0.16, w - 0.08, 0.1), mc)                                    # beam
			var ext := 0.5 + 0.5 * sin(t * 0.3) if p.get("on", false) else 1.0
			var jx := r.end.x - 0.12
			draw_rect(Rect2(jx - 0.06, r.end.y - 0.3, 0.12, 0.2), mc.darkened(0.2))                         # jack cylinder
			draw_line(Vector2(jx, r.end.y - 0.3), Vector2(jx, y + 0.06 + (1.0 - ext) * 0.1), Color("e0e4e6"), 0.04)   # jack leg
			draw_rect(Rect2(jx - 0.1, y + 0.02 + (1.0 - ext) * 0.1, 0.2, 0.04), Color("2a2c2e"))               # foot pad
			draw_line(Vector2(x + 0.1, r.end.y - 0.16), Vector2(jx - 0.06, r.end.y - 0.26), Color("8a9094"), 0.015)
		"repair":
			var bx := Rect2(x + 0.05, y + 0.04, w * 0.45, h * 0.7)
			draw_rect(bx, Color("2a5aa8"))                                                                   # welder unit
			draw_rect(Rect2(bx.position.x + 0.04, bx.end.y - 0.12, bx.size.x - 0.08, 0.06), Color("1a1a1a"))
			FastDraw.circle(self, Vector2(bx.position.x + 0.08, bx.position.y + 0.1), 0.03, Color("d8a020"))
			FastDraw.polyline(self, PackedVector2Array([Vector2(bx.end.x, bx.position.y + 0.1), Vector2(c.x + 0.15, y + 0.06), Vector2(r.end.x - 0.12, c.y)]), Color("1a1a1a"), 0.02)   # lead
			draw_line(Vector2(r.end.x - 0.12, c.y), Vector2(r.end.x - 0.04, c.y - 0.08), Color("5a5f63"), 0.03)   # torch
			if int(t * 8.0) % 3 != 0:
				FastDraw.circle(self, Vector2(r.end.x - 0.04, c.y - 0.09), 0.035, Color(0.7, 0.9, 1.0, 0.85))
		"tractor_beam":
			var hb := Rect2(x + 0.06, c.y - h * 0.25, w * 0.55, h * 0.5)
			draw_rect(hb, Color("3a3e44"))                                                                   # projector housing
			draw_rect(Rect2(hb.position.x, hb.end.y - 0.05, hb.size.x, 0.05), Color("5a5f63"))
			var lc := Vector2(hb.end.x + 0.04, c.y)
			FastDraw.circle(self, lc, h * 0.2, Color("1a1a1a"))
			FastDraw.circle(self, lc, h * 0.14, Color(0.4, 0.75, 1.0, 0.7 + 0.3 * sin(t * 3.0)))                     # emitter lens
			_poly(PackedVector2Array([lc + Vector2(0, h * 0.12), lc - Vector2(0, h * 0.12), Vector2(r.end.x, c.y - h * 0.4), Vector2(r.end.x, c.y + h * 0.4)]), Color(0.4, 0.75, 1.0, 0.15))

# ---------------- propulsion, wings, hover and water parts ----------------
const MOB_DRAWN := ["jet", "rocket", "ducted_fan", "propeller", "rotor", "wing", "hover_pad", "buoyancy_tank", "water_drive", "ski", "drill_track"]

## mobility parts (rectangle `r`, y up). Engines are drawn along their thrust: the intake or nose faces the way the
## part pushes, the nozzle the other way, and they flame while thrusting. Jets are nacelles with an intake lip and a
## compressor face (fan blades on turbofans, a shock cone on ramjets, petals on afterburners); rockets are solid
## boosters with a nose cone and segment bands, liquid engines with a bell, turbopump and feed pipes (the vacuum one a
## huge bell), an RCS quad, a gridded ion thruster and a fusion torch of magnet rings. Ducted fans, propellers and lift
## rotors spin; wings are airfoils; hover pads a rubber skirt, a maglev strip or a graviton plate; buoyancy floats,
## paddle wheels, screw props on a shaft, a rudder, skis, and drill tracks as twin augers.
func _draw_mob(r: Rect2, d: Dictionary, id: String, p: Dictionary) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	var mat := id.get_slice("_", id.get_slice_count("_") - 1)
	var mc := Color("7a4a2a") if mat == "scrap" else (Color("5a6068") if mat == "steel" else (Color("c3c8cc") if mat == "alloy" else (Color("2a2c30") if mat == "composite" else Color("e4e8ec"))))
	var fdir := Vector2.from_angle(-int(p.get("rot", 0)) * PI / 2)     # the way the part pushes
	var horiz := w >= h
	# engine frame: f along the long axis, pointing the way it pushes (nose / intake end), s across it
	var f := Vector2(1, 0) if horiz else Vector2(0, 1)
	if f.dot(fdir) < -0.1:
		f = -f
	elif absf(f.dot(fdir)) <= 0.1 and not horiz:
		f = Vector2(0, 1)                                 # tall engines mounted crosswise: nozzle down
	var s := f.orthogonal()
	var L := (w if horiz else h) * 0.5 - 0.04
	var R := (h if horiz else w) * 0.5 - 0.04
	var burn: bool = thrusting and d.role == "thruster"
	var fl := 0.6 + 0.3 * sin(t * 40.0)
	match d.sub:
		"jet":
			var ram := id.begins_with("ramjet")
			var fan := id.begins_with("turbofan")
			var ab := id.begins_with("afterburner")
			var body := mc if mat != "composite" else Color("3a3c40")
			var rr := R * (0.95 if fan else 0.75)
			var nac := PackedVector2Array([c + f * L * 0.85 + s * rr, c + f * L * 0.85 - s * rr, c - f * L * 0.6 - s * rr * 0.85, c - f * L * 0.6 + s * rr * 0.85])
			_poly(nac, body)                                                          # nacelle
			draw_line(c + f * L * 0.8 + s * rr * 0.6, c - f * L * 0.5 + s * rr * 0.55, Color(1, 1, 1, 0.18), rr * 0.18)
			draw_line(c + f * L * 0.85 + s * rr, c + f * L * 0.85 - s * rr, Color("1a1a1a"), 0.05)   # intake lip
			if ram:
				_poly(PackedVector2Array([c + f * L + s * 0.0, c + f * L * 0.7 + s * rr * 0.45, c + f * L * 0.7 - s * rr * 0.45]), Color("8a9094"))   # shock cone
			else:
				var blades := PackedVector2Array()
				var nb := 7 if fan else 5
				for k in nb:
					var off := (k - (nb - 1) * 0.5) / ((nb - 1) * 0.5) * rr * 0.85
					var spin := 0.04 * sin(t * (60.0 if burn else 4.0) + k)
					blades.append_array([c + f * (L * 0.8 + spin) + s * off, c + f * (L * 0.72 - spin) + s * off])
				_ml(blades, Color("8a9094"), 0.03)                                                     # compressor face
				FastDraw.circle(self, c + f * L * 0.8, rr * 0.18, Color("3a3e41"))                              # spinner
			var rings := PackedVector2Array()
			for k in 3:
				var u := L * (0.45 - k * 0.35)
				rings.append_array([c + f * u + s * rr * 0.92, c + f * u - s * rr * 0.92])
			_ml(rings, body.darkened(0.25), 0.02)
			var nz := L * (1.0 if ab else 0.95)
			_poly(PackedVector2Array([c - f * L * 0.6 + s * rr * 0.85, c - f * L * 0.6 - s * rr * 0.85, c - f * nz - s * rr * 0.55, c - f * nz + s * rr * 0.55]), Color("5a4a40"))   # nozzle
			if ab:
				var pet := PackedVector2Array()
				for k in 5:
					var off := (k - 2) / 2.0 * rr * 0.5
					pet.append_array([c - f * L * 0.75 + s * off * 1.4, c - f * nz + s * off])
				_ml(pet, Color("3a2e28"), 0.015)                                                      # nozzle petals
			if burn:
				var tail := c - f * nz
				_poly(PackedVector2Array([tail + s * rr * 0.5, tail - s * rr * 0.5, tail - f * (0.6 + fl * (1.4 if ab else 0.8))]), Color(1.0, 0.55, 0.2, 0.75))
				_poly(PackedVector2Array([tail + s * rr * 0.3, tail - s * rr * 0.3, tail - f * (0.3 + fl * 0.6)]), Color(0.6, 0.8, 1.0, 0.85))   # hot core
		"ducted_fan":
			var rr := R
			var sh := PackedVector2Array([c + f * L * 0.5 + s * rr, c + f * L * 0.5 - s * rr, c - f * L * 0.5 - s * rr, c - f * L * 0.5 + s * rr])
			_poly(sh, mc if mat != "composite" else Color("2a2c30"))              # shroud
			draw_line(c + f * L * 0.5 + s * rr, c + f * L * 0.5 - s * rr, Color(1, 1, 1, 0.25), 0.04)   # inlet lip
			draw_line(c + s * rr * 0.85, c - s * rr * 0.85, Color(0.8, 0.8, 0.8, 0.25 + (0.25 if burn else 0.0)), 0.06)   # fan disc
			var bl := PackedVector2Array()
			for k in 6:
				var v := sin(t * (50.0 if burn else 3.0) + k * 1.05) * rr * 0.85
				bl.append_array([c + s * v + f * 0.04, c + s * v - f * 0.04])
			_ml(bl, Color("1a1a1a"), 0.03)
			FastDraw.circle(self, c, rr * 0.2, Color("3a3e41"))                                               # motor hub
			if mat == "exotic":
				draw_line(c - f * L * 0.5 + s * rr * 0.7, c - f * L * 0.5 - s * rr * 0.7, Color(0.4, 0.9, 1.0, 0.6), 0.04)
		"propeller":
			var hub := c
			var spin := t * (40.0 if burn else 2.0)
			var blade_col := mc.lightened(0.1)
			var len := L                                         # blades along the part's long side
			var ax := Vector2(0, 1) if not horiz else Vector2(1, 0)
			var k1 := absf(cos(spin))
			var k2 := absf(cos(spin + PI * 0.5))
			draw_line(hub, hub + ax * len * k1, blade_col, 0.07)                                     # blades, foreshortened as they turn
			draw_line(hub, hub - ax * len * k2, blade_col, 0.07)
			if burn:
				draw_line(hub + ax * len, hub - ax * len, Color(0.8, 0.8, 0.8, 0.25), 0.05)          # blur disc
			FastDraw.circle(self, hub, 0.08, Color("3a3e41"))
			_poly(PackedVector2Array([hub + fdir * 0.14, hub + fdir.orthogonal() * 0.07, hub - fdir.orthogonal() * 0.07]), Color("c8281e"))   # spinner
		"rocket":
			if id.begins_with("srb"):
				var body := Color("e8eaec") if mat == "alloy" else Color("3a3c40")
				var tube := PackedVector2Array([c + f * L * 0.7 + s * R * 0.7, c + f * L * 0.7 - s * R * 0.7, c - f * L * 0.8 - s * R * 0.7, c - f * L * 0.8 + s * R * 0.7])
				_poly(tube, body)                                                     # casing
				_poly(PackedVector2Array([c + f * L * 0.7 + s * R * 0.7, c + f * L * 0.7 - s * R * 0.7, c + f * L]), body.darkened(0.08))   # nose cone
				var bands := PackedVector2Array()
				for k in 4:
					var u := L * (0.45 - k * 0.38)
					bands.append_array([c + f * u + s * R * 0.7, c + f * u - s * R * 0.7])
				_ml(bands, Color("c8281e") if mat == "alloy" else Color("8a9094"), 0.04)
				_poly(PackedVector2Array([c - f * L * 0.8 + s * R * 0.4, c - f * L * 0.8 - s * R * 0.4, c - f * L - s * R * 0.6, c - f * L + s * R * 0.6]), Color("2a2c2e"))   # nozzle
				if burn:
					_poly(PackedVector2Array([c - f * L + s * R * 0.55, c - f * L - s * R * 0.55, c - f * (L + 1.2 + fl)]), Color(1.0, 0.6, 0.2, 0.85))
			elif id == "rcs_block":
				draw_rect(Rect2(c - Vector2(0.12, 0.12), Vector2(0.24, 0.24)), Color("d8dcdf"))
				for dv: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					_poly(PackedVector2Array([c + dv * 0.12 + dv.orthogonal() * 0.03, c + dv * 0.12 - dv.orthogonal() * 0.03, c + dv * 0.2 - dv.orthogonal() * 0.05, c + dv * 0.2 + dv.orthogonal() * 0.05]), Color("3a3e41"))   # nozzles
					if burn:
						draw_line(c + dv * 0.2, c + dv * 0.3, Color(1, 1, 1, 0.6), 0.03)
			elif id.begins_with("ion_thruster"):
				var body := PackedVector2Array([c + f * L * 0.6 + s * R * 0.8, c + f * L * 0.6 - s * R * 0.8, c - f * L * 0.6 - s * R * 0.9, c - f * L * 0.6 + s * R * 0.9])
				_poly(body, Color("8a9094"))                                          # discharge chamber
				draw_rect(Rect2(c + f * L * 0.6 - Vector2(0.06, 0.06), Vector2(0.12, 0.12)), Color("c8a040"))   # PPU box
				var grid := c - f * L * 0.62
				draw_line(grid + s * R * 0.85, grid - s * R * 0.85, Color(0.4, 0.75, 1.0, 0.6 + 0.4 * sin(t * 5.0)), 0.06)   # glowing grid
				if burn:
					_poly(PackedVector2Array([grid + s * R * 0.8, grid - s * R * 0.8, grid - f * 1.5 - s * R * 0.3, grid - f * 1.5 + s * R * 0.3]), Color(0.4, 0.7, 1.0, 0.35))
			elif id == "fusion_torch":
				draw_line(c + f * L * 0.9, c - f * L * 0.7, Color("3a3e44"), R * 0.5)             # spine
				var rings := PackedVector2Array()
				for k in 7:
					var u := L * (0.7 - k * 0.22)
					rings.append_array([c + f * u + s * R * 0.9, c + f * u - s * R * 0.9])
				_ml(rings, Color("c8a040"), 0.08)                                                     # magnet rings
				FastDraw.circle(self, c + f * L * 0.1, R * 0.35, Color(0.8, 0.5, 1.0, 0.5 + 0.3 * sin(t * 3.0)))   # plasma core
				if burn:
					_poly(PackedVector2Array([c - f * L * 0.75 + s * R * 0.6, c - f * L * 0.75 - s * R * 0.6, c - f * (L + 3.0)]), Color(0.75, 0.55, 1.0, 0.6))
			else:
				# liquid engines: turbopump and feed pipes on a combustion chamber over a bell nozzle
				var vac := "vacuum" in id
				var top := c + f * L * 0.85
				draw_line(top, c + f * L * 0.3, Color("8a9094"), R * 0.55)                          # thrust frame / chamber
				FastDraw.circle(self, c + f * L * 0.55 + s * R * 0.4, R * 0.22, Color("5a5f63"))              # turbopump
				_ml(PackedVector2Array([c + f * L * 0.75 - s * R * 0.35, c + f * L * 0.25 - s * R * 0.2, c + f * L * 0.75 + s * R * 0.4, c + f * L * 0.55 + s * R * 0.4]), Color("c8a040"), 0.03)   # feed pipes
				var bell_w := R * (0.95 if vac else 0.75)
				var bell := PackedVector2Array()
				for k in 9:
					var q := k / 8.0
					bell.append(c + f * (L * 0.3 - (L * 1.25) * q) + s * lerpf(R * 0.18, bell_w, q * q))
				for k in 9:
					var q := 1.0 - k / 8.0
					bell.append(c + f * (L * 0.3 - (L * 1.25) * q) - s * lerpf(R * 0.18, bell_w, q * q))
				_poly(bell, Color("6a5040") if not vac else Color("3a3e44"))         # bell nozzle
				FastDraw.polyline(self, bell, Color(1, 1, 1, 0.12), 0.015)
				if burn:
					var ex := c - f * L * 0.95
					_poly(PackedVector2Array([ex + s * bell_w * 0.9, ex - s * bell_w * 0.9, ex - f * (1.2 + fl)]), Color(1.0, 0.65, 0.25, 0.8) if not "hydrolox" in id else Color(0.6, 0.75, 1.0, 0.6))
		"rotor":
			var hub := Vector2(c.x, r.end.y + 0.12)
			draw_line(Vector2(c.x, c.y), hub, Color("3a3e41"), 0.07)                                  # mast
			draw_rect(Rect2(c.x - 0.12, y + 0.04, 0.24, h - 0.08), Color("4a4e52"))                   # gearbox
			var spin := t * (30.0 if rotor_on else 0.3)
			var span := w * 0.5
			draw_line(hub - Vector2(span * absf(cos(spin)), 0), hub + Vector2(span * absf(cos(spin)), 0), mc.lightened(0.1), 0.05)   # blades
			draw_line(hub - Vector2(span * absf(sin(spin)) * 0.6, 0), hub + Vector2(span * absf(sin(spin)) * 0.6, 0), mc, 0.04)
			if rotor_on:
				draw_line(hub - Vector2(span, 0), hub + Vector2(span, 0), Color(0.8, 0.8, 0.8, 0.2), 0.06)
			FastDraw.circle(self, hub, 0.07, Color("2a2c2e"))
		"wing":
			var flap := "flap" in id
			var taper := "tapered" in id
			var lead := Vector2(r.end.x - 0.04, c.y) if fdir.x >= 0 else Vector2(x + 0.04, c.y)
			var trail := Vector2(x + 0.04, c.y) if fdir.x >= 0 else Vector2(r.end.x - 0.04, c.y)
			var chord := lead.distance_to(trail)
			var dirv := (trail - lead).normalized()
			var thick := minf(h * 0.4, chord * (0.08 if taper else 0.12))
			var af := PackedVector2Array()
			for k in 13:
				var q := k / 12.0
				var tt := thick * maxf(0.02, 2.9 * sqrt(q) - 2.6 * q - 0.35 * q * q) * 0.9
				af.append(lead + dirv * chord * q + Vector2(0, tt + thick * 0.15 * (1.0 - q)))
			for k in 13:
				var q := 1.0 - k / 12.0
				var tt := thick * maxf(0.0, 2.9 * sqrt(q) - 2.6 * q - 0.35 * q * q) * 0.45
				af.append(lead + dirv * chord * q - Vector2(0, tt))
			_poly(af, mc if mat != "composite" else Color("3a3c40"))               # airfoil
			FastDraw.polyline(self, af, Color(1, 1, 1, 0.18), 0.012)
			if flap:
				var hinge := lead + dirv * chord * 0.35
				FastDraw.circle(self, hinge, 0.03, Color("2a2c2e"))                                             # hinge line
			else:
				var ribs := PackedVector2Array()
				for k in range(1, 4):
					var q := lead + dirv * chord * (k * 0.25)
					ribs.append_array([q + Vector2(0, thick * 0.4), q - Vector2(0, thick * 0.2)])
				_ml(ribs, Color(0, 0, 0, 0.2), 0.01)
		"hover_pad":
			var deck := Rect2(x + 0.04, c.y, w - 0.08, h * 0.35)
			draw_rect(deck, mc if mat != "composite" else Color("3a3c40"))
			if "air_cushion" in id:
				var sk := PackedVector2Array()
				for k in 13:
					var q := k / 12.0
					sk.append(Vector2(x + 0.04 + (w - 0.08) * q, c.y - 0.04 - sin(q * PI) * 0.05 - 0.01 * sin(t * 20.0 + q * 9.0)))
				sk.append(Vector2(r.end.x - 0.04, c.y))
				sk.append(Vector2(x + 0.04, c.y))
				_poly(sk, Color("1a1a1a"))                                             # rubber skirt
				var haze := PackedVector2Array()
				for k in 6:
					var hx := x + 0.1 + k * (w - 0.2) / 5.0
					haze.append_array([Vector2(hx, y + 0.06), Vector2(hx + 0.05, y + 0.02)])
				_ml(haze, Color(0.8, 0.75, 0.65, 0.3), 0.03)
			elif "maglev" in id:
				draw_rect(Rect2(x + 0.06, c.y - 0.06, w - 0.12, 0.06), Color("2a2c30"))
				draw_rect(Rect2(x + 0.08, c.y - 0.05, w - 0.16, 0.02), Color(0.3, 0.7, 1.0, 0.6 + 0.3 * sin(t * 6.0)))   # magnet strip
			else:
				draw_rect(Rect2(x + 0.06, c.y - 0.05, w - 0.12, 0.05), Color("3a2a5a"))
				for k in 3:
					var q := fposmod(t * 0.8 + k / 3.0, 1.0)
					draw_rect(Rect2(x + 0.1 + q * 0.0, c.y - 0.06 - q * h * 0.3, w - 0.2, 0.015), Color(0.75, 0.5, 1.0, 0.5 * (1.0 - q)))   # graviton ripples
		"buoyancy_tank":
			var col := Color("e8eaec") if mat in ["alloy", "composite"] else (Color("e07020") if mat == "steel" else Color("8a5a2a"))
			var tb := Rect2(x + 0.06 + R * 0.5, c.y - R * 0.8, w - 0.12 - R, R * 1.6)
			draw_rect(tb, col)                                                                     # float body
			FastDraw.circle(self, Vector2(tb.position.x, c.y), R * 0.8, col)
			FastDraw.circle(self, Vector2(tb.end.x, c.y), R * 0.8, col)
			draw_rect(Rect2(tb.position.x, c.y + R * 0.25, tb.size.x, R * 0.2), Color(1, 1, 1, 0.25))
			var straps := PackedVector2Array()
			for f2: float in [0.25, 0.75]:
				var sx := tb.position.x + tb.size.x * f2
				straps.append_array([Vector2(sx, c.y - R * 0.8), Vector2(sx, c.y + R * 0.8)])
			_ml(straps, Color("1a1a1a"), 0.04)
			FastDraw.circle(self, Vector2(tb.end.x + R * 0.5, c.y), 0.03, Color("8a9094"))                     # valve
		"water_drive":
			if id.begins_with("paddle_wheel"):
				var R2 := minf(w, h) * 0.45
				var sp := t * 1.5
				FastDraw.arc(self, c, R2 * 0.9, 0, TAU, 32, mc, 0.05)
				FastDraw.arc(self, c, R2 * 0.5, 0, TAU, 24, mc.darkened(0.2), 0.04)
				for k in 10:
					var an := sp + k * TAU / 10.0
					var dv := Vector2.from_angle(an)
					draw_line(c + dv * R2 * 0.15, c + dv * R2 * 0.9, mc.darkened(0.15), 0.03)           # spokes
					_poly(PackedVector2Array([c + dv * R2 * 0.7 + dv.orthogonal() * 0.06, c + dv * R2 * 1.02 + dv.orthogonal() * 0.06, c + dv * R2 * 1.02 - dv.orthogonal() * 0.06, c + dv * R2 * 0.7 - dv.orthogonal() * 0.06]), Color("6a4e30"))   # paddles
				FastDraw.circle(self, c, R2 * 0.14, Color("2a2c2e"))
			elif id.begins_with("screw"):
				var bot := Vector2(c.x, y + 0.2)
				draw_line(Vector2(c.x, r.end.y - 0.04), bot, Color("b8bcc0"), 0.05)                     # shaft
				draw_rect(Rect2(c.x - 0.08, r.end.y - 0.16, 0.16, 0.12), Color("3a3e41"))              # gearbox
				var spin := t * 6.0
				var bc := Color("c8a040") if mat != "composite" else Color("2a2c30")
				draw_line(bot, bot + Vector2(0.22 * cos(spin), 0.06), bc, 0.06)                         # blades
				draw_line(bot, bot - Vector2(0.22 * cos(spin + 1.0), -0.06), bc, 0.06)
				draw_line(bot, bot + Vector2(0.18 * cos(spin + 2.1), -0.05), bc.darkened(0.15), 0.05)
				_poly(PackedVector2Array([bot + Vector2(-0.04, 0), bot + Vector2(0.04, 0), bot + Vector2(0, -0.1)]), Color("8a9094"))   # boss cone
			else:
				draw_line(Vector2(c.x, r.end.y - 0.04), Vector2(c.x, y + h * 0.5), Color("8a9094"), 0.04)   # rudder stock
				_poly(PackedVector2Array([Vector2(c.x - 0.05, y + h * 0.55), Vector2(c.x + 0.15, y + h * 0.5), Vector2(c.x + 0.12, y + 0.04), Vector2(c.x - 0.05, y + 0.08)]), mc)   # blade
		"ski":
			var sy := y + 0.08
			var tip := Vector2(r.end.x, sy + 0.18) if fdir.x >= 0 else Vector2(x, sy + 0.18)
			var tail := Vector2(x + 0.04, sy) if fdir.x >= 0 else Vector2(r.end.x - 0.04, sy)
			var body := mc if mat != "composite" else Color("3a3c40")
			var mid := tip.lerp(tail, 0.15) + Vector2(0, -0.17)
			FastDraw.polyline(self, PackedVector2Array([tail, mid, tip]), body, 0.07)                              # ski with upturned tip
			draw_line(tail + Vector2(0, -0.03), mid + Vector2(0, -0.03), Color("1a1a1a"), 0.015)       # base edge
			var strut := tail.lerp(mid, 0.5)
			draw_line(strut, Vector2(strut.x, r.end.y - 0.04), Color("3a3e41"), 0.05)                  # strut
			draw_rect(Rect2(strut.x - 0.1, sy + 0.02, 0.2, 0.06), Color("2a2c2e"))                    # binding
		"drill_track":
			for k in 2:
				var ay := y + h * (0.3 + k * 0.4)
				draw_line(Vector2(x + 0.08, ay), Vector2(r.end.x - 0.08, ay), mc.darkened(0.2), h * 0.22)   # auger drum
				var fl2 := PackedVector2Array()
				var ux := x + 0.1 + fposmod(t * (0.6 if k == 0 else -0.6), 1.0) * 0.3
				while ux < r.end.x - 0.1:
					fl2.append_array([Vector2(ux, ay - h * 0.14), Vector2(ux + 0.12, ay + h * 0.14)])
					ux += 0.3
				_ml(fl2, Color("c8a040") if mat != "exotic" else Color("5fd8e8"), 0.04)              # screw flights
				_poly(PackedVector2Array([Vector2(r.end.x - 0.08, ay + h * 0.11), Vector2(r.end.x - 0.08, ay - h * 0.11), Vector2(r.end.x, ay)]), Color("8a9094"))   # nose cones

# ---------------- exotic power ----------------
const POW_DRAWN := ["capacitor", "nuclear", "fusion"]

## capacitor banks, fission reactors, RTGs, fusion reactors and the zero-point core (rectangle `r`, y up): banks are
## rows of silver capacitor cans with porcelain bushings on a frame; fission reactors a pressure vessel with control-rod
## drives, a radiator panel and a hazard mark; RTGs a finned cylinder; fusion reactors a torus of field coils round a
## glowing plasma band; the zero-point core a glowing sphere in a gimbal cage
func _draw_pow(r: Rect2, d: Dictionary, id: String) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	var pulse := 0.5 + 0.5 * sin(t * 2.5)
	if d.sub == "capacitor":
		var exotic := id.ends_with("_exotic")
		var n := maxi(2, int((w - 0.08) / 0.2))
		var cw := (w - 0.12) / n
		for k in n:
			var cx := x + 0.06 + k * cw
			var can := Rect2(cx, y + 0.03, cw - 0.04, h * 0.62)   # the cans stand straight on the deck (no frame rail)
			draw_rect(can, Color("c3c8cc") if not id.ends_with("_composite") else Color("2a2c30"))   # capacitor can
			draw_rect(Rect2(can.position.x + 0.01, can.position.y, 0.02, can.size.y), Color(1, 1, 1, 0.3))
			for bx: float in [can.position.x + can.size.x * 0.3, can.position.x + can.size.x * 0.7]:
				draw_rect(Rect2(bx - 0.015, can.end.y, 0.03, 0.06), Color("e8e2d6"))                    # bushings
				draw_rect(Rect2(bx - 0.02, can.end.y + 0.06, 0.04, 0.015), Color("c8a040"))
			if exotic:
				draw_rect(Rect2(can.position.x, can.position.y + can.size.y * 0.4, can.size.x, 0.03), Color(0.4, 0.9, 1.0, 0.4 + 0.5 * pulse))
		draw_line(Vector2(x + 0.06, y + 0.03 + h * 0.62 + 0.07), Vector2(r.end.x - 0.06, y + 0.03 + h * 0.62 + 0.07), Color("c8a040"), 0.012)   # bus bar
	elif id.begins_with("rtg"):
		var cy := y + 0.06
		var body := Rect2(c.x - w * 0.22, cy, w * 0.44, h - 0.14)
		var fins := PackedVector2Array()
		var fy := body.position.y + 0.04
		while fy < body.end.y - 0.02:
			fins.append_array([Vector2(body.position.x - w * 0.18, fy), Vector2(body.end.x + w * 0.18, fy)])
			fy += 0.06
		_ml(fins, Color("8a9094"), 0.025)                                                                # radiator fins
		draw_rect(body, Color("5a5f63"))
		draw_rect(Rect2(body.position.x, body.end.y - 0.04, body.size.x, 0.04), Color("3a3e41"))
		_trefoil(Vector2(c.x, body.get_center().y), minf(body.size.x * 0.35, 0.1))
		draw_rect(Rect2(c.x - 0.04, body.position.y - 0.04, 0.08, 0.04), Color("2a2c2e"))
	elif id.begins_with("fission"):
		var v := Rect2(x + w * 0.12, y + 0.06, w * 0.42, h * 0.7)
		draw_rect(v, Color("8a9094"))                                                                  # pressure vessel
		_dome(Vector2(v.get_center().x, v.end.y), v.size.x * 0.5, 0.15, Color("9aa0a4"), false)
		var rods := PackedVector2Array()
		for k in 4:
			var rx := v.position.x + v.size.x * (0.2 + k * 0.2)
			rods.append_array([Vector2(rx, v.end.y + 0.05), Vector2(rx, v.end.y + 0.25)])
		_ml(rods, Color("3a3e41"), 0.04)                                                               # control rod drives
		draw_rect(Rect2(v.position.x, v.position.y + v.size.y * 0.3, v.size.x, 0.05), Color("d8a020"))
		_trefoil(v.get_center() + Vector2(0, -v.size.y * 0.15), 0.12)
		var rad := Rect2(r.end.x - w * 0.38, y + 0.1, w * 0.3, h * 0.75)
		draw_rect(rad, Color("2a2e34"))                                                                # radiator panel
		var ribs := PackedVector2Array()
		var ry := rad.position.y + 0.05
		while ry < rad.end.y:
			ribs.append_array([Vector2(rad.position.x, ry), Vector2(rad.end.x, ry)])
			ry += 0.08
		_ml(ribs, Color(1.0, 0.45, 0.2, 0.25 + 0.15 * pulse), 0.02)                                  # warm radiator lines
		draw_line(Vector2(v.end.x, v.get_center().y), Vector2(rad.position.x, v.get_center().y), Color("c8ccd0"), 0.06)   # coolant loop
		draw_rect(Rect2(x + 0.04, y + 0.02, w - 0.08, 0.05), Color("3a3e41"))
	elif id.begins_with("fusion"):
		var R := minf(w, h) * 0.42
		var cc := Vector2(c.x, c.y + 0.02)
		draw_rect(Rect2(x + 0.06, y + 0.02, w - 0.12, 0.08), Color("3a3e41"))                         # cryostat base
		FastDraw.circle(self, cc, R, Color("4a4e56"))                                                            # vacuum vessel
		FastDraw.circle(self, cc, R * 0.45, Color("2a2c30"))                                                     # central solenoid well
		FastDraw.arc(self, cc, R * 0.72, 0, TAU, 40, Color(0.8, 0.45, 1.0, 0.5 + 0.4 * pulse), R * 0.16)         # plasma band
		FastDraw.arc(self, cc, R * 0.72, 0, TAU, 40, Color(1.0, 0.85, 1.0, 0.6 * pulse), R * 0.05)
		var coils := PackedVector2Array()
		for k in 12:
			var dv := Vector2.from_angle(k * TAU / 12.0)
			coils.append_array([cc + dv * R * 0.5, cc + dv * R * 1.02])
		_ml(coils, Color("c8a040"), R * 0.1)                                                            # field coils
		FastDraw.circle(self, cc, R * 0.2, Color("8a9094"))
	else:
		# zero-point core: gimbal cage round a glowing sphere
		var R := minf(w, h) * 0.4
		var cc := c
		draw_rect(Rect2(x + 0.06, y + 0.02, w - 0.12, 0.08), Color("1a1c20"))
		FastDraw.circle(self, cc, R * 0.55, Color(0.3, 0.9, 1.0, 0.25 + 0.2 * pulse))
		FastDraw.circle(self, cc, R * 0.35, Color(0.7, 1.0, 1.0, 0.8))
		FastDraw.arc(self, cc, R, 0, TAU, 32, Color("2a2c30"), R * 0.08)                                         # cage rings
		draw_line(cc + Vector2(0, -R), cc + Vector2(0, R), Color("2a2c30"), R * 0.06)
		var sp := t * 1.5
		draw_line(cc - Vector2(R * absf(cos(sp)), 0), cc + Vector2(R * absf(cos(sp)), 0), Color("3a3e44"), R * 0.06)   # spinning gimbal
		for m: Vector2 in [cc + Vector2(0, R), cc + Vector2(0, -R)]:
			FastDraw.circle(self, m, R * 0.1, Color("8a9094"))

## a radiation warning mark: three yellow blades round a dot on a black disc, radius `s`
func _trefoil(c: Vector2, s: float) -> void:
	FastDraw.circle(self, c, s, Color("d8a020"))
	for k in 3:
		var a0 := PI * 0.5 + k * TAU / 3.0
		var pts := PackedVector2Array([c])
		for q in 5:
			pts.append(c + Vector2.from_angle(a0 - 0.5 + q * 0.25) * s * 0.85)
		_poly(pts, Color("1a1a1a"))
	FastDraw.circle(self, c, s * 0.25, Color("d8a020"))
	FastDraw.circle(self, c, s * 0.15, Color("1a1a1a"))

# ---------------- glass, girders and trusses ----------------
## see-through structure (rectangle `r`, y up, material colour `c`): windows are a framed pane of tinted glass with a
## sheen (crystal darker, exotic violet); girders an I-beam with flanges, a web with lightening holes and rivets; trusses
## an open lattice of chords and diagonals
func _draw_frame_part(r: Rect2, d: Dictionary, id: String, c: Color) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	match d.sub:
		"glass":
			var tint := Color(0.55, 0.75, 0.85, 0.35)
			if "crystal" in id:
				tint = Color(0.3, 0.45, 0.6, 0.5)
			elif "exotic" in id:
				tint = Color(0.6, 0.45, 0.95, 0.45)
			elif "tempered" in id:
				tint = Color(0.5, 0.7, 0.75, 0.4)
			var frame := Color("3a3e41") if not "glass_window" in id else Color("6a5a48")
			draw_rect(r.grow(-0.02), frame)
			var pane := r.grow(-0.07)
			draw_rect(pane, Color(0.08, 0.1, 0.12, 0.6))
			draw_rect(pane, tint)
			_poly(PackedVector2Array([pane.position + Vector2(pane.size.x * 0.15, 0), pane.position + Vector2(pane.size.x * 0.35, 0), Vector2(pane.position.x + pane.size.x * 0.05, pane.end.y), Vector2(pane.position.x, pane.end.y)]), Color(1, 1, 1, 0.18))   # sheen
			if "laminated" in id:
				draw_rect(pane.grow(-0.03), Color(1, 1, 1, 0.12), false, 0.01)
			var mull := PackedVector2Array()
			var mx := x + 0.5
			while mx < r.end.x - 0.1:
				mull.append_array([Vector2(mx - 0.25, y + 0.05), Vector2(mx - 0.25, r.end.y - 0.05)])
				mx += 0.5
			_ml(mull, frame, 0.03)
		"girder":
			var fl := minf(0.07, h * 0.18)
			draw_rect(Rect2(x, r.end.y - fl, w, fl), c.darkened(0.1))                                   # top flange
			draw_rect(Rect2(x, y, w, fl), c.darkened(0.1))                                                # bottom flange
			draw_rect(Rect2(x, y + fl, w, h - fl * 2.0), c.darkened(0.3))                                # web
			var hx := x + 0.25
			while hx < r.end.x - 0.1:
				FastDraw.circle(self, Vector2(hx, r.get_center().y), (h - fl * 2.0) * 0.32, Color(0.05, 0.05, 0.05, 0.85))   # lightening holes
				hx += 0.5
			var riv := PackedVector2Array()
			var rx := x + 0.06
			while rx < r.end.x:
				riv.append_array([Vector2(rx - 0.008, r.end.y - fl * 0.5), Vector2(rx + 0.008, r.end.y - fl * 0.5), Vector2(rx - 0.008, y + fl * 0.5), Vector2(rx + 0.008, y + fl * 0.5)])
				rx += 0.12
			_ml(riv, c.lightened(0.3), 0.016)
		"truss":
			var ch := 0.045
			var chords := PackedVector2Array([Vector2(x, r.end.y - ch * 0.5), Vector2(r.end.x, r.end.y - ch * 0.5), Vector2(x, y + ch * 0.5), Vector2(r.end.x, y + ch * 0.5)])
			var bay := clampf(h, 0.25, 0.5)
			var bx := x
			var up := true
			while bx < r.end.x - 0.01:
				var bx2 := minf(r.end.x, bx + bay)
				chords.append_array([Vector2(bx, y if up else r.end.y), Vector2(bx2, r.end.y if up else y)])   # diagonals
				chords.append_array([Vector2(bx, y), Vector2(bx, r.end.y)])                                    # verticals
				up = not up
				bx = bx2
			chords.append_array([Vector2(r.end.x, y), Vector2(r.end.x, r.end.y)])
			_ml(chords, c, ch)
			var nodes := PackedVector2Array()
			bx = x
			while bx <= r.end.x + 0.001:
				nodes.append_array([Vector2(bx - 0.02, y + ch * 0.5), Vector2(bx + 0.02, y + ch * 0.5), Vector2(bx - 0.02, r.end.y - ch * 0.5), Vector2(bx + 0.02, r.end.y - ch * 0.5)])
				bx += bay
			_ml(nodes, c.darkened(0.3), 0.06)                                                              # gusset plates

# ---------------- tracks ----------------
## a track assembly over its wheels `ws` ([{pos, r, angle}], any order), `up` the hull's up axis, `mat` the material:
## a continuous belt of links wrapped round a toothed drive sprocket at the back and an idler at the front, running
## under each sprung road wheel and back over the top on return rollers. Each link carries a grouser and a pin; the
## links move with the wheels. Steel and alloy tracks are metal links, composite ones a rubber band with cleats.
func _draw_track(ws: Array, up: Vector2, mat: String, frame := PackedVector2Array()) -> void:
	if ws.is_empty():
		return
	var fwd := Vector2(up.y, -up.x)                       # hull forward (+x when level)
	var order: Array = ws.duplicate()
	order.sort_custom(func(a, b): return (a.pos as Vector2).dot(fwd) < (b.pos as Vector2).dot(fwd))
	var n := order.size()
	var rear: Dictionary = order[0]
	var front: Dictionary = order[n - 1]
	var r0: float = rear.r
	var th := clampf(r0 * 0.34, 0.06, 0.2)                # track thickness
	var rubber := mat == "composite"
	var link_col := Color("1c1b1a") if rubber else (Color("4a4440") if mat != "alloy" else Color("6a6e70"))
	var rust := Color("6a4a32") if mat == "steel" or mat == "scrap" else link_col.lightened(0.15)
	# drawn wheels: the sprocket and idler at full size on their hubs; road wheels smaller with room between them, set
	# down so they still sit on the track where it meets the ground
	var gap := 9999.0
	for k in range(1, n):
		gap = minf(gap, (order[k].pos as Vector2).distance_to(order[k - 1].pos))
	var dc := []                                          # drawn centres
	var dr := []                                          # drawn radii
	for k in n:
		var w: Dictionary = order[k]
		var rr: float = w.r
		var c: Vector2 = w.pos
		if k > 0 and k < n - 1:
			var small: float = minf(rr * 0.78, gap * 0.4)
			c = c - up * (rr - small)
			rr = small
		else:
			rr = minf(rr, maxf(gap * 0.6, rr * 0.7))
		dc.append(c)
		dr.append(rr)
	# the track's suspension, open (no plate): a rail along the part's top edge under the chassis, a hanger down to the
	# sprocket and idler hubs, and from the rail a sprung trailing arm to each road wheel
	if frame.size() == 2:
		var rail_at := func(q: Vector2) -> Vector2:
			return frame[0].lerp(frame[1], clampf((q - frame[0]).dot(fwd) / maxf(0.01, frame[0].distance_to(frame[1])), 0.0, 1.0))
		# the rail runs only between the outermost hangers (sprocket to idler), not the part's full width
		var ra: Vector2 = rail_at.call(dc[0])
		var rb: Vector2 = rail_at.call(dc[n - 1])
		draw_line(ra, rb, Color("3a3e38"), clampf(r0 * 0.22, 0.05, 0.12))
		draw_line(ra, rb, Color("5a5f52"), clampf(r0 * 0.08, 0.02, 0.04))
		var hangers := PackedVector2Array()
		for k: int in [0, n - 1]:
			hangers.append_array([rail_at.call(dc[k]), dc[k]])
		_ml(hangers, Color("2a2c26"), clampf(r0 * 0.2, 0.04, 0.11))
		var arms := PackedVector2Array()
		var springs := PackedVector2Array()
		for k in range(1, n - 1):
			var hub: Vector2 = dc[k]
			var pivot: Vector2 = hub + up * float(dr[k]) * 1.6 - fwd * float(dr[k]) * 0.9
			arms.append_array([pivot, hub])                                                 # trailing arm
			arms.append_array([rail_at.call(pivot), pivot])                                  # hanger bracket to the arm's pivot
			springs.append_array([pivot + fwd * float(dr[k]) * 0.4, rail_at.call(pivot + fwd * float(dr[k]) * 0.4)])
		_ml(arms, Color("2a2c26"), clampf(r0 * 0.18, 0.035, 0.1))
		_ml(springs, Color("8a6a30"), clampf(r0 * 0.1, 0.02, 0.06))                         # coil spring struts
	# belt path, clockwise: the top run stretched over the wheel tops (taut, so no wheel pokes through it), round the
	# front idler, back under every road wheel, and round the rear sprocket
	var tops := []
	for k in n:
		tops.append((dc[k] as Vector2) + up * (float(dr[k]) + th * 0.5))
	var hull := []                                       # upper hull of the wheel tops, rear to front
	for q in tops:
		while hull.size() >= 2:
			var a2: Vector2 = hull[hull.size() - 2]
			var b2: Vector2 = hull[hull.size() - 1]
			var cr := (b2 - a2).cross(q - a2)
			# keep the outline convex on the up side: drop b2 if it sits below the line a2 -> q
			if (cr if up.cross(fwd) < 0 else -cr) >= 0.0:
				hull.pop_back()
			else:
				break
		hull.append(q)
	var path := PackedVector2Array()
	for q in hull:
		path.append(q)
	var ua := up.angle()
	var fc: Vector2 = dc[n - 1]
	var fr: float = float(dr[n - 1]) + th * 0.5
	for k in range(1, 8):
		path.append(fc + Vector2.from_angle(ua - PI * k / 8.0) * fr)
	for k in range(n - 1, -1, -1):
		path.append((dc[k] as Vector2) - up * (float(dr[k]) + th * 0.5))
	var rc0: Vector2 = dc[0]
	var rr0: float = float(dr[0]) + th * 0.5
	for k in range(1, 8):
		path.append(rc0 + Vector2.from_angle(ua - PI - PI * k / 8.0) * rr0)
	path.append(path[0])
	FastDraw.polyline(self, path, link_col, th)                                                     # the band
	# links: grousers and pins placed along the path, shifted by how far the wheels have turned
	var total := 0.0
	var segl := []
	for k in path.size() - 1:
		var l := path[k].distance_to(path[k + 1])
		segl.append(l)
		total += l
	var pitch := clampf(th * 2.2, 0.07, 0.28)
	# the tread follows the rear wheel's turning, at most 0.4 of a link per frame: free-spinning wheels (in water or
	# in the air) would otherwise move the links nearly a whole pitch a frame, and the belt would seem to run backwards
	var tk: int = int(rear.get("part", 0))
	var ang: float = float(rear.angle)
	var prev: Array = _tread.get(tk, [ang, 0.0])
	var da: float = wrapf(ang - float(prev[0]), -PI, PI)
	var run: float = float(prev[1]) + clampf(-da * r0, -pitch * 0.4, pitch * 0.4)
	_tread[tk] = [ang, run]
	var phase := fposmod(run, pitch)
	var centre := Vector2.ZERO
	for q in dc:
		centre += q
	centre /= n
	var grousers := PackedVector2Array()
	var pins := PackedVector2Array()
	var dist := phase
	var seg := 0
	var acc := 0.0
	while dist < total and seg < segl.size():
		while seg < segl.size() and acc + float(segl[seg]) < dist:
			acc += float(segl[seg])
			seg += 1
		if seg >= segl.size():
			break
		var q := (dist - acc) / maxf(0.0001, float(segl[seg]))
		var pt := path[seg].lerp(path[seg + 1], q)
		var tan := (path[seg + 1] - path[seg]).normalized()
		var nrm := Vector2(-tan.y, tan.x)
		if nrm.dot(pt - centre) < 0.0:
			nrm = -nrm
		var g0 := pt + nrm * th * 0.45
		grousers.append_array([g0 - tan * pitch * 0.25, g0 + tan * pitch * 0.25])
		pins.append_array([pt - tan * pitch * 0.5 - nrm * th * 0.05, pt - tan * pitch * 0.5 + nrm * th * 0.05])
		dist += pitch
	_ml(grousers, rust if not rubber else Color("2a2826"), th * (0.6 if rubber else 0.45))
	if not rubber:
		_ml(pins, Color("8a8580"), th * 0.35)
	# wheels: sprocket at the back, idler at the front, road wheels between, two return rollers under the top run
	for k in n:
		var c: Vector2 = dc[k]
		var rr: float = dr[k]
		var a: float = order[k].angle
		if k == 0:
			FastDraw.circle(self, c, rr * 0.92, Color("4a4e44"))                                       # drive sprocket
			var teeth := PackedVector2Array()
			for t_i in 12:
				var dv := Vector2.from_angle(a + t_i * TAU / 12.0)
				teeth.append_array([c + dv * rr * 0.85, c + dv * (rr + th * 0.4)])
			_ml(teeth, Color("4a4e44"), rr * 0.16)
			var holes := PackedVector2Array()
			for t_i in 5:
				var hp := c + Vector2.from_angle(a + t_i * TAU / 5.0) * rr * 0.5
				holes.append_array([hp - Vector2(rr * 0.06, 0), hp + Vector2(rr * 0.06, 0)])
			_ml(holes, Color("1a1a1a"), rr * 0.16)
			FastDraw.circle(self, c, rr * 0.2, Color("8a8f93"))
			FastDraw.circle(self, c, rr * 0.09, Color("2a2c2e"))
		else:
			var idler := k == n - 1
			FastDraw.circle(self, c, rr, Color("1c1b1a") if not idler else Color("3a3e38"))           # rubber rim
			FastDraw.circle(self, c, rr * 0.82, Color("5a5f52"))                                       # steel disc
			var sp := PackedVector2Array()
			for t_i in 6:
				var dv := Vector2.from_angle(a + t_i * TAU / 6.0)
				sp.append_array([c + dv * rr * 0.22, c + dv * rr * 0.72])
			_ml(sp, Color("3a3e34"), rr * 0.1)
			FastDraw.circle(self, c, rr * 0.22, Color("8a8f93"))
			FastDraw.circle(self, c, rr * 0.1, Color("2a2c2e"))
			FastDraw.arc(self, c, rr * 0.82, PI * 0.55, PI * 0.95, 8, Color(1, 1, 1, 0.12), rr * 0.06)
	if n >= 3 and hull.size() >= 2:
		var ha: Vector2 = hull[0]
		var hb: Vector2 = hull[hull.size() - 1]
		for f2: float in [0.33, 0.67]:
			var rc := ha.lerp(hb, f2) - up * th * 1.6
			FastDraw.circle(self, rc, th * 1.05, Color("3a3e38"))                                      # return rollers
			FastDraw.circle(self, rc, th * 0.45, Color("8a8f93"))

# ---------------- module frames and container rooms ----------------
## a steel container frame round a module (rectangle `r`): corner posts, top and bottom rails and corner castings, so
## other parts can bolt on to its sides and top
func _module_cage(r: Rect2, col: Color) -> void:
	var x := r.position.x
	var y := r.position.y
	var ft := 0.06
	var rails := PackedVector2Array([Vector2(x, r.end.y - ft * 0.5), Vector2(r.end.x, r.end.y - ft * 0.5), Vector2(x, y + ft * 0.5), Vector2(r.end.x, y + ft * 0.5),
		Vector2(x + ft * 0.5, y), Vector2(x + ft * 0.5, r.end.y), Vector2(r.end.x - ft * 0.5, y), Vector2(r.end.x - ft * 0.5, r.end.y)])
	_ml(rails, col, ft)
	_ml(PackedVector2Array([Vector2(x, r.end.y - ft), Vector2(r.end.x, r.end.y - ft), Vector2(x + ft, y), Vector2(x + ft, r.end.y)]), Color(1, 1, 1, 0.1), 0.01)
	var cast := PackedVector2Array()
	for q: Vector2 in [Vector2(x, y), Vector2(r.end.x - 0.08, y), Vector2(x, r.end.y - 0.08), Vector2(r.end.x - 0.08, r.end.y - 0.08)]:
		draw_rect(Rect2(q, Vector2(0.08, 0.08)), col.darkened(0.35))                              # corner castings
		cast.append_array([q + Vector2(0.03, 0.04), q + Vector2(0.05, 0.04)])
	_ml(cast, Color("101010"), 0.025)

## the workbench and research labs as converted shipping containers: a corrugated shell with its roll-up door raised,
## a lit interior and the fittings (workbench: a tool pegboard, a bench with a vice and a red tool chest; labs: a lab
## bench with flasks and a microscope, a wall monitor, a server rack from Mk2 and a glowing sample at Mk3), in a frame
func _draw_container_room(r: Rect2, id: String) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var lab := id.begins_with("research_lab")
	var shell := Color("d8d2c0") if lab else Color("c8582a")
	var inner := Color("e8e6e0") if lab else Color("b8b4aa")
	draw_rect(r, shell)
	var wall := Rect2(x + 0.06, y + 0.08, w - 0.12, h - 0.2)
	draw_rect(wall, inner)                                                                        # inside back wall
	var ribs := PackedVector2Array()
	var rx := wall.position.x + 0.03
	while rx < wall.end.x:
		ribs.append_array([Vector2(rx, wall.position.y), Vector2(rx, wall.end.y)])
		rx += 0.06
	_ml(ribs, Color(0, 0, 0, 0.08), 0.02)                                                         # corrugation
	draw_rect(Rect2(wall.position.x, wall.position.y, wall.size.x, 0.03), Color("5a5650"))       # floor
	var door := Rect2(x + 0.06, wall.end.y - 0.08, w - 0.12, 0.08)
	draw_rect(door, shell.darkened(0.12))                                                         # rolled-up door
	draw_line(Vector2(door.position.x, door.position.y + 0.04), Vector2(door.end.x, door.position.y + 0.04), Color(0, 0, 0, 0.2), 0.01)
	var lamp_y := door.position.y - 0.02
	draw_rect(Rect2(wall.get_center().x - wall.size.x * 0.3, lamp_y - 0.015, wall.size.x * 0.6, 0.02), Color(1.0, 0.97, 0.85))   # strip light
	_poly(PackedVector2Array([Vector2(wall.position.x + 0.05, lamp_y), Vector2(wall.end.x - 0.05, lamp_y), Vector2(wall.end.x, wall.position.y + 0.03), Vector2(wall.position.x, wall.position.y + 0.03)]), Color(1.0, 0.95, 0.8, 0.12))
	var fl := wall.position.y + 0.03
	var ih := lamp_y - fl
	if not lab:
		var peg := Rect2(wall.position.x + 0.04, fl + ih * 0.5, wall.size.x * 0.5, ih * 0.42)
		draw_rect(peg, Color("2a2c2e"))                                                           # pegboard
		var tools := PackedVector2Array()
		for k in 6:
			var tx := peg.position.x + 0.03 + k * (peg.size.x - 0.06) / 5.0
			tools.append_array([Vector2(tx, peg.end.y - 0.02), Vector2(tx, peg.end.y - 0.02 - peg.size.y * (0.4 + 0.3 * ((k * 7) % 3) / 2.0))])
		_ml(tools, Color("e07020"), 0.015)
		var bench := Rect2(wall.position.x + 0.04, fl + ih * 0.32, wall.size.x * 0.55, 0.03)
		draw_rect(bench, Color("6a6f73"))                                                         # bench top
		_ml(PackedVector2Array([Vector2(bench.position.x + 0.02, fl), Vector2(bench.position.x + 0.02, bench.position.y), Vector2(bench.end.x - 0.02, fl), Vector2(bench.end.x - 0.02, bench.position.y)]), Color("4a4e52"), 0.015)
		draw_rect(Rect2(bench.position.x + 0.03, bench.end.y, 0.06, 0.035), Color("3a5a8a"))      # vice
		var chest := Rect2(wall.end.x - wall.size.x * 0.32, fl + 0.02, wall.size.x * 0.22, ih * 0.5)
		draw_rect(chest, Color("c8281e"))                                                         # tool chest
		var dr := PackedVector2Array()
		for k in 4:
			var dy := chest.position.y + chest.size.y * (k + 0.5) / 4.0
			dr.append_array([Vector2(chest.position.x + 0.01, dy), Vector2(chest.end.x - 0.01, dy)])
		_ml(dr, Color("8a1d16"), 0.008)
		FastDraw.circle(self, Vector2(chest.position.x + 0.02, fl + 0.01), 0.012, Color("1a1a1a"))
		FastDraw.circle(self, Vector2(chest.end.x - 0.02, fl + 0.01), 0.012, Color("1a1a1a"))
	else:
		var mk := int(id.substr(id.length() - 1))
		var bench := Rect2(wall.position.x + 0.05, fl + ih * 0.32, wall.size.x * 0.5, 0.035)
		draw_rect(Rect2(bench.position.x, fl, bench.size.x, bench.position.y - fl), Color("c8ccd0"))   # bench cabinet
		draw_rect(bench, Color("2a2c2e"))                                                         # worktop
		var cols := [Color(0.4, 0.9, 1.0, 0.85), Color(0.6, 1.0, 0.4, 0.85), Color(1.0, 0.5, 0.8, 0.85)]
		for k in 3:
			var fx := bench.position.x + 0.05 + k * bench.size.x * 0.22
			_poly(PackedVector2Array([Vector2(fx - 0.03, bench.end.y), Vector2(fx + 0.03, bench.end.y), Vector2(fx + 0.01, bench.end.y + 0.08), Vector2(fx - 0.01, bench.end.y + 0.08)]), cols[k])   # flasks
		var mic := Vector2(bench.end.x - 0.06, bench.end.y)
		draw_line(mic, mic + Vector2(0, 0.12), Color("2a2c2e"), 0.02)                              # microscope
		draw_line(mic + Vector2(0, 0.12), mic + Vector2(-0.05, 0.16), Color("2a2c2e"), 0.025)
		var mon := Rect2(bench.position.x + bench.size.x * 0.1, bench.end.y + ih * 0.3, bench.size.x * 0.4, ih * 0.22)
		draw_rect(mon, Color("1a1a1a"))                                                           # wall monitor
		draw_rect(mon.grow(-0.012), Color("0c3a4a"))
		var trace := PackedVector2Array()
		for k in 8:
			trace.append(Vector2(mon.position.x + 0.02 + k * (mon.size.x - 0.04) / 7.0, mon.get_center().y + 0.02 * sin(k * 1.3 + t * 2.0)))
		FastDraw.polyline(self, trace, Color("5fe0ff"), 0.008)
		if mk >= 2:
			var rk := Rect2(wall.end.x - wall.size.x * 0.22, fl, wall.size.x * 0.14, ih * 0.85)
			draw_rect(rk, Color("1a1c1e"))                                                        # server rack
			for k in 6:
				FastDraw.circle(self, Vector2(rk.position.x + 0.03, rk.position.y + 0.04 + k * rk.size.y / 6.0), 0.01, Color(0.3, 1.0, 0.4) if int(t * 3.0 + k) % 3 else Color("1e3a1e"))
		if mk == 3:
			var oc := Vector2(wall.end.x - wall.size.x * 0.38, fl + ih * 0.55)
			FastDraw.circle(self, oc, 0.08, Color(0.4, 0.8, 1.0, 0.35 + 0.15 * sin(t * 2.0)))              # glowing sample
			FastDraw.circle(self, oc, 0.04, Color(0.8, 0.95, 1.0))
	# hazard flashes on the top corners, then the frame
	for hx: float in [x + 0.1, r.end.x - 0.28]:
		var hz := Rect2(hx, r.end.y - 0.1, 0.18, 0.04)
		draw_rect(hz, Color("d8a020"))
		_ml(PackedVector2Array([hz.position + Vector2(0.04, 0), hz.position + Vector2(0.0, 0.04), hz.position + Vector2(0.1, 0), hz.position + Vector2(0.06, 0.04), hz.position + Vector2(0.16, 0), hz.position + Vector2(0.12, 0.04)]), Color("1a1a1a"), 0.015)
	_module_cage(r, shell.darkened(0.3))

# ---------------- shield bubble and EMP ring ----------------
func _draw_shield() -> void:
	var com: Vector2 = state.get("com", Vector2.ZERO)
	emp_t += get_process_delta_time()
	if emp_t < 0.6:
		var q := emp_t / 0.6
		FastDraw.arc(self, com, emp_r * q, 0, TAU, 48, Color(0.5, 0.8, 1.0, 0.8 * (1.0 - q)), 0.25)
	if shield.is_empty() or float(shield.get("max", 0.0)) <= 0.0:
		return
	var frac: float = clampf(float(shield.hp) / float(shield.max), 0.0, 1.0)
	if frac <= 0.0:
		return
	var rr: float = minf(float(shield.radius), 6.0)
	var fl: float = float(shield.get("flash", 0.0))
	FastDraw.circle(self, com, rr, Color(0.35, 0.7, 1.0, 0.05 + 0.05 * frac + fl * 0.4))
	FastDraw.arc(self, com, rr, 0, TAU, 48, Color(0.5, 0.85, 1.0, 0.25 + 0.35 * frac + fl), 0.05 + fl * 0.1)

# ---------------- shield emitters and the EMP projector ----------------
## shield emitters: a pylon on a base with a ring of emitter fins round a glowing field orb (brighter while charged);
## the EMP projector: a copper-wound coil tower on a capacitor base under a dish, sparking as it charges
func _draw_defence(r: Rect2, d: Dictionary) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var c := r.get_center()
	if d.sub == "shield":
		var frac: float = 0.3
		if not shield.is_empty() and float(shield.get("max", 0.0)) > 0.0:
			frac = clampf(float(shield.hp) / float(shield.max), 0.0, 1.0)
		draw_line(Vector2(c.x, y), Vector2(c.x, y + h * 0.55), Color("5a5f63"), w * 0.12)   # pylon, straight off the deck (no base slab)
		var oc := Vector2(c.x, y + h * 0.68)
		var orr := minf(w, h) * 0.2
		for k in 6:
			var dv := Vector2.from_angle(PI * 0.5 + (k - 2.5) * 0.45)
			draw_line(oc + dv * orr * 1.1, oc + dv * orr * 1.7, Color("8a9094"), w * 0.05)                # emitter fins
		FastDraw.circle(self, oc, orr * 1.3, Color(0.35, 0.7, 1.0, 0.15 + 0.25 * frac))
		FastDraw.circle(self, oc, orr, Color(0.55, 0.85, 1.0, 0.5 + 0.5 * frac * (0.8 + 0.2 * sin(t * 4.0))))
	else:
		draw_rect(Rect2(x + 0.06, y + 0.03, w - 0.12, h * 0.25), Color("2a2c30"))                    # capacitor base
		var caps := PackedVector2Array()
		for k in 4:
			var cx := x + 0.12 + k * (w - 0.24) / 3.0
			caps.append_array([Vector2(cx, y + 0.06), Vector2(cx, y + h * 0.25)])
		_ml(caps, Color("c3c8cc"), 0.06)
		var tw := Rect2(c.x - w * 0.14, y + h * 0.28, w * 0.28, h * 0.45)
		draw_rect(tw, Color("3a3e44"))                                                             # coil tower
		var coil := PackedVector2Array()
		var cy := tw.position.y + 0.03
		while cy < tw.end.y - 0.02:
			coil.append_array([Vector2(tw.position.x - 0.02, cy), Vector2(tw.end.x + 0.02, cy + 0.02)])
			cy += 0.045
		_ml(coil, Color("b8662e"), 0.025)                                                          # copper windings
		var dc := Vector2(c.x, tw.end.y + 0.04)
		FastDraw.arc(self, dc + Vector2(0, h * 0.12), w * 0.36, PI * 1.15, PI * 1.85, 14, Color("8a9094"), 0.05)   # dish
		FastDraw.circle(self, dc + Vector2(0, h * 0.02), 0.05, Color(0.6, 0.85, 1.0, 0.6 + 0.4 * sin(t * 9.0)))
		if int(t * 6.0) % 4 == 0:
			FastDraw.polyline(self, PackedVector2Array([dc, dc + Vector2(0.08, 0.06), dc + Vector2(0.02, 0.12), dc + Vector2(0.1, 0.18)]), Color(0.7, 0.9, 1.0, 0.8), 0.012)   # spark

## a wheel's drawn angle follows the real one at most 0.3 rad a frame, so a free-spinning wheel (in water or in the
## air) still looks like it turns forwards instead of strobing backwards
var _wheel_ang := {}
func _wheel_draw_angle(w: Dictionary) -> float:
	var k: int = int(w.part)
	var a: float = float(w.angle)
	var prev: Array = _wheel_ang.get(k, [a, a])
	var drawn: float = float(prev[1]) + clampf(wrapf(a - float(prev[0]), -PI, PI), -0.3, 0.3)
	_wheel_ang[k] = [a, drawn]
	return drawn

# ---------------- crew cabs ----------------
## the cab parts with a windscreen, with their body transform and footprint: [xf, rect, style]
func _cab_screens() -> Array:
	var out := []
	if player.size() > 0 or state.is_empty():
		return out   # the driver is out
	var bodies: Array = state.get("bodies", [])
	for i in parts.size():
		var d := Parts.def(parts[i].t)
		if i != driver_seat or d.role != "cockpit" or not d.stats.has("style") or _cab_screen(String(d.stats["style"])).is_empty():
			continue
		var p: Dictionary = parts[i]
		var b: int = part_body[i] if i < part_body.size() else 0
		var xf: Array = [bodies[b].pos, bodies[b].angle] if b > 0 and b < bodies.size() else [state.pos, state.angle]
		var sz: Vector2i = Parts.dims(p)
		out.append([xf, Rect2(p.x * PG - .25, p.y * PG - .25, sz.x * PG, sz.y * PG), String(d.stats["style"])])
	return out

## a tyre in soft ground sits in it: the sim sinks its collision circle into the mud (w.clip), and the part of the drawn
## tyre below its contact line isn't drawn at all. _wheel_mask draws, for each wheel, the area above that line (tilted
## to the ground under it); the tyres, drawn by _wheel_drawer under it, show only there. Behind the rig's own drawing,
## as a side view's wheels sit inside the body and fenders
func _sync_wheels() -> void:
	if _wheel_mask == null:
		_wheel_mask = get_script().new()
		_wheel_mask.cab_role = "wheel_mask"
		_wheel_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		add_child(_wheel_mask)
		_wheel_drawer = get_script().new()
		_wheel_drawer.cab_role = "wheels"
		_wheel_drawer.material = material
		_wheel_mask.add_child(_wheel_drawer)
		_front = get_script().new()
		_front.cab_role = "front"
		_front.material = material
		add_child(_front)
	# the helpers draw from this view's own state (shared by reference: arrays and dictionaries aren't copied)
	for n in [_wheel_mask, _wheel_drawer, _front]:
		_share_state(n)
		n.queue_redraw()
	# keep the layering: the cab crew helpers, then the wheels, then what goes over them
	move_child(_wheel_mask, get_child_count() - 1)
	move_child(_front, get_child_count() - 1)

const _NOT_SHARED := ["cab_role", "layer_body", "thumbs", "_cab_mask", "_cab_driver", "_wheel_mask", "_wheel_drawer", "_front", "_layers", "material", "clip_children",
	# the on-foot figure's own animation state lives in the helper that draws it (_front): copied over from this view
	# every frame it restarted each turn from "facing right", leaving the figure squeezed thin when it faced left
	"_anim_t", "_ph", "_air", "_land", "_land_k", "_vy_last", "_turn", "_head_face", "_behind_t", "_fidget", "_swim_k", "_recoil", "_facing"]
var _share_names: Array = []
func _share_state(n: Node) -> void:
	if _share_names.is_empty():
		for pr in get_property_list():
			if pr.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not (String(pr.name) in _NOT_SHARED):
				_share_names.append(pr.name)
	for k in _share_names:
		n.set(k, get(k))

const MASK_SOFT := [1, 2, 9, 10, 11, 12, 21]   # topsoil, dirt, mud, sand, snow, clay, tar (terrain.h Mat)
## the mud in front of the tyre: the sim's physics tyre sinks into soft ground below the drawn one (w.clip), and the
## ground itself, as the cells have it now (ruts, rut walls and all), stands in front of the drawn tyre. The mask is
## the area above the real ground across the tyre, column by column; the tyre shows only there
func _draw_wheel_mask() -> void:
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	var sim = m.sim if m != null else null
	for w in state.get("wheels", []):
		draw_colored_polygon(_wheel_mask_poly(w, sim), Color.WHITE)

## one wheel's mask (world frame): the area above the real ground across the tyre, column by column (over the whole
## tyre when it isn't sunk into soft ground)
func _wheel_mask_poly(w: Dictionary, sim) -> PackedVector2Array:
	var rr: float = float(w.r) + tire_sink + 0.06
	var c: Vector2 = w.pos
	var floor_y: float = c.y - rr - 0.1
	var soft: bool = sim != null and float(w.get("clip", 0.0)) > 0.005
	var pts := PackedVector2Array()
	if soft:
		var g0 := int(floor((c.x - rr) / 0.25)) - 1
		var g1 := int(floor((c.x + rr) / 0.25)) + 1
		for g in range(g0, g1 + 1):
			var gx: float = (g + 0.5) * 0.25
			var gt: Vector2 = sim.ground_top(gx, c.y + rr)
			var y: float = floor_y
			if int(gt.y) in MASK_SOFT and gt.x > floor_y and gt.x < c.y + rr:
				y = gt.x - 0.03          # a hair under the drawn edge, so no sky shows between tyre and mud
			pts.append(Vector2(gx, y))
	else:
		pts.append(Vector2(c.x - rr - 0.3, floor_y))
		pts.append(Vector2(c.x + rr + 0.3, floor_y))
	pts.append(Vector2(pts[pts.size() - 1].x, c.y + rr + 0.1))
	pts.append(Vector2(pts[0].x, c.y + rr + 0.1))
	return pts

## the ground's colour where a tyre has sunk into it (terrain.h Mat ids), for a wheel that can't be clipped
const SOFT_FILL := {1: Color("8a5e38"), 2: Color("7a5232"), 9: Color("4f3d2b"), 10: Color("d6b474"), 11: Color("dae6f4"), 12: Color("9a5a3a"), 21: Color("1e1a18")}

## a wheel bumped forward or back is drawn in its place among the parts, not by the masked wheel helper: it sits in
## soft ground the same way, its tyre cut off at the ground line by hand (a painted wheel drawn as just the part of
## its sprite above the ground; a drawn one has the ground painted back over its foot)
func _draw_wheel_sunk(w: Dictionary, wtype: String, a: float, r: float, body_a: float, fl: Array) -> bool:
	if float(w.get("clip", 0.0)) <= 0.005:
		return false
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	var sim = m.sim if m != null else null
	if sim == null:
		return false
	var c: Vector2 = w.pos
	var disk := PackedVector2Array()
	for k in 40:
		disk.append(c + Vector2.from_angle(TAU * k / 40.0) * r)
	var vis: Array = Geometry2D.intersect_polygons(disk, _wheel_mask_poly(w, sim))
	var art: Texture2D = null
	if wtype != "" and Parts.def(wtype).get("stats", {}).has("art"):
		art = _art(String(Parts.def(wtype).stats["art"]))
	if art != null:
		# the sprite's own frame: turned about its hub, flipped up the way _draw_wheel_t draws it
		var to_local := Transform2D(a, c).affine_inverse()
		draw_set_transform_matrix(_xf * Transform2D(a, c))
		for poly in vis:
			var lp := PackedVector2Array()
			var uv := PackedVector2Array()
			for q in poly:
				var l: Vector2 = to_local * q
				lp.append(l)
				uv.append(Vector2((l.x + r) / (2.0 * r), 1.0 - (l.y + r) / (2.0 * r)))
			draw_polygon(lp, PackedColorArray([Color.WHITE]), uv, art)
		draw_set_transform_matrix(_xf)
		return true
	_draw_wheel(c, a, r, body_a, fl[0], fl[1], _wheel_style(wtype) if wtype != "" else "")
	var gm := int(sim.ground_top(c.x, c.y + r).y)
	var fill: Color = SOFT_FILL.get(gm, Color("4f3d2b"))
	for poly in Geometry2D.clip_polygons(disk, _wheel_mask_poly(w, sim)):
		draw_colored_polygon(poly, fill)
	return true

func _draw_wheels() -> void:
	if state.is_empty():
		return
	# the suspension struts, over the rig's parts and under the tyres: drawn with the body, a painted car body (which
	# hangs down over the wheel arches) hid them
	_draw_struts()
	var belts := {}
	for w in state.wheels:
		var src: int = sim_src[w.part] if w.part < sim_src.size() else -1
		if src >= 0 and src < parts.size() and Parts.def(parts[src].t).role == "track":
			belts[src] = true
	for w in state.wheels:
		var wsrc: int = sim_src[w.part] if w.part < sim_src.size() else -1
		if belts.has(wsrc) or _wheel_z(w) != Parts.Z_WHEEL:
			continue   # track wheels go with their track; a wheel bumped back or forward is drawn in that pass
		_draw_one_wheel(w)

## a wheel part `t` at `c` turned to `a`, radius `r`: its painted sprite if it has one (turning with the wheel), else
## the drawn wheel in its style. The build menu, still rigs, ghosts and the driving rig all draw wheels through here,
## so a wheel's icon is the same picture as the wheel on the road.
func _draw_wheel_t(t: String, c: Vector2, a: float, r: float, body_a := 0.0, flat_dir := -PI * 0.5, flat := 0.0, alpha := 1.0) -> void:
	if t != "" and Parts.def(t).get("stats", {}).has("art"):
		var wt := _art(String(Parts.def(t).stats["art"]))
		if wt != null:
			# in whatever frame is set (world, a still rig, a thumbnail tile), turned about its hub
			draw_set_transform_matrix(_xf * Transform2D(a, c))
			draw_texture_rect(wt, Rect2(Vector2(-r, -r), Vector2(r * 2.0, -r * 2.0)), false, Color(1, 1, 1, alpha))
			draw_set_transform_matrix(_xf)
			return
	_draw_wheel(c, a, r, body_a, flat_dir, flat, _wheel_style(t) if t != "" else "")

## one tyre at its place on the rig (world frame): a painted wheel's sprite, else the drawn wheel
func _draw_one_wheel(w: Dictionary) -> void:
	var ang: float = state.angle
	var fl := _tyre_flat_for(w)
	var wsrc: int = sim_src[w.part] if w.part < sim_src.size() else -1
	# the wheel's part type: its grid part, or for a free-placed wheel the type it was welded on as
	var wtype: String = String(parts[wsrc].t) if wsrc >= 0 and wsrc < parts.size() else String(sim_wheel_t.get(int(w.part), ""))
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
	if cab_role != "wheels" and _draw_wheel_sunk(w, wtype, _wheel_draw_angle(w), float(w.r) + tire_sink, ang, fl):
		return
	_draw_wheel_t(wtype, w.pos, _wheel_draw_angle(w), float(w.r) + tire_sink, ang, fl[0], fl[1])

func _sync_cab_crew() -> void:
	if _cab_mask == null:
		_cab_mask = get_script().new()
		_cab_mask.cab_role = "mask"
		_cab_mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		add_child(_cab_mask)
		_cab_driver = get_script().new()
		_cab_driver.cab_role = "driver"
		_cab_driver.material = material
		_cab_mask.add_child(_cab_driver)
	for n in [_cab_mask, _cab_driver]:
		n.state = state
		n.parts = parts
		n.part_body = part_body
		n.player = player
		n.driver_seat = driver_seat
		n.welds = welds
		n.detail = detail
		n.lamps_on = lamps_on
		n.visible = not build_mode
		n.queue_redraw()

func _draw_cab_crew() -> void:
	for c in _cab_screens():
		var r: Rect2 = c[1]
		var sc: Array = _cab_screen(c[2])
		_dxf(c[0][0], c[0][1], Vector2.ONE)
		var wr := Rect2(_cp(r, sc[0], sc[1]), _cp(r, sc[2], sc[3]) - _cp(r, sc[0], sc[1])).abs()
		if cab_role == "mask":
			draw_rect(wr, Color.WHITE)
			continue
		var su: Array = CAB_SEAT.get(c[2], [0.4, 0.4])
		draw_rect(wr, Color("1e2428"))                                        # the cab's dim interior behind him
		if _cab_art(c[2]) != null:
			_draw_seated_driver(_seat_for_window(wr))
		else:
			_draw_seated_driver(Rect2(_cp(r, su[0], su[1]) - Vector2(0, 0.22), Vector2(PG, PG)))
		draw_rect(wr, Color(0.55, 0.62, 0.66, 0.14))                          # glass
		draw_line(wr.position + Vector2(wr.size.x * 0.15, wr.size.y * 0.8), wr.position + Vector2(wr.size.x * 0.45, wr.size.y * 0.2), Color(1, 1, 1, 0.14), 0.03)
		if sc[4]:
			var g := PackedVector2Array()
			var x := wr.position.x + 0.07
			while x < wr.end.x:
				g.append_array([Vector2(x, wr.position.y), Vector2(x, wr.end.y)])
				x += 0.07
			var y := wr.position.y + 0.07
			while y < wr.end.y:
				g.append_array([Vector2(wr.position.x, y), Vector2(wr.end.x, y)])
				y += 0.07
			_ml(g, Color(0.55, 0.5, 0.42, 0.55), 0.012)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

## Wasteland cabs (Catalog.CABS), front toward +x: each a silhouette in faded paint with rust patches, mesh-guarded
## windows, panel seams and rivets, plus its own kit (stacks, lamps, bull bars, spikes, ladders, horns), and the
## driver seated at the windscreen while aboard. r is the footprint (y up); u, v run 0..1 across it.
const CAB_PAINT := {"cage": Color("6e4426"), "sedan": Color("46566a"), "truck": Color("94582e"), "van": Color("aaa292"),
	"tractor": Color("8a3428"), "pickup": Color("585a4c"), "cabover": Color("b0922e"), "bus": Color("b89a2c"),
	"sleeper": Color("74382a"), "riot": Color("34363a"), "juggernaut": Color("4a4642"), "locomotive": Color("5a4a40")}

func _cp(r: Rect2, u: float, v: float) -> Vector2:
	return r.position + Vector2(u * r.size.x, v * r.size.y)

func _cab_poly(r: Rect2, uv: Array, col: Color) -> void:
	var pts := PackedVector2Array()
	for q in uv:
		pts.append(_cp(r, q[0], q[1]))
	_poly(pts, col)
	pts.append(pts[0])
	FastDraw.polyline(self, pts, INK, 0.035)

## a window: dark glass, a sheen, and (mesh) a welded wire guard over it
var _cab_seat := Rect2()
var _cab_pending := false
## the driver inside a cab, framed by its window: head and shoulders sized to the glass so none of him shows outside
## it (helmet, goggles, scarf, a hand on the wheel)
func _cab_bust(wr: Rect2) -> void:
	var s: float = minf(wr.size.x, wr.size.y)
	var head := Vector2(wr.position.x + wr.size.x * 0.42, wr.position.y + wr.size.y * 0.6)
	var hr: float = s * 0.2
	var sh := Rect2(head.x - s * 0.34, wr.position.y, s * 0.68, (head.y - hr * 0.6) - wr.position.y)
	draw_rect(sh, Color("4a3a2a"))                                          # jacket
	draw_rect(Rect2(sh.position.x, sh.end.y - s * 0.07, sh.size.x, s * 0.07), Color("7a5a3a"))   # scarf
	FastDraw.circle(self, head, hr, Color("b08a6a"))                                   # face
	FastDraw.circle(self, head + Vector2(0, hr * 0.25), hr * 1.02, Color("3a3a34"))    # helmet
	draw_rect(Rect2(head.x - hr * 0.2, head.y - hr * 0.25, hr * 1.1, hr * 0.42), Color("2a2a26"))   # goggles band
	FastDraw.circle(self, head + Vector2(hr * 0.55, -hr * 0.05), hr * 0.22, Color("8ab0c0"))   # lens glint
	var wheel := Vector2(minf(wr.end.x - s * 0.12, head.x + s * 0.32), wr.position.y + s * 0.12)
	FastDraw.arc(self, wheel, s * 0.14, PI * 0.15, PI * 0.85, 8, Color("1a1816"), s * 0.05)   # steering wheel rim

## where the driver sits in each cab (u, v of the seat's bottom-left)
const CAB_SEAT := {"cage": [0.18, 0.06], "sedan": [0.47, 0.42], "truck": [0.38, 0.5], "van": [0.66, 0.42], "tractor": [0.12, 0.45],
	"pickup": [0.44, 0.48], "cabover": [0.58, 0.5], "bus": [0.8, 0.45], "sleeper": [0.44, 0.52], "riot": [0.62, 0.5],
	"juggernaut": [0.62, 0.56], "locomotive": [0.64, 0.62]}
func _cab_window(r: Rect2, u0: float, v0: float, u1: float, v1: float, mesh := true) -> void:
	var a := _cp(r, u0, v0)
	var b := _cp(r, u1, v1)
	var wr := Rect2(a, b - a).abs()
	draw_rect(wr, Color("1e2428"))
	draw_rect(wr, Color(0.55, 0.62, 0.66, 0.12))
	draw_line(wr.position + Vector2(wr.size.x * 0.15, wr.size.y * 0.8), wr.position + Vector2(wr.size.x * 0.45, wr.size.y * 0.2), Color(1, 1, 1, 0.12), 0.03)
	if mesh:
		var g := PackedVector2Array()
		var step := 0.07
		var x := wr.position.x + step
		while x < wr.end.x:
			g.append_array([Vector2(x, wr.position.y), Vector2(x, wr.end.y)])
			x += step
		var y := wr.position.y + step
		while y < wr.end.y:
			g.append_array([Vector2(wr.position.x, y), Vector2(wr.end.x, y)])
			y += step
		_ml(g, Color(0.55, 0.5, 0.42, 0.55), 0.012)
	draw_rect(wr, INK, false, 0.03)

func _cab_rust(r: Rect2, p: Dictionary, n: int) -> void:
	for k in n:
		var h := _rnd(p, 40 + k)
		var c := _cp(r, 0.1 + h * 0.8, 0.15 + _rnd(p, 60 + k) * 0.6)
		var rad := 0.05 + _rnd(p, 80 + k) * 0.1
		FastDraw.circle(self, c, rad, Color(0.45, 0.22, 0.1, 0.35))
		FastDraw.circle(self, c + Vector2(rad * 0.3, -rad * 0.2), rad * 0.5, Color(0.3, 0.14, 0.07, 0.35))

func _cab_rivets(r: Rect2, v: float, n: int) -> void:
	for k in n:
		FastDraw.circle(self, _cp(r, (k + 0.5) / n, v), 0.018, Color(0, 0, 0, 0.45))

func _cab_stack(r: Rect2, u: float, v0: float, v1: float) -> void:
	var a := _cp(r, u, v0)
	var b := _cp(r, u, v1)
	draw_line(a, b, Color("3a3634"), 0.09)
	draw_line(a, b, Color("6a625a"), 0.05)
	draw_line(b, b + Vector2(0.06, 0.05), Color("2a2624"), 0.08)   # bent rain cap

func _cab_lamp(r: Rect2, u: float, v: float, s := 0.05) -> void:
	var c := _cp(r, u, v)
	FastDraw.circle(self, c, s * 1.3, Color("2a2622"))
	FastDraw.circle(self, c, s, Color("e8d890") if lamps_on else Color("8a8270"))

## wheel wells: dark half-discs cut up into the body's bottom edge (the rig's own wheels sit below)
func _cab_arches(r: Rect2, us: Array) -> void:
	var rad: float = minf(0.24, r.size.y * 0.2)
	for u in us:
		var c := _cp(r, u, 0.04)
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(c + Vector2.from_angle(PI * k / 8.0) * rad)
		_poly(pts, Color("161412"))

## painted cab art (art/cabs/<id>.png, side profiles facing +x with the background cut out), stretched over the
## footprint. A style without a texture falls back to the drawn silhouette below.
const CAB_ART := {"cage": "cab_scout_cage", "sedan": "cab_rust_sedan", "truck": "cab_scrap_truck", "van": "cab_welded_van",
	"tractor": "cab_tractor", "pickup": "cab_armored_pickup", "cabover": "cab_cabover", "bus": "cab_bus_front",
	"sleeper": "cab_war_sleeper", "riot": "cab_riot", "juggernaut": "cab_juggernaut", "locomotive": "cab_locomotive"}
## the driver's window in each painted cab [u0, v0, u1, v1, wire mesh] (v up from the bottom). Styles left out (riot,
## juggernaut: armoured slits) hide him; the open cage seats him in the frame at CAB_ART_SEAT.
const CAB_ART_SCREEN := {"sedan": [0.49, 0.63, 0.6, 0.88, true], "truck": [0.27, 0.54, 0.53, 0.72, true],
	"van": [0.62, 0.55, 0.73, 0.82, false], "pickup": [0.46, 0.55, 0.62, 0.79, false], "cabover": [0.39, 0.56, 0.74, 0.78, false],
	"bus": [0.62, 0.56, 0.8, 0.78, false], "sleeper": [0.55, 0.42, 0.63, 0.6, false], "locomotive": [0.32, 0.67, 0.53, 0.79, false]}
const CAB_ART_SEAT := {"cage": [0.47, 0.3]}
static var _cab_tex := {}

func _cab_art(style: String) -> Texture2D:
	if not _cab_tex.has(style):
		var path := "res://art/cabs/%s.png" % CAB_ART.get(style, "")
		_cab_tex[style] = load(path) if CAB_ART.has(style) and ResourceLoader.exists(path) else null
	return _cab_tex[style]

## the window the driver shows through, or [] when he is hidden
func _cab_screen(style: String) -> Array:
	if _cab_art(style) != null:
		return []   # painted cabs show as painted: no driver drawn in them (CAB_ART_SCREEN keeps their windows)
	return CAB_SCREEN.get(style, [])

## the seat rect _draw_seated_driver wants, so his head sits in the middle of the window
func _seat_for_window(wr: Rect2) -> Rect2:
	var hip := Vector2(wr.get_center().x - 0.05, wr.get_center().y - 0.33)
	return Rect2(hip + Vector2(0.04 - PG * 0.5, -0.22), Vector2(PG, PG))

func _draw_crew_cab(r: Rect2, style: String, health: float, p: Dictionary) -> void:
	var tex := _cab_art(style)
	if tex != null:
		var tint := Color.WHITE.lerp(Color(0.72, 0.42, 0.34), (1.0 - health) * 0.6)
		draw_texture_rect(tex, Rect2(r.position, Vector2(r.size.x, -r.size.y)), false, tint)   # y is up: a negative height flips it in place
		if CAB_ART_SEAT.has(style):
			var hs: Array = CAB_ART_SEAT[style]
			var hip := _cp(r, hs[0], hs[1])
			_cab_seat = Rect2(hip + Vector2(0.04 - PG * 0.5, -0.22), Vector2(PG, PG))
		_cab_pending = false
		return
	var paint: Color = CAB_PAINT.get(style, Color("5a5650")).lerp(Color("5a1e14"), (1.0 - health) * 0.5)
	var dark := paint.darkened(0.45)
	var seat := Rect2(_cp(r, 0.35, 0.12), Vector2(PG, PG))
	var su: Array = CAB_SEAT.get(style, [0.4, 0.4])
	_cab_seat = Rect2(_cp(r, su[0], su[1]) - Vector2(0, 0.22), Vector2(PG, PG))
	_cab_pending = false
	match style:
		"cage":
			# a welded tube roll cage around an open seat
			var tubes := [[0.05, 0.1, 0.05, 0.75], [0.05, 0.75, 0.55, 0.98], [0.55, 0.98, 0.95, 0.55], [0.95, 0.55, 0.95, 0.1],
				[0.05, 0.1, 0.95, 0.1], [0.05, 0.75, 0.95, 0.55], [0.3, 0.1, 0.55, 0.98], [0.95, 0.35, 1.0, 0.3]]
			draw_rect(Rect2(_cp(r, 0.2, 0.1), Vector2(r.size.x * 0.4, 0.08)), Color("1c2a30"))
			draw_rect(Rect2(_cp(r, 0.2, 0.1), Vector2(0.07, r.size.y * 0.5)), Color("1c2a30"))
			seat = Rect2(_cp(r, 0.18, 0.06), Vector2(PG, PG))
			if _is_driver_seat(p):
				_draw_seated_driver(seat)
			for tb in tubes:
				draw_line(_cp(r, tb[0], tb[1]), _cp(r, tb[2], tb[3]), INK, 0.075)
				draw_line(_cp(r, tb[0], tb[1]), _cp(r, tb[2], tb[3]), paint, 0.045)
			_cab_window(r, 0.62, 0.15, 0.9, 0.5, true)
			return
		"sedan":
			_cab_poly(r, [[0, 0.08], [1, 0.08], [1, 0.42], [0.78, 0.52], [0.62, 0.95], [0.22, 0.95], [0.08, 0.55], [0, 0.5]], paint)
			_cab_window(r, 0.25, 0.55, 0.42, 0.88)
			_cab_window(r, 0.45, 0.55, 0.62, 0.88)
			seat = Rect2(_cp(r, 0.45, 0.2), Vector2(PG, PG))
			draw_line(_cp(r, 0.0, 0.35), _cp(r, 1.0, 0.35), dark, 0.03)
			_cab_arches(r, [0.2, 0.82])
			_cab_lamp(r, 0.97, 0.32, 0.035)
		"truck":
			_cab_poly(r, [[0, 0.06], [1, 0.06], [1, 0.5], [0.62, 0.58], [0.62, 0.95], [0.04, 0.95], [0, 0.88]], paint)
			_cab_window(r, 0.32, 0.6, 0.58, 0.88)
			_cab_window(r, 0.05, 0.6, 0.27, 0.82)
			draw_rect(Rect2(_cp(r, 0.86, 0.12), Vector2(r.size.x * 0.12, r.size.y * 0.34)), Color("2a2622"))   # grille
			for k in 4:
				draw_line(_cp(r, 0.87, 0.16 + k * 0.08), _cp(r, 0.97, 0.16 + k * 0.08), Color("6a625a"), 0.02)
			_cab_stack(r, 0.02, 0.6, 1.12)
			seat = Rect2(_cp(r, 0.38, 0.28), Vector2(PG, PG))
			_cab_lamp(r, 0.64, 0.98)
			_cab_lamp(r, 0.95, 0.52, 0.04)
			_cab_arches(r, [0.8])
		"van":
			_cab_poly(r, [[0, 0.06], [1, 0.06], [1, 0.48], [0.84, 0.92], [0, 0.92]], paint)
			_cab_window(r, 0.66, 0.55, 0.86, 0.85)
			_cab_window(r, 0.36, 0.55, 0.6, 0.82, false)
			draw_line(_cp(r, 0.32, 0.08), _cp(r, 0.32, 0.9), dark, 0.025)   # sliding door seam
			seat = Rect2(_cp(r, 0.6, 0.22), Vector2(PG, PG))
			for k in 3:
				draw_rect(Rect2(_cp(r, 0.05 + k * 0.08, 0.3 + k * 0.1), Vector2(0.22, 0.14)), Color(0.45, 0.42, 0.36, 0.9))   # welded patches
			_cab_arches(r, [0.82])
			_cab_lamp(r, 0.97, 0.42, 0.04)
		"tractor":
			_cab_poly(r, [[0.45, 0.15], [1, 0.15], [1, 0.62], [0.45, 0.68]], paint)          # engine hood
			draw_rect(Rect2(_cp(r, 0.9, 0.2), Vector2(r.size.x * 0.09, r.size.y * 0.38)), Color("2a2622"))
			_cab_poly(r, [[0.02, 0.1], [0.45, 0.1], [0.45, 0.98], [0.02, 0.98]], paint.darkened(0.1))
			_cab_window(r, 0.06, 0.45, 0.41, 0.92, false)
			_cab_stack(r, 0.7, 0.66, 1.08)
			_cab_arches(r, [0.2])                                                                # big rear tyre well
			seat = Rect2(_cp(r, 0.1, 0.35), Vector2(PG, PG))
			_cab_lamp(r, 0.4, 1.0, 0.045)
		"pickup":
			_cab_poly(r, [[0, 0.08], [0.3, 0.08], [0.3, 0.5], [0, 0.5]], dark)                 # bed
			_cab_poly(r, [[0.3, 0.08], [1, 0.08], [1, 0.48], [0.7, 0.55], [0.64, 0.96], [0.32, 0.96], [0.3, 0.9]], paint)
			_cab_window(r, 0.42, 0.6, 0.62, 0.9)
			for k in 3:
				draw_rect(Rect2(_cp(r, 0.34 + k * 0.2, 0.18), Vector2(r.size.x * 0.16, r.size.y * 0.22)), paint.darkened(0.15))   # bolted armour plates
			draw_line(_cp(r, 1.0, 0.1), _cp(r, 1.06, 0.45), Color("3a3634"), 0.06)           # bull bar
			_cab_lamp(r, 0.48, 1.02, 0.04)
			_cab_lamp(r, 0.58, 1.02, 0.04)
			seat = Rect2(_cp(r, 0.44, 0.22), Vector2(PG, PG))
			_cab_arches(r, [0.15, 0.84])
		"cabover":
			_cab_poly(r, [[0, 0.04], [1, 0.04], [1, 0.95], [0.08, 0.95], [0, 0.88]], paint)
			_cab_window(r, 0.45, 0.6, 0.95, 0.88, false)
			_cab_window(r, 0.08, 0.6, 0.38, 0.84)
			draw_rect(Rect2(_cp(r, 0.6, 0.12), Vector2(r.size.x * 0.36, r.size.y * 0.3)), Color("2a2622"))   # grille
			for k in 5:
				draw_line(_cp(r, 0.62, 0.15 + k * 0.05), _cp(r, 0.94, 0.15 + k * 0.05), Color("6a625a"), 0.018)
			for k in 4:
				draw_line(_cp(r, 0.04, 0.1 + k * 0.1), _cp(r, 0.16, 0.1 + k * 0.1), Color("2a2622"), 0.03)   # step ladder
			_cab_stack(r, 0.0, 0.3, 1.1)
			seat = Rect2(_cp(r, 0.55, 0.45), Vector2(PG, PG))
			_cab_lamp(r, 0.68, 0.98, 0.04)
			_cab_lamp(r, 0.86, 0.98, 0.04)
		"bus":
			_cab_poly(r, [[0, 0.04], [1, 0.04], [1, 0.82], [0.92, 0.95], [0, 0.95]], paint)
			for k in 3:
				_cab_window(r, 0.05 + k * 0.24, 0.55, 0.24 + k * 0.24, 0.85, k != 2)
			_cab_window(r, 0.78, 0.5, 0.97, 0.88, false)
			draw_line(_cp(r, 0.0, 0.47), _cp(r, 1.0, 0.47), Color(0, 0, 0, 0.5), 0.04)
			draw_line(_cp(r, 0.0, 0.42), _cp(r, 1.0, 0.42), Color(0, 0, 0, 0.5), 0.02)
			draw_rect(Rect2(_cp(r, 1.0, 0.08), Vector2(0.08, r.size.y * 0.25)), Color("3a3634"))   # push bar
			seat = Rect2(_cp(r, 0.78, 0.2), Vector2(PG, PG))
			_cab_lamp(r, 0.97, 0.3, 0.05)
			_cab_arches(r, [0.82])
		"sleeper":
			_cab_poly(r, [[0, 0.06], [0.36, 0.06], [0.36, 0.98], [0, 0.98]], paint.darkened(0.12))   # sleeper box
			_cab_poly(r, [[0.36, 0.06], [1, 0.06], [1, 0.52], [0.66, 0.56], [0.62, 0.88], [0.36, 0.88]], paint)
			_cab_window(r, 0.42, 0.6, 0.6, 0.84)
			_cab_window(r, 0.08, 0.6, 0.28, 0.82)
			draw_rect(Rect2(_cp(r, 0.88, 0.12), Vector2(r.size.x * 0.11, r.size.y * 0.36)), Color("2a2622"))
			_cab_stack(r, 0.38, 0.5, 1.2)
			_cab_stack(r, 0.33, 0.5, 1.15)
			draw_rect(Rect2(_cp(r, 0.4, 0.06), Vector2(r.size.x * 0.2, r.size.y * 0.16)), Color("6a625a"))   # fuel tank
			seat = Rect2(_cp(r, 0.44, 0.3), Vector2(PG, PG))
			_cab_arches(r, [0.82])
			_cab_lamp(r, 0.97, 0.5, 0.04)
		"riot":
			_cab_poly(r, [[0, 0.04], [1, 0.04], [1, 0.45], [0.82, 0.82], [0.7, 0.95], [0, 0.95]], paint)
			_cab_window(r, 0.62, 0.62, 0.8, 0.76, false)
			_cab_window(r, 0.2, 0.62, 0.45, 0.74, false)
			for k in 4:
				draw_line(_cp(r, 0.05 + k * 0.24, 0.06), _cp(r, 0.05 + k * 0.24, 0.92), Color(0, 0, 0, 0.35), 0.025)   # plate seams
			_cab_rivets(r, 0.55, 10)
			draw_rect(Rect2(_cp(r, 0.3, 0.95), Vector2(r.size.x * 0.3, 0.06)), Color("2a2622"))          # light bar
			FastDraw.circle(self, _cp(r, 0.36, 0.99), 0.03, Color("b02020"))
			FastDraw.circle(self, _cp(r, 0.54, 0.99), 0.03, Color("2050b0"))
			seat = Rect2(_cp(r, 0.6, 0.35), Vector2(PG, PG))
			_cab_arches(r, [0.8])
		"juggernaut":
			_cab_poly(r, [[0, 0.04], [1, 0.04], [1, 0.5], [0.86, 0.8], [0.72, 0.96], [0, 0.96]], paint)
			for k in 3:
				_cab_poly(r, [[0.05 + k * 0.22, 0.12], [0.24 + k * 0.22, 0.12], [0.24 + k * 0.22, 0.48], [0.05 + k * 0.22, 0.48]], paint.darkened(0.15))
			_cab_window(r, 0.6, 0.66, 0.8, 0.76, true)
			_cab_rivets(r, 0.56, 12)
			_cab_rivets(r, 0.9, 12)
			for k in 5:
				var sy: float = 0.1 + k * 0.08
				draw_colored_polygon(PackedVector2Array([_cp(r, 1.0, sy), _cp(r, 1.0, sy + 0.05), _cp(r, 1.14, sy + 0.025)]), Color("9a9a92"))   # ram spikes
			draw_line(_cp(r, 0.2, 0.96), _cp(r, 0.18, 1.25), Color("2a2622"), 0.025)            # antennae
			draw_line(_cp(r, 0.3, 0.96), _cp(r, 0.32, 1.18), Color("2a2622"), 0.025)
			_cab_stack(r, 0.0, 0.4, 1.12)
			seat = Rect2(_cp(r, 0.62, 0.45), Vector2(PG, PG))
			_cab_arches(r, [0.8])
		"locomotive":
			_cab_poly(r, [[0, 0.12], [0.56, 0.12], [0.56, 0.72], [0, 0.72]], paint.darkened(0.08))   # long hood
			for k in 5:
				draw_line(_cp(r, 0.05 + k * 0.1, 0.25), _cp(r, 0.05 + k * 0.1, 0.62), Color(0, 0, 0, 0.35), 0.03)   # louvres
			_cab_poly(r, [[0.56, 0.12], [0.86, 0.12], [0.86, 0.98], [0.56, 0.98]], paint)        # cab
			_cab_poly(r, [[0.86, 0.12], [1, 0.12], [1, 0.62], [0.86, 0.72]], paint.darkened(0.05))   # nose
			_cab_window(r, 0.6, 0.7, 0.82, 0.92, false)
			draw_colored_polygon(PackedVector2Array([_cp(r, 0.86, 0.12), _cp(r, 1.08, 0.12), _cp(r, 0.86, 0.0)]), Color("3a3634"))   # plough
			draw_line(_cp(r, 0.7, 0.98), _cp(r, 0.7, 1.1), Color("2a2622"), 0.04)
			draw_rect(Rect2(_cp(r, 0.64, 1.08), Vector2(0.24, 0.07)), Color("8a8478"))          # horns
			draw_rect(Rect2(_cp(r, 0.05, 0.02), Vector2(r.size.x * 0.75, 0.1)), Color("2a2622"))   # under-frame
			seat = Rect2(_cp(r, 0.64, 0.5), Vector2(PG, PG))
			_cab_lamp(r, 0.95, 0.5, 0.05)
	# shared weathering: rust patches and a lower grime band
	_cab_rust(r, p, 3 + int(r.size.x * 2.0))
	draw_rect(Rect2(_cp(r, 0.0, 0.04), Vector2(r.size.x, r.size.y * 0.1)), Color(0.12, 0.09, 0.06, 0.35))
	_cab_pending = false

# ---------------- chassis frames ----------------
## a ladder frame: top and bottom rails with lightening holes, cross members every cell, bolt heads. Sections
## that meet end to end at the same height draw as one frame: rails, holes and cross members run straight through
## the join, and only the frame's true ends get an end crossmember and a bumper bracket.
func _chassis_at(c: Vector2i, h: int) -> bool:
	if not rig_occ.has(c):
		return false
	var i: int = rig_occ[c]
	if i < 0 or i >= parts.size():
		return false
	var q: Dictionary = parts[i]
	return Parts.def(q.t).sub == "chassis" and Parts.dims(q).y == h and q.y == c.y

func _draw_chassis(r: Rect2, d: Dictionary, health: float, p: Dictionary = {}) -> void:
	var s := Parts.dims(p) if not p.is_empty() else Vector2i(int(round(r.size.x / PG)), int(round(r.size.y / PG)))
	var open_w: bool = not p.is_empty() and _chassis_at(Vector2i(p.x - 1, p.y), s.y)
	var open_e: bool = not p.is_empty() and _chassis_at(Vector2i(p.x + s.x, p.y), s.y)
	_draw_frame(r, d, health, open_w, open_e)

func _draw_frame(r: Rect2, d: Dictionary, health: float, open_w: bool, open_e: bool) -> void:
	var steel: bool = int(d.tier) >= 2
	var c: Color = (Color("6a7076") if steel else Color("7a6a58")).lerp(Color("5a1e14"), (1.0 - health) * 0.6)
	var dark := c.darkened(0.45)
	var rail := minf(0.12, r.size.y * 0.24)
	var top := Rect2(r.position.x, r.end.y - rail, r.size.x, rail)
	var bot := Rect2(r.position.x, r.position.y, r.size.x, rail)
	# the frame's inside is solid, not hollow: the dark recessed inner web of the far rail with its flange lines (the
	# driveline runs through here from wherever the engine sits)
	var web := Rect2(r.position.x + 0.02, r.position.y + rail, r.size.x - 0.04, r.size.y - rail * 2.0)
	draw_rect(web, Color("24201d"))
	for fy in [0.3, 0.7]:
		var yy: float = web.position.y + web.size.y * fy
		draw_line(Vector2(web.position.x, yy), Vector2(web.end.x, yy), Color("16130f"), 0.025)
		draw_line(Vector2(web.position.x, yy + 0.02), Vector2(web.end.x, yy + 0.02), Color("36302b"), 0.015)
	# cross members sit at every cell's centre, so they keep their spacing across a join; a brace between each pair
	var cells := int(round(r.size.x / PG))
	for k in cells:
		var x := r.position.x + (k + 0.5) * PG
		draw_line(Vector2(x, r.position.y + rail), Vector2(x, r.end.y - rail), c, 0.07)
		var x2 := x + PG * 0.5
		if k < cells - 1 or open_e:
			draw_line(Vector2(x + 0.04, r.position.y + rail), Vector2(x2, r.end.y - rail), c.darkened(0.15), 0.035)
	for b in [top, bot]:
		draw_rect(b, c)
		draw_line(b.position + Vector2(0, b.size.y), b.end, c.lightened(0.18), 0.015)
		for k in cells:
			FastDraw.circle(self, Vector2(r.position.x + (k + 0.5) * PG, b.get_center().y), b.size.y * 0.22, dark)   # lightening holes
	# rails' outlines run along; only free ends are closed off
	draw_line(Vector2(r.position.x, r.end.y), r.end, INK, 0.03)
	draw_line(r.position, Vector2(r.end.x, r.position.y), INK, 0.03)
	for e in [[r.position.x, open_w, 1.0], [r.end.x, open_e, -1.0]]:
		var ex: float = e[0]
		if e[1]:
			continue
		var dirx: float = e[2]
		# end crossmember: a deep plate across the rails, with a bumper bracket bolted to it
		draw_rect(Rect2(minf(ex, ex + dirx * 0.12), r.position.y, 0.12, r.size.y), c.darkened(0.1))
		draw_line(Vector2(ex, r.position.y), Vector2(ex, r.end.y), INK, 0.035)
		var bh := minf(r.size.y * 0.5, 0.2)
		draw_rect(Rect2(minf(ex, ex - dirx * 0.1), r.get_center().y - bh * 0.5, 0.1, bh), Color("2a2622"))
		for yy in [r.position.y + rail * 0.5, r.end.y - rail * 0.5]:
			FastDraw.circle(self, Vector2(ex + dirx * 0.06, yy), 0.025, Color("2a2c2e"))

## a part's draw layer (grid or weld): 0 back, 1 body, 2 front, 3 top
static func lay(p: Dictionary) -> int:
	return int(p.get("layer", 1))

## one grid part in its body's frame (wheels are drawn apart, with their mask)
func _draw_grid_part(i: int, bodies: Array, pos: Vector2, ang: float) -> void:
	var p: Dictionary = parts[i]
	if Parts.is_wheel(p.t):
		return
	if _leg_parts.has(i) and _leg_parts[i].hip != i and not build_mode:
		return
	var b: int = part_body[i] if i < part_body.size() else 0
	if b > 0 and b < bodies.size():
		_cur_xf = [bodies[b].pos, bodies[b].angle]
	else:
		_cur_xf = [pos, ang]
	_dxf(_cur_xf[0], _cur_xf[1], Vector2.ONE)
	var sz: Vector2i = Parts.dims(p)
	var pr := Rect2(p.x * PG - .25, p.y * PG - .25, sz.x * PG, sz.y * PG)
	_flip_xf(p, pr)
	_draw_part_rect(p, pr, 1.0)

## where a wheel's draw order comes from: its grid part, or the weld it was set down as (sim_wheel_w)
func _wheel_z(w: Dictionary) -> float:
	var src: int = sim_src[w.part] if int(w.part) < sim_src.size() else -1
	if src >= 0 and src < parts.size():
		return Parts.zof(parts[src], false)
	var wd = sim_wheel_w.get(int(w.part), null)
	return Parts.zof(wd, true) if wd is Dictionary else Parts.Z_WHEEL

func _track_wheel(w: Dictionary) -> bool:
	var src: int = sim_src[w.part] if int(w.part) < sim_src.size() else -1
	return src >= 0 and src < parts.size() and Parts.def(parts[src].t).role == "track"

## what a pass draws, sorted back to front: [z, tie order, kind, what] for z in (z0, z1) (z0 inclusive when `body`:
## the body pass also has the driver and a passenger). Grid parts in the cached body art are left out
func _z_items(z0: float, z1: float, body: bool) -> Array:
	var out := []
	var n := 0
	var inside := func(z: float) -> bool: return (z >= z0 if body else z > z0) and z < z1
	for i in parts.size():
		if Parts.is_wheel(parts[i].t) or _static.has(i):
			continue
		var z: float = Parts.zof(parts[i], false)
		if inside.call(z):
			out.append([z, n, "grid", i])
		n += 1
	for wd in welds:
		var z: float = Parts.zof(wd, true)
		if inside.call(z):
			out.append([z, n, "weld", wd])
		n += 1
	if not state.is_empty():
		for w in state.get("wheels", []):
			if _track_wheel(w):
				continue
			var z: float = _wheel_z(w)
			if z != Parts.Z_WHEEL and inside.call(z):
				out.append([z, n, "wheel", w])
			n += 1
		if body and player.is_empty():
			var dz: float = driver_z()
			if inside.call(dz):
				out.append([dz, n, "driver", null])
		if body and passenger_at != Vector2.INF:
			out.append([Parts.Z_WELD - 0.25, n + 1, "passenger", null])
	out.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	return out

## the driver's place in the draw order: on a grid seat just over it, else among the body's weld parts (over them;
## under them when his seat's stats.seat_layer is "behind")
func driver_z() -> float:
	if _grid_seat_driver():
		return Parts.zof(parts[driver_seat], false) + 0.5
	return Parts.Z_WELD - 0.5 if driver_behind else Parts.Z_DRIVER

## (an open-topped painted car body, stats.seat_open, counts too: its art is one painting with no driver in it, so he
## is drawn live here, behind it when its seat_layer is "behind", his top half showing over its sides. Closed painted
## bodies leave him out: their windows are painted solid)
func _grid_seat_driver() -> bool:
	if driver_seat < 0 or driver_seat >= parts.size():
		return false
	var t := String(parts[driver_seat].t)
	return "_seat" in t or Parts.seat_info(t).open

func _draw_items(items: Array, bodies: Array, pos: Vector2, ang: float) -> void:
	for it in items:
		match String(it[2]):
			"grid": _draw_grid_part(int(it[3]), bodies, pos, ang)
			"weld": _draw_weld(it[3], pos, ang, 1.0)
			"wheel": _draw_one_wheel(it[3])
			"walker":
				_draw_player(player)
				_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
				_draw_pick(player)
				_draw_debris()
			"passenger":
				_dxf(pos, ang, Vector2.ONE)
				_draw_passenger()
			"driver":
				if _grid_seat_driver():
					_draw_grid_seat_driver(bodies, pos, ang)
				else:
					_draw_free_driver(pos, ang)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

## the driver in a plain grid seat: drawn live over the seat (not baked into a cached part layer)
func _draw_grid_seat_driver(bodies: Array, pos: Vector2, ang: float) -> void:
	var sq: Dictionary = parts[driver_seat]
	var sb: int = part_body[driver_seat] if driver_seat < part_body.size() else 0
	if sb > 0 and sb < bodies.size():
		_dxf(bodies[sb].pos, bodies[sb].angle, Vector2.ONE)
	else:
		_dxf(pos, ang, Vector2.ONE)
	var ssz: Vector2i = Parts.dims(sq)
	var sr := Rect2(sq.x * PG - .25, sq.y * PG - .25, ssz.x * PG, ssz.y * PG)
	_flip_xf(sq, sr)
	_draw_seated_driver(Rect2(sr.position + driver_offset, sr.size), driver_pose)
	if driver_behind:
		_draw_part_rect(sq, sr, 1.0)   # the seat drawn again over him: he sits down inside it

## the driver's footprint for overlap tests (rig-local m): over his grid seat, else where he sits or stands
func driver_rect() -> Rect2:
	if not player.is_empty():
		return Rect2()
	if _grid_seat_driver():
		return Parts.rig_rect(parts[driver_seat]).grow(0.2)
	if driver_at != Vector2.INF:
		return Rect2(driver_at - Vector2(0.35, 0.3), Vector2(0.7, 1.6))
	return Rect2()

# ---------------- static-art layers ----------------
## footprints (rig-local m) of everything drawn under the grid parts' order (z < Z_GRID)
func _behind_rects() -> Array:
	var out := []
	for p in parts:
		if p.get("z", null) != null and Parts.zof(p, false) < Parts.Z_GRID:
			var r: Rect2 = Parts.drawn_rect(p)
			if Parts.is_wheel(String(p.t)):
				var wr: float = float(Parts.def(String(p.t)).get("wheel_r", 0.4))
				r = Rect2(Parts.center(p) - Vector2(wr, wr), Vector2(wr, wr) * 2.0)
			out.append(r.grow(0.05))
	for wd in welds:
		if not Parts.live_weld(wd) or Parts.zof(wd, true) >= Parts.Z_GRID:
			continue
		var c: Vector2 = Parts.mount_center(wd)
		var hs: Vector2 = Parts.weld_size(String(wd.t)) * PG * 0.5
		var d: Dictionary = Parts.def(String(wd.t))
		if d.has("wheel_r"):
			hs = Vector2(float(d.wheel_r), float(d.wheel_r))
		else:
			var a: float = deg_to_rad(float(wd.get("a", 0.0)))
			hs = Vector2(absf(hs.x * cos(a)) + absf(hs.y * sin(a)), absf(hs.x * sin(a)) + absf(hs.y * cos(a)))
		out.append(Rect2(c - hs, hs * 2.0).grow(0.05))
	if player.is_empty() and driver_z() < Parts.Z_GRID:
		var dr: Rect2 = driver_rect()
		if dr.has_area():
			out.append(dr)
	return out

func _is_static(i: int) -> bool:
	var p: Dictionary = parts[i]
	if lay(p) != 1 or p.get("z", null) != null:
		return false
	var d := Parts.def(p.t)
	if not d.role in STATIC_ROLES or _leg_parts.has(i) or d.get("sub", "") in ["glass", "habitation", "lidar", "crane", "excavator_boom"]:
		return false
	if String(p.t).ends_with("_exotic"):
		return false   # exotic cells pulse (sin t): a cached layer would freeze them
	return not (d.role == "cockpit" and not "_seat" in String(p.t))   # closed cabs show the driver moving about

## keep one layer per body in step with the parts; reposition them every frame, redraw them only when needed
func _sync_layers(bodies: Array, pos: Vector2, ang: float) -> void:
	_static = {}
	if build_mode or not detail:
		for l in _layers:
			l.visible = false
		return
	var nb: int = maxi(1, bodies.size())
	while _layers.size() < nb:
		var l = get_script().new()
		l.layer_body = _layers.size()
		l.show_behind_parent = true
		l.use_parent_material = true   # the wasteland palette grade applies to cached parts too
		add_child(l)
		_layers.append(l)
	# an int hash of what the cached art depends on (building a long key string every frame cost ~0.4 ms)
	var ka: Array = [parts.size(), nb, player.is_empty(), driver_seat]
	# the cached art is drawn behind everything, so a part with anything set behind it (a back-layer or bumped-back
	# weld, a part or wheel bumped back, a driver behind) stays out of it and is drawn in its place in the order
	var low := _behind_rects()
	for i in parts.size():
		if Parts.is_wheel(parts[i].t) or not _is_static(i):
			continue
		var pr: Rect2 = Parts.drawn_rect(parts[i])
		if low.any(func(r: Rect2) -> bool: return r.intersects(pr)):
			continue
		_static[i] = true
		var p: Dictionary = parts[i]
		ka.append_array([p.t, p.x, p.y, p.get("rot", 0), p.get("flip", false), int(clampf(p.get("hp_left", 1.0) / Parts.def(p.t).hp, 0.0, 1.0) * 8.0), part_body[i] if i < part_body.size() else 0])
	var key: int = ka.hash()
	var changed := key != _layer_key
	_layer_key = key
	for b in _layers.size():
		var l = _layers[b]
		l.visible = b < nb
		var xf: Array = [bodies[b].pos, bodies[b].angle] if b > 0 and b < bodies.size() else [pos, ang]
		l.position = xf[0]
		l.rotation = xf[1]
		if changed:
			l.parts = parts
			l.part_body = part_body
			l.player = player
			l.driver_seat = driver_seat
			l.welds = welds
			l.detail = detail
			l.rig_occ = rig_occ
			l._static = _static
			l.queue_redraw()

func _draw_layer() -> void:
	_cur_xf = [Vector2.ZERO, 0.0]
	_queue_guns = false
	for i in _static:
		var b: int = part_body[i] if i < part_body.size() else 0
		if b != layer_body:
			continue
		var p: Dictionary = parts[i]
		var sz: Vector2i = Parts.dims(p)
		_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
		var lr := Rect2(p.x * PG - .25, p.y * PG - .25, sz.x * PG, sz.y * PG)
		_flip_xf(p, lr)
		_draw_part_rect(p, lr, 1.0)

# ---------------- deployable bridges ----------------
## a laid bridge: a steel deck plank with a warren truss under it and end ramps, in the bridge part's material colour
func _draw_bridges() -> void:
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
	for br in bridges:
		var a: Vector2 = br.a
		var b: Vector2 = br.b
		var dv := b - a
		var L := dv.length()
		if L < 0.5:
			continue
		var u := dv / L
		var n := u.orthogonal()
		if n.y < 0.0:
			n = -n
		var mat := String(br.t).get_slice("_", String(br.t).get_slice_count("_") - 1)
		var steel := Color("7d858a") if mat == "steel" else (Color("b8bec2") if mat == "alloy" else Color("4a4f58"))
		var dark := steel.darkened(0.45)
		var top := 0.12
		var bot := -0.12
		var depth := clampf(L * 0.06, 0.35, 0.9)
		# truss under the deck
		var segs := maxi(2, int(L / 1.0))
		var tr := PackedVector2Array()
		for k in segs:
			var p0 := a + u * (L * k / segs)
			var p1 := a + u * (L * (k + 0.5) / segs) - n * depth
			var p2 := a + u * (L * (k + 1) / segs)
			tr.append_array([p0 + n * bot, p1, p1, p2 + n * bot])
		draw_multiline(tr, dark, 0.07)
		draw_line(a + u * (L * 0.5 / segs) - n * depth, b - u * (L * 0.5 / segs) - n * depth, dark, 0.08)   # bottom chord
		# deck
		var deck := PackedVector2Array([a + n * top, b + n * top, b + n * bot, a + n * bot])
		_poly(deck, steel)
		draw_line(a + n * top, b + n * top, steel.lightened(0.25), 0.03)
		var ribs := PackedVector2Array()
		var s := 0.3
		while s < L - 0.2:
			ribs.append_array([a + u * s + n * top, a + u * s + n * bot])
			s += 0.5
		draw_multiline(ribs, dark, 0.02)
		FastDraw.polyline(self, PackedVector2Array([a + n * top, b + n * top, b + n * bot, a + n * bot, a + n * top]), INK, 0.03)
		# hazard-striped end ramps
		for e in [[a, -u], [b, u]]:
			var p: Vector2 = e[0]
			var o: Vector2 = e[1]
			_poly(PackedVector2Array([p + n * top, p + n * bot, p + o * 0.5 + n * bot]), Color("d8a020"))
			draw_line(p + n * top, p + o * 0.5 + n * bot, INK, 0.03)

# ---------------- walker gait ----------------
## legs from the sim (hip and the ground under it) drawn stepping: a planted foot stays where it was put until the
## hip has moved half a stride past it, then swings ahead in an arc, at most half the legs at once; thigh and shin
## bend at a knee found by two-bone IK (knee forward), wearing the leg's own segment art, the foot flat on the ground
func _draw_legs() -> void:
	var sl: Array = state.get("legs", [])
	if build_mode or sl.is_empty():
		_gait.clear()
		_leg_parts = {}
		if build_mode:
			_legs = []
		return
	_legs = Parts.legs(parts)
	_leg_parts = {}
	for lg in _legs:
		_leg_parts[lg.hip] = lg
		for j in lg.segs:
			_leg_parts[j] = lg
		if lg.foot >= 0:
			_leg_parts[lg.foot] = lg
	var dt := clampf(t - _gait_t, 0.0, 0.1)
	_gait_t = t
	var vx: float = state.get("vel", Vector2.ZERO).x
	var swinging := 0
	for g in _gait.values():
		if g.s >= 0.0:
			swinging += 1
	var right := Vector2.RIGHT.rotated(state.angle)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
	for L in sl:
		var src: int = sim_src[L.part] if L.part < sim_src.size() else -1
		if not _leg_parts.has(src):
			continue
		var lg: Dictionary = _leg_parts[src]
		var hip: Vector2 = L.hip
		var leg_len: float = L.len
		var ground: Vector2 = L.ground if L.hit and hip.y - L.ground.y < leg_len * 1.05 else hip - Vector2(0, leg_len * 0.97)
		var stride := leg_len * 0.55
		if not _gait.has(src):
			_gait[src] = {"foot": ground, "from": ground, "s": -1.0}
		var g: Dictionary = _gait[src]
		var ahead := Vector2(hip.x + signf(vx) * stride * 0.45 * clampf(absf(vx) / 0.6, 0.0, 1.0), ground.y)
		if g.s < 0.0:
			var lag: float = absf(g.foot.x - hip.x)
			var too_far: bool = g.foot.distance_to(hip) > leg_len * 1.02 or not L.hit
			if (lag > stride * 0.5 or too_far) and swinging * 2 < sl.size():
				g.s = 0.0
				g.from = g.foot
				swinging += 1
		if g.s >= 0.0:
			var dur := clampf(stride / maxf(absf(vx), 0.4) * 0.35, 0.12, 0.45)
			g.s = minf(1.0, g.s + dt / dur)
			g.foot = g.from.lerp(ahead, g.s) + Vector2(0, sin(g.s * PI) * leg_len * 0.16)
			if g.s >= 1.0:
				g.s = -1.0
				g.foot = ahead
		_draw_leg(lg, hip, g.foot, leg_len, right)

func _draw_leg(lg: Dictionary, hip: Vector2, sole: Vector2, leg_len: float, right: Vector2) -> void:
	var foot_h := PG if lg.foot >= 0 else 0.0
	var ankle := sole + Vector2(0, foot_h - 0.08 if lg.foot >= 0 else 0.0)
	var bone := maxf(0.2, leg_len - foot_h + (0.08 if lg.foot >= 0 else 0.0))
	var d := minf(hip.distance_to(ankle), bone * 0.999)
	var dir := (ankle - hip).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	var mid := hip + dir * d * 0.5
	var perp := dir.orthogonal()
	if perp.dot(right) < 0.0:
		perp = -perp
	var knee := mid + perp * sqrt(maxf(0.0, bone * bone * 0.25 - d * d * 0.25))
	var segs: Array = lg.segs
	var top: Dictionary = parts[segs[0]]
	var low: Dictionary = parts[segs[segs.size() - 1]]
	var w: float = Parts.dims(top).x * PG
	_draw_bone(top, hip, knee, w)
	_draw_bone(low, knee, ankle, w)
	var pal := _walker_palette(String(top.t).get_slice("_", String(top.t).get_slice_count("_") - 1))
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)
	FastDraw.circle(self, knee, w * 0.32, pal[1])
	FastDraw.circle(self, knee, w * 0.24, pal[0])
	FastDraw.circle(self, knee, w * 0.1, Color("2a2c2e"))
	if lg.foot >= 0:
		var fp: Dictionary = parts[lg.foot]
		var fw: float = Parts.dims(fp).x * PG
		var fr := Rect2(sole.x - fw * 0.5, sole.y, fw, PG)
		var fd := Parts.def(fp.t)
		if detail:
			_draw_walker_part(fr, fd, String(fp.t), clampf(fp.get("hp_left", fd.hp) / fd.hp, 0.0, 1.0))
		else:
			draw_rect(Rect2(fr.position, Vector2(fw, 0.12)), fd.color)

## one leg bone from `a` to `b` in the art of leg segment `p`
func _draw_bone(p: Dictionary, a: Vector2, b: Vector2, w: float) -> void:
	var l := a.distance_to(b)
	_dxf(a, (b - a).angle() + PI * 0.5, Vector2.ONE)
	var r := Rect2(-w * 0.5, -l - 0.1, w, l + 0.2)
	var d := Parts.def(p.t)
	if detail:
		_draw_walker_part(r, d, String(p.t), clampf(p.get("hp_left", d.hp) / d.hp, 0.0, 1.0))
	else:
		draw_rect(Rect2(-w * 0.3, -l, w * 0.6, l), d.color)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------- walker parts ----------------
## leg segments, walker joints, feet and lander legs (rectangle `r`, y up), after the walker reference set. Leg
## segments run along the part's long side between two pinned knuckles: steel ones a hydraulic ram (outer tube, chrome
## rod, hose), alloy a carbon tube with brushed knuckles and a parallel push-rod, composite armoured plates over a dark
## frame, exotic a sleek white shell with glowing seams. Joints are radial actuators: a finned housing with copper
## windings showing, an output flange with bolts and a cable. Feet sit flat on the ground.
func _draw_walker_part(r: Rect2, d: Dictionary, id: String, health: float) -> void:
	var mat := id.get_slice("_", id.get_slice_count("_") - 1)
	var pal := _walker_palette(mat)
	var shell: Color = pal[0].lerp(Color("5a1e14"), (1.0 - health) * 0.5)
	var dark: Color = pal[1]
	var acc: Color = pal[2]
	match d.sub:
		"leg_segment":
			var vert := r.size.y >= r.size.x
			var a := Vector2(r.get_center().x, r.position.y + 0.1) if vert else Vector2(r.position.x + 0.1, r.get_center().y)
			var b := Vector2(r.get_center().x, r.end.y - 0.1) if vert else Vector2(r.end.x - 0.1, r.get_center().y)
			var hw := (r.size.x if vert else r.size.y) * 0.5
			var ax := (b - a).normalized()
			var nv := ax.orthogonal()
			var L := a.distance_to(b)
			match mat:
				"steel":
					_leg_bar(a, a + ax * L * 0.58, hw * 0.42, Color("4a4e52"))                   # cylinder
					_leg_bar(a + ax * L * 0.55, b, hw * 0.18, Color("d0d4d7"))                  # chrome rod
					draw_line(a + ax * L * 0.55 + nv * hw * 0.06, b - ax * 0.05 + nv * hw * 0.06, Color(1, 1, 1, 0.6), 0.01)
					_leg_bar(a + ax * (L * 0.55 - 0.04), a + ax * (L * 0.55 + 0.04), hw * 0.46, Color("2a2c2e"))   # gland
					FastDraw.polyline(self, PackedVector2Array([a + ax * 0.12 - nv * hw * 0.45, a + ax * L * 0.25 - nv * hw * 0.75, a + ax * L * 0.5 - nv * hw * 0.5]), Color("141414"), 0.025)   # hose
					draw_line(a + ax * 0.05 + nv * hw * 0.2, a + ax * L * 0.55 + nv * hw * 0.2, Color(1, 1, 1, 0.12), 0.015)
				"alloy":
					draw_line(a - nv * hw * 0.55, b - nv * hw * 0.55, Color("b8bdc1"), 0.018)       # push-rod
					_leg_bar(a, b, hw * 0.3, Color("26282c"))                                    # carbon tube
					var weave := PackedVector2Array()
					var u := 0.1
					while u < L - 0.1:
						weave.append_array([a + ax * u - nv * hw * 0.28, a + ax * (u + 0.05) + nv * hw * 0.28])
						u += 0.07
					_ml(weave, Color(1, 1, 1, 0.07), 0.01)
					for t_u: float in [0.22, L - 0.22]:
						_leg_bar(a + ax * (t_u - 0.06), a + ax * (t_u + 0.06), hw * 0.42, Color("c3c8cc"))   # alloy collars
				"composite":
					_leg_bar(a, b, hw * 0.22, Color("1e1f21"))                                   # frame
					var n := maxi(1, int(L / 0.45))
					for k in n:
						var u0 := 0.1 + (L - 0.2) * k / n
						var u1 := 0.1 + (L - 0.2) * (k + 1) / n - 0.04
						var pts := PackedVector2Array([a + ax * u0 - nv * hw * 0.5, a + ax * u0 + nv * hw * 0.62, a + ax * u1 + nv * hw * 0.56, a + ax * u1 - nv * hw * 0.44])
						_poly(pts, shell)                                         # armour plates
						draw_line(pts[0], pts[1], shell.lightened(0.2), 0.012)
						FastDraw.circle(self, a + ax * (u0 + 0.06) + nv * hw * 0.3, 0.015, dark)
				_:
					_leg_bar(a, b, hw * 0.4, Color("e4e8ec"))                                    # white shell
					var glow := 0.6 + 0.4 * sin(t * 2.0)
					draw_line(a + ax * 0.15, b - ax * 0.15, Color(acc, glow), 0.02)            # glowing seam
					draw_line(a + ax * 0.15 + nv * hw * 0.3, a + ax * L * 0.45 + nv * hw * 0.3, Color(1, 1, 1, 0.5), 0.012)
					_leg_bar(b - ax * 0.12, b, hw * 0.32, Color("2a2c2e"))                      # dark cap
			for e: Vector2 in [a, b]:
				FastDraw.circle(self, e, hw * 0.48, dark)                                                  # knuckles
				FastDraw.circle(self, e, hw * 0.4, shell if mat != "alloy" else Color("c3c8cc"))
				FastDraw.circle(self, e, hw * 0.16, Color("2a2c2e"))
		"walker_joint":
			var c := r.get_center()
			var rr := minf(r.size.x, r.size.y) * 0.42
			draw_rect(Rect2(c.x - rr * 0.8, r.position.y + 0.02, rr * 1.6, rr * 0.5), dark)         # mounting bracket
			FastDraw.circle(self, c, rr, shell)                                                            # housing
			var fins := PackedVector2Array()
			for k in 16:
				var dv := Vector2.from_angle(k * TAU / 16.0)
				fins.append_array([c + dv * rr * 0.82, c + dv * rr * 1.04])
			_ml(fins, dark, rr * 0.08)
			FastDraw.circle(self, c, rr * 0.72, Color("2a2c2e"))
			var coils := PackedVector2Array()
			for k in 9:
				var dv := Vector2.from_angle(k * TAU / 9.0 + 0.2)
				coils.append_array([c + dv * rr * 0.5, c + dv * rr * 0.68])
			_ml(coils, Color("b8662e"), rr * 0.12)                                               # copper windings
			var spokes := PackedVector2Array()
			for k in 5:
				var dv := Vector2.from_angle(k * TAU / 5.0)
				spokes.append_array([c + dv * rr * 0.2, c + dv * rr * 0.7])
			_ml(spokes, shell, rr * 0.12)                                                        # cover spokes
			FastDraw.circle(self, c, rr * 0.3, shell.lightened(0.15))                                       # output flange
			var bolts := PackedVector2Array()
			for k in 6:
				var bp := c + Vector2.from_angle(k * TAU / 6.0) * rr * 0.22
				bolts.append_array([bp - Vector2(rr * 0.025, 0), bp + Vector2(rr * 0.025, 0)])
			_ml(bolts, Color("2a2c2e"), rr * 0.05)
			if mat == "exotic":
				FastDraw.arc(self, c, rr * 0.76, 0, TAU, 24, Color(acc, 0.6 + 0.4 * sin(t * 3.0)), rr * 0.04)
			FastDraw.arc(self, c, rr * 0.95, PI * 0.55, PI * 0.95, 8, Color(1, 1, 1, 0.25), rr * 0.06)
			FastDraw.polyline(self, PackedVector2Array([c + Vector2(rr * 0.7, -rr * 0.5), c + Vector2(rr * 1.05, -rr * 0.75), Vector2(r.end.x - 0.02, r.position.y + 0.06)]), Color("141414"), rr * 0.07)   # cable
		"foot":
			var x := r.position.x
			var w := r.size.x
			var y0 := r.position.y
			var ankle := Vector2(r.get_center().x, r.end.y - 0.08)
			match id:
				"foot_snowshoe":
					var fr := Rect2(x + 0.03, y0 + 0.02, w - 0.06, 0.1)
					draw_rect(fr, Color("5a4a36"))
					var lace := PackedVector2Array()
					var lx := fr.position.x + 0.05
					while lx < fr.end.x - 0.04:
						lace.append_array([Vector2(lx, fr.position.y), Vector2(lx + 0.05, fr.end.y)])
						lx += 0.07
					_ml(lace, Color("c8b890"), 0.01)
					FastDraw.arc(self, Vector2(fr.position.x + 0.06, fr.end.y), 0.06, PI * 0.5, PI, 6, Color("5a4a36"), 0.03)
				"foot_claw":
					for k in 3:
						var base := Vector2(r.get_center().x + 0.02 + k * 0.05, y0 + 0.12)
						var tip := Vector2(r.end.x - 0.05 - (2 - k) * 0.08, y0 + 0.01)
						FastDraw.polyline(self, PackedVector2Array([base, base.lerp(tip, 0.5) + Vector2(0.03, 0.05), tip]), Color("3a3430"), 0.05)
						FastDraw.circle(self, tip, 0.02, Color("a8acaf"))
					FastDraw.polyline(self, PackedVector2Array([Vector2(r.get_center().x - 0.05, y0 + 0.12), Vector2(x + 0.1, y0 + 0.02)]), Color("3a3430"), 0.05)   # back spur
				"foot_spiked":
					draw_rect(Rect2(x + 0.06, y0 + 0.06, w - 0.12, 0.08), Color("3a3e41"))
					var spikes := PackedVector2Array()
					var sx := x + 0.1
					while sx < r.end.x - 0.08:
						_poly(PackedVector2Array([Vector2(sx - 0.025, y0 + 0.06), Vector2(sx + 0.025, y0 + 0.06), Vector2(sx, y0)]), Color("c8ccd0"))
						sx += 0.09
				"foot_magnetic":
					draw_rect(Rect2(x + 0.06, y0 + 0.02, w - 0.12, 0.1), Color("2a2c30"))
					for k in 4:
						var px := x + 0.12 + k * (w - 0.24) / 3.0
						draw_rect(Rect2(px - 0.04, y0, 0.08, 0.05), Color("c8281e") if k % 2 == 0 else Color("c8ccd0"))   # pole shoes
					FastDraw.arc(self, Vector2(r.get_center().x, y0 + 0.08), 0.1, 0, PI, 8, Color(0.4, 0.8, 1.0, 0.3 + 0.2 * sin(t * 4.0)), 0.015)
				_:
					var sole := PackedVector2Array([Vector2(x + 0.05, y0 + 0.02), Vector2(r.end.x - 0.04, y0 + 0.02), Vector2(r.end.x - 0.02, y0 + 0.08), Vector2(r.end.x - 0.15, y0 + 0.13), Vector2(x + 0.12, y0 + 0.13), Vector2(x + 0.03, y0 + 0.08)])
					_poly(sole, Color("c3c8cc"))                                   # alloy foot
					draw_rect(Rect2(x + 0.05, y0, w - 0.1, 0.03), Color("161616"))               # rubber sole
					var tread := PackedVector2Array()
					var tx := x + 0.08
					while tx < r.end.x - 0.06:
						tread.append_array([Vector2(tx, y0), Vector2(tx, y0 + 0.03)])
						tx += 0.05
					_ml(tread, Color("2e2a27"), 0.012)
			draw_line(Vector2(ankle.x, y0 + 0.1), ankle, Color("6a7074"), 0.06)                # ankle post
			FastDraw.circle(self, ankle, 0.06, Color("5a5f63"))
			FastDraw.circle(self, ankle, 0.025, Color("2a2c2e"))
		_:
			# lander legs: telescoping shock strut on a crushable pad
			var cx := r.get_center().x
			var top := r.end.y - 0.06
			var pad_y := r.position.y + 0.04
			draw_line(Vector2(cx, top), Vector2(cx, pad_y + r.size.y * 0.45), Color("c8ccd0"), 0.09)
			draw_line(Vector2(cx, pad_y + r.size.y * 0.5), Vector2(cx, pad_y + 0.04), Color("e8eaec"), 0.05)
			draw_rect(Rect2(cx - 0.06, pad_y + r.size.y * 0.42, 0.12, 0.06), Color("2a2c2e"))
			FastDraw.circle(self, Vector2(cx, top), 0.06, Color("6a7074"))
			_poly(PackedVector2Array([Vector2(cx - 0.22, pad_y - 0.03), Vector2(cx + 0.22, pad_y - 0.03), Vector2(cx + 0.14, pad_y + 0.06), Vector2(cx - 0.14, pad_y + 0.06)]), Color("d8a020"))   # crush pad
			draw_line(Vector2(cx - 0.2, pad_y - 0.01), Vector2(cx + 0.2, pad_y - 0.01), Color("8a6a20"), 0.015)

## the material colours for walker parts: [shell, dark, accent]
func _walker_palette(mat: String) -> Array:
	match mat:
		"steel":
			return [Color("6a7074"), Color("2a2c2e"), Color("d8a020")]
		"alloy":
			return [Color("c3c8cc"), Color("4a4e52"), Color("b8281e")]
		"composite":
			return [Color("a89a78"), Color("1e1f21"), Color("3a6aa8")]
	return [Color("e4e8ec"), Color("2a2c2e"), Color("4fd8ff")]

## a rounded bar from `a` to `b` of half-width `hw`
func _leg_bar(a: Vector2, b: Vector2, hw: float, col: Color) -> void:
	draw_line(a, b, col, hw * 2.0)
	FastDraw.circle(self, a, hw, col)
	FastDraw.circle(self, b, hw, col)

# ---------------- fluid tanks ----------------
## welded fluid tanks (rectangle `r`, y up), each from its reference set. Alloy S: an upright welded box with red-capped
## bungs on top and ports low down, a bolt tab. Alloy M: a tall brushed cylinder with rolled beads, a vertical TIG seam,
## a screw cap and a bent breather pipe. Alloy L: a rounded hydraulic tank with corner bolts, a black filler and a black
## rubber cradle. Steel S: a small stainless vessel with a domed lid and clamp ring on three legs. Steel M: a tall vertical
## tank with dished heads, ring seams and a bottom valve on legs. Steel L: a corrugated tank with a domed lid on a tubular
## cone stand.
func _draw_fluid_tank(r: Rect2, id: String) -> void:
	var alloy := id.ends_with("_alloy")
	var x := r.position.x
	var w := r.size.x
	var y0 := r.position.y + 0.05
	var top := r.end.y
	var hh := top - y0
	var cx := r.get_center().x
	var sil := Color("c3c8cc")
	var lite := Color("f2f4f5")
	var dark := Color("80878c")
	var weld := Color("dde1e4")
	var red := Color("c8281e")
	if alloy and id.begins_with("fluid_tank_s"):
		var tb := Rect2(cx - w * 0.28, y0 + 0.03, w * 0.56, hh * 0.78)
		draw_rect(Rect2(tb.end.x - 0.02, y0 + 0.03, 0.1, 0.1), Color("b8bdc1"))
		FastDraw.circle(self, Vector2(tb.end.x + 0.04, y0 + 0.08), 0.016, Color("2a2c2e"))
		_tank_shell(tb, sil, lite, dark)
		_weld_bead(tb.position, Vector2(tb.position.x, tb.end.y), weld)
		_weld_bead(Vector2(tb.end.x, tb.position.y), tb.end, weld)
		_weld_bead(Vector2(tb.position.x, tb.end.y), tb.end, weld)
		for f: float in [0.28, 0.68]:
			var bx := tb.position.x + tb.size.x * f
			draw_rect(Rect2(bx - 0.05, tb.end.y, 0.1, 0.04), Color("d0d4d7"))
			draw_rect(Rect2(bx - 0.035, tb.end.y + 0.04, 0.07, 0.025), red)
		for f: float in [0.12, 0.3]:
			var py := tb.position.y + tb.size.y * f
			draw_rect(Rect2(tb.position.x - 0.05, py - 0.02, 0.05, 0.04), Color("d0d4d7"))
			draw_rect(Rect2(tb.position.x - 0.07, py - 0.025, 0.022, 0.05), red)
	elif alloy and id.begins_with("fluid_tank_m"):
		var tw := minf(w * 0.62, hh * 0.5)
		var tb := Rect2(cx - tw * 0.5, y0 + 0.03, tw, hh * 0.84)
		draw_rect(Rect2(tb.position.x - 0.03, y0, tw + 0.06, 0.03), dark)
		_tank_shell(tb, sil, lite, dark)
		var beads := PackedVector2Array()
		for f: float in [0.12, 0.74]:
			var by := tb.position.y + tb.size.y * f
			beads.append_array([Vector2(tb.position.x, by), Vector2(tb.end.x, by)])
		_ml(beads, dark, 0.02)
		_ml(beads, Color(1, 1, 1, 0.4), 0.007)
		_weld_bead(Vector2(cx + tw * 0.14, tb.position.y), Vector2(cx + tw * 0.14, tb.end.y), weld)
		draw_rect(Rect2(tb.position.x, tb.end.y - 0.015, tw, 0.03), dark)
		draw_rect(Rect2(cx + tw * 0.06, tb.end.y + 0.015, tw * 0.34, 0.06), Color("d4d8db"))
		draw_rect(Rect2(cx + tw * 0.09, tb.end.y + 0.075, tw * 0.28, 0.02), Color("8a9094"))
		FastDraw.polyline(self, PackedVector2Array([Vector2(cx - tw * 0.18, tb.end.y), Vector2(cx - tw * 0.18, tb.end.y + 0.1), Vector2(cx - tw * 0.05, tb.end.y + 0.15)]), Color("c8ccd0"), 0.03)
		for f: float in [0.08, 0.86]:
			var py := tb.position.y + tb.size.y * f
			draw_rect(Rect2(tb.position.x - 0.07, py - 0.025, 0.07, 0.05), Color("c8ccd0"))
			draw_rect(Rect2(tb.position.x - 0.095, py - 0.03, 0.028, 0.06), red)
	elif alloy:
		var tb := Rect2(x + w * 0.2, y0 + 0.06, w * 0.62, hh * 0.72)
		var rr := 0.12
		draw_rect(tb.grow_individual(0, -rr, 0, -rr), sil)
		draw_rect(tb.grow_individual(-rr, 0, -rr, 0), sil)
		for q: Vector2 in [tb.position + Vector2(rr, rr), Vector2(tb.end.x - rr, tb.position.y + rr), Vector2(tb.position.x + rr, tb.end.y - rr), tb.end - Vector2(rr, rr)]:
			FastDraw.circle(self, q, rr, sil)
		draw_rect(Rect2(tb.position.x + tb.size.x * 0.15, tb.position.y + 0.03, tb.size.x * 0.16, tb.size.y - 0.06), Color(lite, 0.55))
		draw_rect(Rect2(tb.position.x + 0.04, tb.position.y, tb.size.x - 0.08, 0.08), Color(dark, 0.5))
		for q: Vector2 in [tb.position + Vector2(0.07, 0.07), Vector2(tb.end.x - 0.07, tb.position.y + 0.07), Vector2(tb.position.x + 0.07, tb.end.y - 0.07), tb.end - Vector2(0.07, 0.07)]:
			FastDraw.circle(self, q, 0.03, Color("8a9094"))
			FastDraw.circle(self, q, 0.014, Color("3a3e41"))
		var crad := PackedVector2Array([Vector2(tb.position.x + 0.02, tb.position.y + tb.size.y * 0.2), Vector2(tb.position.x - 0.16, tb.position.y + tb.size.y * 0.3),
			Vector2(tb.position.x - 0.2, tb.position.y + tb.size.y * 0.75), Vector2(tb.position.x + 0.02, tb.position.y + tb.size.y * 0.9)])
		FastDraw.polyline(self, crad, Color("161616"), 0.07)
		draw_rect(Rect2(tb.position.x + tb.size.x * 0.6, tb.end.y - 0.01, 0.1, 0.05), Color("9aa0a4"))
		draw_rect(Rect2(tb.position.x + tb.size.x * 0.6 - 0.02, tb.end.y + 0.04, 0.14, 0.07), Color("1a1a1a"))
		for f: float in [0.25, 0.8]:
			draw_rect(Rect2(tb.position.x + tb.size.x * f - 0.05, y0, 0.1, 0.07), Color("8a9094"))
	else:
		var ss := Color("c6cacd")
		if id.begins_with("fluid_tank_s"):
			var tw := w * 0.62
			var tb := Rect2(cx - tw * 0.5, y0 + hh * 0.22, tw, hh * 0.5)
			var legs := PackedVector2Array()
			for f: float in [0.1, 0.5, 0.9]:
				var lx := tb.position.x + tw * f
				legs.append_array([Vector2(lx, tb.position.y + 0.02), Vector2(lx, y0)])
			_ml(legs, Color("9aa0a4"), 0.03)
			_dome(Vector2(cx, tb.position.y), tw * 0.5, 0.06, ss.darkened(0.15), true)
			_tank_shell(tb, ss, lite, dark)
			_dome(Vector2(cx, tb.end.y), tw * 0.5, 0.1, ss, false)
			draw_rect(Rect2(tb.position.x - 0.01, tb.end.y - 0.02, tw + 0.02, 0.03), dark)
			draw_rect(Rect2(cx - 0.07, tb.end.y + 0.08, 0.14, 0.05), Color("d8dcdf"))
			draw_line(Vector2(tb.end.x, tb.position.y + 0.08), Vector2(tb.end.x + 0.1, tb.position.y + 0.08), Color("b8bcc0"), 0.03)
			draw_rect(Rect2(tb.end.x + 0.08, tb.position.y + 0.05, 0.04, 0.06), Color("2a2c2e"))
		elif id.begins_with("fluid_tank_m"):
			var tw := w * 0.66
			var tb := Rect2(cx - tw * 0.5, y0 + hh * 0.16, tw, hh * 0.66)
			var legs := PackedVector2Array()
			for f: float in [0.08, 0.92]:
				var lx := tb.position.x + tw * f
				legs.append_array([Vector2(lx, tb.position.y + 0.1), Vector2(lx, y0)])
			_ml(legs, Color("9aa0a4"), 0.04)
			_dome(Vector2(cx, tb.position.y), tw * 0.5, 0.1, ss.darkened(0.15), true)
			draw_line(Vector2(cx, tb.position.y - 0.1), Vector2(cx, y0 + 0.08), Color("b8bcc0"), 0.03)
			draw_rect(Rect2(cx - 0.04, y0 + 0.04, 0.08, 0.05), Color("2a2c2e"))
			_tank_shell(tb, ss, lite, dark)
			var rings := PackedVector2Array()
			for f: float in [0.33, 0.66]:
				var ry := tb.position.y + tb.size.y * f
				rings.append_array([Vector2(tb.position.x, ry), Vector2(tb.end.x, ry)])
			_ml(rings, Color(0, 0, 0, 0.25), 0.012)
			_dome(Vector2(cx, tb.end.y), tw * 0.5, 0.14, ss, false)
			draw_rect(Rect2(cx - 0.06, tb.end.y + 0.12, 0.12, 0.04), Color("d8dcdf"))
			draw_line(Vector2(cx + tw * 0.3, tb.end.y + 0.05), Vector2(cx + tw * 0.3, tb.end.y + 0.14), Color("b8bcc0"), 0.025)
		else:
			var tw := w * 0.6
			var tb := Rect2(cx - tw * 0.5, y0 + hh * 0.22, tw, hh * 0.56)
			var stand := PackedVector2Array([Vector2(tb.position.x + 0.05, tb.position.y), Vector2(tb.position.x - 0.1, y0),
				Vector2(tb.end.x - 0.05, tb.position.y), Vector2(tb.end.x + 0.1, y0), Vector2(cx, tb.position.y), Vector2(cx, y0),
				Vector2(tb.position.x - 0.1, y0 + 0.02), Vector2(tb.end.x + 0.1, y0 + 0.02), Vector2(tb.position.x - 0.03, y0 + hh * 0.12), Vector2(tb.end.x + 0.03, y0 + hh * 0.12)])
			_ml(stand, Color("e4e6e8"), 0.035)
			_dome(Vector2(cx, tb.position.y), tw * 0.5, 0.12, ss.darkened(0.2), true)
			_tank_shell(tb, ss, lite, dark)
			var corr := PackedVector2Array()
			var cy := tb.position.y + 0.06
			while cy < tb.end.y - 0.03:
				corr.append_array([Vector2(tb.position.x, cy), Vector2(tb.end.x, cy)])
				cy += 0.07
			_ml(corr, Color(0, 0, 0, 0.22), 0.016)
			_ml(corr, Color(1, 1, 1, 0.12), 0.006)
			draw_rect(Rect2(tb.position.x, tb.position.y + tb.size.y * 0.62, tw, tb.size.y * 0.16), Color("3a68a8"))
			_dome(Vector2(cx, tb.end.y), tw * 0.5, 0.2, ss, false)
			FastDraw.circle(self, Vector2(cx, tb.end.y + 0.2), 0.05, Color("d8dcdf"))

## a dished tank head: a half ellipse of half-width `a` and height `b` above (or below) `c`
func _dome(c: Vector2, a: float, b: float, col: Color, down: bool) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var ang := PI * i / 12.0
		pts.append(c + Vector2(cos(ang) * a, sin(ang) * b * (-1.0 if down else 1.0)))
	_poly(pts, col)
	if not down:
		FastDraw.polyline(self, pts, Color(1, 1, 1, 0.25), 0.01)

## a tank's brushed body: base fill, broad highlight band, fine horizontal brushing streaks and a shaded lower edge
func _tank_shell(tb: Rect2, base: Color, lite: Color, dark: Color) -> void:
	draw_rect(tb, base)
	draw_rect(Rect2(tb.position.x + tb.size.x * 0.12, tb.position.y, tb.size.x * 0.18, tb.size.y), Color(lite, 0.55))
	draw_rect(Rect2(tb.position.x + tb.size.x * 0.34, tb.position.y, tb.size.x * 0.05, tb.size.y), Color(lite, 0.35))
	draw_rect(Rect2(tb.position.x, tb.position.y, tb.size.x, tb.size.y * 0.12), Color(dark, 0.6))
	var streaks := PackedVector2Array()
	var sy := tb.position.y + 0.03
	var k := 0
	while sy < tb.end.y - 0.01:
		var ox := fmod(k * 0.137, 0.3) * minf(1.0, tb.size.x)
		streaks.append_array([Vector2(tb.position.x + ox * 0.5, sy), Vector2(tb.end.x - ox * 0.5, sy)])
		sy += 0.035
		k += 1
	_ml(streaks, Color(1, 1, 1, 0.07), 0.006)
	draw_rect(tb, Color(0, 0, 0, 0.45), false, 0.012)

## a TIG weld bead along a seam: a line of overlapping ripples
func _weld_bead(a: Vector2, b: Vector2, col: Color) -> void:
	var n := maxi(2, int(a.distance_to(b) / 0.022))
	var d := (b - a).normalized()
	var nv := Vector2(-d.y, d.x) * 0.012
	var rip := PackedVector2Array()
	for i in n:
		var q := a.lerp(b, (i + 0.5) / n)
		rip.append_array([q - nv - d * 0.006, q + nv + d * 0.006])
	_ml(rip, col, 0.01)

## a stable pseudo-random 0..1 from a number (for patch layouts that mustn't flicker)
func _hf(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 4.1) * 43758.5453, 1.0)

## a grid of holes over `b` (perforated sheet), spacing `s`, hole size `d`
func _perf(b: Rect2, s: float, d: float, col: Color) -> void:
	var holes := PackedVector2Array()
	var yy := b.position.y + s * 0.5
	var row := 0
	while yy < b.end.y - s * 0.3:
		var xx := b.position.x + s * (0.5 if row % 2 == 0 else 1.0)
		while xx < b.end.x - s * 0.3:
			holes.append_array([Vector2(xx - d * 0.5, yy), Vector2(xx + d * 0.5, yy)])
			xx += s
		yy += s * 0.8
		row += 1
	_ml(holes, col, d)

# ---------------- storage crates ----------------
## storage crates by material and size (rectangle `r`, y up), from the reference sets. Alloy: S a dark anodised rugged
## case with corner caps, latches and a handle; M two stacked open aluminium boxes with handle slots; L a wide ribbed
## aluminium bin with a rolled rim and end handles. Composite: S two stacked plastic crates under a wooden lid; M a black
## cellular lattice crate; L a blue tote with tapered sides, a hex-ribbed wall and folding lid flaps. Scrap: chests built
## from patched, riveted salvage panels with hazard bands (S with a gear and pipe, M chained shut, L with an amber lamp
## strip). Steel: galvanised bins, S perforated with a label holder and pull, M diamond-mesh, L heavy perforated with
## stacking feet.
func _draw_crate(r: Rect2, id: String) -> void:
	var x := r.position.x
	var w := r.size.x
	var y0 := r.position.y + 0.05
	var hh := r.end.y - y0
	var sz := id.substr(6, 1)
	if id.ends_with("_alloy"):
		var sil := Color("c3c8cc")
		var lite := Color("f2f4f5")
		var dark := Color("80878c")
		if sz == "s":
			var b := Rect2(x + 0.03, y0, w - 0.06, hh * 0.72)
			draw_rect(b, Color("34383c"))
			draw_rect(Rect2(b.position.x, b.position.y + b.size.y * 0.55, b.size.x, b.size.y * 0.1), Color("2a2d30"))
			draw_rect(Rect2(b.position.x, b.end.y - 0.03, b.size.x, 0.03), Color("4a4f54"))
			var ribs := PackedVector2Array()
			for f: float in [0.3, 0.4, 0.6, 0.7]:
				ribs.append_array([Vector2(b.position.x + b.size.x * f, b.position.y + 0.05), Vector2(b.position.x + b.size.x * f, b.position.y + b.size.y * 0.5)])
			_ml(ribs, Color(1, 1, 1, 0.1), 0.012)
			for q: Vector2 in [b.position, Vector2(b.end.x - 0.05, b.position.y), Vector2(b.position.x, b.end.y - 0.05), b.end - Vector2(0.05, 0.05)]:
				draw_rect(Rect2(q, Vector2(0.05, 0.05)), Color("1a1c1e"))
			for f: float in [0.25, 0.75]:
				var lx := b.position.x + b.size.x * f
				draw_rect(Rect2(lx - 0.025, b.position.y + b.size.y * 0.5, 0.05, b.size.y * 0.2), Color("8a9094"))
			var hc := b.get_center().x
			FastDraw.polyline(self, PackedVector2Array([Vector2(hc - 0.08, b.end.y), Vector2(hc - 0.06, b.end.y + 0.04), Vector2(hc + 0.06, b.end.y + 0.04), Vector2(hc + 0.08, b.end.y)]), Color("1a1c1e"), 0.02)
		elif sz == "m":
			var lo := Rect2(x + 0.05, y0, w - 0.1, hh * 0.45)
			var up := Rect2(x + 0.1, lo.end.y + 0.01, w - 0.2, hh * 0.4)
			for b: Rect2 in [lo, up]:
				_tank_shell(b, sil, lite, dark)
				draw_rect(Rect2(b.position.x - 0.01, b.end.y - 0.025, b.size.x + 0.02, 0.025), Color("e6e9eb"))
				draw_rect(Rect2(b.get_center().x - b.size.x * 0.15, b.end.y - b.size.y * 0.3, b.size.x * 0.3, b.size.y * 0.1), Color("2a2c2e"))
				draw_rect(Rect2(b.position.x, b.position.y, 0.03, b.size.y), Color(dark, 0.7))
				draw_rect(Rect2(b.end.x - 0.03, b.position.y, 0.03, b.size.y), Color(dark, 0.7))
		else:
			var b := Rect2(x + 0.06, y0, w - 0.12, hh * 0.72)
			_tank_shell(b, sil, lite, dark)
			var ribs := PackedVector2Array()
			for f: float in [0.08, 0.14, 0.2, 0.7, 0.76]:
				var ry := b.position.y + b.size.y * f
				ribs.append_array([Vector2(b.position.x, ry), Vector2(b.end.x, ry)])
			_ml(ribs, dark, 0.02)
			_ml(ribs, Color(1, 1, 1, 0.35), 0.006)
			draw_rect(Rect2(b.position.x - 0.02, b.end.y - 0.035, b.size.x + 0.04, 0.035), Color("e6e9eb"))
			for ex: float in [b.position.x + 0.04, b.end.x - 0.22]:
				draw_rect(Rect2(ex, b.end.y - b.size.y * 0.32, 0.18, b.size.y * 0.1), Color("2a2c2e"))
			for ex: float in [b.position.x, b.end.x - 0.05]:
				draw_rect(Rect2(ex, b.position.y, 0.05, b.size.y), Color(dark, 0.8))
	elif id.ends_with("_composite"):
		if sz == "s":
			var lo := Rect2(x + 0.04, y0, w - 0.08, hh * 0.38)
			var up := Rect2(x + 0.04, lo.end.y, w - 0.08, hh * 0.36)
			_plastic_crate(lo, Color("3c4a78"))
			_plastic_crate(up, Color("4a4846"))
			draw_rect(Rect2(up.position.x - 0.01, up.end.y, up.size.x + 0.02, 0.04), Color("d6b77a"))
			draw_line(Vector2(up.position.x, up.end.y + 0.02), Vector2(up.end.x, up.end.y + 0.02), Color(0.6, 0.45, 0.25, 0.5), 0.006)
		elif sz == "m":
			var b := Rect2(x + 0.05, y0, w - 0.1, hh * 0.78)
			draw_rect(b, Color("1c1d1f"))
			var cells := PackedVector2Array()
			var cy := b.position.y + 0.08
			while cy < b.end.y - 0.06:
				var cx2 := b.position.x + 0.08
				while cx2 < b.end.x - 0.12:
					cells.append_array([Vector2(cx2, cy), Vector2(cx2 + 0.1, cy)])
					cx2 += 0.16
				cy += 0.14
			_ml(cells, Color("0c0c0d"), 0.08)
			var bc := b.get_center().x
			var xs := PackedVector2Array([b.position, Vector2(bc, b.end.y), Vector2(bc, b.position.y), b.end,
				Vector2(b.position.x, b.end.y), Vector2(bc, b.position.y), Vector2(bc, b.end.y), Vector2(b.end.x, b.position.y)])
			_ml(xs, Color("34363a"), 0.035)
			draw_rect(b, Color("34363a"), false, 0.04)
			draw_rect(Rect2(bc - 0.04, b.end.y - 0.02, 0.08, 0.02), Color("d8a020"))
		else:
			var bl := Color("2f6fd0")
			var bot := y0
			var tp := y0 + hh * 0.66
			var mid := r.get_center().x
			_poly(PackedVector2Array([Vector2(x + 0.14, bot), Vector2(r.end.x - 0.14, bot), Vector2(r.end.x - 0.04, tp), Vector2(x + 0.04, tp)]), bl)
			var hexes := PackedVector2Array()
			var hy := bot + 0.12
			var row := 0
			while hy < tp - 0.15:
				var hx := x + 0.3 + (0.07 if row % 2 == 1 else 0.0)
				while hx < r.end.x - 0.3:
					hexes.append_array([Vector2(hx - 0.05, hy), Vector2(hx + 0.05, hy)])
					hx += 0.14
				hy += 0.09
				row += 1
			_ml(hexes, bl.darkened(0.25), 0.06)
			draw_rect(Rect2(x + 0.04, tp - 0.06, w - 0.08, 0.06), bl.lightened(0.15))
			for ex: float in [x + 0.12, r.end.x - 0.32]:
				draw_rect(Rect2(ex, tp - 0.16, 0.2, 0.06), Color("16346a"))
			_poly(PackedVector2Array([Vector2(x + 0.04, tp), Vector2(mid - 0.02, tp), Vector2(mid - 0.06, tp + 0.08), Vector2(x + 0.02, tp + 0.05)]), bl.lightened(0.08))
			_poly(PackedVector2Array([Vector2(mid + 0.02, tp), Vector2(r.end.x - 0.04, tp), Vector2(r.end.x - 0.02, tp + 0.05), Vector2(mid + 0.06, tp + 0.08)]), bl.lightened(0.02))
	elif id.ends_with("_scrap"):
		var b := Rect2(x + 0.04, y0, w - 0.08, hh * (0.66 if sz == "l" else 0.7))
		draw_rect(b, Color("5a3420"))
		var cols: Array[Color] = [Color("7a4426"), Color("4a5a6a"), Color("5a6040"), Color("6a6a66"), Color("8a5a2a")]
		var seed := float(sz.unicode_at(0))
		var n := 5 if sz == "s" else (8 if sz == "m" else 12)
		var riv := PackedVector2Array()
		for i in n:
			var pw := b.size.x * (0.25 + 0.3 * _hf(seed + i))
			var ph := b.size.y * (0.25 + 0.35 * _hf(seed + i + 50.0))
			var px := b.position.x + (b.size.x - pw) * _hf(seed + i + 100.0)
			var py := b.position.y + (b.size.y - ph) * _hf(seed + i + 150.0)
			var pr := Rect2(px, py, pw, ph)
			draw_rect(pr, cols[i % cols.size()])
			draw_rect(pr, Color(0, 0, 0, 0.35), false, 0.012)
			for q: Vector2 in [pr.position + Vector2(0.025, 0.025), Vector2(pr.end.x - 0.025, pr.position.y + 0.025), Vector2(pr.position.x + 0.025, pr.end.y - 0.025), pr.end - Vector2(0.025, 0.025)]:
				riv.append_array([q - Vector2(0.008, 0), q + Vector2(0.008, 0)])
		_ml(riv, Color("b8a080"), 0.016)
		var band := Rect2(b.position.x, b.end.y - b.size.y * 0.22, b.size.x, b.size.y * 0.08)
		draw_rect(band, Color("d8a020"))
		var stripes := PackedVector2Array()
		var sx := band.position.x + band.size.y + 0.02
		while sx < band.end.x:
			stripes.append_array([Vector2(sx, band.position.y), Vector2(sx - band.size.y, band.end.y)])
			sx += 0.08
		_ml(stripes, Color("1a1a1a"), 0.03)
		draw_rect(Rect2(b.position.x - 0.01, b.end.y - 0.04, b.size.x + 0.02, 0.06), Color("3a2a20"))
		for q: Vector2 in [b.position, Vector2(b.end.x - 0.06, b.position.y), Vector2(b.position.x, b.end.y - 0.06), b.end - Vector2(0.06, 0.06)]:
			draw_rect(Rect2(q, Vector2(0.06, 0.06)), Color("2a2420"))
		var hasp := Vector2(b.get_center().x, b.end.y - b.size.y * 0.3)
		draw_rect(Rect2(hasp.x - 0.03, hasp.y - 0.05, 0.06, 0.07), Color("8a8070"))
		FastDraw.arc(self, Vector2(hasp.x, hasp.y + 0.02), 0.02, 0, PI, 6, Color("8a8070"), 0.01)
		if sz == "s":
			var gc := Vector2(b.end.x - 0.1, b.position.y + b.size.y * 0.35)
			FastDraw.circle(self, gc, 0.06, Color("6a5a3a"))
			var teeth := PackedVector2Array()
			for k in 8:
				var a := TAU * k / 8.0
				teeth.append_array([gc + Vector2.from_angle(a) * 0.05, gc + Vector2.from_angle(a) * 0.08])
			_ml(teeth, Color("6a5a3a"), 0.025)
			FastDraw.circle(self, gc, 0.02, Color("2a2420"))
			draw_line(Vector2(b.position.x + 0.05, b.position.y + 0.06), Vector2(b.position.x + 0.05, b.end.y - 0.1), Color("4a4440"), 0.035)
		elif sz == "m":
			var chain := PackedVector2Array()
			var cyy := b.position.y
			while cyy < b.end.y:
				chain.append_array([Vector2(b.position.x + b.size.x * 0.7, cyy), Vector2(b.position.x + b.size.x * 0.7, cyy + 0.035)])
				cyy += 0.05
			_ml(chain, Color("8a8a84"), 0.03)
		else:
			var glow := 0.75 + 0.25 * sin(t * 2.3)
			draw_rect(Rect2(b.position.x + b.size.x * 0.15, b.position.y + b.size.y * 0.45 - 0.02, b.size.x * 0.7, 0.1), Color(1.0, 0.5, 0.1, 0.18 * glow))
			draw_rect(Rect2(b.position.x + b.size.x * 0.15, b.position.y + b.size.y * 0.45, b.size.x * 0.7, 0.06), Color(1.0, 0.55, 0.15, glow))
	else:
		var galv := Color("aeb3b6")
		var b := Rect2(x + 0.04, y0 + (0.04 if sz == "l" else 0.0), w - 0.08, hh * 0.7)
		if sz == "l":
			for ex: float in [b.position.x + 0.04, b.end.x - 0.14]:
				draw_rect(Rect2(ex, y0, 0.1, 0.05), Color("6a6f73"))
		draw_rect(b, galv.darkened(0.1 if sz == "l" else 0.0))
		draw_rect(Rect2(b.position.x + b.size.x * 0.1, b.position.y, b.size.x * 0.14, b.size.y), Color(1, 1, 1, 0.18))
		if sz == "m":
			var dy := b.position.y + 0.12
			while dy < b.end.y - 0.08:
				var dx := b.position.x + 0.12
				while dx < b.end.x - 0.08:
					_poly(PackedVector2Array([Vector2(dx, dy - 0.06), Vector2(dx + 0.05, dy), Vector2(dx, dy + 0.06), Vector2(dx - 0.05, dy)]), Color("2a2c2e"))
					dx += 0.14
				dy += 0.16
		else:
			_perf(Rect2(b.position.x + 0.04, b.position.y + 0.04, b.size.x - 0.08, b.size.y - 0.12), 0.05 if sz == "s" else 0.06, 0.022, Color("2a2c2e"))
			var holder := Rect2(b.get_center().x - b.size.x * 0.18, b.end.y - b.size.y * 0.35, b.size.x * 0.36, b.size.y * 0.16)
			draw_rect(holder, Color("d8dcdf"))
			draw_rect(holder.grow(-0.012), Color("eceae0"))
			draw_rect(Rect2(holder.position.x + holder.size.x * 0.25, holder.position.y - 0.05, holder.size.x * 0.5, 0.03), Color("6a6f73"))
		draw_rect(Rect2(b.position.x - 0.01, b.end.y - 0.035, b.size.x + 0.02, 0.035), Color("d0d4d7"))
		draw_rect(b, Color(0, 0, 0, 0.4), false, 0.014)

## a stackable plastic crate: tinted walls, vertical ribs, a lighter rim and a hand hold
func _plastic_crate(b: Rect2, col: Color) -> void:
	draw_rect(b, col)
	var ribs := PackedVector2Array()
	var rx := b.position.x + 0.06
	while rx < b.end.x - 0.03:
		ribs.append_array([Vector2(rx, b.position.y + 0.03), Vector2(rx, b.end.y - 0.05)])
		rx += 0.07
	_ml(ribs, col.darkened(0.25), 0.018)
	draw_rect(Rect2(b.position.x, b.end.y - 0.035, b.size.x, 0.035), col.lightened(0.15))
	draw_rect(Rect2(b.get_center().x - b.size.x * 0.15, b.end.y - b.size.y * 0.32, b.size.x * 0.3, b.size.y * 0.13), col.darkened(0.5))
	draw_rect(b, Color(0, 0, 0, 0.35), false, 0.01)

# ---------------- hoppers ----------------
## hoppers by material and size (rectangle `r`, y up), from the reference sets. Alloy: S a spun stainless funnel on a
## ring stand; M a square pyramid hopper bolted over a roller feed box with a crank; L a box hopper with an angled chute
## and wall bracket. Scrap: worn self-dumping tilt hoppers on fork skids with rocker cradles (S green, M yellow with
## stencil marks, L green on casters with junk sticking out). Steel: S a gravity bin with a cone bottom on a braced stand;
## M a grey tilt hopper with hazard labels; L a blue tilt hopper on casters.
func _draw_hopper(r: Rect2, id: String) -> void:
	var x := r.position.x
	var w := r.size.x
	var y0 := r.position.y + 0.05
	var hh := r.end.y - y0
	var sz := id.substr(7, 1)
	var cx := r.get_center().x
	if id.ends_with("_alloy"):
		var sil := Color("c3c8cc")
		if sz == "s":
			_ml(PackedVector2Array([Vector2(cx - w * 0.18, y0), Vector2(cx - w * 0.1, y0 + hh * 0.3), Vector2(cx + w * 0.18, y0), Vector2(cx + w * 0.1, y0 + hh * 0.3)]), Color("6a7074"), 0.035)
			draw_rect(Rect2(cx - w * 0.2, y0, w * 0.4, 0.06), Color("8a9094"))
			var spout := Rect2(cx - 0.07, y0 + hh * 0.15, 0.14, hh * 0.18)
			draw_rect(spout, sil.darkened(0.1))
			var lip_y := y0 + hh * 0.85
			_poly(PackedVector2Array([Vector2(cx - 0.07, spout.end.y), Vector2(cx + 0.07, spout.end.y), Vector2(r.end.x - 0.04, lip_y), Vector2(x + 0.04, lip_y)]), sil)
			var shine := PackedVector2Array()
			for f: float in [0.2, 0.3, 0.45, 0.7]:
				shine.append_array([Vector2(cx - 0.07 + 0.14 * f, spout.end.y), Vector2(x + 0.04 + (w - 0.08) * f, lip_y)])
			_ml(shine, Color(1, 1, 1, 0.3), 0.012)
			draw_rect(Rect2(x + 0.03, lip_y - 0.02, w - 0.06, 0.035), Color("e6e9eb"))
			draw_rect(Rect2(cx - 0.085, spout.end.y - 0.02, 0.17, 0.03), Color("8a9094"))
		elif sz == "m":
			var feed := Rect2(cx - w * 0.2, y0, w * 0.4, hh * 0.18)
			_tank_shell(feed, Color("b8bdc1"), Color("eceff1"), Color("80878c"))
			var fc := Vector2(feed.position.x - 0.06, feed.get_center().y)
			draw_line(fc, fc + Vector2(-0.14, -0.08), Color("c8ccd0"), 0.03)                   # crank
			draw_line(fc + Vector2(-0.14, -0.08), fc + Vector2(-0.14, -0.16), Color("1a1a1a"), 0.04)
			FastDraw.circle(self, fc, 0.04, Color("8a9094"))
			var pyr := PackedVector2Array([Vector2(feed.position.x + 0.04, feed.end.y), Vector2(feed.end.x - 0.04, feed.end.y), Vector2(r.end.x - 0.04, r.end.y - 0.04), Vector2(x + 0.04, r.end.y - 0.04)])
			_poly(pyr, sil)
			_poly(PackedVector2Array([pyr[0], Vector2(cx, feed.end.y), Vector2(cx, r.end.y - 0.04), pyr[3]]), Color(1, 1, 1, 0.15))
			draw_line(Vector2(cx, feed.end.y), Vector2(cx, r.end.y - 0.04), Color(0, 0, 0, 0.2), 0.01)
			var bolts := PackedVector2Array()
			for k in 4:
				var f := (k + 0.5) / 4.0
				var ql := pyr[0].lerp(pyr[3], f) + Vector2(0.04, 0)
				var qr := pyr[1].lerp(pyr[2], f) - Vector2(0.04, 0)
				bolts.append_array([ql - Vector2(0.01, 0), ql + Vector2(0.01, 0), qr - Vector2(0.01, 0), qr + Vector2(0.01, 0)])
			_ml(bolts, Color("4a4e52"), 0.02)
			draw_rect(Rect2(x + 0.02, r.end.y - 0.06, w - 0.04, 0.03), Color("e6e9eb"))
		else:
			var box := Rect2(x + w * 0.3, y0 + hh * 0.5, w * 0.62, hh * 0.45)
			draw_rect(Rect2(r.end.x - 0.08, y0, 0.06, hh * 0.95), Color("2a2c2e"))
			_poly(PackedVector2Array([Vector2(box.position.x, box.position.y + 0.05), Vector2(box.position.x + box.size.x * 0.5, box.position.y),
				Vector2(x + w * 0.22, y0 + 0.12), Vector2(x + w * 0.08, y0 + 0.2)]), Color("a8adb1"))
			draw_rect(Rect2(x + w * 0.06, y0, w * 0.18, 0.14), Color("8a9094"))
			_tank_shell(box, sil, Color("f2f4f5"), Color("80878c"))
			_poly(PackedVector2Array([Vector2(box.position.x, box.end.y), Vector2(box.end.x, box.end.y), Vector2(box.end.x - 0.1, box.end.y - 0.12), Vector2(box.position.x + 0.1, box.end.y - 0.12)]), Color("5a5f63"))
			draw_rect(Rect2(box.position.x - 0.02, box.end.y - 0.02, box.size.x + 0.04, 0.03), Color("e6e9eb"))
	elif sz == "s" and id.ends_with("_steel"):
		var gry := Color("6e6a72")
		var bin := Rect2(x + 0.08, y0 + hh * 0.5, w - 0.16, hh * 0.42)
		var lx0 := bin.position.x + 0.03
		var lx1 := bin.end.x - 0.03
		var yl := y0 + hh * 0.12
		_ml(PackedVector2Array([Vector2(lx0, bin.position.y), Vector2(lx0, y0), Vector2(lx1, bin.position.y), Vector2(lx1, y0),
			Vector2(lx0, yl), Vector2(lx1, yl), Vector2(lx0, yl), Vector2(cx, bin.position.y - 0.02), Vector2(lx1, yl), Vector2(cx, bin.position.y - 0.02)]), gry.darkened(0.2), 0.04)
		_poly(PackedVector2Array([bin.position, Vector2(bin.end.x, bin.position.y), Vector2(cx + 0.08, y0 + hh * 0.2), Vector2(cx - 0.08, y0 + hh * 0.2)]), gry.darkened(0.1))
		draw_rect(Rect2(cx - 0.09, y0 + hh * 0.14, 0.18, 0.06), Color("3a3a3e"))
		draw_rect(bin, gry)
		draw_rect(Rect2(bin.position.x + bin.size.x * 0.1, bin.position.y, bin.size.x * 0.12, bin.size.y), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(bin.position.x - 0.02, bin.end.y - 0.04, bin.size.x + 0.04, 0.04), gry.lightened(0.15))
		for ex: float in [bin.position.x, bin.end.x - 0.03]:
			draw_rect(Rect2(ex, bin.end.y, 0.03, 0.08), gry.darkened(0.2))
	else:
		var col := Color("3f7a3a")
		var casters := false
		var label := false
		var stencil := false
		var junk := false
		if id == "hopper_m_scrap":
			col = Color("c89a2a")
			stencil = true
		elif id == "hopper_l_scrap":
			casters = true
			junk = true
		elif id == "hopper_m_steel":
			col = Color("8a8e92")
			label = true
		elif id == "hopper_l_steel":
			col = Color("2f5fc0")
			casters = true
			label = true
		_tilt_hopper(r, col, casters, id.ends_with("_scrap"), label, stencil, junk)

## a self-dumping tilt hopper in side view: a skid base with fork pockets (or casters), a rocker cradle, a bin with a
## vertical back and a sloped front, a rolled top rim and a release lever; scrap ones are worn and dented
func _tilt_hopper(r: Rect2, col: Color, casters: bool, scrap: bool, label: bool, stencil: bool, junk: bool) -> void:
	var x := r.position.x
	var w := r.size.x
	var y0 := r.position.y + 0.05
	var hh := r.end.y - y0
	var base_h := 0.18 * hh
	if casters:
		for f: float in [0.2, 0.75]:
			var wc := Vector2(x + w * f, y0 + 0.07)
			draw_line(wc, wc + Vector2(0, 0.1), Color("3a3a3a"), 0.04)
			FastDraw.circle(self, wc, 0.07, Color("161616"))
			FastDraw.circle(self, wc, 0.03, Color("8a8f93"))
	else:
		var skid := Rect2(x + w * 0.08, y0, w * 0.72, base_h * 0.5)
		draw_rect(skid, col.darkened(0.25))
		for f: float in [0.2, 0.62]:
			draw_rect(Rect2(skid.position.x + skid.size.x * f, skid.position.y + 0.02, skid.size.x * 0.18, skid.size.y - 0.04), Color("1a1a1a"))
	var yb := y0 + base_h
	var back := x + w * 0.1
	var bot_end := x + w * 0.55
	var ytop := r.end.y - 0.04
	var body := PackedVector2Array([Vector2(back, yb), Vector2(bot_end, yb), Vector2(r.end.x - 0.04, ytop), Vector2(back, ytop)])
	var pc := Vector2(x + w * 0.45, yb + hh * 0.12)
	FastDraw.circle(self, pc, hh * 0.2, col.darkened(0.2))
	_poly(body, col)
	_poly(PackedVector2Array([Vector2(back, yb), Vector2(back + w * 0.08, yb), Vector2(back + w * 0.08, ytop), Vector2(back, ytop)]), Color(1, 1, 1, 0.1))
	draw_line(Vector2(bot_end, yb), Vector2(r.end.x - 0.04, ytop), col.darkened(0.3), 0.02)
	FastDraw.arc(self, pc, hh * 0.2, -PI * 0.1, PI * 1.1, 14, col.darkened(0.35), 0.03)
	FastDraw.circle(self, pc, 0.04, Color("2a2a2a"))
	FastDraw.circle(self, pc, 0.015, Color("8a8f93"))
	if junk:
		_poly(PackedVector2Array([Vector2(back + w * 0.1, ytop - 0.02), Vector2(back + w * 0.3, ytop + 0.18), Vector2(back + w * 0.42, ytop + 0.12), Vector2(back + w * 0.3, ytop - 0.02)]), Color("b08a5a"))
		draw_line(Vector2(back + w * 0.4, ytop - 0.02), Vector2(back + w * 0.62, ytop + 0.16), Color("2a2c2e"), 0.05)
		_poly(PackedVector2Array([Vector2(back + w * 0.5, ytop - 0.02), Vector2(back + w * 0.55, ytop + 0.22), Vector2(back + w * 0.7, ytop + 0.2), Vector2(back + w * 0.68, ytop - 0.02)]), Color("6a5a4a"))
	draw_rect(Rect2(back - 0.02, ytop - 0.04, r.end.x - back - 0.02, 0.05), col.lightened(0.12))
	draw_line(Vector2(back + w * 0.05, yb + hh * 0.3), Vector2(back + w * 0.2, yb + hh * 0.45), Color("c8ccd0"), 0.025)
	if label:
		draw_rect(Rect2(back + 0.05, ytop - 0.16, 0.2, 0.08), Color("d8a020"))
		var st := PackedVector2Array()
		for k in 4:
			st.append_array([Vector2(back + 0.07 + k * 0.05, ytop - 0.16), Vector2(back + 0.05 + k * 0.05, ytop - 0.08)])
		_ml(st, Color("1a1a1a"), 0.015)
		draw_rect(Rect2(back + w * 0.35, ytop - 0.14, 0.16, 0.06), Color("eceae0"))
	if stencil:
		var blk := PackedVector2Array()
		for k in 5:
			var sx := back + w * 0.12 + k * 0.1
			blk.append_array([Vector2(sx, ytop - hh * 0.25), Vector2(sx + 0.06, ytop - hh * 0.25)])
		_ml(blk, Color("3a3a3a"), 0.08)
	if scrap:
		var rust := PackedVector2Array()
		for i in 9:
			var q := Vector2(back + (r.end.x - back) * _hf(i * 3.1 + w) * 0.8, yb + (ytop - yb) * _hf(i * 7.7 + w))
			rust.append_array([q, q + Vector2(0.04 + 0.06 * _hf(i + 0.3), -0.01)])
		_ml(rust, Color(0.45, 0.22, 0.1, 0.7), 0.04)
		FastDraw.arc(self, Vector2(back + w * 0.3, yb + hh * 0.35), 0.08, 0.3, 2.4, 6, Color(0, 0, 0, 0.3), 0.015)
	FastDraw.polyline(self, PackedVector2Array([body[0], body[1], body[2], body[3], body[0]]), Color(0, 0, 0, 0.4), 0.014)

# ---------------- solar ----------------
## a solar panel on a tilt stand: frame, a blue grid of cells and a sheen
func _draw_solar(b: Rect2) -> void:
	var x := b.position.x
	var w := b.size.x
	var top := b.end.y - 0.04
	var low := b.position.y + 0.1
	draw_line(Vector2(x + w * 0.3, b.position.y), Vector2(x + w * 0.3, low + 0.02), Color("5a5f63"), 0.04)   # stand legs
	draw_line(Vector2(x + w * 0.7, b.position.y), Vector2(x + w * 0.7, top - 0.05), Color("5a5f63"), 0.04)
	var a := Vector2(x + 0.03, low)
	var c := Vector2(b.end.x - 0.03, top)
	var dirv := (c - a)
	var nrm := Vector2(-dirv.y, dirv.x).normalized() * 0.06
	_poly(PackedVector2Array([a - nrm, c - nrm, c + nrm, a + nrm]), Color("1e2a44"))
	var cells := PackedVector2Array()
	var n := maxi(2, int(dirv.length() / 0.12))
	for k in range(1, n):
		var q := a.lerp(c, k / float(n))
		cells.append_array([q - nrm, q + nrm])
	cells.append_array([a, c])
	_ml(cells, Color("4a6aa0"), 0.008)
	_poly(PackedVector2Array([a + nrm * 0.2, a.lerp(c, 0.45) + nrm * 0.2, a.lerp(c, 0.3) + nrm, a + nrm]), Color(1, 1, 1, 0.12))

# ---------------- more weapons ----------------
## cannons: a turret on its ring (faces the aim side, doesn't elevate) with the gun in a mantlet, a long barrel with a
## fume extractor and a muzzle brake
func _draw_cannon(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var k := clampf(r.size.y, 0.5, 1.0)
	var plinth_top := r.position.y   # no plinth: the mount stands on the deck
	var fl := -1.0 if cos(aim) < 0.0 else 1.0
	var tw := minf(r.size.x * 0.45, 1.6)
	draw_rect(Rect2(cc.x - tw * 0.55, plinth_top, tw * 1.1, 0.06), Color("2e3134"))                        # turret ring
	var hull := PackedVector2Array([Vector2(cc.x - fl * tw * 0.55, plinth_top + 0.06), Vector2(cc.x + fl * tw * 0.4, plinth_top + 0.06),
		Vector2(cc.x + fl * tw * 0.5, cc.y - 0.02), Vector2(cc.x + fl * tw * 0.3, cc.y + 0.18 * k), Vector2(cc.x - fl * tw * 0.45, cc.y + 0.18 * k), Vector2(cc.x - fl * tw * 0.6, cc.y)])
	_poly(hull, Color("4a5034"))                                                             # turret, olive
	draw_line(hull[3], hull[4], Color(1, 1, 1, 0.12), 0.02)
	FastDraw.circle(self, Vector2(cc.x - fl * tw * 0.15, cc.y + 0.2 * k), 0.06 * k, Color("3a3e30"))               # cupola
	_g_frame(cc, aim)
	var L := blen + 0.3
	_gline(Vector2(0.05, 0), Vector2(L, 0), Color("3a3e30"), 0.07 * k)                                     # barrel
	_grect(Rect2(L * 0.5, -0.06 * k, 0.25 * k, 0.12 * k), Color("4a5034"))                                 # fume extractor
	_grect(Rect2(L - 0.04, -0.07 * k, 0.12 * k, 0.14 * k), Color("2a2c24"))                               # muzzle brake
	_grect(Rect2(-0.08, -0.1 * k, 0.16, 0.2 * k), Color("3a4028"))                                         # mantlet
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.25, 0)), 0.25 * k, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.1, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.9 * k)

## flak: a shielded mount with twin barrels and recoil springs
func _draw_flak_old(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var plinth_top := r.position.y   # no plinth: the mount stands on the deck
	draw_rect(Rect2(cc.x - 0.25, plinth_top, 0.5, cc.y - plinth_top - 0.03), Color("4a4e52"))           # mount
	_g_frame(cc, aim)
	var L := blen + 0.25
	for off: float in [-0.04, 0.04]:
		_gline(Vector2(0.05, off), Vector2(L, off), Color("2a2c2e"), 0.04)
		_gline(Vector2(0.08, off), Vector2(0.4, off), Color("8a8f93"), 0.012)                               # recoil spring
		_grect(Rect2(L - 0.05, off - 0.03, 0.07, 0.06), Color("1e1e1e"))
	_grect(Rect2(-0.12, -0.16, 0.08, 0.32), Color("5a6048"))                                                # gun shield
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.15, 0)), 0.14, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.05, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.4)

## flamers: twin red fuel tanks on the mount, a hose to a nozzle with a flared tip and a pilot flame
func _draw_flamer(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var plinth_top := r.position.y   # no plinth: the mount stands on the deck
	for k in 2:
		var tx := r.position.x + 0.08 + k * 0.12
		draw_rect(Rect2(tx, plinth_top, 0.09, cc.y - plinth_top + 0.06), Color("a02a20"))
		FastDraw.circle(self, Vector2(tx + 0.045, cc.y + 0.06), 0.045, Color("a02a20"))
		draw_rect(Rect2(tx + 0.02, plinth_top + 0.02, 0.02, cc.y - plinth_top), Color(1, 1, 1, 0.15))
	draw_line(Vector2(r.position.x + 0.2, plinth_top + 0.1), cc, Color("1a1a1a"), 0.03)                    # hose
	_g_frame(cc, aim)
	var L := blen
	_gline(Vector2(0.0, 0), Vector2(L, 0), Color("5a5048"), 0.05)
	_gline(Vector2(L * 0.3, -0.04), Vector2(L * 0.85, -0.04), Color("8a8f93"), 0.02)                       # igniter line
	_poly(PackedVector2Array([_gp(Vector2(L - 0.02, -0.03)), _gp(Vector2(L + 0.08, -0.05)), _gp(Vector2(L + 0.08, 0.05)), _gp(Vector2(L - 0.02, 0.03))]), Color("3a3430"))
	FastDraw.circle(self, _gp(Vector2(L + 0.1, -0.05)), 0.02 + 0.006 * sin(t * 13.0), Color(1, 0.6, 0.2, 0.9))       # pilot flame
	if firing:
		for k in 5:
			FastDraw.circle(self, _gp(Vector2(L + 0.2 + k * 0.25, sin(t * 20.0 + k) * 0.05)), 0.08 + k * 0.05, Color(1.0, 0.5 + 0.08 * k, 0.15, 0.75 - k * 0.12))

## lasers: an emitter housing with cooling fins and a glowing lens, a power conduit to the mount
func _draw_laser(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool, id: String) -> void:
	var plinth_top := r.position.y   # no plinth: the mount stands on the deck
	draw_rect(Rect2(cc.x - 0.08, plinth_top, 0.16, cc.y - plinth_top), Color("3a3e41"))
	_g_frame(cc, aim)
	var L := maxf(0.5, blen * 0.8)
	var lens_col := Color(1.0, 0.3, 0.25) if id == "point_defense" else Color(0.3, 0.9, 1.0)
	_grect(Rect2(-0.12, -0.08, L, 0.16), Color("4a5058"))
	var fins := PackedVector2Array()
	var fx := 0.0
	while fx < L * 0.6:
		fins.append_array([_gp(Vector2(fx, -0.11)), _gp(Vector2(fx, 0.11))])
		fx += 0.05
	_ml(fins, Color("2a2e32"), 0.018)
	_gline(Vector2(L - 0.12, 0), Vector2(L, 0), Color("1a1c1e"), 0.12)
	var glow := 0.5 + 0.5 * sin(t * 4.0)
	FastDraw.circle(self, _gp(Vector2(L - 0.02, 0)), 0.04, lens_col.lerp(Color.WHITE, glow * 0.4))
	if firing:
		draw_line(_gp(Vector2(L, 0)), _gp(Vector2(L + 6.0, 0)), Color(lens_col, 0.8), 0.04)
		draw_line(_gp(Vector2(L, 0)), _gp(Vector2(L + 6.0, 0)), Color(1, 1, 1, 0.8), 0.015)

## mortar: a tube on a baseplate with a bipod, always pointing up at a steep angle
func _draw_mortar(r: Rect2, firing: bool) -> void:
	var base := Vector2(r.get_center().x - 0.05, r.position.y + 0.05)
	draw_rect(Rect2(base.x - 0.12, base.y - 0.03, 0.24, 0.05), Color("3a3e30"))                           # baseplate
	var muzzle := base + Vector2.from_angle(PI * 0.38) * (r.size.y * 0.85)
	draw_line(base, muzzle, Color("4a5034"), 0.08)
	draw_line(base + Vector2(0.01, 0.02), muzzle + Vector2(0.01, 0), Color(1, 1, 1, 0.1), 0.015)
	var mid := base.lerp(muzzle, 0.6)
	draw_line(mid, Vector2(mid.x + 0.18, r.position.y + 0.04), Color("2a2c24"), 0.03)                      # bipod
	draw_line(mid, Vector2(mid.x + 0.08, r.position.y + 0.04), Color("2a2c24"), 0.03)
	if firing:
		FastDraw.circle(self, muzzle + Vector2.from_angle(PI * 0.38) * 0.1, 0.12, Color(1, .85, .4, .9))

## smoke launcher: a block with a fan of four short discharger tubes
func _draw_smoke_launcher(r: Rect2) -> void:
	var c := Vector2(r.get_center().x, r.position.y + 0.12)
	draw_rect(Rect2(c.x - 0.14, r.position.y + 0.03, 0.28, 0.1), Color("4a5034"))
	for k in 4:
		var a := PI * (0.3 + k * 0.13)
		draw_line(c, c + Vector2.from_angle(a) * 0.22, Color("3a3e30"), 0.06)
		FastDraw.circle(self, c + Vector2.from_angle(a) * 0.22, 0.03, Color("1e1e1a"))

## enclosed cabs: a windscreen and door window (tinted glass over the driver) and a roof beacon
func _draw_cab_glass(r: Rect2) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var glass := Color(0.55, 0.75, 0.85, 0.35)
	_poly(PackedVector2Array([Vector2(x + w * 0.55, y + h * 0.5), Vector2(r.end.x - 0.04, y + h * 0.5), Vector2(r.end.x - w * 0.12, r.end.y - 0.06), Vector2(x + w * 0.55, r.end.y - 0.06)]), glass)   # windscreen
	draw_rect(Rect2(x + w * 0.12, y + h * 0.5, w * 0.36, h * 0.42), glass)                                  # door window
	draw_rect(Rect2(x + w * 0.1, y + 0.04, w * 0.4, h * 0.9), Color(0, 0, 0, 0.0))
	FastDraw.polyline(self, PackedVector2Array([Vector2(x + w * 0.1, y + 0.04), Vector2(x + w * 0.1, r.end.y - 0.04), Vector2(x + w * 0.5, r.end.y - 0.04), Vector2(x + w * 0.5, y + 0.04)]), Color(0, 0, 0, 0.35), 0.015)   # door
	draw_line(Vector2(x + w * 0.42, y + h * 0.42), Vector2(x + w * 0.47, y + h * 0.42), Color("b8bcc0"), 0.02)   # handle
	draw_line(Vector2(x + w * 0.55, y + h * 0.5), Vector2(x + w * 0.55, r.end.y - 0.06), Color(0, 0, 0, 0.4), 0.025)   # pillar
	FastDraw.circle(self, Vector2(x + w * 0.3, r.end.y + 0.03), 0.04, Color(1.0, 0.6, 0.15) if int(t * 2.0) % 2 == 0 else Color("6a4a20"))   # beacon

## towed field guns, after the reference set: a split trail from the axle back to a spade, a gun cradle with recoil
## cylinders under the barrel, a breech block and (bigger calibres) a muzzle brake. 75 mm on spoked wooden wheels with
## a small shield, 105 mm on rubber tyres with a shield, 155 mm on twin heavy tyres with a long barrel and no shield.
## The carriage faces the aim side; the gun elevates in its cradle.
func _draw_field_gun(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool, id: String) -> void:
	var big := 0 if "75" in id else (1 if "105" in id else 2)
	var pt := r.position.y   # no plinth: the mount stands on the deck
	var fl := -1.0 if cos(aim) < 0.0 else 1.0
	var olive := Color("4a5034")
	var dark := Color("2e3224")
	var wr: float = [0.3, 0.34, 0.4][big]
	var axle := Vector2(cc.x, pt + wr)
	# split trail back to the spade
	var spade := Vector2(cc.x - fl * minf(r.size.x * 0.46, 0.9 + big * 0.6), pt + 0.04)
	draw_line(axle, spade, dark, 0.09 + big * 0.02)
	draw_line(axle + Vector2(0, 0.03), spade + Vector2(fl * 0.05, 0.03), olive, 0.05 + big * 0.015)
	_poly(PackedVector2Array([spade + Vector2(0, 0.05), spade + Vector2(-fl * 0.12, 0.05), spade + Vector2(-fl * 0.02, -0.05)]), dark)
	FastDraw.circle(self, spade + Vector2(fl * 0.25, 0.04), 0.03, Color("8a8f93"))                     # trail handle
	if big == 2:
		_field_wheel(axle + Vector2(-fl * 0.12, 0.02), wr, 2, true)                          # far twin tyre
	# the gun: cradle, recoil cylinders, barrel, breech
	_g_frame(cc, aim)
	var L: float = blen + 0.3 + big * 0.35
	var bw: float = 0.06 + big * 0.018
	_grect(Rect2(-0.32 - big * 0.06, -0.06, 0.3 + big * 0.06, 0.12 + big * 0.02), Color("3a3e30"))   # breech block
	_grect(Rect2(-0.36 - big * 0.06, -0.035, 0.05, 0.07), Color("8a8f93"))                       # breech handle
	_gline(Vector2(0.0, 0.0), Vector2(L, 0.0), olive.darkened(0.1), bw)                          # barrel
	_gline(Vector2(0.0, 0.0), Vector2(L * 0.35, 0.0), olive, bw * 1.35)                          # thicker jacket
	_gline(Vector2(-0.1, -bw * 1.3), Vector2(L * 0.42, -bw * 1.3), Color("5a5f50"), bw * 0.7)   # recoil cylinders
	if big >= 1:
		_gline(Vector2(-0.1, bw * 1.25), Vector2(L * 0.3, bw * 1.25), Color("5a5f50"), bw * 0.55)
		_grect(Rect2(L - 0.06, -bw * 1.1, 0.14 + big * 0.03, bw * 2.2), Color("2a2c24"))      # muzzle brake
		_gline(Vector2(L + 0.02, -bw * 1.1), Vector2(L + 0.02, bw * 1.1), Color("141410"), 0.015)
	_grect(Rect2(-0.15, -bw * 2.2, 0.32, bw * 1.0), olive)                                       # cradle
	_gline(Vector2(0.1, bw), Vector2(L * 0.6, bw), Color(1, 1, 1, 0.1), 0.012)
	if big < 2:
		# gun shield: a thin plate across the gun, seen edge-on, with a sight notch
		var sh := cc + Vector2(fl * 0.16, 0.0)
		_poly(PackedVector2Array([sh + Vector2(0, -wr - 0.05), sh + Vector2(fl * 0.06, -wr - 0.05), sh + Vector2(fl * 0.1, 0.3 + big * 0.05), sh + Vector2(fl * 0.04, 0.32 + big * 0.05)]), olive)
		draw_line(sh + Vector2(fl * 0.03, 0.05), sh + Vector2(fl * 0.08, 0.05), Color("141410"), 0.03)
	FastDraw.circle(self, cc, 0.05 + big * 0.01, Color("3a3e30"))                                          # trunnion
	_field_wheel(axle, wr, big, false)
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.3, 0)), 0.25 + big * 0.08, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.15, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.8 + big * 0.3)

## a field-gun wheel: spoked wooden (style 0), rubber tyre on an olive rim (1) or a heavy tyre (2); `far` dims it
func _field_wheel(c: Vector2, wr: float, style: int, far: bool) -> void:
	var dim := 0.6 if far else 1.0
	if style == 0:
		FastDraw.arc(self, c, wr * 0.9, 0, TAU, 28, Color("4a3622") * Color(dim, dim, dim), wr * 0.2)          # wooden felloe
		FastDraw.arc(self, c, wr, 0, TAU, 28, Color("3a3e41") * Color(dim, dim, dim), wr * 0.06)                # iron tyre
		var spokes := PackedVector2Array()
		for k in 12:
			var dv := Vector2.from_angle(k * TAU / 12.0)
			spokes.append_array([c + dv * wr * 0.15, c + dv * wr * 0.82])
		_ml(spokes, Color("6a4e30") * Color(dim, dim, dim), wr * 0.07)
		FastDraw.circle(self, c, wr * 0.18, Color("3a3e30"))
		FastDraw.circle(self, c, wr * 0.08, Color("8a8f93"))
	else:
		FastDraw.circle(self, c, wr, Color("141312") * Color(dim, dim, dim))
		var lugs := PackedVector2Array()
		for k in 14:
			var dv := Vector2.from_angle(k * TAU / 14.0 + 0.1)
			lugs.append_array([c + dv * wr * 0.86, c + dv * wr * 1.0])
		_ml(lugs, Color("2a2724"), wr * 0.14)
		FastDraw.circle(self, c, wr * 0.55, Color("4a5034") * Color(dim, dim, dim))
		FastDraw.circle(self, c, wr * 0.45, Color("3a3e30") * Color(dim, dim, dim))
		var bolts := PackedVector2Array()
		for k in 8:
			var bp := c + Vector2.from_angle(k * TAU / 8.0) * wr * 0.32
			bolts.append_array([bp - Vector2(wr * 0.025, 0), bp + Vector2(wr * 0.025, 0)])
		_ml(bolts, Color("8a8f93"), wr * 0.05)
		FastDraw.circle(self, c, wr * 0.14, Color("5a5f50"))
		if not far:
			FastDraw.arc(self, c, wr * 0.75, PI * 0.55, PI * 0.95, 8, Color(1, 1, 1, 0.08), wr * 0.2)

## flak 88: a cruciform platform with outriggers and jack pads, a pedestal with equilibrator springs, a long barrel
## with a recuperator above it and a gun shield. Flak 40 and the 40 mm autocannon: a Bofors-style twin-seat mount.
func _draw_flak(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool, id: String) -> void:
	if not "88" in id:
		_draw_bofors(r, cc, aim, blen, firing)
		return
	var pt := r.position.y   # no plinth: the mount stands on the deck
	var grey := Color("5a6048")
	var dark := Color("2e3226")
	# platform and outriggers to jack pads
	draw_rect(Rect2(cc.x - 0.6, pt, 1.2, 0.08), dark)
	for s: float in [-1.0, 1.0]:
		var foot := Vector2(cc.x + s * minf(r.size.x * 0.46, 1.1), r.position.y + 0.03)
		draw_line(Vector2(cc.x + s * 0.55, pt + 0.04), foot + Vector2(0, 0.05), grey, 0.07)
		draw_rect(Rect2(foot.x - 0.08, foot.y - 0.02, 0.16, 0.04), dark)                      # jack pad
		draw_line(foot + Vector2(0, 0.02), foot + Vector2(0, 0.14), Color("8a8f93"), 0.025)  # jack screw
	_poly(PackedVector2Array([Vector2(cc.x - 0.22, pt + 0.08), Vector2(cc.x + 0.22, pt + 0.08), Vector2(cc.x + 0.12, cc.y - 0.06), Vector2(cc.x - 0.12, cc.y - 0.06)]), grey)   # pedestal
	draw_line(Vector2(cc.x - 0.18, pt + 0.12), Vector2(cc.x - 0.05, cc.y - 0.1), Color("8a8f93"), 0.03)   # equilibrator
	_g_frame(cc, aim)
	var L := blen + 0.9
	_gline(Vector2(-0.3, 0.0), Vector2(L, 0.0), grey.darkened(0.15), 0.07)                      # barrel
	_gline(Vector2(-0.3, 0.0), Vector2(L * 0.4, 0.0), grey, 0.1)
	_gline(Vector2(-0.25, 0.09), Vector2(L * 0.45, 0.09), Color("6a705a"), 0.05)                # recuperator
	_grect(Rect2(L - 0.05, -0.045, 0.1, 0.09), Color("2a2c24"))                                  # muzzle
	_grect(Rect2(-0.5, -0.08, 0.24, 0.16), Color("3a3e30"))                                       # breech
	_grect(Rect2(0.1, -0.32, 0.05, 0.6), grey.lightened(0.05))                                   # gun shield
	_grect(Rect2(0.1, 0.05, 0.05, 0.04), Color("141410"))
	FastDraw.circle(self, cc, 0.06, Color("3a3e30"))
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.3, 0)), 0.3, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.1, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.9)

## a Bofors-style 40 mm mount: a round platform, two gunner seats either side of the pedestal, a long barrel with a
## conical flash hider and a cooling jacket, a four-round clip in the loader on top, and a ring sight
func _draw_bofors(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var pt := r.position.y   # no plinth: the mount stands on the deck
	var olive := Color("4a5034")
	var dark := Color("2e3224")
	draw_rect(Rect2(cc.x - 0.45, pt, 0.9, 0.06), dark)                                            # platform
	_poly(PackedVector2Array([Vector2(cc.x - 0.2, pt + 0.06), Vector2(cc.x + 0.2, pt + 0.06), Vector2(cc.x + 0.13, cc.y - 0.05), Vector2(cc.x - 0.13, cc.y - 0.05)]), olive)
	for s: float in [-1.0, 1.0]:
		var seat := Vector2(cc.x + s * 0.32, pt + 0.22)
		draw_line(Vector2(cc.x + s * 0.12, pt + 0.12), seat, dark, 0.03)                       # seat arm
		draw_rect(Rect2(seat.x - 0.07, seat.y, 0.14, 0.03), Color("2a2a26"))                    # seat
		draw_line(seat + Vector2(s * 0.06, 0.03), seat + Vector2(s * 0.08, 0.14), Color("2a2a26"), 0.025)
		FastDraw.circle(self, Vector2(cc.x + s * 0.18, cc.y - 0.12), 0.04, Color("8a8f93"))            # handwheels
	_g_frame(cc, aim)
	var L := blen + 0.35
	_gline(Vector2(0.0, 0.0), Vector2(L, 0.0), Color("3a3e30"), 0.04)                              # barrel
	_gline(Vector2(0.05, 0.0), Vector2(L * 0.45, 0.0), olive, 0.075)                              # cooling jacket
	_poly(PackedVector2Array([_gp(Vector2(L - 0.02, -0.025)), _gp(Vector2(L + 0.12, -0.05)), _gp(Vector2(L + 0.12, 0.05)), _gp(Vector2(L - 0.02, 0.025))]), Color("2a2c24"))   # flash hider
	_grect(Rect2(-0.28, -0.08, 0.32, 0.16), olive.darkened(0.1))                                   # receiver
	_grect(Rect2(-0.22, 0.08, 0.14, 0.04), Color("3a3e30"))                                        # loader
	for k in 4:
		FastDraw.circle(self, _gp(Vector2(-0.19 + k * 0.03, 0.15 + k * 0.012)), 0.017, BRASS_RND)            # clip rounds
	_gline(Vector2(0.15, 0.1), Vector2(0.15, 0.2), Color("2a2c2e"), 0.012)                         # ring sight post
	FastDraw.arc(self, _gp(Vector2(0.15, 0.26)), 0.07, 0, TAU, 16, Color("2a2c2e"), 0.01)
	draw_line(_gp(Vector2(0.15, 0.19)), _gp(Vector2(0.15, 0.33)), Color("2a2c2e"), 0.006)
	FastDraw.circle(self, cc, 0.045, Color("3a3e30"))
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.2, 0)), 0.16, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.1, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.45)

## a remote weapon station (30 mm): an armoured box turret on its ring, a sensor head with a camera window on the side,
## the gun in a mantlet with an ammo box on the far side
func _draw_rws(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var pt := r.position.y   # no plinth: the mount stands on the deck
	var olive := Color("566040")
	var fl := -1.0 if cos(aim) < 0.0 else 1.0
	draw_rect(Rect2(cc.x - 0.34, pt, 0.68, 0.05), Color("2e3224"))                                 # ring
	var box := PackedVector2Array([Vector2(cc.x - fl * 0.3, pt + 0.05), Vector2(cc.x + fl * 0.24, pt + 0.05), Vector2(cc.x + fl * 0.3, cc.y - 0.05),
		Vector2(cc.x + fl * 0.18, cc.y + 0.12), Vector2(cc.x - fl * 0.28, cc.y + 0.12)])
	_poly(box, olive)
	draw_line(box[3], box[4], Color(1, 1, 1, 0.15), 0.015)
	var cam := Vector2(cc.x - fl * 0.1, cc.y + 0.22)
	draw_rect(Rect2(cam.x - 0.1, cam.y - 0.07, 0.2, 0.14), Color("3a4030"))                        # sensor head
	draw_rect(Rect2(cam.x + fl * 0.04 - 0.03, cam.y - 0.04, 0.06, 0.08), Color("101418"))
	FastDraw.circle(self, Vector2(cam.x + fl * 0.04, cam.y), 0.022, Color(0.3, 0.5, 0.6))
	draw_line(Vector2(cam.x, cam.y - 0.07), Vector2(cam.x, cc.y + 0.12), Color("2e3224"), 0.03)
	_g_frame(cc, aim)
	var L := blen + 0.3
	_gline(Vector2(0.0, 0.0), Vector2(L, 0.0), Color("2e3224"), 0.045)
	_grect(Rect2(L - 0.05, -0.03, 0.07, 0.06), Color("1e1e1a"))
	_grect(Rect2(-0.08, -0.06, 0.18, 0.12), Color("3a4030"))                                       # mantlet
	FastDraw.circle(self, cc, 0.04, Color("2e3224"))
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.16, 0)), 0.14, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.06, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.35)

## a light machine gun on a post: receiver with a curved top magazine, a carry handle, a wooden stock and a folded
## bipod under the barrel
func _draw_lmg(cc: Vector2, aim: float, blen: float, base_y: float, firing: bool) -> void:
	var L := blen + 0.05
	draw_line(Vector2(cc.x, base_y + 0.04), cc, GUNMETAL, 0.06)
	draw_line(Vector2(cc.x - 0.1, base_y + 0.04), Vector2(cc.x + 0.1, base_y + 0.04), GUNMETAL, 0.05)
	_g_frame(cc, aim)
	_gline(Vector2(0.1, 0.0), Vector2(L, 0.0), Color("1e1f20"), 0.024)                               # barrel
	_gline(Vector2(L - 0.05, 0.0), Vector2(L + 0.01, 0.0), Color("141516"), 0.036)
	_gline(Vector2(L * 0.55, -0.01), Vector2(L * 0.42, -0.12), Color("2a2c2e"), 0.012)              # folded bipod
	_gline(Vector2(L * 0.58, -0.01), Vector2(L * 0.48, -0.12), Color("2a2c2e"), 0.012)
	_grect(Rect2(-0.12, -0.04, 0.24, 0.075), GUNMETAL)                                              # receiver
	_poly(PackedVector2Array([_gp(Vector2(-0.02, 0.035)), _gp(Vector2(0.06, 0.035)), _gp(Vector2(0.09, 0.15)), _gp(Vector2(0.03, 0.17))]), Color("2a2c2e"))   # curved top magazine
	_gline(Vector2(-0.08, 0.06), Vector2(-0.02, 0.06), Color("3a3d40"), 0.012)                     # carry handle
	_gline(Vector2(-0.12, -0.005), Vector2(-0.32, -0.04), Color("5a3a22"), 0.05)                   # wooden stock
	_gline(Vector2(-0.06, -0.04), Vector2(-0.08, -0.1), Color("5a3a22"), 0.025)                    # grip
	FastDraw.circle(self, cc, 0.03, GUN_GREY)
	if _new_shot(Rect2(cc, Vector2.ONE)):
		_fx_burst(_gp(Vector2(L + 0.04, 0.0)), _gp(Vector2(L + 1.0, 0.0)) - _gp(Vector2(L, 0.0)), 0.14)
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.07, 0.0)), 0.07, Color(1, .85, .4, .9))

## a low tripod under the heavy machine gun: three splayed legs with pad feet and a pintle head
func _draw_tripod(cc: Vector2, base_y: float) -> void:
	var head := cc - Vector2(0, 0.06)
	var legs := PackedVector2Array([head, Vector2(cc.x - 0.32, base_y + 0.04), head, Vector2(cc.x + 0.28, base_y + 0.04), head, Vector2(cc.x + 0.04, base_y + 0.04)])
	_ml(legs, GUNMETAL, 0.035)
	var feet := PackedVector2Array([Vector2(cc.x - 0.36, base_y + 0.04), Vector2(cc.x - 0.28, base_y + 0.04), Vector2(cc.x + 0.24, base_y + 0.04), Vector2(cc.x + 0.32, base_y + 0.04)])
	_ml(feet, Color("1e1f20"), 0.03)
	draw_line(Vector2(cc.x - 0.2, base_y + 0.2), Vector2(cc.x + 0.17, base_y + 0.2), Color("3a3d40"), 0.02)   # traverse bar
	FastDraw.circle(self, head, 0.04, GUN_GREY)

## rocket pods on a pylon: a cylinder with end rings; 4 shots: four short tubes bundled; 8 shots: an open front showing
## the rocket noses; 16 shots: a long pod with an ogive nose fairing
func _draw_rocket_pod(r: Rect2, cc: Vector2, aim: float, firing: bool, id: String) -> void:
	var pt := r.position.y   # no plinth: the mount stands on the deck
	draw_line(Vector2(cc.x, pt), cc, Color("3a3e41"), 0.08)                                        # pylon
	draw_rect(Rect2(cc.x - 0.15, pt, 0.3, 0.05), Color("2a2c2e"))
	_g_frame(cc, aim)
	var n := 4 if id.ends_with("_4") else (8 if id.ends_with("_8") else 16)
	var R := 0.12 if n == 4 else (0.2 if n == 8 else 0.26)
	var L := maxf(0.5, r.size.x * 0.4)
	var col := Color("5a6a3a") if n != 16 else Color("6a6e70")
	if n == 4:
		for k in 4:
			var oy := (k - 1.5) * 0.06
			_gline(Vector2(-L * 0.4, oy), Vector2(L * 0.6, oy), col.darkened(0.1 * (k % 2)), 0.055)  # tube bundle
			FastDraw.circle(self, _gp(Vector2(L * 0.6, oy)), 0.026, Color("141414"))
		_gline(Vector2(-L * 0.1, -R - 0.02), Vector2(-L * 0.1, R + 0.02), Color("2a2c2e"), 0.04)     # band clamps
		_gline(Vector2(L * 0.35, -R - 0.02), Vector2(L * 0.35, R + 0.02), Color("2a2c2e"), 0.04)
	else:
		_grect(Rect2(-L * 0.45, -R, L, 2.0 * R), col)
		_grect(Rect2(-L * 0.45, R * 0.4, L, R * 0.3), Color(1, 1, 1, 0.12))
		for f: float in [-0.35, 0.0, 0.35]:
			_gline(Vector2(L * f, -R), Vector2(L * f, R), col.darkened(0.25), 0.02)               # bands
		FastDraw.circle(self, _gp(Vector2(-L * 0.45, 0)), R, col.darkened(0.2))                           # rear cap
		if n == 8:
			_grect(Rect2(L * 0.55, -R, 0.04, 2.0 * R), Color("1a1a1a"))                           # open front
			for k in 3:
				var oy := (k - 1.0) * R * 0.6
				_poly(PackedVector2Array([_gp(Vector2(L * 0.59, oy - 0.04)), _gp(Vector2(L * 0.59, oy + 0.04)), _gp(Vector2(L * 0.67, oy))]), Color("c8c0a0"))   # rocket noses
		else:
			var nose := PackedVector2Array()
			for k in 9:
				var a := -PI * 0.5 + PI * k / 8.0
				nose.append(_gp(Vector2(L * 0.55 + cos(a) * R * 1.6, sin(a) * R)))
			_poly(nose, Color("8a8e90"))                                           # ogive fairing
	if firing:
		FastDraw.circle(self, _gp(Vector2(-L * 0.5, 0)), 0.2, Color(1.0, 0.8, 0.4, 0.6))                    # back-blast
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L * 0.7, 0)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.6)

## a guided missile launcher: a turntable with a small tracking radar, a launcher beam and three missiles on their
## rails (one behind), each with a pointed nose, mid-body and tail fins
func _draw_sam(r: Rect2, cc: Vector2, aim: float, firing: bool) -> void:
	var pt := r.position.y   # no plinth: the mount stands on the deck
	var olive := Color("566040")
	draw_rect(Rect2(cc.x - 0.4, pt, 0.8, 0.06), Color("2e3224"))                                   # turntable
	_poly(PackedVector2Array([Vector2(cc.x - 0.22, pt + 0.06), Vector2(cc.x + 0.22, pt + 0.06), Vector2(cc.x + 0.1, cc.y - 0.04), Vector2(cc.x - 0.1, cc.y - 0.04)]), olive)
	var rad := Vector2(cc.x - 0.32, pt + 0.4)
	draw_line(Vector2(rad.x, pt + 0.06), rad, Color("2e3224"), 0.03)                                # radar mast
	FastDraw.arc(self, rad + Vector2(0, -0.04), 0.12, 0.3, PI - 0.3, 10, Color("8a9094"), 0.035)             # radar dish
	_g_frame(cc, aim)
	var L := maxf(0.9, r.size.x * 0.5)
	_grect(Rect2(-L * 0.35, -0.04, L * 0.9, 0.05), Color("3a4030"))                                  # launcher beam
	for k in 3:
		var oy := 0.06 + k * 0.1
		var dim := 0.7 if k == 1 else 1.0
		var body := Color("dcd8cc") * Color(dim, dim, dim)
		_gline(Vector2(-L * 0.4, oy), Vector2(L * 0.55, oy), body, 0.06)                              # missile body
		_poly(PackedVector2Array([_gp(Vector2(L * 0.55, oy - 0.03)), _gp(Vector2(L * 0.55, oy + 0.03)), _gp(Vector2(L * 0.7, oy))]), body)   # nose
		_poly(PackedVector2Array([_gp(Vector2(L * 0.05, oy)), _gp(Vector2(L * 0.25, oy)), _gp(Vector2(L * 0.12, oy + 0.07))]), body.darkened(0.15))   # mid fins
		_poly(PackedVector2Array([_gp(Vector2(-L * 0.4, oy)), _gp(Vector2(-L * 0.25, oy)), _gp(Vector2(-L * 0.4, oy + 0.08))]), body.darkened(0.15))   # tail fins
		_gline(Vector2(L * 0.3, oy - 0.03), Vector2(L * 0.36, oy - 0.03), Color("c8281e"), 0.06)   # band
	FastDraw.circle(self, cc, 0.05, Color("2e3224"))
	if firing:
		FastDraw.circle(self, _gp(Vector2(-L * 0.45, 0.16)), 0.25, Color(1.0, 0.8, 0.4, 0.6))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L * 0.7, 0.16)), _gp(Vector2(L + 1.0, 0)) - _gp(Vector2(L, 0)), 0.8)

## a pintle-mounted machine gun: pedestal post and cradle, receiver with top cover and sight, barrel with gas tube,
## front sight and flash hider, spade grips at the back, a green ammo can feeding a brass belt, a brass-catcher bag
func _draw_pintle_mg(p: Dictionary, cc: Vector2, aim: float, blen: float, base_y: float, firing: bool, post := true) -> void:
	var L := blen + 0.05
	# pedestal: post from the part's floor up to the cradle (not aimed)
	if post:
		draw_line(Vector2(cc.x, base_y + 0.04), cc, GUNMETAL, 0.06)
		draw_line(Vector2(cc.x - 0.1, base_y + 0.04), Vector2(cc.x + 0.1, base_y + 0.04), GUNMETAL, 0.05)
	_g_frame(cc, aim)
	_grect(Rect2(-0.07, -0.16, 0.08, 0.12), Color("1c1c1e"))                        # brass-catcher bag
	FastDraw.circle(self, _gp(Vector2(-0.03, -0.16)), 0.04, Color("1c1c1e"))
	_grect(Rect2(0.0, -0.17, 0.13, 0.12), AMMO_GREEN)                                # ammo can
	_grect(Rect2(0.0, -0.065, 0.13, 0.015), AMMO_GREEN.lightened(0.15))              # lid
	_gline(Vector2(0.04, -0.12), Vector2(0.09, -0.12), AMMO_GREEN.darkened(0.3), 0.012)   # handle
	for k in 4:                                                                          # belt into the receiver
		FastDraw.circle(self, _gp(Vector2(0.03 + k * 0.02, -0.04 + k * 0.012)), 0.011, BRASS_RND)
	_gline(Vector2(0.12, -0.03), Vector2(L * 0.78, -0.03), GUNMETAL, 0.018)         # gas tube
	_gline(Vector2(0.12, 0.0), Vector2(L, 0.0), Color("1e1f20"), 0.028)             # barrel
	_gline(Vector2(L - 0.06, 0.0), Vector2(L + 0.01, 0.0), Color("141516"), 0.042)  # flash hider
	_gline(Vector2(L - 0.1, 0.0), Vector2(L - 0.1, 0.04), Color("1e1f20"), 0.014)   # front sight
	_grect(Rect2(-0.15, -0.045, 0.27, 0.09), GUNMETAL)                               # receiver
	_grect(Rect2(-0.13, 0.03, 0.22, 0.02), GUN_GREY)                                 # top cover
	_grect(Rect2(0.0, 0.045, 0.06, 0.035), Color("3a3d40"))                          # sight block
	_gline(Vector2(-0.19, -0.05), Vector2(-0.19, 0.05), GUNMETAL, 0.02)             # spade grips
	_gline(Vector2(-0.19, 0.04), Vector2(-0.24, 0.04), GUNMETAL, 0.024)
	_gline(Vector2(-0.19, -0.04), Vector2(-0.24, -0.04), GUNMETAL, 0.024)
	FastDraw.circle(self, cc, 0.035, GUN_GREY)                                                  # cradle pivot
	if _new_shot(Rect2(cc, Vector2.ONE)):
		_fx_burst(_gp(Vector2(L + 0.04, 0.0)), _gp(Vector2(L + 1.0, 0.0)) - _gp(Vector2(L, 0.0)), 0.18)
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.08, 0.0)), 0.09, Color(1, .85, .4, .9))

## a tube roll cage over an open seat (rig-local seat rectangle `r`, y up, facing +x): rear hoop, roof bar, an
## A-pillar sloping down to the front, a door bar, a rear brace and corner gussets, with a fire extinguisher clamped
## to the hoop. Drawn over the driver, as the near-side tubes are.
func _draw_cage(r: Rect2) -> void:
	var base := r.position.y
	var H := 1.0
	var xr := r.position.x - 0.06
	var xf := r.end.x + 0.08
	var xa := r.end.x + 0.42
	var door_y := base + 0.32
	var door_x := xf + (xa - xf) * ((H - 0.32) / H)
	var tubes := PackedVector2Array([
		Vector2(xr, base), Vector2(xr, base + H),                          # rear hoop
		Vector2(xr, base + H), Vector2(xf, base + H),                      # roof
		Vector2(xf, base + H), Vector2(xa, base + 0.02),                   # A-pillar
		Vector2(xr, door_y), Vector2(door_x, door_y),                      # door bar
		Vector2(xr, base + H * 0.85), Vector2(xr - 0.38, base + 0.02),     # rear brace
		Vector2(xr, base + H - 0.14), Vector2(xr + 0.14, base + H),        # gussets
		Vector2(xf - 0.12, base + H), Vector2(xf + (xa - xf) * 0.13, base + H - 0.13),
	])
	_ml(tubes, Color("1d1e20"), 0.042)
	var shine := PackedVector2Array()
	for k in range(0, tubes.size(), 2):
		var nrm := (tubes[k + 1] - tubes[k]).orthogonal().normalized() * 0.012
		if nrm.y < 0.0:
			nrm = -nrm
		shine.append_array([tubes[k] + nrm, tubes[k + 1] + nrm])
	_ml(shine, Color(1, 1, 1, 0.16), 0.01)
	# fire extinguisher clamped to the rear hoop
	var ex := Rect2(xr - 0.085, base + 0.36, 0.06, 0.2)
	draw_rect(ex, Color("c8281e"))
	draw_rect(Rect2(ex.position.x, ex.position.y + 0.07, ex.size.x, 0.045), Color("e8e2d6"))
	draw_rect(Rect2(ex.position.x + 0.015, ex.end.y, 0.03, 0.035), Color("1a1a1a"))
	_ml(PackedVector2Array([Vector2(ex.position.x - 0.005, ex.position.y + 0.04), Vector2(xr + 0.02, ex.position.y + 0.04), Vector2(ex.position.x - 0.005, ex.end.y - 0.04), Vector2(xr + 0.02, ex.end.y - 0.04)]), Color("8a8f93"), 0.012)

## an armoured box launcher on a sprung mount arm: olive armour box with a bevelled front and lighter top, a dark front
## face with the launch tubes (more rows on bigger pods), panel seams and bolts, a launch puff when it fires
func _draw_launcher(r: Rect2, cc: Vector2, aim: float, firing: bool) -> void:
	var rows := clampi(int(round(r.size.y / PG)) * 2, 2, 6)
	var hh := 0.06 * rows + 0.04                     # half the box height
	var L := maxf(0.4, r.size.x * 0.55)              # box length ahead of the pivot
	var back := -maxf(0.18, r.size.x * 0.3)
	var olive := Color("5e6a3d")
	# mount arm with a small damper from the plinth up to the pivot (not aimed)
	var foot := Vector2(cc.x - 0.05, r.position.y)
	draw_line(foot, cc, Color("4a5232"), 0.08)
	draw_line(foot + Vector2(0.09, 0), cc + Vector2(0.06, -0.06), Color("2a2c2e"), 0.03)
	var coil := PackedVector2Array()
	for k in 7:
		var q := (foot + Vector2(0.09, 0)).lerp(cc + Vector2(0.06, -0.06), 0.2 + k * 0.1)
		coil.append_array([q - Vector2(0.025, 0), q + Vector2(0.025, 0)])
	_ml(coil, Color("2a2c2e"), 0.012)
	_g_frame(cc + Vector2(0, hh * 0.6), aim)
	_poly(PackedVector2Array([_gp(Vector2(back, -hh)), _gp(Vector2(L, -hh)), _gp(Vector2(L, hh * 0.55)), _gp(Vector2(L - 0.12, hh)), _gp(Vector2(back, hh))]), olive)
	_grect(Rect2(back, hh - 0.03, L - 0.12 - back, 0.03), olive.lightened(0.18))          # lit top
	_grect(Rect2(back, -hh, L - back, 0.03), olive.darkened(0.3))                           # shaded underside
	_gline(Vector2(back + (L - back) * 0.45, -hh + 0.02), Vector2(back + (L - back) * 0.45, hh - 0.02), olive.darkened(0.35), 0.012)
	var bolts := PackedVector2Array()
	for k in 3:
		var bx := back + 0.05 + k * (L - back - 0.1) / 2.0
		bolts.append_array([_gp(Vector2(bx - 0.012, -hh + 0.05)), _gp(Vector2(bx + 0.012, -hh + 0.05))])
	_ml(bolts, olive.darkened(0.5), 0.024)
	_grect(Rect2(L - 0.03, -hh + 0.01, 0.04, hh * 1.5), Color("2a2e22"))                   # front face
	for k in rows:
		var ty := -hh + (k + 0.5) * (hh * 1.5) / rows + 0.01
		FastDraw.circle(self, _gp(Vector2(L + 0.005, ty)), 0.028, Color("8a8f7a"))
		FastDraw.circle(self, _gp(Vector2(L + 0.005, ty)), 0.02, Color("15170f"))
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.12, 0.0)), 0.12, Color(1, .8, .45, .85))
		FastDraw.circle(self, _gp(Vector2(back - 0.12, 0.0)), 0.1, Color(0.8, 0.78, 0.72, 0.5))   # back blast
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.05, 0.0)), _gp(Vector2(L + 1.0, 0.0)) - _gp(Vector2(L, 0.0)), 1.0)
		_fx_burst(_gp(Vector2(back - 0.05, 0.0)), _gp(Vector2(back - 1.0, 0.0)) - _gp(Vector2(back, 0.0)), 0.55)

## one side plate of the autocannon's U-yoke, upright from the pedestal top to round over the trunnion at `cc`
func _draw_yoke_plate(cc: Vector2, plinth_top: float, c: Color) -> void:
	var low := plinth_top + (cc.y - plinth_top) * 0.45
	var pts := PackedVector2Array([Vector2(cc.x - 0.1, low), Vector2(cc.x + 0.1, low), Vector2(cc.x + 0.09, cc.y)])
	for k in 9:
		pts.append(cc + Vector2.from_angle(k * PI / 8) * 0.09)
	pts.append(Vector2(cc.x - 0.09, cc.y))
	_poly(pts, c)

## a railgun on a pedestal: stepped base and column with a trunnion yoke; a breech wrapped in red electromagnet coil
## bands with a heavy bundle of power cables sagging down to the plinth; the barrel as two parallel rails held by
## spacer clamps; a layered composite muzzle cap. Firing throws a plasma blast at the muzzle and arcs along the rails.
func _draw_railgun(r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var plinth_top := r.position.y   # no plinth: the mount stands on the deck
	var L := blen + 0.3
	var back := -minf(0.6, r.size.x * 0.18)
	# pedestal (traverses, doesn't elevate)
	draw_rect(Rect2(cc.x - 0.32, plinth_top, 0.64, 0.06), Color("3a3e41"))
	_poly(PackedVector2Array([Vector2(cc.x - 0.22, plinth_top + 0.06), Vector2(cc.x + 0.22, plinth_top + 0.06), Vector2(cc.x + 0.1, cc.y - 0.05), Vector2(cc.x - 0.1, cc.y - 0.05)]), Color("5a5f63"))
	draw_rect(Rect2(cc.x - 0.12, cc.y - 0.08, 0.24, 0.08), Color("4a4e52"))                         # yoke
	_g_frame(cc, aim)
	# cable bundle from the breech rear down to the plinth behind the pedestal (fixed end), drawn first
	var cab0 := _gp(Vector2(back + 0.02, -0.02))
	var cab_end := Vector2(cc.x + (back - 0.35) * _g_fl * signf(cos(aim)), plinth_top + 0.03)
	for k in 4:
		var mid := (cab0 + cab_end) * 0.5 + Vector2(0, -0.12 - k * 0.03)
		var pts := PackedVector2Array()
		for q in 9:
			var f := q / 8.0
			pts.append((cab0 + Vector2(0, -k * 0.025)).lerp(mid, f).lerp(mid.lerp(cab_end + Vector2(k * 0.04, 0), f), f))
		FastDraw.polyline(self, pts, Color("141414") if k % 2 == 0 else Color("2a1a14"), 0.03)
	# rails: two parallel bars with a dark bore between, spacer clamps along them
	_grect(Rect2(0.05, -0.05, L - 0.05, 0.1), Color("1a1c1e"))                                       # bore gap
	_gline(Vector2(0.05, 0.035), Vector2(L, 0.035), Color("4a5058"), 0.035)                          # upper rail
	_gline(Vector2(0.05, -0.035), Vector2(L, -0.035), Color("4a5058"), 0.035)                        # lower rail
	_gline(Vector2(0.05, 0.05), Vector2(L, 0.05), Color(1, 1, 1, 0.12), 0.008)
	var clamps := PackedVector2Array()
	var cx := 0.25
	while cx < L - 0.1:
		clamps.append_array([_gp(Vector2(cx, -0.065)), _gp(Vector2(cx, 0.065))])
		cx += 0.26
	_ml(clamps, Color("6a7074"), 0.04)
	# muzzle cap: layered composite discs
	for k in 4:
		var mx := L - 0.02 + k * 0.035
		_grect(Rect2(mx, -0.085 + k * 0.006, 0.03, 0.17 - k * 0.012), Color("c89a5a") if k % 2 == 0 else Color("b8662e"))
	# breech: housing with red coil bands and a rear cap
	_grect(Rect2(back, -0.11, 0.2 - back, 0.22), Color("5a5f63"))
	var coils := PackedVector2Array()
	var kx := back + 0.06
	while kx < 0.16:
		coils.append_array([_gp(Vector2(kx, -0.115)), _gp(Vector2(kx, 0.115))])
		kx += 0.075
	_ml(coils, Color("b8281e"), 0.045)
	_grect(Rect2(back - 0.05, -0.13, 0.05, 0.26), Color("3a3e41"))                                  # rear cap
	_grect(Rect2(back, 0.07, 0.2 - back, 0.03), Color(1, 1, 1, 0.1))
	FastDraw.circle(self, cc, 0.05, Color("2e3134"))                                                           # trunnion
	FastDraw.circle(self, cc, 0.025, Color("8a8f93"))
	if firing:
		# arcs crackling along the rails and a hot flash at the muzzle
		var arc := PackedVector2Array()
		var ax := 0.1
		var up := true
		while ax < L:
			arc.append(_gp(Vector2(ax, 0.03 if up else -0.03)))
			ax += 0.08 + _rand() * 0.05
			up = not up
		FastDraw.polyline(self, arc, Color(0.7, 0.9, 1.0, 0.85), 0.012)
		FastDraw.circle(self, _gp(Vector2(L + 0.25, 0.0)), 0.28, Color(1.0, 0.75, 0.85, 0.6))
		FastDraw.circle(self, _gp(Vector2(L + 0.2, 0.0)), 0.14, Color(1, 1, 0.95, 0.95))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.1, 0.0)), _gp(Vector2(L + 1.0, 0.0)) - _gp(Vector2(L, 0.0)), 1.5)

## a rotary cannon: drum magazine on the mount with a brass link chute up to the breech; housing with drive motor;
## a cluster of barrels that spins up while firing, with clamp rings and a muzzle ring
func _draw_rotary(p: Dictionary, r: Rect2, cc: Vector2, aim: float, blen: float, firing: bool) -> void:
	var key := Vector2i(int(p.get("x", 0)), int(p.get("y", 0)))
	var st: Array = _gun_spin.get(key, [0.0, t, 0.0])   # phase, last time, spin rate
	var dt: float = clampf(t - st[1], 0.0, 0.1)
	st[2] = lerpf(st[2], 40.0 if firing else 0.0, clampf(dt * 3.0, 0.0, 1.0))
	st[0] += st[2] * dt
	st[1] = t
	_gun_spin[key] = st
	var L := blen + 0.15
	# drum magazine (on the mount, not aimed): rim, face, radial ribs and a hub
	var dc := Vector2(r.position.x + r.size.x * 0.22, r.position.y + r.size.y * 0.42)
	var dr := r.size.y * 0.42
	FastDraw.circle(self, dc, dr, Color("4a4f53"))
	FastDraw.circle(self, dc, dr * 0.86, Color("5c6266"))
	var ribs := PackedVector2Array()
	for k in 8:
		var dv := Vector2.from_angle(k * TAU / 8)
		ribs.append_array([dc + dv * dr * 0.25, dc + dv * dr * 0.82])
	_ml(ribs, Color("464b4f"), 0.012)
	FastDraw.circle(self, dc, dr * 0.22, Color("3a3e41"))
	# centre mount (traverses, doesn't elevate): base ring on the plinth, pedestal column, rear yoke plate
	var plinth_top := r.position.y   # no plinth: the mount stands on the deck
	draw_rect(Rect2(cc.x - 0.17, plinth_top, 0.34, 0.05), Color("3a3e41"))          # traverse base ring
	draw_rect(Rect2(cc.x - 0.17, plinth_top + 0.04, 0.34, 0.012), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(cc.x - 0.06, plinth_top + 0.05, 0.12, cc.y - plinth_top - 0.05), Color("464b4f"))   # pedestal
	draw_rect(Rect2(cc.x - 0.06, plinth_top + 0.05, 0.03, cc.y - plinth_top - 0.05), Color(1, 1, 1, 0.08))
	_draw_yoke_plate(cc, plinth_top, Color("3f4448"))                                  # far side of the yoke
	_g_frame(cc, aim)
	# link chute: a curve of brass rounds from the drum top to the breech
	var a0 := dc + Vector2(0, dr * 0.9)
	var a2 := _gp(Vector2(-0.12, -0.05))
	var a1 := Vector2((a0.x + a2.x) * 0.5 - 0.05, maxf(a0.y, a2.y) + 0.12)
	var chute := PackedVector2Array()
	for k in 9:
		var f := k / 8.0
		chute.append(a0.lerp(a1, f).lerp(a1.lerp(a2, f), f))
	FastDraw.polyline(self, chute, Color("3a3d40"), 0.07)
	var rounds := PackedVector2Array()
	for k in range(1, 8):
		var q := chute[k]
		var tg := (chute[k + 1] - chute[k - 1]).normalized()
		var nr := Vector2(-tg.y, tg.x)
		rounds.append_array([q - nr * 0.03, q + nr * 0.03])
	_ml(rounds, BRASS_RND, 0.018)
	# barrels: the far ones first, so the cluster reads as round
	var n := 6
	var rc := 0.045
	var order := []
	for k in n:
		var ph: float = st[0] + k * TAU / n
		order.append([cos(ph), sin(ph) * rc])
	order.sort_custom(func(u, v): return u[0] < v[0])
	for b in order:
		var shade: float = 0.55 + 0.45 * (b[0] * 0.5 + 0.5)
		_gline(Vector2(0.1, b[1]), Vector2(L, b[1]), Color("26282a").lerp(Color("6a7074"), shade * 0.5), 0.02)
	_grect(Rect2(L * 0.45, -0.07, 0.035, 0.14), GUN_GREY)                            # mid clamp
	_grect(Rect2(L * 0.82, -0.075, 0.04, 0.15), GUN_GREY)                            # front clamp
	_grect(Rect2(L - 0.02, -0.07, 0.035, 0.14), Color("3a3e41"))                     # muzzle ring
	_grect(Rect2(-0.2, -0.085, 0.31, 0.17), GUN_GREY)                                # housing
	_grect(Rect2(-0.2, 0.05, 0.31, 0.035), GUN_GREY.lightened(0.12))
	_grect(Rect2(-0.15, 0.085, 0.12, 0.05), Color("3a3e41"))                         # drive motor
	_draw_yoke_plate(cc, plinth_top, Color("52585c"))                                  # near side of the yoke
	FastDraw.circle(self, cc, 0.055, Color("2e3134"))                                            # trunnion bolt
	FastDraw.circle(self, cc, 0.03, Color("6a7074"))
	if firing:
		FastDraw.circle(self, _gp(Vector2(L + 0.09, 0.0)), 0.11, Color(1, .85, .4, .9))
	if _new_shot(r):
		_fx_burst(_gp(Vector2(L + 0.05, 0.0)), _gp(Vector2(L + 1.0, 0.0)) - _gp(Vector2(L, 0.0)), 0.25)

## the driver is 0.96 m tall (collision box 0.30 x 0.96 m in the sim, P_HW / P_HH), so a seated driver fits a 0.5 m
## seat cell. The figure is laid out at 1.56 m (feet at y -0.78, centre at 0) and drawn scaled by this.
## Look: an original wasteland driver - worn leather jacket, dusty red scarf, bandolier, belt and pouch, cargo trousers
## with a knee pad, heavy boots, gloves, dark hair and stubble, brass goggles pushed up, a scrap jetpack canister.
const DRIVER_SCALE := 0.92   # the driver drawn 1.44 m tall on foot (the sim's P_HH 0.72)
const LEATHER := Color("3b2e26")
const LEATHER_LIT := Color("54423a")
const SCARF := Color("8a3a2a")
const STRAP := Color("6b5238")
const BRASS := Color("b08a3a")
const TROUSERS := Color("4a4034")
const BOOTS := Color("2b1d14")
const GLOVES := Color("1e1712")
const SKIN := Color("b8875f")
const HAIR := Color("2a1f18")
const LENS := Color("3f8f8a")

var _facing := 1.0             # the driver on foot faces the way they last moved
var _fig_xf := Transform2D()   # figure units -> the current canvas
var _fig_ink := false          # outline pass: draw each main shape grown and in ink; details are skipped

var _fig_tint := Color.WHITE   # a passenger is drawn with another tint (and a hat)
func _fig_rect(r: Rect2, c: Color, small := false) -> void:
	if _fig_ink:
		if small:
			return
		r = r.grow(0.035)
		c = Color(INK, _fig_tint.a)
	else:
		c = c * _fig_tint
	var x := _fig_xf
	_poly(PackedVector2Array([x * r.position, x * Vector2(r.end.x, r.position.y), x * r.end, x * Vector2(r.position.x, r.end.y)]), c)

func _fig_poly(pts: PackedVector2Array, c: Color) -> void:
	var out := PackedVector2Array()
	var mid := Vector2.ZERO
	for q in pts:
		mid += q
	mid /= pts.size()
	for q in pts:
		out.append(_fig_xf * (q + (q - mid).normalized() * 0.035 if _fig_ink else q))
	_poly(out, Color(INK, _fig_tint.a) if _fig_ink else c * _fig_tint)

func _fig_circle(at: Vector2, rad: float, c: Color, small := false) -> void:
	if _fig_ink and small:
		return
	FastDraw.circle(self, _fig_xf * at, (rad + (0.035 if _fig_ink else 0.0)) * _fig_xf.get_scale().y, Color(INK, _fig_tint.a) if _fig_ink else c * _fig_tint)

func _fig_line(a: Vector2, b: Vector2, c: Color, w: float, small := false) -> void:
	if _fig_ink and small:
		return
	draw_line(_fig_xf * a, _fig_xf * b, Color(INK, _fig_tint.a) if _fig_ink else c * _fig_tint, (w + (0.07 if _fig_ink else 0.0)) * _fig_xf.get_scale().y)

## jacket, bandolier, belt, scarf and head, with the waist at `waist` and the neck at `neck` (figure units)
func _fig_upper(waist: float, neck: float, arm_to: Vector2) -> void:
	_fig_line(Vector2(-0.14, neck - 0.06), Vector2(-0.24, waist + 0.08), LEATHER.darkened(0.35), 0.12)   # back arm
	_fig_poly(PackedVector2Array([Vector2(-0.24, waist), Vector2(0.22, waist), Vector2(0.25, neck), Vector2(-0.25, neck)]), LEATHER)
	_fig_rect(Rect2(-0.2, waist + 0.2, 0.08, neck - waist - 0.26), Color(1, 1, 1, 0.07), true)        # worn patch
	_fig_line(Vector2(0.05, waist), Vector2(0.07, neck - 0.03), Color("1c1510"), 0.018, true)          # zip
	_fig_line(Vector2(-0.22, neck - 0.03), Vector2(0.2, waist + 0.06), STRAP, 0.07, true)              # bandolier
	for k in 4:
		_fig_circle(Vector2(-0.22, neck - 0.03).lerp(Vector2(0.2, waist + 0.06), 0.15 + k * 0.22), 0.022, BRASS, true)
	_fig_rect(Rect2(-0.25, waist - 0.03, 0.5, 0.07), Color("2a211b"))                                  # belt
	_fig_rect(Rect2(0.02, waist - 0.02, 0.07, 0.05), BRASS, true)                                      # buckle
	_fig_rect(Rect2(0.15, waist - 0.13, 0.1, 0.12), Color("4f4030"), true)                             # pouch
	_fig_line(Vector2(0.12, neck - 0.07), arm_to, LEATHER_LIT, 0.13)                                    # front arm
	_fig_circle(arm_to, 0.065, GLOVES)
	_fig_rect(Rect2(-0.16, neck - 0.05, 0.32, 0.1), SCARF)                                             # scarf
	_fig_line(Vector2(-0.14, neck), Vector2(-0.36, neck - 0.12 + sin(t * 3.0) * 0.02), SCARF.darkened(0.1), 0.06)
	var h := Vector2(0.02, neck + 0.2)
	_fig_rect(Rect2(-0.06, neck, 0.12, 0.06), SKIN)                                                    # neck
	_fig_circle(h + Vector2(-0.04, 0.05), 0.17, HAIR)                                                  # hair, back and top
	_fig_circle(h + Vector2(0.04, -0.01), 0.16, SKIN)                                                  # face
	_fig_circle(h + Vector2(0.06, -0.09), 0.09, Color(0.2, 0.13, 0.09, 0.35), true)                    # stubble
	_fig_line(h + Vector2(0.06, 0.05), h + Vector2(0.16, 0.04), HAIR, 0.025, true)                     # brow
	_fig_circle(h + Vector2(0.12, 0.01), 0.022, Color("1a120c"), true)                                 # eye
	_fig_line(h + Vector2(-0.16, 0.1), h + Vector2(0.17, 0.12), Color("3a2a1c"), 0.04, true)           # goggle strap
	_fig_circle(h + Vector2(0.12, 0.12), 0.055, BRASS, true)                                           # goggles, pushed up
	_fig_circle(h + Vector2(0.12, 0.12), 0.034, LENS, true)

func _fig_standing(ps: Dictionary) -> void:
	var sw := 0.0
	if ps.get("grounded", false):
		sw = sin(t * 11.0) * 0.07 * clampf(absf(ps.vel.x) / 5.0, 0.0, 1.0)
	_fig_rect(Rect2(-0.4, -0.24, 0.14, 0.44), Color("5a5f63"))                                         # jetpack canister
	_fig_rect(Rect2(-0.4, -0.02, 0.14, 0.04), Color("3a3e41"), true)
	_fig_rect(Rect2(-0.17 + sw, -0.6, 0.14, 0.32), TROUSERS.darkened(0.25))                            # back leg
	_fig_rect(Rect2(-0.2 + sw, -0.78, 0.2, 0.18), BOOTS.darkened(0.2))
	_fig_rect(Rect2(0.03 - sw, -0.6, 0.14, 0.32), TROUSERS)                                            # front leg
	_fig_rect(Rect2(0.1 - sw, -0.5, 0.08, 0.1), Color("6a5a48"), true)                                 # knee pad
	_fig_rect(Rect2(0.0 - sw, -0.78, 0.22, 0.18), BOOTS)
	_fig_rect(Rect2(0.0 - sw, -0.78, 0.22, 0.03), Color("15100c"), true)                               # sole
	_fig_upper(-0.3, 0.3, Vector2(0.2, -0.12))

func _fig_seated() -> void:
	_fig_rect(Rect2(0.2, -0.26, 0.13, 0.3), TROUSERS)                                                  # shin
	_fig_rect(Rect2(0.18, -0.36, 0.24, 0.12), BOOTS)
	_fig_rect(Rect2(-0.05, -0.08, 0.32, 0.15), TROUSERS)                                               # thigh
	_fig_upper(-0.05, 0.55, Vector2(0.36, 0.22))

var rifle_aim := NAN       # on foot with the rifle out: its angle (world), else NAN
var rifle_flash := false
var player_climb := false  # on a ladder or hauling up the rig's side (main)
var look_at := Vector2.INF # where the driver looks (the mouse), world m; INF: straight ahead
var dying := {}            # the knocked-out driver going down: {pos, face, t} (main.hit_player); drawn until it fades

# ---------------- the driver on foot: a jointed figure, posed per state ----------------
# Figure units (drawn at DRIVER_SCALE): feet at y -0.78, hips at -0.28, neck 0.3 when upright. Limb angles are from
# straight down, positive forward; a knee bends the shin back, an elbow bends the forearm forward.
const THIGH := 0.25
const SHIN := 0.25
const UPPER_ARM := 0.24
const FOREARM := 0.24
const HIP := Vector2(0.0, -0.28)
const TORSO := 0.56
var _anim_t := 0.0
var _ph := 0.0             # gait / stroke / climb phase (radians)
var _air := 0.0            # seconds off the ground
var _land := 0.0           # landing squash left (s)
var _land_k := 0.0         # how hard the last landing was 0..1
var _vy_last := 0.0
var _turn := 1.0           # the body's facing, eased through a turn (-1..1): the figure narrows as it turns
var _head_face := 1.0      # the head turns first ...
var _behind_t := 0.0       # ... and the body follows once the look has stayed behind it a moment
var _fidget := 0.0         # idle: a look round or a stretch now and then
var _swim_k := 0.0         # 0 upright .. 1 laid out flat swimming
var _recoil := 0.0

static func _limb(a: float) -> Vector2:
	return Vector2(sin(a), -cos(a))

## two-bone reach: the elbow (or knee) for a limb from `s` of lengths a, b reaching `to`, bending to the `bend` side
static func _ik(s: Vector2, to: Vector2, a: float, b: float, bend: float) -> Vector2:
	var d: Vector2 = to - s
	var L: float = clampf(d.length(), 0.02, a + b - 0.002)
	var ca: float = clampf((a * a + L * L - b * b) / (2.0 * a * L), -1.0, 1.0)
	return s + d.normalized().rotated(acos(ca) * bend) * a

## the pose for this frame from the sim state: a dictionary of joint angles and offsets
func _driver_pose(ps: Dictionary, dt: float) -> Dictionary:
	var v: Vector2 = ps.get("vel", Vector2.ZERO)
	var grounded: bool = ps.get("grounded", false)
	var swim: bool = ps.get("swimming", false)
	var sp: float = absf(v.x)
	var P := {"root": Vector2.ZERO, "rot": 0.0, "lean": 0.0, "ft": 0.0, "fk": 0.05, "bt": 0.0, "bk": 0.05,
		"fa": 0.08, "fe": 0.15, "ba": -0.06, "be": 0.2, "head": 0.0, "foot_f": 0.0, "foot_b": 0.0}
	# landing: a squash when the feet come down after a drop, deeper the harder it was
	if grounded and _air > 0.25:
		_land_k = clampf(-_vy_last / 9.0, 0.25, 1.0)
		_land = 0.28 * (0.6 + _land_k)
	_air = 0.0 if grounded or swim or player_climb else _air + dt
	_vy_last = v.y
	_land = maxf(0.0, _land - dt)
	_swim_k = move_toward(_swim_k, 1.0 if swim and v.length() > 0.6 else 0.0, dt * 3.0)
	if player_climb:
		# hand over hand: the phase follows the height climbed, arms reach up in turn, knees come up under them
		_ph += v.y * dt * 5.5
		var c: float = sin(_ph)
		P.lean = 0.12
		P.fa = 2.25 + 0.4 * c
		P.fe = 0.5 - 0.4 * c
		P.ba = 2.25 - 0.4 * c
		P.be = 0.5 + 0.4 * c
		P.ft = 0.75 - 0.55 * c
		P.fk = 1.2 - 0.5 * c
		P.bt = 0.75 + 0.55 * c
		P.bk = 1.2 + 0.5 * c
		P.head = 0.35
		P.foot_f = -0.3
		P.foot_b = -0.3
		return P
	if swim:
		var spd: float = v.length()
		_ph -= dt * (2.5 + spd * 1.4)   # the stroke turns this way: reach ahead, pull under, recover over the back
		if _swim_k > 0.05:
			# the crawl: laid out along the stroke, arms windmilling, legs fluttering
			var k := _swim_k
			P.rot = -1.35 * k
			P.root = Vector2(0.0, 0.3 * k)
			P.fa = _ph
			P.fe = 0.25 + 0.35 * maxf(0.0, sin(_ph))
			P.ba = _ph + PI
			P.be = 0.25 + 0.35 * maxf(0.0, sin(_ph + PI))
			P.ft = 0.2 * sin(_ph * 3.0)
			P.bt = -0.2 * sin(_ph * 3.0)
			P.fk = 0.25
			P.bk = 0.25
			P.foot_f = 0.9
			P.foot_b = 0.9
			P.head = 1.0 * k + 0.25 * sin(_ph)   # the head turns up for air
		else:
			# treading water: upright, arms sculling at the surface, legs cycling under
			P.fa = 1.4 + 0.35 * sin(_ph)
			P.fe = 0.4
			P.ba = 1.2 - 0.35 * sin(_ph)
			P.be = 0.4
			P.ft = 0.5 + 0.35 * sin(_ph * 1.3)
			P.fk = 0.9 + 0.3 * cos(_ph * 1.3)
			P.bt = 0.5 - 0.35 * sin(_ph * 1.3)
			P.bk = 0.9 - 0.3 * cos(_ph * 1.3)
			P.head = 0.15
		return P
	if not grounded and _air > 0.08:
		# off the ground: tucked and reaching up on the way up, legs out and arms spread for balance coming down
		var up: float = clampf(v.y / 4.0, -1.0, 1.0)
		# knees tucked hardest going up and over the top; legs reach down for the ground on the way down
		var r := maxf(clampf(up, 0.0, 1.0), (1.0 - absf(up)) * 0.85)
		var f := clampf(-up, 0.0, 1.0)
		P.lean = 0.28 * r - 0.06 * f
		P.ft = 1.05 * r + 0.35 * f
		P.fk = 1.5 * r + 0.25 * f
		P.bt = 0.55 * r - 0.25 * f
		P.bk = 1.3 * r + 0.55 * f
		P.fa = 2.5 * r + 1.7 * f
		P.fe = 0.4 * r + 0.15 * f
		P.ba = 1.9 * r + 2.2 * f
		P.be = 0.3
		P.foot_f = -0.3 * r + 0.2 * f
		P.foot_b = -0.5 * r + 0.3 * f
		P.head = -0.15 * f + 0.15 * r
		return P
	if sp > 0.3:
		# walk to run: the stride and arm swing open up with speed; running, the elbows bend and the body leans in
		var s: float = clampf((sp - 0.3) / 4.5, 0.0, 1.0)
		_ph -= sp * dt / (0.42 + 0.35 * s) * PI   # this way round the knee folds while the foot swings forward
		var A: float = 0.32 + 0.38 * s
		var c: float = sin(_ph)
		P.ft = A * c + 0.08 * s
		P.bt = -A * c + 0.08 * s
		# the swing leg's knee folds as it comes through; the planted one stays near straight
		P.fk = 0.08 + (0.35 + 1.1 * s) * maxf(0.0, sin(_ph - 1.2))
		P.bk = 0.08 + (0.35 + 1.1 * s) * maxf(0.0, sin(_ph - 1.2 + PI))
		P.foot_f = -0.25 * s * maxf(0.0, sin(_ph - 1.6))
		P.foot_b = -0.25 * s * maxf(0.0, sin(_ph - 1.6 + PI))
		P.fa = -A * 0.9 * c + 0.1
		P.ba = A * 0.9 * c + 0.1
		P.fe = 0.2 + 1.2 * s
		P.be = 0.2 + 1.2 * s
		P.lean = 0.06 + 0.22 * s
		P.root = Vector2(0.0, -0.03 * (0.3 + s) * absf(cos(_ph)))   # the bob: lowest as the feet pass
		P.head = -0.12 * s
		_fidget = 0.0
	else:
		# standing: breathing, a slow weight shift, and now and then a look round or a roll of the shoulders
		_fidget += dt
		var b: float = sin(t * 1.9)
		var shift: float = sin(t * 0.45)
		P.lean = 0.02 * b
		P.root = Vector2(0.015 * shift, 0.008 * b)
		P.ft = 0.06 + 0.05 * shift
		P.bt = -0.08 + 0.05 * shift
		P.fk = 0.06
		P.bk = 0.1
		P.fa = 0.1 + 0.03 * b
		P.ba = -0.05 - 0.03 * b
		var fk: float = fmod(_fidget, 7.0)
		if fk > 5.2 and fk < 6.4:   # a stretch: arms up and back
			var e: float = sin((fk - 5.2) / 1.2 * PI)
			P.fa += 2.3 * e
			P.ba += 2.0 * e
			P.fe = 0.15 + 0.7 * e
			P.be = 0.2 + 0.7 * e
			P.lean -= 0.08 * e
			P.head += 0.3 * e
	if _land > 0.0:
		# coming down from a jump: knees give, the hips drop, the body stoops over the knees and the arms come forward
		var k: float = sin(clampf(_land / (0.28 * (0.6 + _land_k)), 0.0, 1.0) * PI * 0.5) * _land_k
		P.root += Vector2(0.0, -0.17 * k)
		P.ft += 0.85 * k
		P.fk += 1.4 * k
		P.bt += 0.55 * k
		P.bk += 1.35 * k
		P.lean += 0.5 * k
		P.fa += 0.8 * k
		P.ba += 0.6 * k
		P.foot_f -= 0.0
	return P

## the knocked-out driver: the knees buckle, the body tips over backwards and lies still, then is dragged away
func _dying_pose(k: float) -> Dictionary:
	var P := {"root": Vector2.ZERO, "rot": 0.0, "lean": 0.0, "ft": 0.0, "fk": 0.05, "bt": 0.0, "bk": 0.05,
		"fa": 0.1, "fe": 0.2, "ba": -0.1, "be": 0.2, "head": 0.0, "foot_f": 0.0, "foot_b": 0.0}
	var buckle := smoothstep(0.0, 0.3, k)
	var fall := smoothstep(0.25, 0.65, k)
	var bounce := sin(clampf((k - 0.65) / 0.15, 0.0, 1.0) * PI) * 0.12
	P.ft = 0.9 * buckle - 1.0 * fall
	P.fk = 1.3 * buckle - 1.1 * fall
	P.bt = 0.6 * buckle - 0.7 * fall
	P.bk = 1.5 * buckle - 1.2 * fall
	P.lean = 0.45 * buckle - 0.5 * fall
	P.fa = 0.6 * buckle + 1.5 * fall
	P.fe = 0.4
	P.ba = 0.2 + 2.2 * fall
	P.be = 0.6
	P.head = -0.35 * buckle + 0.5 * fall
	P.rot = 1.5 * fall - bounce
	P.root = Vector2(-0.35 * fall, -0.12 * buckle - 0.42 * fall + bounce * 0.3)
	return P

# ---------------- the pickaxe on foot ----------------
var pick_on := false          # on foot with the pickaxe out (main)
var pick_phase := -1.0        # the swing, 0..1 (wind-up to 0.45, the blow to 0.62, the strike held after); -1 at rest
var pick_at := Vector2.INF    # what it's swung at (world m)
var debris: Array = []        # chips: {p, v, t0, life, col, s, spin}

const PICK_LEN := 0.72
## a strike's chips: a spray out of the ground back toward the swinger, with a puff of dust (sparks fly faster, no dust)
func pick_debris(at: Vector2, cols: Array, sparks: bool) -> void:
	var back: float = -signf(_facing) if _facing != 0.0 else -1.0
	var n: int = 9 if sparks else 12
	for k in n:
		var v := Vector2(back * randf_range(0.4, 2.6) + randf_range(-0.8, 0.8), randf_range(1.6, 4.2))
		if sparks:
			v *= 1.5
		debris.append({"p": at, "v": v, "t0": t, "life": randf_range(0.35, 0.6) if sparks else randf_range(0.55, 1.0),
			"col": cols[randi() % cols.size()], "s": randf_range(0.025, 0.05) if sparks else randf_range(0.045, 0.1),
			"spin": randf_range(-12.0, 12.0), "spark": sparks})
	if not sparks:
		for k in 3:
			debris.append({"p": at + Vector2(randf_range(-0.1, 0.1), 0.05), "v": Vector2(back * randf_range(0.1, 0.5), randf_range(0.2, 0.6)), "t0": t,
				"life": randf_range(0.6, 0.9), "col": Color(cols[0]).lerp(Color("c8b8a0"), 0.5), "s": 0.08, "spin": 0.0, "dust": true})
	if debris.size() > 80:
		debris = debris.slice(debris.size() - 80)

func _draw_debris() -> void:
	if debris.is_empty():
		return
	var keep := []
	for d in debris:
		var age: float = t - float(d.t0)
		if age < 0.0 or age > float(d.life):
			continue
		keep.append(d)
		var k: float = age / float(d.life)
		if d.get("dust", false):
			var c: Color = d.col
			c.a = 0.22 * (1.0 - k)
			FastDraw.circle(self, Vector2(d.p) + Vector2(d.v) * age, float(d.s) * (1.0 + k * 2.5), c)
			continue
		var p: Vector2 = Vector2(d.p) + Vector2(d.v) * age + Vector2(0, -9.8) * 0.5 * age * age
		var col: Color = d.col
		col.a = 1.0 - k * k
		if d.get("spark", false):
			draw_line(p, p - Vector2(d.v).normalized() * 0.09, col, 0.025)
			continue
		var a: float = float(d.spin) * age
		var sz: float = float(d.s)
		var pts := PackedVector2Array()
		for j in 4:
			pts.append(p + Vector2.from_angle(a + j * PI / 2.0) * (sz if j % 2 == 0 else sz * 0.65))   # a lopsided chip (convex)
		_poly(pts, col)
		FastDraw.polyline(self, pts + PackedVector2Array([pts[0]]), Color(0.08, 0.06, 0.05, col.a * 0.8), 0.012)
	debris = keep

## the pick handle's angle from straight ahead (x, up +) and how far out the hands are (y) at this point of the swing
func _pick_ang(ps: Dictionary) -> Vector2:
	var f: float = signf(_facing) if _facing != 0.0 else 1.0
	var shoulder: Vector2 = Vector2(ps.pos) + Vector2(f * 0.04, 0.33)
	var strike: float = -0.9   # (radians from straight ahead, up +)
	if pick_at != Vector2.INF:
		var d: Vector2 = pick_at - shoulder
		strike = clampf(atan2(d.y, absf(d.x)), -1.35, 0.35)
	var ang: float
	var reach := 0.16       # how far out the hands are along the handle
	if pick_phase < 0.0:
		ang = 1.95          # at rest: over the shoulder, the head behind
		reach = 0.05
	elif pick_phase < 0.45:
		var u: float = pick_phase / 0.45
		ang = lerpf(strike, 2.2, 1.0 - pow(1.0 - u, 2.0))   # the wind-up, slowing at the top
	elif pick_phase < 0.62:
		var u2: float = (pick_phase - 0.45) / 0.17
		ang = lerpf(2.2, strike, u2 * u2)                    # the blow, quickening
		reach = 0.16 + u2 * 0.1
	else:
		var u3: float = (pick_phase - 0.62) / 0.38
		ang = strike + sin(u3 * PI) * 0.12 * (1.0 - u3)     # the strike, a little bounce off the rock
		reach = 0.26
	return Vector2(ang, reach)

## the pickaxe in the hands: carried over the shoulder at rest, swung at what you dig. With the rendered frames
## (pick_*, pickwalk_*, pickidle_*, from art_source/driver/driver.blend) the figure holds it and this only adds the
## blow's smear; without them it is hand-drawn over the figure, the arm from the shoulder to the grip
func _draw_pick(ps: Dictionary) -> void:
	if not pick_on or ps.is_empty() or player_hidden or player_climb or _swim_k > 0.5:
		return
	var f: float = signf(_facing) if _facing != 0.0 else 1.0
	var shoulder: Vector2 = Vector2(ps.pos) + Vector2(f * 0.04, 0.33)
	var ar: Vector2 = _pick_ang(ps)
	var ang: float = ar.x
	var reach: float = ar.y
	if _spr.has("pick_0"):
		# the rendered frames hold the pick in the hands; only the blow's motion smear is drawn over them
		if pick_phase >= 0.45 and pick_phase < 0.64:
			for k in 3:
				var back_a: float = ang + (0.18 + k * 0.16)
				var bd := Vector2(cos(back_a) * f, sin(back_a))
				draw_line(shoulder + bd * 0.3, shoulder + bd * 1.05, Color(1, 1, 1, 0.1 - k * 0.03), 0.05)
		return
	var dir := Vector2(cos(ang) * f, sin(ang))
	var grip: Vector2 = shoulder + dir * reach
	var end: Vector2 = grip + dir * PICK_LEN
	var wood := Color("7a5234")
	var ink := Color(0.1, 0.08, 0.06)
	var steel := Color("9aa2a8")
	# motion smear on the blow
	if pick_phase >= 0.45 and pick_phase < 0.64:
		for k in 3:
			var back_a: float = ang + (0.18 + k * 0.16)
			var bd := Vector2(cos(back_a) * f, sin(back_a))
			draw_line(grip + bd * reach, grip + bd * (reach + PICK_LEN), Color(1, 1, 1, 0.12 - k * 0.035), 0.05)
	# the arms: shoulder to the hands on the handle
	draw_line(shoulder, grip, Color("4a4a3a"), 0.075)
	FastDraw.circle(self, grip, 0.04, Color("c8a080"))
	# the handle
	draw_line(grip - dir * 0.08, end, ink, 0.06)
	draw_line(grip - dir * 0.08, end, wood, 0.04)
	# the head: a curved pick one way, a flat adze the other
	var side := Vector2(-dir.y, dir.x)
	var tip_a: Vector2 = end + side * 0.24 - dir * 0.08
	var tip_b: Vector2 = end - side * 0.18 - dir * 0.04
	# three convex pieces: the eye round the handle, the curved pick, the flat adze
	var eye := PackedVector2Array([end + side * 0.035 + dir * 0.035, end - side * 0.035 + dir * 0.035, end - side * 0.035 - dir * 0.045, end + side * 0.035 - dir * 0.045])
	var pick := PackedVector2Array([end + side * 0.03 + dir * 0.03, tip_a, end + side * 0.03 - dir * 0.04])
	var adze := PackedVector2Array([end - side * 0.03 + dir * 0.03, tip_b + dir * 0.03, tip_b - dir * 0.035, end - side * 0.03 - dir * 0.04])
	for pc in [pick, adze, eye]:
		_poly(pc, steel)
		FastDraw.polyline(self, pc + PackedVector2Array([pc[0]]), ink, 0.015)

func _draw_player(ps: Dictionary) -> void:
	var dt: float = clampf(t - _anim_t, 0.0, 0.1)
	_anim_t = t
	_draw_fig_dt(ps, dt)

func _draw_fig_dt(ps: Dictionary, dt: float) -> void:
	var v: Vector2 = ps.get("vel", Vector2.ZERO)
	var face := signf(_turn) if _turn != 0.0 else 1.0
	# the head turns to where you look; the body follows once the look has stayed behind it (moving, it faces the way it goes)
	var want_head := face
	if look_at != Vector2.INF:
		var dx: float = look_at.x - ps.pos.x
		if absf(dx) > 0.25:
			want_head = signf(dx)
	if absf(v.x) > 0.3 and not player_climb:
		face = signf(v.x)
		_behind_t = 0.0
	elif want_head != face:
		_behind_t += dt
		if _behind_t > 0.35:
			face = want_head
			_behind_t = 0.0
	else:
		_behind_t = 0.0
	if not is_nan(rifle_aim):
		face = 1.0 if cos(rifle_aim) >= 0.0 else -1.0   # face where you aim
		want_head = face
	_head_face = want_head
	_turn = face   # turning round is a straight flip (no squash through edge-on first)
	_facing = face
	if cab_role == "front" and get_parent() != null:
		get_parent()._facing = face   # main reads the facing off the view itself (bracing, the knock-down)
	var P: Dictionary = _driver_pose(ps, dt)
	# the head tips up or down toward the look point (in front of the face only)
	if look_at != Vector2.INF and _swim_k < 0.5:
		var hp: Vector2 = ps.pos + Vector2(0, 0.5)
		var d: Vector2 = look_at - hp
		if signf(d.x) == _head_face and d.length() > 0.3:
			P.head = float(P.head) + clampf(atan2(d.y, absf(d.x)), -0.6, 0.75)
	_recoil = maxf(0.0, _recoil - dt * 6.0)
	if rifle_flash:
		_recoil = 1.0
	var sq: float = maxf(0.18, absf(_turn))
	var base := Transform2D(0.0, Vector2(DRIVER_SCALE * sq * signf(_turn if _turn != 0.0 else 1.0), DRIVER_SCALE), 0.0, ps.pos)
	if player_hidden:
		# crouched: squashed down onto the feet (the box's bottom is 0.72 m under its centre)
		base = Transform2D(0.0, Vector2(DRIVER_SCALE * sq * signf(_turn), DRIVER_SCALE * 0.6), 0.0, ps.pos + Vector2(0, -0.72 * 0.4))
	if not _draw_driver_sprite(ps, base, 1.0):
		_fig_pose(base, P, 1.0)

# ---------------- the driver as rendered sprites ----------------
# Frames rendered from the 3D driver (art_source/driver/driver.blend) into res://art/driver: one 256 px square per
# frame, side view facing +x, the feet at pixel (128, 237). The state logic above (_driver_pose) still runs and picks
# which strip and frame to show; with the frames missing, the drawn figure is the fallback.
const SPR_DIR := "res://art/driver/"
const SPR_SIZE := 256.0
const SPR_FEET := Vector2(128.0, 237.0)
const SPR_M_PER_PX := 0.0077143
const SPR_STATES := {"idle": 8, "walk": 8, "run": 8, "air": 5, "land": 3, "climb": 8, "swim": 8, "tread": 8, "die": 10, "aim": 13, "pick": 20, "pickwalk": 8, "pickidle": 8}
const SPR_AIMWALK := [-0.8, -0.4, 0.0, 0.4, 0.8]
var _spr := {}               # "state_i" -> Texture2D
var _spr_ok := -1            # -1 not checked, 0 missing, 1 loaded

func _spr_load() -> bool:
	if _spr_ok >= 0:
		return _spr_ok == 1
	_spr_ok = 0
	if not ResourceLoader.exists(SPR_DIR + "idle_0.png"):
		return false
	for st in SPR_STATES:
		for i in int(SPR_STATES[st]):
			var path: String = SPR_DIR + "%s_%d.png" % [st, i]
			if ResourceLoader.exists(path):
				_spr["%s_%d" % [st, i]] = load(path)
	for a in SPR_AIMWALK.size():
		for i in 8:
			var path: String = SPR_DIR + "aimwalk_%d_%d.png" % [a, i]
			if ResourceLoader.exists(path):
				_spr["aimwalk_%d_%d" % [a, i]] = load(path)
	for k in ["sit_0", "recline_0", "standdrive_0"]:
		if ResourceLoader.exists(SPR_DIR + k + ".png"):
			_spr[k] = load(SPR_DIR + k + ".png")
	_spr_ok = 1 if _spr.has("idle_0") else 0
	return _spr_ok == 1

static func _cyc(ph: float, n: int) -> int:
	return int(fposmod(ph, TAU) / TAU * n) % n

## which frame the driver shows now, from the same state the drawn figure is posed from
func _driver_frame(ps: Dictionary) -> String:
	var v: Vector2 = ps.get("vel", Vector2.ZERO)
	var grounded: bool = ps.get("grounded", false)
	var swim: bool = ps.get("swimming", false)
	var sp: float = absf(v.x)
	if player_climb:
		return "climb_%d" % _cyc(_ph, 8)
	if swim:
		return ("swim_%d" if _swim_k > 0.5 else "tread_%d") % _cyc(_ph, 8)
	if not grounded and _air > 0.08:
		var up: float = clampf(v.y / 4.0, -1.0, 1.0)
		return "air_%d" % clampi(int(round((1.0 - up) * 2.0)), 0, 4)
	if pick_on and not player_hidden and _spr.has("pick_0"):
		# the pickaxe: the swing frame nearest the handle's angle (rendered every 0.2 rad from -1.4), else carried on the shoulder
		if pick_phase >= 0.0:
			return "pick_%d" % clampi(int(round((float(_pick_ang(ps).x) + 1.4) / 0.2)), 0, 19)
		return ("pickwalk_%d" % _cyc(_ph, 8)) if sp > 0.3 else ("pickidle_%d" % _cyc(t * 1.9, 8))
	if not is_nan(rifle_aim):
		# the aim as an elevation for the way the driver faces (up positive)
		var e: float = rifle_aim if _facing > 0.0 else wrapf(PI - rifle_aim, -PI, PI)
		if sp > 0.3:
			var best := 0
			for k in SPR_AIMWALK.size():
				if absf(SPR_AIMWALK[k] - e) < absf(SPR_AIMWALK[best] - e):
					best = k
			return "aimwalk_%d_%d" % [best, _cyc(_ph, 8)]
		return "aim_%d" % clampi(int(round((e + 1.2) / 0.2)), 0, 12)
	if _land > 0.0:
		var k: float = clampf(_land / (0.28 * (0.6 + _land_k)), 0.0, 1.0)
		return "land_%d" % clampi(int((1.0 - k) * 3.0), 0, 2)
	if sp > 0.3:
		return ("run_%d" if sp > 2.6 else "walk_%d") % _cyc(_ph, 8)
	return "idle_%d" % _cyc(t * 1.9, 8)

## where the hips (thigh tops) and the steering hand sit in each driving frame (pixels; from driver.blend)
const SPR_HIP_PX := {"sit": Vector2(128.0, 136.53), "recline": Vector2(126.49, 136.78)}
const SPR_STAND_HAND_PX := Vector2(197.05, 99.53)

## draw frame `key` (facing +x) under whatever canvas transform is active (the rig, a part on it, or a cached layer's
## own) with its pixel
## `anchor_px` at `at` (local m): the driving poses are pinned by the hips to the seat, or by the hand to the wheel
func _draw_spr_anchored(key: String, at: Vector2, anchor_px: Vector2, alpha := 1.0) -> bool:
	if not _spr_load() or not _spr.has(key):
		return false
	var tex: Texture2D = _spr[key]
	var s: float = SPR_M_PER_PX
	# texture pixel (px, py) -> local (at.x + (px - ax) s, at.y - (py - ay) s). y is up: as in _draw_spr, the rect's
	# position is its bottom-left corner and the negative height turns the texture upright
	var bottom_left := at + Vector2(-anchor_px.x * s, -(SPR_SIZE - anchor_px.y) * s)
	draw_texture_rect(tex, Rect2(bottom_left, Vector2(SPR_SIZE * s, -SPR_SIZE * s)), false, Color(1, 1, 1, alpha))
	return true

## draw frame `key` with the feet at `feet` (world m), facing `face`, squashed to `sx` wide and `sy` tall
func _draw_spr(key: String, feet: Vector2, face: float, sx: float, sy: float, alpha: float) -> bool:
	var tex: Texture2D = _spr.get(key)
	if tex == null:
		return false
	var s: float = SPR_M_PER_PX
	draw_set_transform(feet, 0.0, Vector2(face * sx, sy))
	# y-up world: a rect's position is its bottom-left and the negative height turns the texture upright
	draw_texture_rect(tex, Rect2(Vector2(-SPR_FEET.x * s, -(SPR_SIZE - SPR_FEET.y) * s), Vector2(SPR_SIZE * s, -SPR_SIZE * s)), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true

## the driver on foot as a sprite frame: false when the frames aren't there (the drawn figure is used)
func _draw_driver_sprite(ps: Dictionary, base: Transform2D, alpha: float) -> bool:
	if not _spr_load():
		return false
	var feet: Vector2 = Vector2(ps.pos) + Vector2(0, -0.72)
	var sx: float = maxf(0.18, absf(_turn))
	var face: float = signf(_turn) if _turn != 0.0 else 1.0
	var sy := 1.0
	if player_hidden:
		sy = 0.6
	return _draw_spr(_driver_frame(ps), feet, face, sx, sy, alpha)

## the figure in pose P on transform `base` (figure units -> canvas), ink outline first, then colour
func _fig_pose(base: Transform2D, P: Dictionary, alpha: float) -> void:
	var keep_tint := _fig_tint
	_fig_tint = Color(keep_tint, keep_tint.a * alpha)
	var xf: Transform2D = base * Transform2D(float(P.rot), Vector2(P.root))
	for ink in [true, false]:
		_fig_ink = ink
		_fig_xf = xf
		_fig_skeleton(P)
	_fig_ink = false
	_fig_tint = keep_tint

## joints from the pose (figure units)
func _fig_joints(P: Dictionary) -> Dictionary:
	var lean: float = P.lean
	var up := Vector2(sin(lean), cos(lean))
	var fwd := Vector2(cos(lean), -sin(lean))
	var sh: Vector2 = HIP + up * (TORSO - 0.08) - fwd * 0.02
	var j := {"up": up, "fwd": fwd, "neck": HIP + up * TORSO, "sh": sh, "hip": HIP}
	for leg in ["f", "b"]:
		var hipx: Vector2 = HIP + fwd * (0.06 if leg == "f" else -0.05)
		var a: float = P[leg + "t"]
		var kn: Vector2 = hipx + _limb(a) * THIGH
		var an: Vector2 = kn + _limb(a - float(P[leg + "k"])) * SHIN
		j[leg + "hip"] = hipx
		j[leg + "knee"] = kn
		j[leg + "ankle"] = an
		j[leg + "foot"] = float(P["foot_" + leg])
	for arm in ["f", "b"]:
		var s: Vector2 = sh + fwd * (0.06 if arm == "f" else -0.08)
		j[arm + "sh"] = s
		if P.has(arm + "hand"):
			var hd: Vector2 = P[arm + "hand"]
			j[arm + "elbow"] = _ik(s, hd, UPPER_ARM, FOREARM, -1.0 if hd.x >= s.x else 1.0)
			j[arm + "wrist"] = hd
		else:
			var a: float = P[arm + "a"] + lean
			var el: Vector2 = s + _limb(a) * UPPER_ARM
			j[arm + "elbow"] = el
			j[arm + "wrist"] = el + _limb(a + float(P[arm + "e"])) * FOREARM
	return j

func _fig_skeleton(P: Dictionary) -> void:
	var aiming := not is_nan(rifle_aim) and not _fig_dead
	if aiming:
		# both hands on the rifle, laid along the aim from the shoulder; it kicks back with each shot
		var local_aim: Vector2 = (_fig_xf.affine_inverse().basis_xform(Vector2.from_angle(rifle_aim))).normalized()
		var s0: Vector2 = HIP + Vector2(0, TORSO - 0.1) - local_aim * 0.06 * _recoil
		P["fhand"] = s0 + local_aim * 0.42
		P["bhand"] = s0 + local_aim * 0.16 + local_aim.orthogonal() * 0.03
		P.lean = float(P.lean) + clampf(local_aim.y, -0.5, 0.5) * 0.12
		_rifle_local = [s0, local_aim]
	var j := _fig_joints(P)
	var up: Vector2 = j.up
	var fwd: Vector2 = j.fwd
	var neck: Vector2 = j.neck
	# the back arm and leg first, darker
	_fig_arm(j, "b", LEATHER.darkened(0.35))
	_fig_leg(j, "b", TROUSERS.darkened(0.25), BOOTS.darkened(0.2))
	# the jetpack canister on the back
	var cp: Vector2 = HIP + up * 0.3 - fwd * 0.33
	_fig_poly(PackedVector2Array([cp - fwd * 0.07 - up * 0.22, cp + fwd * 0.07 - up * 0.22, cp + fwd * 0.07 + up * 0.22, cp - fwd * 0.07 + up * 0.22]), Color("5a5f63"))
	# the jacket
	var w0: Vector2 = HIP + up * -0.02
	_fig_poly(PackedVector2Array([w0 - fwd * 0.24, w0 + fwd * 0.22, neck + fwd * 0.25, neck - fwd * 0.25]), LEATHER)
	_fig_line(w0 + fwd * 0.05, neck + fwd * 0.07 - up * 0.03, Color("1c1510"), 0.018, true)                 # zip
	var b0: Vector2 = neck - fwd * 0.22 - up * 0.03
	var b1: Vector2 = w0 + fwd * 0.2 + up * 0.06
	_fig_line(b0, b1, STRAP, 0.07, true)                                                                     # bandolier
	for k in 4:
		_fig_circle(b0.lerp(b1, 0.15 + k * 0.22), 0.022, BRASS, true)
	_fig_poly(PackedVector2Array([w0 - fwd * 0.25 - up * 0.03, w0 + fwd * 0.25 - up * 0.03, w0 + fwd * 0.25 + up * 0.04, w0 - fwd * 0.25 + up * 0.04]), Color("2a211b"))   # belt
	_fig_circle(w0 + fwd * 0.05, 0.03, BRASS, true)                                                          # buckle
	_fig_leg(j, "f", TROUSERS, BOOTS)
	if aiming:
		_fig_rifle()
	# scarf and head
	_fig_poly(PackedVector2Array([neck - fwd * 0.16 - up * 0.05, neck + fwd * 0.16 - up * 0.05, neck + fwd * 0.16 + up * 0.05, neck - fwd * 0.16 + up * 0.05]), SCARF)
	var flap: float = sin(t * 3.0) * 0.02 + float(P.get("scarf", 0.0))
	_fig_line(neck - fwd * 0.14, neck - fwd * 0.36 - up * (0.12 - flap), SCARF.darkened(0.1), 0.06)
	_fig_head(neck, up, float(P.head))
	_fig_arm(j, "f", LEATHER_LIT)

var _fig_dead := false     # drawing the dying figure: no rifle
var _rifle_local: Array = []

func _fig_arm(j: Dictionary, s: String, col: Color) -> void:
	_fig_line(j[s + "sh"], j[s + "elbow"], col, 0.13)
	_fig_line(j[s + "elbow"], j[s + "wrist"], col, 0.12)
	_fig_circle(j[s + "wrist"], 0.065, GLOVES)

func _fig_leg(j: Dictionary, s: String, col: Color, boot: Color) -> void:
	var kn: Vector2 = j[s + "knee"]
	var an: Vector2 = j[s + "ankle"]
	_fig_line(j[s + "hip"], kn, col, 0.15)
	_fig_line(kn, an, col, 0.14)
	if s == "f":
		_fig_circle(kn + Vector2(0.03, 0.0), 0.05, Color("6a5a48"), true)                                  # knee pad
	# the boot: toe forward, tilted by the ankle
	var fa: float = float(j[s + "foot"])
	var tf := Vector2(cos(fa), sin(fa))
	var tu := Vector2(-tf.y, tf.x)
	var heel: Vector2 = an - tf * 0.06 - tu * 0.07
	_fig_poly(PackedVector2Array([heel, heel + tf * 0.26, heel + tf * 0.24 + tu * 0.1, heel + tu * 0.16]), boot)

## the head on the neck, tipped by `pitch` (up positive), turned the way the head faces (it can look behind before the body turns)
func _fig_head(neck: Vector2, up: Vector2, pitch: float) -> void:
	var keep := _fig_xf
	var flip: float = 1.0
	if signf(_fig_xf.x.x) != _head_face and not _fig_dead:
		flip = -1.0
	_fig_xf = keep * Transform2D(atan2(-up.x, up.y), neck) * Transform2D(pitch * flip, Vector2.ZERO) * Transform2D(0.0, Vector2(flip, 1.0), 0.0, Vector2.ZERO)
	_fig_rect(Rect2(-0.06, 0.0, 0.12, 0.06), SKIN)                                                     # neck
	var h := Vector2(0.02, 0.2)
	_fig_circle(h + Vector2(-0.04, 0.05), 0.17, HAIR)                                                  # hair, back and top
	_fig_circle(h + Vector2(0.04, -0.01), 0.16, SKIN)                                                  # face
	_fig_circle(h + Vector2(0.06, -0.09), 0.09, Color(0.2, 0.13, 0.09, 0.35), true)                    # stubble
	_fig_line(h + Vector2(0.06, 0.05), h + Vector2(0.16, 0.04), HAIR, 0.025, true)                     # brow
	if _fig_dead:
		_fig_line(h + Vector2(0.09, 0.01), h + Vector2(0.15, 0.01), Color("1a120c"), 0.02, true)       # eye shut
	else:
		_fig_circle(h + Vector2(0.12, 0.01), 0.022, Color("1a120c"), true)                             # eye
	_fig_line(h + Vector2(-0.16, 0.1), h + Vector2(0.17, 0.12), Color("3a2a1c"), 0.04, true)           # goggle strap
	_fig_circle(h + Vector2(0.12, 0.12), 0.055, BRASS, true)                                           # goggles, pushed up
	_fig_circle(h + Vector2(0.12, 0.12), 0.034, LENS, true)
	_fig_xf = keep

## the rifle in the hands, from the shoulder along the aim (figure units); the flash at the muzzle
func _fig_rifle() -> void:
	if _rifle_local.is_empty():
		return
	var s0: Vector2 = _rifle_local[0]
	var d: Vector2 = _rifle_local[1]
	var n := d.orthogonal()
	if n.y < 0.0:
		n = -n
	_fig_line(s0 - d * 0.1, s0 + d * 0.22, Color("4a3222"), 0.1)            # stock
	_fig_line(s0 + d * 0.18, s0 + d * 0.72, GUNMETAL, 0.055)                 # barrel
	_fig_line(s0 + d * 0.24 - n * 0.05, s0 + d * 0.3 - n * 0.15, GUNMETAL, 0.045, true)   # magazine
	if rifle_flash and not _fig_ink:
		_fig_circle(s0 + d * 0.78, 0.08, Color(1.0, 0.85, 0.4, 0.9), true)

## the knocked-out driver, drawn where they fell until they are dragged away
func _draw_dying() -> void:
	if dying.is_empty():
		return
	dying.t = float(dying.t) + clampf(t - float(dying.get("last", t)), 0.0, 0.1)
	dying["last"] = t
	var k: float = float(dying.t) / 2.2
	if k >= 1.0:
		dying = {}
		return
	var a: float = 1.0 - smoothstep(0.82, 1.0, k)
	var base := Transform2D(0.0, Vector2(DRIVER_SCALE * float(dying.face), DRIVER_SCALE), 0.0, dying.pos)
	if _spr_load():
		var fi: int = clampi(int(minf(1.0, k / 0.75) * 9.0 + 0.5), 0, 9)
		if _draw_spr("die_%d" % fi, Vector2(dying.pos) + Vector2(0, -0.72), float(dying.face), 1.0, 1.0, a):
			return
	_fig_dead = true
	_fig_pose(base, _dying_pose(minf(1.0, k / 0.75)), a)
	_fig_dead = false

## where the driver sits: the steering (a welded or grid steering wheel / levers) decides; the cab or seat nearest it
## (centre within 2.4 m) is his seat, else he sits just behind the steering. No steering: the first cab or seat
const STEER_REACH := Vector2(0.38, 0.2)   # the steering's centre from the seated driver's hips (rig-local m)
func _pick_driver_seat() -> void:
	driver_seat = -1
	driver_at = Vector2.INF
	driver_hand = Vector2.INF
	driver_pose = "recline"
	var ctl: Dictionary = Parts.controls_of(parts, welds)
	var c := Vector2.INF
	if not ctl.is_empty():
		if ctl.weld:
			c = Vector2(float(welds[ctl.i].x), float(welds[ctl.i].y)) * PG
		else:
			c = Parts.center(parts[ctl.i])
	var best := 2.4
	for i in parts.size():
		if not Parts.seat_info(String(parts[i].t)).seat:
			continue
		if c == Vector2.INF:
			driver_seat = i
			return
		var dd: float = Parts.center(parts[i]).distance_to(c)
		if dd < best:
			best = dd
			driver_seat = i
	driver_offset = Vector2.ZERO
	driver_behind = false
	if driver_seat >= 0:
		# upright or reclined, and any nudge, as the seat's own data says (Parts.seat_info)
		var si: Dictionary = Parts.seat_info(String(parts[driver_seat].t))
		driver_pose = "sit" if si.pose == "upright" else "recline"
		driver_offset = si.offset
		driver_behind = si.behind
	if driver_seat < 0 and c != Vector2.INF:
		driver_at = c - STEER_REACH
		driver_hand = c
		driver_pose = "stand"   # unless a seat is welded on near the steering (below)
		# a seat welded near the steering (a bucket seat, a milk crate...): he sits on it, hips on its top
		var bs := 2.4
		for wd in welds:
			var wsi: Dictionary = Parts.seat_info(String(wd.t))
			if not wsi.seat:
				continue
			var sp: Vector2 = Vector2(float(wd.x), float(wd.y)) * PG
			var dd: float = sp.distance_to(c)
			if dd < bs:
				bs = dd
				var hh: float = Parts.weld_size(String(wd.t)).y * PG
				var top: bool = "crate" in String(wd.t) or "stool" in String(wd.t)   # sat on top; seats at the cushion
				driver_at = sp + Vector2(-0.04, -hh * 0.5 + hh * (0.98 if top else 0.45)) + wsi.offset
				driver_pose = "sit" if wsi.pose == "upright" else "recline"
				driver_behind = wsi.behind
		if ctl.get("seat", false) and ctl.weld:
			# the seat's own steering wheel: his hands go out to it, not to the middle of the seat
			var fl: bool = bool(welds[ctl.i].get("flip", false))
			driver_hand = driver_at + Vector2(-STEER_REACH.x if fl else STEER_REACH.x, STEER_REACH.y)

func _is_driver_seat(p: Dictionary) -> bool:
	if not player.is_empty() or driver_seat < 0 or driver_seat >= parts.size():
		return false
	var q: Dictionary = parts[driver_seat]   # by type and cell: cached layers draw copies of the part records
	return String(p.get("t", "")) == String(q.t) and int(p.get("x", 0)) == int(q.x) and int(p.get("y", 0)) == int(q.y)

## the driver when he isn't in a grid seat: standing at the controls, or sat on a welded seat
func _draw_free_driver(pos: Vector2, ang: float) -> void:
	if driver_seat >= 0 or driver_at == Vector2.INF or not player.is_empty() or state.is_empty():
		return
	_dxf(pos, ang, Vector2.ONE)
	if driver_pose == "stand":
		# no seat at all: he stands at the controls, hands on the wheel (or the levers)
		if not _draw_spr_anchored("standdrive_0", driver_hand, SPR_STAND_HAND_PX):
			_draw_seated_driver(Rect2(driver_at - Vector2(PG * 0.5, 0.22), Vector2(PG, PG)))
	else:
		_draw_seated_driver(Rect2(driver_at - Vector2(PG * 0.5, 0.22), Vector2(PG, PG)), driver_pose)

## a plain seat on the deck (no cab round it): a low frame, the cushion, and a backrest (upright for a box seat,
## raked back for a bucket)
func _draw_seat(r: Rect2, upright: bool, health: float) -> void:
	var frame := Color("3a3f44")
	var pad := Color("5a3a26").lerp(Color("2a1c14"), (1.0 - health) * 0.5)
	var x0: float = r.position.x
	var y0: float = r.position.y
	var w: float = r.size.x
	draw_rect(Rect2(x0 + w * 0.12, y0, w * 0.7, 0.05), frame)                       # mount rail on the deck
	draw_rect(Rect2(x0 + w * 0.42, y0, 0.06, 0.2), frame)                           # post
	var cush := Rect2(x0 + w * 0.12, y0 + 0.2, w * 0.66, 0.09)
	draw_rect(cush.grow(0.025), INK)
	draw_rect(cush, pad)
	var back_bot := Vector2(x0 + w * 0.14, y0 + 0.27)
	var back_top := back_bot + (Vector2(0.0, 0.42) if upright else Vector2(-0.18, 0.4))
	draw_line(back_bot, back_top, INK, 0.13)
	draw_line(back_bot, back_top, pad, 0.08)

## a passenger riding along (Hitch): sat at `hip` (rig-local m, facing +x), another tint and a wide-brimmed hat
var passenger_at := Vector2.INF
var passenger_tint := Color(0.75, 0.95, 1.25)
func _draw_passenger() -> void:
	if passenger_at == Vector2.INF:
		return
	_fig_xf = Transform2D(0.0, Vector2(DRIVER_SCALE, DRIVER_SCALE), 0.0, passenger_at)
	_fig_tint = passenger_tint
	for ink in [true, false]:
		_fig_ink = ink
		_fig_seated()
		_fig_rect(Rect2(-0.3, 0.86, 0.6, 0.06), Color("4a3a28"))   # hat brim
		_fig_rect(Rect2(-0.15, 0.88, 0.3, 0.16), Color("5a4630"))   # crown
	_fig_ink = false
	_fig_tint = Color.WHITE

## the driver at the controls, at the same scale as on foot, sitting at the bottom of a cockpit part's rectangle
## `r` (rig-local, y up, facing +x): legs forward to the floor, hands on the controls
## the driver in his seat, from the rendered driver sprites: "sit" upright (a box, a crate, an open seat), "recline"
## leaned back (a bucket seat, a cab's seat); the drawn figure when the frames are missing
func _draw_seated_driver(r: Rect2, pose := "recline") -> void:
	var hip := Vector2(r.get_center().x - 0.04, r.position.y + 0.22)   # boots on the seat floor, thighs on the cushion
	if _draw_spr_anchored("recline_0" if pose == "recline" else "sit_0", hip, SPR_HIP_PX.get(pose, SPR_HIP_PX.sit)):
		return
	_fig_xf = Transform2D(0.0, Vector2(DRIVER_SCALE, DRIVER_SCALE), 0.0, hip)
	for ink in [true, false]:
		_fig_ink = ink
		_fig_seated()
	_fig_ink = false

func _draw_drone() -> void:
	var p: Vector2 = drone.pos
	if drone_beam != null:
		draw_line(p, drone_beam, Color(1, .4, .2, .85), .07)
		FastDraw.circle(self, drone_beam, .14, Color(1, .8, .4, .7))
	if drone_rbeam != null:
		draw_line(p, drone_rbeam, Color(.5, 1, .7, .85), .06)
	draw_rect(Rect2(p.x - .3, p.y - .1, .6, .2), Color("d9a520"))
	draw_rect(Rect2(p.x - .3, p.y - .1, .6, .2), INK, false, .03)
	var spin := .3 * absf(sin(t * 40.0))
	for sx in [-.3, .3]:
		draw_line(Vector2(p.x + sx - spin, p.y + .18), Vector2(p.x + sx + spin, p.y + .18), Color("2a2d30"), .05)
	FastDraw.circle(self, Vector2(p.x, p.y - .12), .06, Color("5fc8ff"))

## draw_multiline, skipping empty or odd point lists (the engine rejects those with an error)
func _ml(pts: PackedVector2Array, c: Color, w: float) -> void:
	if pts.size() >= 2 and pts.size() % 2 == 0:
		draw_multiline(pts, c, w)

## a drill-crane piece pinned between two world points: its two anchor pixels (CRANE_PINS) land on `a` and `b`, scaled
## evenly, or stretched along its length at a fixed `thick` metres across (the drive shaft); `mirror` flips it across
## its own length (the auger's flights, as it spins)
const CRANE_PINS := {"boom_y": [Vector2(4.2, 10.2), Vector2(110.0, 9.9)], "boom_y_l": [Vector2(108.8, 10.2), Vector2(3.0, 9.9)],
	"boom": [Vector2(4.2, 10.2), Vector2(161.8, 9.9)], "boom_l": [Vector2(162.8, 10.2), Vector2(5.2, 9.9)],
	"mast": [Vector2(15.0, 111.8), Vector2(14.8, 6.0)], "jack": [Vector2(6.5, 10.5), Vector2(99.8, 10.5)],
	"motor": [Vector2(22.4, 4.5), Vector2(22.4, 36.8)], "motor_l": [Vector2(20.6, 4.5), Vector2(20.6, 36.8)],
	"shaft": [Vector2(2.9, 7.4), Vector2(164.6, 7.4)], "auger": [Vector2(2.9, 14.9), Vector2(162.7, 14.9)]}
func _crane_piece(name: String, a: Vector2, b: Vector2, thick := -1.0, mirror := false) -> void:
	var tex := _art("res://art/parts/crane/" + name + ".png")
	if tex == null:
		return
	var pa: Vector2 = CRANE_PINS[name][0]
	var pb: Vector2 = CRANE_PINS[name][1]
	var th := float(tex.get_height())
	var fb := Vector2(pb.x - pa.x, pa.y - pb.y)            # b's pixel in a frame at a, y up
	var k: float = a.distance_to(b) / maxf(0.001, fb.length())
	var ky: float = k if thick <= 0.0 else thick / th
	var ang: float = (b - a).angle() - fb.angle()
	_dxf(a, ang, Vector2(k, ky * (-1.0 if mirror else 1.0)))
	draw_texture_rect(tex, Rect2(Vector2(-pa.x, pa.y - th), Vector2(tex.get_width(), -th)), false)
	_dxf(Vector2.ZERO, 0.0, Vector2.ONE)

## a deployed drill's outriggers: two box-section legs hinged under the frame below the mast, splayed out fore and aft, that
## telescope down to the ground as the drill deploys and stand on square foot pads (planted while it drills)
func _draw_outriggers(g: Dictionary, e: float) -> void:
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	var sim = m.sim if m != null else null
	for side: float in [-1.0, 1.0]:
		# hinged under the frame below the mast (the deck's underside there), not on the deck
		var under: float = Parts.deck_bottom_at(parts, float(g.piv.x), 0.3)
		var root_l := Vector2(float(g.piv.x) + side * 0.12, (under if under < INF else float(g.piv.y)) + 0.04)
		var root: Vector2 = state.pos + root_l.rotated(state.angle)
		var gx: float = root.x + side * (0.35 + 0.25 * e)
		var gy: float = root.y - 2.0
		if sim != null:
			gy = float(sim.surface_height(gx))
		if gy > root.y - 0.1 or gy < root.y - 3.0:
			continue   # no ground within the legs' reach
		var foot := Vector2(gx, gy + 0.05)
		var end: Vector2 = root.lerp(foot, clampf(e, 0.0, 1.0))
		var mid: Vector2 = root.lerp(end, 0.55)
		draw_line(root, mid, INK, 0.16)
		draw_line(root, mid, Color("b8b8ae"), 0.11)                                   # outer leg
		draw_line(mid - (end - root).normalized() * 0.04, end, INK, 0.11)
		draw_line(mid - (end - root).normalized() * 0.04, end, Color("8a8f93"), 0.07) # inner leg, telescoping out
		draw_line(root, mid, Color(1, 1, 1, 0.18), 0.02)
		FastDraw.circle(self, root, 0.06, INK)
		FastDraw.circle(self, root, 0.035, Color("8a8f93"))                                      # hinge pin
		if e > 0.9:
			draw_rect(Rect2(foot.x - 0.2, foot.y - 0.05, 0.4, 0.07), INK)
			draw_rect(Rect2(foot.x - 0.18, foot.y - 0.04, 0.36, 0.05), Color("3a3d40"))  # foot pad
			draw_rect(Rect2(foot.x - 0.06, foot.y + 0.01, 0.12, 0.012), Color("c83a2a"))   # its red reflector strip
