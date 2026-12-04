class_name LogicPanel
extends MenuWindow
## The Logic window (O): each logic part on the rig as a card. Its inputs (A and B; a controller's in0..in3) each show
## the signal they read and its live value, with < > to change it; the operation; the constant (- +); the output it
## drives (< >) and its live value as a bar. A controller has Edit script. The keys still work (1-9 pick, TAB slot,
## [ ] input, - = output, , . constant, ; operation, ENTER script, O close).

const ROW_H := 104.0

func _init() -> void:
	title = "LOGIC"
	hint = "< > change an input or output · - + constant · O close"
	win = Vector2(940, 500)

func _is_open() -> bool:
	return main.logic_open

func _close() -> void:
	main.logic_open = false

func _src_label(k: String, c: Dictionary) -> String:
	if k == "const":
		return "constant %.1f" % float(c.k)
	if k.contains("@"):
		return k.get_slice("@", 0).replace("_", " ") + " " + k.get_slice(".", 1)
	return k.replace("_", " ")

func _val(k: String, c: Dictionary) -> float:
	return float(c.k) if k == "const" else float(main.logic.values.get(k, 0.0))

func _do(act: String, arg) -> void:
	var lp: Array = main.logic_parts()
	var i: int = int(arg[0])
	if i >= lp.size():
		return
	main.logic_sel = i
	var c: Dictionary = main.logic.cfg(lp[i])
	match act:
		"pick":
			pass
		"src":
			var srcs: Array = main.logic.sources()
			var f: String = arg[1]
			c[f] = srcs[(srcs.find(c.get(f, "const")) + int(arg[2]) + srcs.size()) % srcs.size()]
		"out":
			c.out = Logic.TARGETS[(Logic.TARGETS.find(c.out) + int(arg[1]) + Logic.TARGETS.size()) % Logic.TARGETS.size()]
		"k":
			c.k = float(c.k) + 0.5 * int(arg[1])
		"op":
			c.op = int(c.op) + 1
		"script":
			main._edit_script(c)

func _op_name(p: Dictionary, c: Dictionary) -> String:
	if p.t == "comparator":
		return Logic.CMP_OPS[int(c.op) % Logic.CMP_OPS.size()]
	if p.t == "math_unit":
		return Logic.MATH_OPS[int(c.op) % Logic.MATH_OPS.size()]
	if p.t == "axis_input":
		return "stick Y" if int(c.op) % 2 == 1 else "stick X"
	return ""

func _draw_body(font: Font, area: Rect2) -> void:
	var lp: Array = main.logic_parts()
	content_h = lp.size() * (ROW_H + 8.0) + 30.0
	if lp.is_empty():
		draw_string(font, Vector2(area.position.x, area.position.y + 60), "No logic parts on the rig.", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 16, TEXT)
		draw_string(font, Vector2(area.position.x, area.position.y + 86), "Find or research sensors, gates and controllers, then build them onto the rig (B).", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 13, DIM)
		return
	for i in lp.size():
		var p: Dictionary = lp[i]
		var c: Dictionary = main.logic.cfg(p)
		var row := Rect2(area.position.x, area.position.y + i * (ROW_H + 8.0) - scroll, area.size.x - 10.0, ROW_H)
		if not shown(row):
			continue
		var sel: bool = i == main.logic_sel
		card(row, sel)
		_btns.append([row, "pick", [i]])   # (the card's own buttons, added after it, are hit first)
		part_pic(Rect2(row.position + Vector2(8, 8), Vector2(56, 56)), String(p.t))
		var nm: String = Parts.def(p.t).name
		draw_string(font, row.position + Vector2(8, 84), "%d" % (i + 1) if i < 9 else "", HORIZONTAL_ALIGNMENT_CENTER, 56, 14, AMBER if sel else DIM)
		draw_string(font, row.position + Vector2(76, 20), nm, HORIZONTAL_ALIGNMENT_LEFT, 220, 14, AMBER if sel else TEXT)
		var op := _op_name(p, c)
		if op != "":
			button(Rect2(row.position.x + 76, row.position.y + 30, 96, 24), op, "op", [i], true, CYAN, 12)
		if c.has("error"):
			draw_string(font, row.position + Vector2(76, 96), "ERROR " + String(c.error), HORIZONTAL_ALIGNMENT_LEFT, 300, 11, BAD)
		# inputs
		var fields: Array = ["a", "b", "c", "d"] if String(p.t).begins_with("controller") else ["a", "b"]
		var labels: Array = ["in0", "in1", "in2", "in3"] if fields.size() == 4 else ["A", "B"]
		var x0: float = row.position.x + 300.0
		var cw: float = 196.0 if fields.size() == 2 else 142.0
		var slot: int = int(c.get("slot", 0))
		for k in fields.size():
			var f: String = fields[k]
			var cell := Rect2(x0 + (k % 2) * (cw + 6.0), row.position.y + 8 + (k / 2) * 46.0, cw, 40)
			var src: String = String(c.get(f, "const"))
			draw_rect(cell, Color(CYAN, 0.08) if k == slot else Color(0, 0, 0, 0.2))
			draw_rect(cell, Color(CYAN, 0.6 if k == slot else 0.2), false, 1.0)
			draw_string(font, cell.position + Vector2(6, 14), labels[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CYAN)
			draw_string(font, cell.position + Vector2(30, 14), _src_label(src, c), HORIZONTAL_ALIGNMENT_LEFT, cell.size.x - 82, 11, TEXT)
			draw_string(font, cell.position + Vector2(30, 32), "%.2f" % _val(src, c), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOOD)
			button(Rect2(cell.end.x - 48, cell.position.y + 8, 22, 24), "<", "src", [i, f, -1], true, CYAN, 12)
			button(Rect2(cell.end.x - 24, cell.position.y + 8, 22, 24), ">", "src", [i, f, 1], true, CYAN, 12)
		# constant
		if fields.size() == 2:
			var kc := Rect2(row.position.x + 76, row.position.y + 62, 160, 26)
			draw_string(font, Vector2(kc.position.x, kc.position.y + 17), "const %.1f" % float(c.k), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
			button(Rect2(kc.position.x + 84, kc.position.y, 26, 24), "-", "k", [i, -1], true, CYAN, 14)
			button(Rect2(kc.position.x + 114, kc.position.y, 26, 24), "+", "k", [i, 1], true, CYAN, 14)
		else:
			button(Rect2(row.position.x + 76, row.position.y + 62, 110, 26), "Edit script", "script", [i], true, AMBER, 12)
			var ex: String = String(c.get("expr", ""))
			if ex != "":
				draw_string(font, row.position + Vector2(192, 80), ex, HORIZONTAL_ALIGNMENT_LEFT, 100, 10, DIM)
		# arrow to the output
		var ox: float = x0 + 2.0 * (cw + 6.0) + 4.0
		arrow(Vector2(ox, row.position.y + 30), 18.0, AMBER)
		var oc := Rect2(ox + 30, row.position.y + 8, row.end.x - ox - 40, 40)
		draw_rect(oc, Color(AMBER, 0.08))
		draw_rect(oc, Color(AMBER, 0.5), false, 1.0)
		draw_string(font, oc.position + Vector2(6, 14), "OUT", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, AMBER)
		draw_string(font, oc.position + Vector2(36, 14), String(c.out).replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, oc.size.x - 90, 11, TEXT)
		button(Rect2(oc.end.x - 48, oc.position.y + 8, 22, 24), "<", "out", [i, -1], true, AMBER, 12)
		button(Rect2(oc.end.x - 24, oc.position.y + 8, 22, 24), ">", "out", [i, 1], true, AMBER, 12)
		var q: float = float(p.get("logic_q", 0.0))
		draw_string(font, Vector2(oc.position.x, oc.end.y + 20), "= %.2f" % q, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOOD)
		bar(Rect2(oc.position.x + 60, oc.end.y + 10, oc.size.x - 60, 8), clampf(absf(q), 0.0, 1.0), Color(GOOD, 0.9))
	# live sensor readings at the bottom of the list
	var sens := []
	for k in main.logic.values:
		if String(k).contains("@"):
			sens.append("%s %.1f" % [String(k).get_slice("@", 0).replace("_", " ") + "." + String(k).get_slice(".", 1), main.logic.values[k]])
	if not sens.is_empty():
		var sy: float = area.position.y + lp.size() * (ROW_H + 8.0) - scroll + 16.0
		if sy < area.end.y and sy > area.position.y:
			draw_string(font, Vector2(area.position.x, sy), "sensors: " + ", ".join(sens.slice(0, 8)), HORIZONTAL_ALIGNMENT_LEFT, area.size.x, 11, DIM)
