class_name ItemIcon
## A drawn icon for each cargo item, made from what the item is: rocks and ore as lumps (in the ore's own colour),
## metals as ingots and plates, fluids as a jerry can or a drum, ammunition as rounds, wire as a coil, wood as logs,
## parts as a gear, anything else as a sack. Colours come from the item's name, so each reads apart at a glance.

static func _hue(id: String) -> Color:
	var h: float = float(abs(hash(id)) % 1000) / 1000.0
	return Color.from_hsv(h, 0.45, 0.75)

## the colour an item shows in: named materials get their own, the rest a hue from the name
static func colour(id: String) -> Color:
	var named := {"iron": Color("8a6a5a"), "copper": Color("c87a44"), "gold": Color("e0b840"), "coal": Color("2e2e30"),
		"coke": Color("4a4648"), "clay": Color("b47a58"), "sand": Color("d8c08a"), "stone": Color("8a8580"),
		"bauxite": Color("b4604a"), "sulfur": Color("d8d04a"), "salt": Color("e8e4dc"), "wood": Color("8a5a34"),
		"diesel": Color("c8a040"), "water": Color("5aa0d8"), "scrap": Color("7a7268"), "steel": Color("9aa4ac"),
		"rubber": Color("2a2a2a"), "latex": Color("e8e0c8"), "glass": Color("a8d8e0"), "uranium": Color("7ae05a")}
	for k in named:
		if id.find(k) >= 0:
			return named[k]
	return _hue(id)

static func draw(ci: CanvasItem, r: Rect2, id: String, a: float) -> void:
	var c: Color = colour(id)
	c.a = a
	var ink := Color(0.08, 0.06, 0.05, a)
	var cx: Vector2 = r.get_center()
	var w: float = r.size.x
	var h: float = r.size.y
	if Catalog.is_fluid(id):
		# a jerry can
		var body := Rect2(cx - Vector2(w * 0.26, h * 0.36), Vector2(w * 0.52, h * 0.78))
		ci.draw_rect(body, c)
		ci.draw_rect(body, ink, false, 2.0)
		ci.draw_rect(Rect2(body.position + Vector2(w * 0.3, -h * 0.12), Vector2(w * 0.12, h * 0.14)), c.darkened(0.3))
		ci.draw_line(body.position + Vector2(w * 0.06, h * 0.12), body.end - Vector2(w * 0.06, h * 0.12), Color(1, 1, 1, 0.25 * a), 2.0)
		ci.draw_line(Vector2(body.end.x - w * 0.06, body.position.y + h * 0.12), Vector2(body.position.x + w * 0.06, body.end.y - h * 0.12), Color(1, 1, 1, 0.25 * a), 2.0)
		return
	if id.find("ammo") >= 0 or id.find("shell") >= 0 or id.find("round") >= 0 or id.find("rocket") >= 0:
		for k in 3:
			var x: float = cx.x - w * 0.22 + k * w * 0.22
			ci.draw_rect(Rect2(Vector2(x - w * 0.07, cy(cx, h) - h * 0.05), Vector2(w * 0.14, h * 0.4)), Color("b88a3a", a))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.07, cy(cx, h) - h * 0.05), Vector2(x + w * 0.07, cy(cx, h) - h * 0.05), Vector2(x, cy(cx, h) - h * 0.3)]), Color("8a8a90", a))
		return
	if id.find("wire") >= 0 or id.find("cable") >= 0:
		for k in 4:
			ci.draw_arc(cx, w * (0.12 + k * 0.06), 0, TAU, 20, c, 3.0)
		return
	if id.find("wood") >= 0 or id.find("log") >= 0 or id.find("plank") >= 0:
		for k in 3:
			var y: float = cx.y - h * 0.22 + k * h * 0.2
			ci.draw_rect(Rect2(Vector2(cx.x - w * 0.36, y), Vector2(w * 0.72, h * 0.16)), c.darkened(0.1 * k))
			ci.draw_circle(Vector2(cx.x + w * 0.36, y + h * 0.08), h * 0.08, c.lightened(0.25))
		return
	if id.find("plate") >= 0 or id.find("sheet") >= 0 or id.find("panel") >= 0:
		for k in 3:
			var o := Vector2(-k * w * 0.06, -k * h * 0.08)
			var pr := Rect2(cx - Vector2(w * 0.34, h * 0.12) + o + Vector2(w * 0.06, h * 0.08), Vector2(w * 0.68, h * 0.24))
			ci.draw_rect(pr, c.lightened(0.08 * k))
			ci.draw_rect(pr, ink, false, 1.5)
		return
	if id.find("ingot") >= 0 or id.find("bar") >= 0 or id.find("rod") >= 0 or id.find("steel") >= 0:
		var pts := PackedVector2Array([cx + Vector2(-w * 0.36, h * 0.18), cx + Vector2(w * 0.36, h * 0.18), cx + Vector2(w * 0.26, -h * 0.12), cx + Vector2(-w * 0.26, -h * 0.12)])
		ci.draw_colored_polygon(pts, c)
		pts.append(pts[0])
		ci.draw_polyline(pts, ink, 1.5)
		return
	if id.find("gear") >= 0 or id.find("bolt") >= 0 or id.find("part") >= 0 or id.find("spring") >= 0:
		var rr: float = minf(w, h) * 0.32
		for k in 8:
			var ang: float = TAU * k / 8.0
			ci.draw_rect(Rect2(cx + Vector2.from_angle(ang) * rr - Vector2(rr * 0.18, rr * 0.18), Vector2(rr * 0.36, rr * 0.36)), c)
		ci.draw_circle(cx, rr * 0.85, c)
		ci.draw_circle(cx, rr * 0.3, Color(0.1, 0.08, 0.07, a))
		return
	if Catalog.is_bulk(id) or id.find("ore") >= 0 or id.find("coal") >= 0 or id == "dirt":
		# a heap of lumps
		for k in 5:
			var p := cx + Vector2((float(k % 3) - 1.0) * w * 0.2, (0.15 if k < 3 else -0.08) * h)
			var rad: float = minf(w, h) * (0.17 + 0.03 * float(k % 2))
			ci.draw_circle(p, rad, c.darkened(0.08 * (k % 3)))
			ci.draw_circle(p - Vector2(rad * 0.3, rad * 0.3), rad * 0.3, Color(1, 1, 1, 0.18 * a))
		return
	# a sack
	var sk := PackedVector2Array([cx + Vector2(-w * 0.3, h * 0.36), cx + Vector2(w * 0.3, h * 0.36), cx + Vector2(w * 0.24, -h * 0.2), cx + Vector2(w * 0.08, -h * 0.34), cx + Vector2(-w * 0.08, -h * 0.34), cx + Vector2(-w * 0.24, -h * 0.2)])
	ci.draw_colored_polygon(sk, c)
	sk.append(sk[0])
	ci.draw_polyline(sk, ink, 1.5)

static func cy(cx: Vector2, h: float) -> float:
	return cx.y + h * 0.1
