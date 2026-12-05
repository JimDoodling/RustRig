class_name MachinePanel
extends Control
## The Machines window (K), drawn: every machine on the rig and at camp as a card on the left (its picture, where it
## is, what it is making or why it is stuck, a progress bar); the picked one on the right with its recipe as item
## icons (inputs -> outputs, what you have of each), a progress bar and Stop, then every recipe it knows as a card to
## click. The keys still work: 1-9 pick a machine, [ ] change recipe, 0 stop, K or Esc close.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const GOOD := Color("8fd18a")
const BAD := Color("ff8060")
const BG := Color(0.06, 0.05, 0.04, 0.96)
const W := 900.0
const H := 470.0
const HEAD := 40.0
const LIST_W := 280.0
const CARD_H := 66.0
const REC_H := 58.0

var main = null
var _btns: Array = []        # [Rect2, action, arg]
var _list_scroll := 0.0
var _rec_scroll := 0.0
var _hover := -1
var _tex := {}
var thumbs: VehicleView       # draws machines that have no painted art with the game's own part drawing
var _thumb_list := []
var grip := PanelGrip.new("machines", "size", Vector2(560, 300))   # drag an empty spot to move, the corner to resize

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	thumbs = VehicleView.new()
	if main != null and main.has_method("grade_material"):
		thumbs.material = main.grade_material()
	add_child(thumbs)

func _process(_dt: float) -> void:
	var on: bool = main != null and main.prod_open
	if on != visible:
		visible = on
		if on:
			PanelGrip.bring_to_front(self)
	if not visible:
		return
	var vp := get_viewport_rect().size
	var sz := grip.size_for(self, Vector2(minf(W, vp.x - 16.0), minf(H, vp.y - Toolbar.H - 120.0)))
	grip.place(self, Vector2(floor((vp.x - sz.x) / 2.0), floor(maxf(8.0, (vp.y - Toolbar.H - 60.0 - sz.y) / 2.0 + 30.0))), sz)
	queue_redraw()

# ---------------- data ----------------
func _machines() -> Array:
	return main.all_machines()

func _recipe(p: Dictionary) -> Dictionary:
	return Catalog.recipes.get(String(p.get("recipe", "")), {})

func _recipes_of(p: Dictionary) -> Array:
	return main.production.recipes_for(String(Parts.def(p.t).stats.get("machine_class", "")))

func _have(k: String) -> int:
	return int(main.econ.cargo.get(k, 0))

func _affordable(r: Dictionary) -> bool:
	for k in r.get("inputs", {}):
		if _have(k) < int(r.inputs[k]):
			return false
	return true

func _recipe_name(r: Dictionary) -> String:
	var outs := []
	for k in r.get("outputs", {}):
		outs.append(Catalog.item_name(k))
	return " + ".join(outs)

## [colour, text] for a machine's state
func _status(p: Dictionary) -> Array:
	var r := _recipe(p)
	if r.is_empty():
		return [DIM, "idle: pick a recipe"]
	if String(p.get("blocked", "")) != "":
		return [BAD, "short of " + Catalog.item_name(String(p.blocked))]
	return [GOOD, "making " + _recipe_name(r)]

func _progress(p: Dictionary) -> float:
	var r := _recipe(p)
	if r.is_empty():
		return 0.0
	return clampf(float(p.get("prog", 0.0)) / maxf(0.01, float(r.get("time_s", 1.0))), 0.0, 1.0)

# ---------------- layout ----------------
func _list_rect() -> Rect2:
	return Rect2(10, HEAD + 6, LIST_W, size.y - HEAD - 16)

func _card_rect(i: int) -> Rect2:
	var lr := _list_rect()
	return Rect2(lr.position.x, lr.position.y + i * (CARD_H + 6.0) - _list_scroll, lr.size.x, CARD_H)

func _detail_rect() -> Rect2:
	var x: float = LIST_W + 24.0
	return Rect2(x, HEAD + 6, size.x - x - 10.0, size.y - HEAD - 16)

func _rec_area() -> Rect2:
	var dr := _detail_rect()
	return Rect2(dr.position.x, dr.position.y + 196.0, dr.size.x, dr.size.y - 196.0)

func _rec_cols() -> int:
	return 2 if _rec_area().size.x > 420.0 else 1

func _rec_rect(i: int) -> Rect2:
	var ra := _rec_area()
	var cols := _rec_cols()
	var cw: float = (ra.size.x - (cols - 1) * 8.0) / cols
	return Rect2(ra.position.x + (i % cols) * (cw + 8.0), ra.position.y + 24.0 + (i / cols) * (REC_H + 6.0) - _rec_scroll, cw, REC_H)

# ---------------- input ----------------
func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseMotion:
		_hover = -1
		var ms := _machines()
		for i in ms.size():
			if _card_rect(i).has_point(event.position) and _list_rect().has_point(event.position):
				_hover = i
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		var at: Vector2 = event.position
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var d: float = -40.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 40.0
			if _list_rect().has_point(at):
				_list_scroll = clampf(_list_scroll + d, 0.0, maxf(0.0, _machines().size() * (CARD_H + 6.0) - _list_rect().size.y))
			elif _rec_area().has_point(at):
				var ms := _machines()
				var n: int = _recipes_of(ms[main.prod_sel][1]).size() if main.prod_sel < ms.size() else 0
				var rows: int = int(ceil(float(n) / _rec_cols()))
				_rec_scroll = clampf(_rec_scroll + d, 0.0, maxf(0.0, 24.0 + rows * (REC_H + 6.0) - _rec_area().size.y))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var hit := false
			for b in _btns:
				if b[0].has_point(at):
					_do(b[1], b[2])
					hit = true
					break
			if not hit:
				grip.start_move(self, event)
		accept_event()
	elif event is InputEventMouseButton:
		accept_event()

func _do(act: String, arg) -> void:
	var ms := _machines()
	match act:
		"close":
			main.prod_open = false
		"pick":
			main.prod_sel = int(arg)
			_rec_scroll = 0.0
		"stop":
			if main.prod_sel < ms.size():
				main.cycle_recipe(ms[main.prod_sel][1], 0)
		"recipe":
			if main.prod_sel < ms.size():
				var p: Dictionary = ms[main.prod_sel][1]
				if String(p.get("recipe", "")) != String(arg):
					p["recipe"] = String(arg)
					p["prog"] = 0.0
					p["blocked"] = ""

# ---------------- drawing ----------------
func _draw() -> void:
	_btns = []
	_thumb_list = []
	_draw_all()
	PanelGrip.draw_corner(self, size)
	thumbs.thumbs = _thumb_list
	thumbs.queue_redraw()

func _draw_all() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, size), Color(AMBER, 0.55), false, 1.5)
	draw_rect(Rect2(0, 0, size.x, HEAD), Color(AMBER, 0.08))
	draw_string(font, Vector2(14, 27), "MACHINES", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	draw_string(font, Vector2(130, 26), "1-9 pick · [ ] recipe · 0 stop · K close", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	var xr := Rect2(size.x - 36, 7, 26, 26)
	draw_rect(xr, Color(1, 1, 1, 0.05))
	draw_rect(xr, Color(AMBER, 0.5), false, 1.0)
	draw_line(xr.position + Vector2(8, 8), xr.end - Vector2(8, 8), TEXT, 2.0)
	draw_line(Vector2(xr.end.x - 8, xr.position.y + 8), Vector2(xr.position.x + 8, xr.end.y - 8), TEXT, 2.0)
	_btns.append([xr, "close", null])
	var ms := _machines()
	if ms.is_empty():
		draw_string(font, Vector2(0, size.y / 2.0 - 10), "No machines yet.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, TEXT)
		draw_string(font, Vector2(0, size.y / 2.0 + 16), "Build a Workbench Mk1 on the ground: B, then G, Industry.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, DIM)
		return
	main.prod_sel = clampi(main.prod_sel, 0, ms.size() - 1)
	_draw_list(font, ms)
	draw_line(Vector2(LIST_W + 16, HEAD + 8), Vector2(LIST_W + 16, size.y - 10), Color(AMBER, 0.2), 1.0)
	_draw_detail(font, ms[main.prod_sel][0], ms[main.prod_sel][1])

func _draw_list(font: Font, ms: Array) -> void:
	var lr := _list_rect()
	for i in ms.size():
		var r := _card_rect(i)
		if r.end.y < lr.position.y or r.position.y > lr.end.y:
			continue
		if r.position.y < lr.position.y or r.end.y > lr.end.y:
			continue   # (whole cards only: no clipping in _draw)
		var p: Dictionary = ms[i][1]
		var sel: bool = i == main.prod_sel
		draw_rect(r, Color(AMBER, 0.16) if sel else (Color(1, 1, 1, 0.07) if i == _hover else Color(1, 1, 1, 0.03)))
		draw_rect(r, Color(AMBER, 0.9) if sel else Color(AMBER, 0.2), false, 2.0 if sel else 1.0)
		_part_pic(Rect2(r.position + Vector2(6, 6), Vector2(54, 54)), String(p.t))
		draw_string(font, r.position + Vector2(68, 20), "%d  %s" % [i + 1, Parts.def(p.t).name], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 74, 13, AMBER if sel else TEXT)
		_tag(font, Vector2(r.end.x - 40, r.position.y + 8), String(ms[i][0]))
		var st := _status(p)
		draw_string(font, r.position + Vector2(68, 39), st[1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 74, 11, st[0])
		var bar := Rect2(r.position.x + 68, r.position.y + 48, r.size.x - 78, 6)
		draw_rect(bar, Color(1, 1, 1, 0.08))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * _progress(p), bar.size.y)), Color(st[0], 0.9))
		_btns.append([r, "pick", i])

func _tag(font: Font, at: Vector2, where: String) -> void:
	var r := Rect2(at, Vector2(34, 16))
	var c: Color = Color("7fb8d8") if where == "camp" else AMBER
	draw_rect(r, Color(c, 0.15))
	draw_rect(r, Color(c, 0.6), false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + 12), where.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, c)

func _draw_detail(font: Font, where: String, p: Dictionary) -> void:
	var dr := _detail_rect()
	var d: Dictionary = Parts.def(p.t)
	_part_pic(Rect2(dr.position, Vector2(64, 64)), String(p.t))
	draw_string(font, dr.position + Vector2(76, 22), d.name, HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 180, 17, AMBER)
	_tag(font, Vector2(dr.position.x + 76, dr.position.y + 32), where)
	var st := _status(p)
	draw_string(font, dr.position + Vector2(118, 45), st[1], HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 220, 13, st[0])
	var r := _recipe(p)
	# Stop
	var sr := Rect2(dr.end.x - 84, dr.position.y + 4, 84, 28)
	var stoppable: bool = not r.is_empty()
	draw_rect(sr, Color(BAD, 0.15) if stoppable else Color(1, 1, 1, 0.03))
	draw_rect(sr, Color(BAD, 0.7) if stoppable else Color(DIM, 0.3), false, 1.0)
	draw_string(font, Vector2(sr.position.x, sr.position.y + 19), "Stop (0)", HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 13, TEXT if stoppable else DIM)
	if stoppable:
		_btns.append([sr, "stop", null])
	# the current recipe, big: inputs -> outputs, with what you have of each
	var box := Rect2(dr.position.x, dr.position.y + 74, dr.size.x, 112)
	draw_rect(box, Color(1, 1, 1, 0.035))
	draw_rect(box, Color(AMBER, 0.25), false, 1.0)
	if r.is_empty():
		draw_string(font, Vector2(box.position.x, box.position.y + 52), "Idle. Pick a recipe below.", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 15, DIM)
	else:
		var x: float = box.position.x + 12.0
		for k in r.inputs:
			x = _item_big(font, Vector2(x, box.position.y + 8), String(k), int(r.inputs[k]), true) + 8.0
		_arrow(Vector2(x + 4, box.position.y + 34), 30.0, AMBER)
		x += 46.0
		for k in r.outputs:
			x = _item_big(font, Vector2(x, box.position.y + 8), String(k), int(r.outputs[k]), false) + 8.0
		var info := "%.0f s" % float(r.get("time_s", 0.0))
		if float(r.get("power_kw", 0.0)) > 0.0:
			info += " · %d kW" % int(r.power_kw)
		draw_string(font, Vector2(box.end.x - 140, box.position.y + 24), info, HORIZONTAL_ALIGNMENT_RIGHT, 128, 12, DIM)
		var bar := Rect2(box.position.x + 12, box.end.y - 14, box.size.x - 24, 8)
		draw_rect(bar, Color(1, 1, 1, 0.08))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * _progress(p), bar.size.y)), Color(st[0], 0.95))
		draw_string(font, Vector2(box.end.x - 140, box.end.y - 20), "%d%%" % int(_progress(p) * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, 128, 12, TEXT)
	# every recipe it knows
	var ra := _rec_area()
	var rs := _recipes_of(p)
	draw_string(font, Vector2(ra.position.x, ra.position.y + 15), "RECIPES (%d) · click one to make it" % rs.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	if rs.is_empty():
		draw_string(font, Vector2(ra.position.x, ra.position.y + 50), "None researched for this machine yet (U).", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, DIM)
	for i in rs.size():
		var rr := _rec_rect(i)
		if rr.position.y < ra.position.y + 20.0 or rr.end.y > ra.end.y:
			continue
		_recipe_card(font, rr, rs[i], String(rs[i].id) == String(p.get("recipe", "")))
	var rows: int = int(ceil(float(rs.size()) / _rec_cols()))
	if 24.0 + rows * (REC_H + 6.0) > ra.size.y:
		draw_string(font, Vector2(ra.position.x, ra.position.y + 15), "scroll for more", HORIZONTAL_ALIGNMENT_RIGHT, ra.size.x, 11, DIM)

func _recipe_card(font: Font, r: Rect2, rc: Dictionary, on: bool) -> void:
	var ok := _affordable(rc)
	draw_rect(r, Color(AMBER, 0.16) if on else Color(1, 1, 1, 0.04))
	draw_rect(r, Color(AMBER, 0.9) if on else Color(AMBER, 0.2), false, 2.0 if on else 1.0)
	var x: float = r.position.x + 6.0
	var y: float = r.position.y + 5.0
	for k in rc.inputs:
		x = _item_small(font, Vector2(x, y), String(k), int(rc.inputs[k]), true) + 2.0
	_arrow(Vector2(x + 2, y + 15), 16.0, AMBER if ok else DIM)
	x += 24.0
	for k in rc.outputs:
		x = _item_small(font, Vector2(x, y), String(k), int(rc.outputs[k]), false) + 2.0
	draw_string(font, Vector2(r.position.x + 6, r.end.y - 6), _recipe_name(rc), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60, 11, TEXT if ok else DIM)
	draw_string(font, Vector2(r.end.x - 54, r.end.y - 6), "%.0f s" % float(rc.get("time_s", 0.0)), HORIZONTAL_ALIGNMENT_RIGHT, 48, 10, DIM)
	_btns.append([r, "recipe", String(rc.id)])

## a big item: icon, how many it takes or makes, and (inputs) what you have of it. Returns its right edge
func _item_big(font: Font, at: Vector2, id: String, n: int, input: bool) -> float:
	var ir := Rect2(at, Vector2(46, 46))
	draw_rect(ir, Color(0, 0, 0, 0.25))
	ItemIcon.draw(self, ir.grow(-4), id, 1.0)
	draw_string(font, Vector2(ir.end.x - 30, ir.end.y - 3), "x%d" % n, HORIZONTAL_ALIGNMENT_RIGHT, 28, 12, TEXT)
	var label: String = Catalog.item_name(id)
	var w: float = maxf(46.0, minf(110.0, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x))
	draw_string(font, Vector2(at.x, at.y + 60), label, HORIZONTAL_ALIGNMENT_LEFT, w, 11, TEXT)
	if input:
		var have := _have(id)
		draw_string(font, Vector2(at.x, at.y + 74), "have %d" % have, HORIZONTAL_ALIGNMENT_LEFT, w, 10, GOOD if have >= n else BAD)
	return at.x + w

## a small item: icon with its count. Returns its right edge
func _item_small(font: Font, at: Vector2, id: String, n: int, input: bool) -> float:
	var ir := Rect2(at, Vector2(30, 30))
	ItemIcon.draw(self, ir.grow(-2), id, 1.0)
	var c: Color = TEXT
	if input:
		c = GOOD if _have(id) >= n else BAD
	draw_string(font, Vector2(ir.end.x - 1, ir.end.y - 2), "%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)
	return ir.end.x + 12.0

func _arrow(at: Vector2, w: float, c: Color) -> void:
	draw_line(at, at + Vector2(w, 0), c, 3.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(w + 6, 0), at + Vector2(w - 4, -7), at + Vector2(w - 4, 7)]), c)

## a part's painted art if it has some, else a block in its colour
func _part_pic(r: Rect2, t: String) -> void:
	draw_rect(r, Color(0, 0, 0, 0.3))
	if not _tex.has(t):
		var st: Dictionary = Parts.def(t).get("stats", {})
		var path: String = String(st.get("art", ""))
		_tex[t] = load(path) if path != "" and ResourceLoader.exists(path) else null
	var tex: Texture2D = _tex[t]
	if tex != null:
		var ts := Vector2(tex.get_width(), tex.get_height())
		var ds: Vector2 = ts * minf((r.size.x - 6) / ts.x, (r.size.y - 6) / ts.y)
		draw_texture_rect(tex, Rect2(r.get_center() - ds * 0.5, ds), false)
		return
	# fit the footprint into the box (as the build window's tiles do); the VehicleView child draws the part
	var d: Dictionary = Parts.def(t)
	var box := r.grow(-4)
	var wm: float = d.w * Parts.PG
	var hm: float = d.h * Parts.PG
	var sc: float = minf(box.size.x / wm, box.size.y / hm)
	_thumb_list.append({"t": t, "origin": Vector2(box.position.x + (box.size.x - wm * sc) / 2.0, box.position.y + (box.size.y + hm * sc) / 2.0), "s": sc, "alpha": 1.0})
