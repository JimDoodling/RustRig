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
var t := 0.0

func _process(delta: float) -> void:
	t += delta

func _draw() -> void:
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
		if p.t != "drillarm" or p.get("ext", 0.0) <= 0.02:
			continue
		var e: float = p.ext
		var piv: Vector2 = state.pos + Vector2(p.x * PG - .1, p.y * PG + .15).rotated(state.angle)
		var tip: Vector2 = state.pos + Vector2(p.x * PG - .1 - 2.4 * e, p.y * PG + .15 + .35 * e).rotated(state.angle)
		draw_line(piv, tip, INK, .2)
		draw_line(piv, tip, Color("d9a520"), .12)
		var bot := Vector2(tip.x, tip.y - p.get("len", 0.0) - .4)
		draw_line(tip, bot, Color("2a2d30"), .14)
		var sp: float = p.get("spin", 0.0)
		draw_colored_polygon(PackedVector2Array([bot + Vector2(-.22, .2), bot + Vector2(.22, .2), bot + Vector2(0, -.25)]), Color("9a9fa3"))
		draw_line(bot + Vector2(-.18 * cos(sp), .1), bot + Vector2(.18 * cos(sp), -.05), INK, .04)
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
	# chassis parts
	draw_set_transform(pos, ang, Vector2.ONE)
	if build_mode:
		for gx in range(-12, 13):
			draw_line(Vector2(gx * PG + .25, -6), Vector2(gx * PG + .25, 8), Color(0.37, 0.94, 0.88, 0.15), 0.02)
		for gy in range(-12, 17):
			draw_line(Vector2(-6, gy * PG + .25), Vector2(6.25, gy * PG + .25), Color(0.37, 0.94, 0.88, 0.15), 0.02)
	for p in parts:
		if Parts.DEFS[p.t].has("wheel_r"):
			continue
		_draw_part(p, 1.0)
	if not ghost.is_empty():
		var d: Dictionary = Parts.DEFS[ghost.t]
		var c := Color(0.37, 0.94, 0.88, 0.45) if ghost.ok else Color(1, 0.3, 0.25, 0.45)
		if d.has("wheel_r"):
			draw_circle(Vector2(ghost.x * PG, ghost.y * PG), d.wheel_r, c)
		else:
			draw_rect(Rect2(ghost.x * PG - .25, ghost.y * PG - .25, .5, .5), c)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# wheels
	for w in state.wheels:
		_draw_wheel(w.pos, w.angle, w.r)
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

func _draw_part(p: Dictionary, alpha: float) -> void:
	var d: Dictionary = Parts.DEFS[p.t]
	var c: Color = d.color
	var health: float = clampf(p.get("hp_left", d.hp) / d.hp, 0.0, 1.0)
	c = c.lerp(Color("5a1e14"), (1.0 - health) * 0.7)
	c.a = alpha
	var x: float = p.x * PG - .25
	var y: float = p.y * PG - .25
	var shape: String = d.get("shape", "box")
	if shape == "wedge":
		var base := [Vector2(-.25, -.25), Vector2(.25, -.25), Vector2(-.25, .25)]
		var pts := PackedVector2Array()
		for v in base:
			pts.append(Vector2(p.x * PG, p.y * PG) + v.rotated(-p.get("rot", 0) * PI / 2))
		draw_colored_polygon(pts, c)
		pts.append(pts[0])
		draw_polyline(pts, INK, 0.035)
		return
	var h: float = 0.25 if shape == "half" else 0.5
	if p.t != "ladder":
		draw_rect(Rect2(x, y, .5, h), c)
	match p.t:
		"frame":
			draw_line(Vector2(x + .05, y + .05), Vector2(x + .45, y + .45), Color(0.12, 0.12, 0.12, 0.6), 0.03)
			draw_line(Vector2(x + .45, y + .05), Vector2(x + .05, y + .45), Color(0.12, 0.12, 0.12, 0.6), 0.03)
		"cockpit":
			draw_rect(Rect2(x + .12, y + .2, .32, .24), Color("1c2a30"))
			draw_circle(Vector2(x + .28, y + .3), .07, Color("d0c4a8"))
		"engine":
			for k in 4:
				draw_rect(Rect2(x + .08 + k * .1, y + .1, .05, .3), Color("262321"))
		"cargo":
			for k in range(1, 6):
				draw_line(Vector2(x + k * .08, y + .04), Vector2(x + k * .08, y + .46), Color(0, 0, 0, 0.35), 0.02)
		"armor":
			draw_rect(Rect2(x, y + .44, .5, .06), Color(1, 1, 1, 0.12))
		"winch":
			draw_circle(Vector2(x + .25, y + .25), .17, Color("3a2e1e"))
			draw_arc(Vector2(x + .25, y + .25), .12, 0, TAU, 16, Color("c8a040"), .04)
		"piston":
			draw_rect(Rect2(x + .15, y + .1, .2, .3), Color("2a2d30"))
		"thruster":
			var dir := Vector2.from_angle(-p.get("rot", 0) * PI / 2)
			var cc := Vector2(x + .25, y + .25)
			draw_line(cc, cc - dir * .3, Color("2a2d30"), .3)
			if thrusting:
				var fl := .5 + .25 * sin(t * 40.0)
				draw_line(cc - dir * .35, cc - dir * (.35 + fl), Color(1, .7, .2, .9), .22)
				draw_line(cc - dir * .35, cc - dir * (.35 + fl * .6), Color(1, 1, .8, .9), .1)
		"rotor":
			var hub := Vector2(x + .25, y + .55)
			draw_line(Vector2(x + .25, y + .4), hub, INK, .06)
			var spread: float = 1.1 * absf(cos(t * (30.0 if rotor_on else 0.0)))
			draw_line(hub - Vector2(spread, 0), hub + Vector2(spread, 0), Color("2a2d30"), .07)
		"turret", "cannon", "missile":
			var cc := Vector2(x + .25, y + .45)
			var aim: float = p.get("aim", 0.0)
			var blen: float = 0.75 if p.t == "cannon" else 0.5
			if p.t == "missile":
				draw_rect(Rect2(x + .05, y + .25, .4, .25), Color("2e3328"))
				for k in 3:
					draw_circle(Vector2(x + .13 + k * .12, y + .42), .04, Color("c83020"))
			else:
				draw_line(cc, cc + Vector2.from_angle(aim) * blen, INK, 0.16 if p.t == "cannon" else 0.09)
				draw_circle(cc, .17 if p.t == "cannon" else .13, Color("2e3134"))
				if p.get("flash", 0.0) > 0.0:
					draw_circle(cc + Vector2.from_angle(aim) * (blen + .12), .14, Color(1, .85, .4, .9))
		"ladder":
			draw_line(Vector2(x + .08, y), Vector2(x + .08, y + .5), Color("6a5a40"), .05)
			draw_line(Vector2(x + .42, y), Vector2(x + .42, y + .5), Color("6a5a40"), .05)
			for k in 3:
				draw_line(Vector2(x + .08, y + .1 + k * .15), Vector2(x + .42, y + .1 + k * .15), Color("8a7a58"), .04)
			return
		"crusher":
			for k in 3:
				draw_circle(Vector2(x + .12 + k * .13, y + .25), .07, Color("2a2420"))
		"solar":
			for k in 3:
				draw_line(Vector2(x + .05 + k * .15, y + .02), Vector2(x + .05 + k * .15, y + .23), Color("6a8ac8"), .02)
		"drillarm":
			draw_rect(Rect2(x + .04, y + .04, .42, .42), Color("3a3634"))
			draw_circle(Vector2(x + .4, y + .4), .06, Color("d9a520"))
		"smelter":
			draw_rect(Rect2(x + .1, y + .08, .3, .2), Color("2a1e16"))
			draw_rect(Rect2(x + .16, y + .12, .18, .1), Color(1, .5 + .2 * sin(t * 3.0), .15, .9))
			draw_rect(Rect2(x + .32, y + .3, .1, .2), Color("3a3634"))
		"dronebay":
			draw_rect(Rect2(x + .05, y + .3, .4, .15), Color("2a3036"))
			if drone_docked:
				draw_rect(Rect2(x + .13, y + .38, .24, .08), Color("d9a520"))
			draw_circle(Vector2(x + .4, y + .12), .04, Color("6fe06f") if drone_docked else Color("5fc8ff"))
		"battery":
			draw_rect(Rect2(x + .1, y + .1, .3, .3), Color("1e2e1e"))
			draw_rect(Rect2(x + .2, y + .4, .1, .06), Color("c8a040"))
		"fueltank":
			draw_circle(Vector2(x + .25, y + .25), .18, Color("5a2a1e"))
			draw_rect(Rect2(x + .2, y + .4, .1, .08), Color("2a2d30"))
		"hover":
			draw_rect(Rect2(x + .05, y, .4, .1), Color(.4, .9, 1, .5 + .3 * sin(t * 6.0)))
	draw_rect(Rect2(x, y, .5, h), INK, false, 0.035)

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
