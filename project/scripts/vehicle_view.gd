class_name VehicleView
extends Node2D
## Draws the player vehicle in metres (parent is scaled by PPM with y flipped).

const PG := 0.5
const INK := Color("1a110b")
var state: Dictionary = {}
var parts: Array = []
var build_mode := false
var ghost: Dictionary = {}

func _draw() -> void:
	if state.is_empty():
		return
	var pos: Vector2 = state.pos
	var ang: float = state.angle
	# suspension struts
	for w in state.wheels:
		draw_line(w.mount, w.pos, Color("2a2d30"), 0.12)
		draw_line(w.mount, w.pos, Color("e2b030"), 0.05)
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
