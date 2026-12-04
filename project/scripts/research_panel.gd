class_name ResearchPanel
extends MenuWindow
## The Research window (U): the labs and what they are working on (a progress bar), how much of the catalog you know
## (the collection), then every found part you could take apart as a card with its picture, and (games on the research
## tree) the nodes you can start, with their samples as item icons. Click Start, or press the card's number (1-9).

const ROW_H := 78.0
const TOP_H := 92.0
var _total := 0

func _init() -> void:
	title = "RESEARCH"
	hint = "click Start or press its number · U close"
	win = Vector2(820, 500)

func _is_open() -> bool:
	return main.research_open

func _close() -> void:
	main.research_open = false

func _options() -> Array:
	return main.research.options(main.econ, main.parts + main.camp.parts)

func _labs() -> int:
	return main.working_parts().filter(func(p): return Parts.def(p.t).role == "lab").size() + main.camp.parts.filter(func(p): return Parts.def(p.t).role == "lab").size()

func _do(act: String, arg) -> void:
	if act != "start":
		return
	var av := _options()
	var i: int = int(arg)
	if i >= av.size():
		return
	var o: Dictionary = av[i]
	var err: String = main.research.start_reverse(o.part) if o.kind == "re" else main.research.select(o.id, main.econ)
	main.hud.toast(err if err != "" else ("Started: " + o.name if o.kind == "re" else "Researching: " + o.name))

## every part there is to know (the collection's size)
func _catalog_total() -> int:
	if _total == 0:
		# what wrecks can turn up anywhere on the road (the deepest loot pool), plus what you start knowing
		Wrecks.roll_part(1.0e9, 0.5)
		var mt: int = Wrecks._loot_pool.keys().max()
		var ids := {}
		for e in Wrecks._loot_pool[mt]:
			ids[e[0]] = true
		for t in main.research.known:
			ids[t] = true
		_total = ids.size()
	return _total

func _draw_body(font: Font, area: Rect2) -> void:
	var rs = main.research
	# the labs, the current job and the collection (fixed at the top)
	var top := Rect2(area.position, Vector2(area.size.x, TOP_H - 10.0))
	draw_rect(top, Color(1, 1, 1, 0.035))
	draw_rect(top, Color(AMBER, 0.25), false, 1.0)
	var labs := _labs()
	draw_string(font, top.position + Vector2(12, 22), "Labs: %d" % labs, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT if labs > 0 else BAD)
	if labs == 0:
		draw_string(font, top.position + Vector2(90, 22), "build a Research Lab Mk1 on the ground (B, then G)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WARN)
	var job: String = rs.current_name() if rs.current != "" else "Nothing being researched"
	draw_string(font, top.position + Vector2(12, 46), job, HORIZONTAL_ALIGNMENT_LEFT, top.size.x * 0.55, 13, AMBER if rs.current != "" else DIM)
	if rs.current != "":
		var c: float = maxf(1.0, float(rs.cost(rs.current)))
		bar(Rect2(top.position.x + 12, top.position.y + 56, top.size.x * 0.55 - 12, 10), float(rs.rp) / c, Color(GOOD, 0.9))
		draw_string(font, Vector2(top.position.x + 12, top.position.y + 80), "%.1f / %d RP" % [rs.rp, int(c)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	else:
		draw_string(font, Vector2(top.position.x + 12, top.position.y + 66), "%.1f RP banked" % rs.bank, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	# the collection
	var cx: float = top.position.x + top.size.x * 0.6
	var known: int = rs.known.size()
	var total := _catalog_total()
	draw_string(font, Vector2(cx, top.position.y + 22), "COLLECTION", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	draw_string(font, Vector2(cx, top.position.y + 46), "%d of %d parts known" % [known, total], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
	bar(Rect2(cx, top.position.y + 56, top.end.x - cx - 14, 10), float(known) / maxf(1.0, float(total)), Color(AMBER, 0.9))
	draw_string(font, Vector2(cx, top.position.y + 80), "find parts in wrecks, take them apart here", HORIZONTAL_ALIGNMENT_LEFT, top.end.x - cx - 14, 11, DIM)
	# the options, scrolling under it
	var list := Rect2(area.position.x, area.position.y + TOP_H, area.size.x, area.size.y - TOP_H)
	var av := _options()
	content_h = TOP_H + av.size() * (ROW_H + 8.0)
	if av.is_empty():
		var msg: String = "Nothing to take apart. Salvage wrecks (hold F), loot raiders or trade to find parts you don't know yet." if rs.salvage else "Nothing to research right now."
		draw_string(font, Vector2(list.position.x, list.position.y + 40), msg, HORIZONTAL_ALIGNMENT_CENTER, list.size.x, 13, DIM)
		return
	for i in av.size():
		var row := Rect2(list.position.x, list.position.y + i * (ROW_H + 8.0) - scroll, list.size.x - 10.0, ROW_H)
		if row.position.y < list.position.y - 0.5 or not shown(row):
			continue
		var o: Dictionary = av[i]
		var on: bool = rs.current == o.id
		card(row, on)
		var num: String = ("%d" % (i + 1)) if i < 9 else ""
		if o.kind == "re":
			var t: String = o.part
			var d: Dictionary = Parts.def(t)
			part_pic(Rect2(row.position + Vector2(8, 7), Vector2(64, 64)), t)
			draw_string(font, row.position + Vector2(84, 24), "%s  %s" % [num, d.name], HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 240, 15, TEXT)
			var x: float = tag(font, row.position + Vector2(84, 34), "FOUND PART", GOOD) + 6.0
			tag(font, Vector2(x, row.position.y + 34), String(Parts.CATEGORIES[mini(main.build_home(t), Parts.CATEGORIES.size() - 1)]).to_upper().replace("_", " "), DIM)
			draw_string(font, row.position + Vector2(84, 68), "%d RP to learn · then make as many as you like" % int(rs.re_cost(t)), HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 240, 11, DIM)
		else:
			var n: Dictionary = o.node
			draw_rect(Rect2(row.position + Vector2(8, 7), Vector2(64, 64)), Color(0, 0, 0, 0.3))
			draw_string(font, row.position + Vector2(8, 46), "ERA %d" % int(n.era), HORIZONTAL_ALIGNMENT_CENTER, 64, 13, AMBER)
			draw_string(font, row.position + Vector2(84, 24), "%s  %s" % [num, n.name], HORIZONTAL_ALIGNMENT_LEFT, row.size.x - 240, 15, TEXT)
			draw_string(font, row.position + Vector2(84, 42), "%d RP · unlocks %d parts" % [int(rs.cost(n.id)), n.unlocks_parts.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
			var smp: Dictionary = n.cost.get("samples", {})
			if not smp.is_empty() and not rs.samples_paid.has(n.id):
				var x2: float = row.position.x + 260.0
				for k in smp:
					x2 = cost_item(font, Vector2(x2, row.position.y + 34), String(k), int(smp[k]), 30.0)
		var br := Rect2(row.end.x - 110, row.position.y + 21, 98, 36)
		if on:
			draw_string(font, Vector2(br.position.x, br.position.y + 23), "Working", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 13, GOOD)
		else:
			button(br, "Start", "start", i, labs > 0, GOOD, 14)
