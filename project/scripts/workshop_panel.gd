class_name WorkshopPanel
extends MenuWindow
## The Workshop window (C): each hand recipe as a card with its picture, what it makes, its cost as item icons (what you
## have of each in green or red) and a Craft button. Number keys still craft (1-9), C or Esc closes.

const ROW_H := 84.0

func _init() -> void:
	title = "WORKSHOP"
	hint = "click Craft or press its number · C close"
	win = Vector2(760, 440)

func _is_open() -> bool:
	return main.craft_open

func _close() -> void:
	main.craft_open = false

func _do(act: String, arg) -> void:
	if act == "craft":
		main.craft(int(arg))

func _known(r: Dictionary) -> bool:
	return main.research.salvage or main.research.unlocked(r.get("unlock", []))

func _draw_body(font: Font, area: Rect2) -> void:
	var rs: Array = Economy.RECIPES
	content_h = rs.size() * (ROW_H + 8.0)
	for i in rs.size():
		var r: Dictionary = rs[i]
		var row := Rect2(area.position.x, area.position.y + i * (ROW_H + 8.0) - scroll, area.size.x - 10.0, ROW_H)
		if not shown(row):
			continue
		var known := _known(r)
		var ok: bool = known and main.econ.affordable(r.cost)
		card(row, false, not ok)
		var pic := Rect2(row.position + Vector2(8, 8), Vector2(68, 68))
		draw_rect(pic, Color(0, 0, 0, 0.3))
		_glyph(pic.grow(-8), String(r.do), 1.0 if known else 0.4)
		var nm: String = String(r.n)
		var sub := ""
		if nm.contains("("):
			sub = nm.substr(nm.find("(") + 1).trim_suffix(")")
			nm = nm.substr(0, nm.find("(")).strip_edges()
		draw_string(font, row.position + Vector2(88, 24), "%d  %s" % [i + 1, nm], HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 220, 15, TEXT if known else DIM)
		if sub != "":
			draw_string(font, row.position + Vector2(88 + font.get_string_size("%d  %s" % [i + 1, nm], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 10, 24), sub, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 420, 11, DIM)
		var x: float = row.position.x + 88.0
		for k in r.cost:
			x = cost_item(font, Vector2(x, row.position.y + 38), String(k), int(r.cost[k]), 34.0)
		var br := Rect2(row.end.x - 118, row.position.y + 24, 106, 36)
		if not known:
			draw_string(font, Vector2(br.position.x - 20, br.position.y + 23), "needs research", HORIZONTAL_ALIGNMENT_RIGHT, br.size.x + 14, 12, WARN)
		else:
			button(br, "Craft", "craft", i, ok, GOOD if ok else AMBER, 14)

## a drawn picture for what a workshop recipe makes
func _glyph(r: Rect2, what: String, a: float) -> void:
	var c := r.get_center()
	var s: float = minf(r.size.x, r.size.y)
	var ink := Color(0.08, 0.06, 0.05, a)
	match what:
		"pick2":
			draw_line(c + Vector2(-s * 0.3, s * 0.38), c + Vector2(s * 0.18, -s * 0.18), Color(Color("8a5a34"), a), s * 0.1)
			var head := PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.42), c + Vector2(s * 0.42, -s * 0.05), c + Vector2(s * 0.3, s * 0.02), c + Vector2(-s * 0.05, -s * 0.28)])
			draw_colored_polygon(head, Color(Color("9aa4ac"), a))
			FastDraw.polyline(self, head + PackedVector2Array([head[0]]), ink, 2.0)
		"laser":
			var body := Rect2(c + Vector2(-s * 0.42, -s * 0.12), Vector2(s * 0.56, s * 0.24))
			draw_rect(body, Color(Color("5a6066"), a))
			draw_rect(body, ink, false, 2.0)
			draw_rect(Rect2(c + Vector2(-s * 0.3, s * 0.1), Vector2(s * 0.14, s * 0.28)), Color(Color("3a3e42"), a))
			draw_line(c + Vector2(s * 0.14, 0), c + Vector2(s * 0.46, 0), Color(Color("ff5040"), a), 3.0)
			draw_circle(c + Vector2(s * 0.46, 0), s * 0.06, Color(Color("ffb0a0"), a))
		"charges":
			for k in 3:
				var o := Vector2((k - 1) * s * 0.26, s * 0.08)
				draw_rect(Rect2(c + o - Vector2(s * 0.1, s * 0.25), Vector2(s * 0.2, s * 0.5)), Color(Color("c04030"), a))
				draw_rect(Rect2(c + o - Vector2(s * 0.1, s * 0.25), Vector2(s * 0.2, s * 0.5)), ink, false, 1.5)
			draw_line(c + Vector2(0, -s * 0.17), c + Vector2(s * 0.12, -s * 0.42), Color(TEXT, a), 2.0)
			draw_circle(c + Vector2(s * 0.12, -s * 0.42), s * 0.05, Color(AMBER, a))
		"repair_all":
			draw_line(c + Vector2(-s * 0.3, s * 0.3), c + Vector2(s * 0.15, -s * 0.15), Color(Color("9aa4ac"), a), s * 0.12)
			FastDraw.arc(self, c + Vector2(s * 0.22, -s * 0.22), s * 0.16, -2.2, 2.6, 16, Color(Color("9aa4ac"), a), s * 0.1)
		_:
			ItemIcon.draw(self, r, "part", a)
