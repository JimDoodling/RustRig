class_name VehicleView
extends Node2D
## Draws the player vehicle in metres (parent is scaled by PPM with y flipped).

const PG := 0.5
const INK := Color("1a110b")
var state: Dictionary = {}
var parts: Array = []
var build_mode := false
var ghost: Dictionary = {}
var player: Dictionary = {}
var drone: Dictionary = {}
var drone_beam = null
var drone_rbeam = null
var drone_docked := true
var thrusting := false
var rotor_on := false
var winch_sel := 0
var camp: Array = []
var sim_src: Array = []
var part_body: Array = []
var build_target := "rig"
var t := 0.0

func _process(delta: float) -> void:
	t += delta

func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_draw_body()
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("prof_add"):
		m.prof_add("view_draw", Time.get_ticks_usec() - _t0)

func _draw_body() -> void:
	if state.is_empty():
		return
	var pos: Vector2 = state.pos
	var ang: float = state.angle
	# suspension struts
	for w in state.wheels:
		draw_line(w.mount, w.pos, Color("2a2d30"), 0.12)
		draw_line(w.mount, w.pos, Color("e2b030"), 0.05)
	# pistons: barrel from the mount to the pad
	for pz in state.get("pistons", []):
		draw_line(pz.base, pz.pad, Color("2a2d30"), 0.16)
		draw_line(pz.base, pz.pad, Color("b9c0c4"), 0.07)
		draw_set_transform(pz.pad, pz.angle, Vector2.ONE)
		var r := Rect2(-.12, -.3, .24, .6) if not pz.vertical else Rect2(-.3, -.12, .6, .24)
		draw_rect(r, Color("6b6f73"))
		draw_rect(r, INK, false, 0.035)
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# drill arm boom and shaft
	for p in parts:
		if Parts.def(p.t).role != "drill" or p.get("ext", 0.0) <= 0.02:
			continue
		var e: float = p.ext
		var cc: Vector2 = Parts.center(p)
		var reach: float = Parts.def(p.t).get("drill_reach", 2.4)
		var piv: Vector2 = state.pos + Vector2(cc.x - .1, cc.y + .15).rotated(state.angle)
		var tip: Vector2 = state.pos + Vector2(cc.x - .1 - reach * e, cc.y + .15 + .35 * e).rotated(state.angle)
		draw_line(piv, tip, INK, .2)
		draw_line(piv, tip, Color("d9a520"), .12)
		var bot := Vector2(tip.x, tip.y - p.get("len", 0.0) - .4)
		draw_line(tip, bot, Color("2a2d30"), .14)
		var sp: float = p.get("spin", 0.0)
		draw_colored_polygon(PackedVector2Array([bot + Vector2(-.22, .2), bot + Vector2(.22, .2), bot + Vector2(0, -.25)]), Color("9a9fa3"))
		draw_line(bot + Vector2(-.18 * cos(sp), .1), bot + Vector2(.18 * cos(sp), -.05), INK, .04)
	# ropes, chains and springs between rig bodies
	for j in state.get("joints", []):
		if j.has("a"):
			draw_line(j.a, j.b, INK, 0.07)
			draw_line(j.a, j.b, Color("c8b080") if j.kind == 3 else Color("b0b8bc"), 0.035)
	# winch cables
	var wi := 0
	for w in state.get("winches", []):
		if w.attached:
			var c := Color("e2b030") if w.pull > 0.05 else Color("8a8070")
			draw_line(w.origin, w.anchor, INK, 0.07)
			draw_line(w.origin, w.anchor, c, 0.035)
			draw_circle(w.anchor, 0.12, Color("c8a040"))
		if wi == winch_sel and state.get("winches", []).size() > 1:
			draw_arc(w.origin, 0.4, 0, TAU, 20, Color(0.37, 0.94, 0.88, 0.7), 0.04)
		wi += 1
	# camp parts sit on the ground in world cells
	for p in camp:
		var sz: Vector2i = Parts.dims(p)
		_draw_part_rect(p, Rect2(p.x * PG, p.y * PG, sz.x * PG, sz.y * PG), 1.0)
	if not ghost.is_empty() and ghost.target == "ground":
		var c := Color(0.37, 0.94, 0.88, 0.45) if ghost.ok else Color(1, 0.3, 0.25, 0.45)
		draw_rect(Rect2(ghost.x * PG, ghost.y * PG, ghost.w * PG, ghost.h * PG), c)
	# chassis parts
	draw_set_transform(pos, ang, Vector2.ONE)
	if build_mode:
		for gx in range(-12, 13):
			draw_line(Vector2(gx * PG + .25, -6), Vector2(gx * PG + .25, 8), Color(0.37, 0.94, 0.88, 0.15), 0.02)
		for gy in range(-12, 17):
			draw_line(Vector2(-6, gy * PG + .25), Vector2(6.25, gy * PG + .25), Color(0.37, 0.94, 0.88, 0.15), 0.02)
	var bodies: Array = state.get("bodies", [])
	for i in parts.size():
		var p: Dictionary = parts[i]
		if Parts.is_wheel(p.t):
			continue
		var b: int = part_body[i] if i < part_body.size() else 0
		if b > 0 and b < bodies.size():
			draw_set_transform(bodies[b].pos, bodies[b].angle, Vector2.ONE)
		else:
			draw_set_transform(pos, ang, Vector2.ONE)
		var sz: Vector2i = Parts.dims(p)
		_draw_part_rect(p, Rect2(p.x * PG - .25, p.y * PG - .25, sz.x * PG, sz.y * PG), 1.0)
	draw_set_transform(pos, ang, Vector2.ONE)
	if not ghost.is_empty() and ghost.target == "rig":
		var d: Dictionary = Parts.def(ghost.t)
		var c := Color(0.37, 0.94, 0.88, 0.45) if ghost.ok else Color(1, 0.3, 0.25, 0.45)
		var r := Rect2(ghost.x * PG - .25, ghost.y * PG - .25, ghost.w * PG, ghost.h * PG)
		if d.has("wheel_r"):
			draw_circle(r.get_center(), d.wheel_r, c)
		else:
			draw_rect(r, c)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# tracks: a belt around each chain of road wheels
	var belts := {}
	for w in state.wheels:
		var src: int = sim_src[w.part] if w.part < sim_src.size() else -1
		if src >= 0 and src < parts.size() and Parts.def(parts[src].t).role == "track":
			if not belts.has(src):
				belts[src] = []
			belts[src].append(w)
	for src in belts:
		var ws: Array = belts[src]
		var a: Dictionary = ws[0]
		var b: Dictionary = ws[ws.size() - 1]
		var up: Vector2 = Vector2(0, 1).rotated(state.angle)
		draw_line(a.pos + up * a.r * 1.08, b.pos + up * b.r * 1.08, Color("181615"), 0.12)
		draw_line(a.pos - up * a.r * 1.08, b.pos - up * b.r * 1.08, Color("181615"), 0.12)
	# wheels
	for w in state.wheels:
		_draw_wheel(w.pos, w.angle, w.r)
	for src in belts:
		for w in belts[src]:
			draw_arc(w.pos, w.r * 1.08, 0, TAU, 20, Color("2e2a27"), 0.08)
	if not player.is_empty():
		_draw_player(player)
	if not drone.is_empty():
		_draw_drone()
	# centre of mass marker in build mode
	if build_mode:
		var com: Vector2 = state.com
		draw_circle(com, 0.22, Color.WHITE)
		draw_arc(com, 0.22, 0, TAU, 24, INK, 0.04)
		draw_rect(Rect2(com.x, com.y, 0.22, 0.22).abs(), INK)
		draw_rect(Rect2(com.x - 0.22, com.y - 0.22, 0.22, 0.22), INK)

## one part drawn in its footprint rectangle (local metres for the rig, world metres for the camp)
func _draw_part_rect(p: Dictionary, r: Rect2, alpha: float) -> void:
	var d: Dictionary = Parts.def(p.t)
	var c: Color = d.color
	var health: float = clampf(p.get("hp_left", d.hp) / d.hp, 0.0, 1.0)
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
		draw_colored_polygon(pts, c)
		pts.append(pts[0])
		draw_polyline(pts, INK, 0.035)
		return
	var body := Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)) if shape == "half" else r
	draw_rect(body, c)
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
			draw_rect(Rect2(x + w * .2, y + h * .35, w * .6, h * .5), Color("1c2a30"))
			draw_circle(Vector2(x + w * .5, y + h * .62), minf(w, h) * .14, Color("d0c4a8"))
		"engine", "emotor", "generator":
			for k in int(w / .12):
				draw_rect(Rect2(x + .06 + k * .12, y + h * .2, .05, h * .6), Color("262321"))
			if d.role == "engine":
				draw_rect(Rect2(x + w * .7, y + h, w * .12, .3), Color("2a2622"))
		"battery":
			draw_rect(Rect2(x + w * .2, y + h * .2, w * .6, h * .6), Color("1e2e1e"))
			draw_rect(Rect2(x + w * .4, y + h * .8, w * .2, h * .1), Color("c8a040"))
		"fuel_tank":
			draw_circle(r.get_center(), minf(w, h) * .36, Color("5a2a1e"))
		"storage":
			for k in range(1, int(w / .1)):
				draw_line(Vector2(x + k * .1, y + .04), Vector2(x + k * .1, y + h - .04), Color(0, 0, 0, 0.3), 0.02)
		"machine":
			draw_rect(Rect2(x + .08, y + .08, w - .16, h - .16), Color("2a2a26"))
			var glow := Color(1, .5 + .2 * sin(t * 3.0), .15, .9) if p.get("recipe", "") != "" and p.get("blocked", "") == "" else Color("3a3a34")
			draw_rect(Rect2(x + w * .3, y + h * .3, w * .4, h * .3), glow)
		"lab":
			draw_rect(Rect2(x + .1, y + .1, w - .2, h - .2), Color("20303a"))
			for k in 3:
				draw_circle(Vector2(x + w * (.25 + k * .25), y + h * .55), .08, Color(.4, .9, 1, .5 + .4 * sin(t * 2.0 + k)))
		"winch":
			draw_circle(r.get_center(), minf(w, h) * .34, Color("3a2e1e"))
			draw_arc(r.get_center(), minf(w, h) * .24, 0, TAU, 16, Color("c8a040"), .04)
		"drill":
			draw_rect(Rect2(x + .04, y + .04, w - .08, h - .08), Color("3a3634"))
			draw_circle(Vector2(x + .2, y + h * .5), .07, Color("d9a520"))
		"radar", "gpr":
			draw_arc(Vector2(x + w * .5, y + h * .4), w * .35, 0.2, PI - 0.2, 12, Color("b0c8d0"), .05)
		"dronebay":
			draw_rect(Rect2(x + .05, y + h * .6, w - .1, h * .3), Color("2a3036"))
			draw_circle(Vector2(x + w - .1, y + h * .25), .05, Color("6fe06f") if drone_docked else Color("5fc8ff"))
		"weapon":
			var cc := Vector2(x + w * .5, y + h * .9)
			var aim: float = p.get("aim", 0.0)
			var big: bool = d.weapon.get("big", false)
			var blen: float = maxf(0.5, w * 0.45)
			draw_line(cc, cc + Vector2.from_angle(aim) * blen, INK, 0.16 if big else 0.09)
			draw_circle(cc, .17 if big else .13, Color("2e3134"))
			if p.get("flash", 0.0) > 0.0:
				draw_circle(cc + Vector2.from_angle(aim) * (blen + .12), .14, Color(1, .85, .4, .9))
		"digger":
			if d.get("dozer", false):
				draw_rect(Rect2(x + w - .12, y, .12, h), Color("c8a040"))
			else:
				draw_colored_polygon(PackedVector2Array([Vector2(x, y + h), Vector2(x + w, y + h), Vector2(x + w * .8, y), Vector2(x + w * .2, y)]), Color("5a5048"))
				for k in 3:
					draw_line(Vector2(x + w * (.25 + k * .25), y), Vector2(x + w * (.25 + k * .25), y - .12), INK, .05)
		"joint":
			var cc := r.get_center()
			draw_circle(cc, minf(w, h) * .32, Color("3a3d40"))
			draw_circle(cc, minf(w, h) * .14, Color("c8a040") if p.get("on", false) else Color("8a8a8a"))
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
			draw_rect(Rect2(x + .08, y + .08, w - .16, h - .16), Color("2a3a4a"))
			draw_rect(Rect2(x + .1, y + .1, .06, h - .2), Color(.4, .7, 1, .6))
		"hover":
			draw_rect(Rect2(x + .05, y, w - .1, .1), Color(.4, .9, 1, .5 + .3 * sin(t * 6.0)))
	draw_rect(body, INK, false, 0.035)

func _draw_wheel(c: Vector2, a: float, r: float) -> void:
	draw_circle(c, r, Color("181615"))
	for k in 14:
		var an: float = a + k * TAU / 14
		draw_line(c + Vector2.from_angle(an) * r * .86, c + Vector2.from_angle(an) * r * 1.02, Color("2e2a27"), r * .18)
	draw_circle(c, r * .52, Color("7d8488"))
	for k in 5:
		var an: float = a + k * TAU / 5
		draw_line(c + Vector2.from_angle(an) * r * .12, c + Vector2.from_angle(an) * r * .48, Color("33383a"), r * .08)
	draw_circle(c, r * .14, Color("c8a040"))
	draw_arc(c, r, 0, TAU, 32, INK, 0.035)

func _draw_player(ps: Dictionary) -> void:
	var p: Vector2 = ps.pos
	var c := Color("d88a2e")
	draw_rect(Rect2(p.x - .2, p.y - .78, .14, .5), Color("3a3634"))
	draw_rect(Rect2(p.x + .06, p.y - .78, .14, .5), Color("3a3634"))
	draw_rect(Rect2(p.x - .24, p.y - .3, .48, .62), c)
	draw_rect(Rect2(p.x - .38, p.y - .2, .16, .45), Color("5a5f63"))
	draw_circle(Vector2(p.x, p.y + .52), .2, Color("d0c4a8"))
	draw_rect(Rect2(p.x - .02, p.y + .44, .2, .12), Color("1c2a30"))
	if ps.vel.y > 0.5 and not ps.grounded:
		draw_line(Vector2(p.x - .3, p.y - .25), Vector2(p.x - .3, p.y - .7), Color(1, .7, .2, .85), .12)
	draw_rect(Rect2(p.x - .24, p.y - .78, .48, 1.32), INK, false, 0.03)

func _draw_drone() -> void:
	var p: Vector2 = drone.pos
	if drone_beam != null:
		draw_line(p, drone_beam, Color(1, .4, .2, .85), .07)
		draw_circle(drone_beam, .14, Color(1, .8, .4, .7))
	if drone_rbeam != null:
		draw_line(p, drone_rbeam, Color(.5, 1, .7, .85), .06)
	draw_rect(Rect2(p.x - .3, p.y - .1, .6, .2), Color("d9a520"))
	draw_rect(Rect2(p.x - .3, p.y - .1, .6, .2), INK, false, .03)
	var spin := .3 * absf(sin(t * 40.0))
	for sx in [-.3, .3]:
		draw_line(Vector2(p.x + sx - spin, p.y + .18), Vector2(p.x + sx + spin, p.y + .18), Color("2a2d30"), .05)
	draw_circle(Vector2(p.x, p.y - .12), .06, Color("5fc8ff"))
