class_name ItemBrowser
extends Control
## Everything you own, in one window (J), laid out like a space-trading game's asset browser:
##   left:   locations (All items; the rig: cargo hold, installed parts, backpack; the parts hangar and the crates
##           packed in it; the camp), each with how many entries it holds
##   top:    a search box (name, group or location) and group chips (Raw & ore, Materials, Components, Fluids, Ammo,
##           Parts; with Parts on, a second row of part families). Chips combine; "All" clears them
##   middle: a list (sortable: click a column title, again to reverse) or a grid of tiles (the List/Grid button)
##   bottom: totals for what is shown, and the selected entry's details and actions (cargo: dump some, or all)
## "Cargo grid" opens the old hand-arranged cargo grid (InventoryPanel). J, Esc or Close shuts it.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const BG := Color(0.07, 0.06, 0.05, 0.96)
const PANE := Color(0.1, 0.085, 0.07, 0.95)

const LEFT_W := 210.0
const ROW_H := 28.0
const TILE := 86.0
const GAP := 6.0
const HEAD_Y := 44.0

## [key, label, indent]; a parent row shows its own entries and its children's
const LOCATIONS := [["all", "All items", 0], ["rig_all", "Rig", 0], ["cargo", "Cargo hold", 1], ["rig", "Installed parts", 1],
	["pack", "Backpack", 1], ["hangar_all", "Parts hangar", 0], ["hangar", "Spare parts", 1], ["crates", "Packed in crates", 1],
	["camp", "Camp", 0]]
const LOC_CHILDREN := {"all": ["cargo", "rig", "pack", "hangar", "crates", "camp"], "rig_all": ["cargo", "rig", "pack"],
	"hangar_all": ["hangar", "crates"]}
const LOC_NAME := {"cargo": "Rig: cargo hold", "rig": "Rig: installed", "pack": "Backpack", "hangar": "Parts hangar",
	"crates": "Hangar: in a crate", "camp": "Camp"}
const LOC_COL := {"cargo": Color("ffb347"), "rig": Color("8fd18a"), "pack": Color("d8c08a"), "hangar": Color("7ab8e0"),
	"crates": Color("7ab8e0"), "camp": Color("c89adf")}
const GROUPS := ["Raw & ore", "Materials", "Components", "Fluids", "Ammo", "Parts"]
## list columns: [key, title, width (0 = the rest), align right]
const COLUMNS := [["name", "Name", 0.0, false], ["n", "Qty", 64.0, true], ["group", "Group", 150.0, false],
	["loc", "Location", 150.0, false], ["cond", "Condition", 78.0, false], ["mass", "Mass", 84.0, true]]

var main = null
var loc := "all"
var groups := {}          # chips on: group name -> true (none = everything)
var families := {}        # part family chips on (only with Parts on)
var sort_key := "name"
var sort_desc := false
var grid := false
var scroll := 0.0
var sel_key := ""
var rows: Array = []      # every entry everywhere (collect())
var shown: Array = []     # rows after location, chips and search, sorted
var search: LineEdit
var _hover := -1
var _btns: Array = []     # [Rect2, action, arg] rebuilt each draw
var _art_tex := {}
var thumbs: VehicleView       # draws parts that have no painted art with the game's own part drawing (as the build menu does)
var _thumb_list := []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	thumbs = VehicleView.new()
	if main != null and main.has_method("grade_material"):
		thumbs.material = main.grade_material()
	add_child(thumbs)
	search = LineEdit.new()
	search.placeholder_text = "Search name, group or location"
	search.clear_button_enabled = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.035, 0.03, 0.95)
	sb.border_color = Color(AMBER, 0.5)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(5)
	search.add_theme_stylebox_override("normal", sb)
	var sf := sb.duplicate()
	sf.border_color = AMBER
	search.add_theme_stylebox_override("focus", sf)
	search.add_theme_font_size_override("font_size", 14)
	search.text_changed.connect(func(_t): scroll = 0.0; refresh())
	search.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			search.release_focus()
			search.accept_event())
	add_child(search)

func open() -> void:
	_layout()
	refresh()
	visible = true
	queue_redraw()
	PanelGrip.bring_to_front(self)

func close() -> void:
	search.release_focus()
	visible = false
	if main != null and main.keys != null:
		main.keys.typing = false

func toggle() -> void:
	if visible:
		close()
	else:
		open()

var grip := PanelGrip.new("items", "size", Vector2(760, 400))   # drag an empty spot to move, the corner to resize

func _layout() -> void:
	var vs: Vector2 = get_viewport_rect().size
	# clear of the HUD's top strip and the toolbar along the bottom
	var sz := grip.size_for(self, Vector2(minf(1180.0, vs.x - 40.0), clampf(vs.y - 200.0, 420.0, 720.0)))
	grip.place(self, Vector2(floorf((vs.x - sz.x) * 0.5), maxf(20.0, floorf((vs.y - 120.0 - sz.y) * 0.5))), sz)
	search.position = Vector2(LEFT_W + 22.0, HEAD_Y + 6.0)
	search.size = Vector2(300.0, 28.0)

# ---------------- what you have ----------------

static func item_group(id: String) -> String:
	if id == "dirt":
		return "Raw & ore"
	if id == "charges":
		return "Ammo"
	Catalog.ensure()
	match String(Catalog.items.get(id, {}).get("kind", "")):
		"raw": return "Raw & ore"
		"processed": return "Materials"
		"intermediate": return "Components"
		"fluid": return "Fluids"
		"ammo": return "Ammo"
	if Catalog.is_bulk(id):
		return "Raw & ore"
	return "Materials"

static func item_unit_mass(id: String) -> float:
	return 15.0 if Catalog.is_bulk(id) else (1.0 if Catalog.is_fluid(id) else 4.0)

static func family_name(t: String) -> String:
	var f: String = Parts.category(t)
	match f:
		"sensor_logic": return "Sensors & logic"
		"mobility": return "Wheels & tracks"
		"crew": return "Cabs & crew"
	return f.capitalize()

static func _item_row(id: String, n: int, where: String) -> Dictionary:
	var nm: String = "explosive charges" if id == "charges" else Catalog.item_name(id)
	return {"key": where + ":" + id, "id": id, "part": false, "name": nm.capitalize(), "n": n, "group": item_group(id),
		"family": "", "loc": where, "stars": 0, "mass": item_unit_mass(id) * n}

static func _part_rows(list: Array, where: String, out: Array) -> void:
	var by := {}
	for p in list:
		var t: String = String(p.get("t", ""))
		if t == "":
			continue
		var stars: int = int(p.get("stars", 0))
		if stars <= 0:
			var d: Dictionary = Parts.def(t)
			var f: float = clampf(float(p.get("hp_left", d.hp)) / maxf(0.001, float(d.hp)), 0.0, 1.0)
			stars = clampi(int(ceil(f * 3.0)), 1, 3)
		var k: String = "%s:%s:%d" % [where, t, stars]
		if by.has(k):
			by[k].n += 1
			by[k].mass += float(Parts.def(t).mass)
		else:
			by[k] = {"key": k, "id": t, "part": true, "name": String(Parts.def(t).name), "n": 1, "group": "Parts",
				"family": family_name(t), "loc": where, "stars": stars, "mass": float(Parts.def(t).mass)}
	out.append_array(by.values())

## every entry everywhere: rig cargo, backpack, installed parts (grid and weld), spare parts, what's packed in
## stored crates, and the camp
func collect() -> Array:
	var out := []
	if main == null:
		return out
	var e = main.econ
	for k in e.cargo:
		if int(e.cargo[k]) > 0:
			out.append(_item_row(String(k), int(e.cargo[k]), "cargo"))
	for k in e.pack:
		if int(e.pack[k]) > 0:
			out.append(_item_row(String(k), int(e.pack[k]), "pack"))
	_part_rows(main.parts + main.welds, "rig", out)
	_part_rows(e.stock, "hangar", out)
	var packed := {}
	for ent in e.stock:
		var box: Dictionary = ent.get("contents", {})
		for k in box:
			packed[k] = int(packed.get(k, 0)) + int(box[k])
	for k in packed:
		if int(packed[k]) > 0:
			out.append(_item_row(String(k), int(packed[k]), "crates"))
	_part_rows(main.camp.parts, "camp", out)
	return out

func _in_loc(r: Dictionary, where: String) -> bool:
	return r.loc == where or (LOC_CHILDREN.has(where) and r.loc in LOC_CHILDREN[where])

func _passes(r: Dictionary) -> bool:
	if not groups.is_empty() and not groups.has(r.group):
		return false
	if r.part and not families.is_empty() and not families.has(r.family):
		return false
	var q: String = search.text.strip_edges().to_lower() if search != null else ""
	if q != "":
		var hay: String = ("%s %s %s %s %s" % [r.name, r.id, r.group, r.family, LOC_NAME.get(r.loc, r.loc)]).to_lower()
		for w in q.split(" ", false):
			if hay.find(w) < 0:
				return false
	return true

func _sort_val(r: Dictionary):
	match sort_key:
		"n": return float(r.n)
		"mass": return float(r.mass)
		"cond": return float(r.stars)
		"group": return "%s %s %s" % [r.group, r.family, r.name.to_lower()]
		"loc": return "%s %s" % [LOC_NAME.get(r.loc, r.loc), r.name.to_lower()]
	return r.name.to_lower()

func refresh() -> void:
	rows = collect()
	shown = rows.filter(func(r): return _in_loc(r, loc) and _passes(r))
	shown.sort_custom(func(a, b):
		var va = _sort_val(a)
		var vb = _sort_val(b)
		if va == vb:
			return a.key < b.key
		return (va > vb) if sort_desc else (va < vb))
	_clamp_scroll()

func count_in(where: String) -> int:
	return rows.filter(func(r): return _in_loc(r, where)).size()

func set_loc(where: String) -> void:
	loc = where
	scroll = 0.0
	refresh()

func toggle_group(g: String) -> void:
	if g == "":
		groups.clear()
		families.clear()
	elif groups.has(g):
		groups.erase(g)
		if g == "Parts":
			families.clear()
	else:
		groups[g] = true
	scroll = 0.0
	refresh()

func toggle_family(f: String) -> void:
	if families.has(f):
		families.erase(f)
	else:
		families[f] = true
	scroll = 0.0
	refresh()

func sort_by(k: String) -> void:
	if sort_key == k:
		sort_desc = not sort_desc
	else:
		sort_key = k
		sort_desc = k in ["n", "mass", "cond"]
	refresh()

func selected() -> Dictionary:
	for r in shown:
		if r.key == sel_key:
			return r
	return {}

# ---------------- layout pieces ----------------

func _list_top() -> float:
	return HEAD_Y + 44.0 + (30.0 if _family_row_on() else 0.0) + 34.0

func _list_rect() -> Rect2:
	var top: float = _list_top()
	return Rect2(Vector2(LEFT_W + 22.0, top + (ROW_H if not grid else 0.0)), Vector2(size.x - LEFT_W - 34.0, size.y - top - 86.0 - (ROW_H if not grid else 0.0)))

func _family_row_on() -> bool:
	return groups.has("Parts")

func _grid_cols() -> int:
	return maxi(1, int((_list_rect().size.x + GAP) / (TILE + GAP)))

func _content_h() -> float:
	if grid:
		return ceil(float(shown.size()) / _grid_cols()) * (TILE + GAP)
	return shown.size() * ROW_H

func _clamp_scroll() -> void:
	scroll = clampf(scroll, 0.0, maxf(0.0, _content_h() - _list_rect().size.y))

func _entry_rect(i: int) -> Rect2:
	var lr: Rect2 = _list_rect()
	if grid:
		var c: int = _grid_cols()
		return Rect2(lr.position + Vector2((i % c) * (TILE + GAP), (i / c) * (TILE + GAP) - scroll), Vector2(TILE, TILE))
	return Rect2(lr.position + Vector2(0, i * ROW_H - scroll), Vector2(lr.size.x, ROW_H))

func _entry_at(p: Vector2) -> int:
	var lr: Rect2 = _list_rect()
	if not lr.has_point(p):
		return -1
	for i in shown.size():
		if _entry_rect(i).has_point(p):
			return i
	return -1

func _col_x() -> Array:
	var lr: Rect2 = _list_rect()
	var fixed := 0.0
	for c in COLUMNS:
		fixed += float(c[2])
	var x: float = lr.position.x + 32.0
	var out := []
	for c in COLUMNS:
		var w: float = float(c[2]) if float(c[2]) > 0.0 else lr.size.x - 32.0 - fixed - 10.0
		out.append([x, w])
		x += w
	return out

# ---------------- input ----------------

func _process(_dt: float) -> void:
	if not visible:
		return
	if main != null and main.keys != null:
		main.keys.typing = get_viewport().gui_get_focus_owner() is LineEdit   # this search box or the build window's
	if Engine.get_process_frames() % 15 == 0:
		refresh()   # cargo changes under you (fuel burns coal, the smelter works)
	_layout()
	_clamp_scroll()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseMotion:
		_hover = _entry_at(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll += (-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * ROW_H * 3.0
			_clamp_scroll()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			search.release_focus()
			for b in _btns:
				if Rect2(b[0]).has_point(event.position):
					_do(String(b[1]), b[2])
					accept_event()
					return
			var i: int = _entry_at(event.position)
			if i >= 0:
				sel_key = String(shown[i].key)
			else:
				grip.start_move(self, event)
		queue_redraw()
	elif event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_J):
		close()
	accept_event()

func _do(act: String, arg) -> void:
	match act:
		"close": close()
		"loc": set_loc(String(arg))
		"group": toggle_group(String(arg))
		"family": toggle_family(String(arg))
		"sort": sort_by(String(arg))
		"view":
			grid = not grid
			scroll = 0.0
			_clamp_scroll()
		"grid":
			close()
			main.inventory.open()
		"dump":
			var r: Dictionary = selected()
			if not r.is_empty() and r.loc == "cargo":
				main.dump_n(String(r.id), int(arg) if int(arg) > 0 else int(r.n))
				refresh()

# ---------------- drawing ----------------

func _button(r: Rect2, label: String, act: String, arg = null, on := false, fs := 13) -> void:
	var font := get_theme_default_font()
	draw_rect(r, Color(AMBER, 0.28) if on else Color(0.18, 0.15, 0.11, 0.95))
	draw_rect(r, Color(AMBER, 0.9 if on else 0.45), false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, AMBER if on else TEXT)
	_btns.append([r, act, arg])

func _draw() -> void:
	_btns.clear()
	_thumb_list = []
	_draw_all()
	thumbs.thumbs = _thumb_list
	thumbs.queue_redraw()

func _draw_all() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, size), AMBER, false, 1.5)
	# title bar
	draw_string(font, Vector2(16, 30), "INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, AMBER)
	draw_string(font, Vector2(140, 30), "everything you own, wherever it is", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	_button(Rect2(size.x - 96.0, 10.0, 84.0, 26.0), "Close", "close")
	_button(Rect2(size.x - 206.0, 10.0, 102.0, 26.0), "Cargo grid", "grid")
	draw_line(Vector2(0, HEAD_Y - 4.0), Vector2(size.x, HEAD_Y - 4.0), Color(AMBER, 0.3), 1.0)
	_draw_locations(font)
	_draw_filters(font)
	if grid:
		_draw_grid(font)
	else:
		_draw_list(font)
	_draw_footer(font)
	PanelGrip.draw_corner(self, size)

func _draw_locations(font: Font) -> void:
	var pr := Rect2(10.0, HEAD_Y + 6.0, LEFT_W, size.y - HEAD_Y - 18.0)
	draw_rect(pr, PANE)
	draw_rect(pr, Color(AMBER, 0.25), false, 1.0)
	draw_string(font, pr.position + Vector2(10, 20), "LOCATIONS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	var y: float = pr.position.y + 32.0
	for l in LOCATIONS:
		var key: String = l[0]
		var ind: int = int(l[2])
		var r := Rect2(pr.position.x + 4.0, y, pr.size.x - 8.0, 26.0)
		var on: bool = loc == key
		var n: int = count_in(key)
		if on:
			draw_rect(r, Color(AMBER, 0.2))
			draw_rect(Rect2(r.position, Vector2(3, r.size.y)), AMBER)
		var col: Color = LOC_COL.get(key, AMBER)
		var tx: float = r.position.x + 10.0 + ind * 16.0
		if ind > 0:
			draw_line(Vector2(tx - 9.0, y + 4.0), Vector2(tx - 9.0, y + 13.0), Color(DIM, 0.5), 1.0)
			draw_line(Vector2(tx - 9.0, y + 13.0), Vector2(tx - 3.0, y + 13.0), Color(DIM, 0.5), 1.0)
		else:
			draw_rect(Rect2(tx - 2.0, y + 9.0, 7.0, 7.0), col if LOC_COL.has(key) else Color(AMBER, 0.8))
			tx += 10.0
		var tc: Color = AMBER if on else (TEXT if n > 0 else Color(DIM, 0.6))
		draw_string(font, Vector2(tx, y + 18.0), String(l[1]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - (tx - r.position.x) - 36.0, 14 if ind == 0 else 13, tc)
		draw_string(font, Vector2(r.position.x, y + 18.0), str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 8.0, 12, DIM if not on else AMBER)
		_btns.append([r, "loc", key])
		y += 28.0 if ind > 0 else 30.0
	# capacity at the bottom of the pane
	if main != null:
		var e = main.econ
		var fl := 0
		for k in e.cargo:
			if Catalog.is_fluid(k):
				fl += int(e.cargo[k])
		var by: float = pr.end.y - 74.0
		draw_line(Vector2(pr.position.x + 8, by - 8), Vector2(pr.end.x - 8, by - 8), Color(AMBER, 0.2), 1.0)
		_meter(font, Vector2(pr.position.x + 10, by), pr.size.x - 20.0, "Bulk hold", Economy.ore_count(e.cargo), int(e.stats.get("cap", 20)), "")
		_meter(font, Vector2(pr.position.x + 10, by + 32.0), pr.size.x - 20.0, "Fluid tanks", fl, int(e.fluid_cap), " L")

func _meter(font: Font, at: Vector2, w: float, label: String, have: int, cap: int, unit: String) -> void:
	draw_string(font, at + Vector2(0, 10), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	draw_string(font, at + Vector2(0, 10), "%d / %d%s" % [have, cap, unit], HORIZONTAL_ALIGNMENT_RIGHT, w, 11, TEXT)
	var bar := Rect2(at + Vector2(0, 15), Vector2(w, 6))
	draw_rect(bar, Color(1, 1, 1, 0.08))
	var f: float = clampf(float(have) / maxf(1.0, float(cap)), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(w * f, 6)), Color("ff8060") if f > 0.95 else AMBER)

func _draw_filters(font: Font) -> void:
	var x0: float = LEFT_W + 22.0
	# the view switch, right of the search box
	_button(Rect2(size.x - 186.0, HEAD_Y + 6.0, 84.0, 28.0), "List", "view" if grid else "noop", null, not grid)
	_button(Rect2(size.x - 96.0, HEAD_Y + 6.0, 84.0, 28.0), "Grid", "view" if not grid else "noop", null, grid)
	# group chips
	var y: float = HEAD_Y + 44.0
	var x: float = x0
	_chip(font, x, y, "All", "group", "", groups.is_empty())
	x += 52.0
	for g in GROUPS:
		var w: float = font.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0
		_chip(font, x, y, g, "group", g, groups.has(g))
		x += w + 6.0
	if _family_row_on():
		var fams := {}
		for r in rows:
			if r.part and _in_loc(r, loc):
				fams[r.family] = true
		var names: Array = fams.keys()
		names.sort()
		x = x0
		y += 30.0
		draw_string(font, Vector2(x, y + 17.0), "Parts:", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		x += 44.0
		for f in names:
			var w2: float = font.get_string_size(f, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0
			if x + w2 > size.x - 12.0:
				break
			_chip(font, x, y, f, "family", f, families.has(f), 12)
			x += w2 + 5.0

func _chip(font: Font, x: float, y: float, label: String, act: String, arg: String, on: bool, fs := 13) -> void:
	var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 22.0 if label != "All" else 46.0
	_button(Rect2(x, y, w, 24.0), label, act, arg, on, fs)

func _draw_list(font: Font) -> void:
	var lr: Rect2 = _list_rect()
	var hy: float = lr.position.y - ROW_H
	draw_rect(Rect2(lr.position.x, hy, lr.size.x, ROW_H), Color(0.16, 0.13, 0.1, 0.95))
	var cx: Array = _col_x()
	for i in COLUMNS.size():
		var c: Array = COLUMNS[i]
		var x: float = cx[i][0]
		var w: float = cx[i][1]
		var on: bool = sort_key == c[0]
		var t: String = String(c[1]) + ((" ▼" if sort_desc else " ▲") if on else "")
		draw_string(font, Vector2(x + 4.0, hy + 19.0), t, HORIZONTAL_ALIGNMENT_RIGHT if c[3] else HORIZONTAL_ALIGNMENT_LEFT, w - 10.0, 12, AMBER if on else DIM)
		_btns.append([Rect2(x, hy, w, ROW_H), "sort", c[0]])
	draw_rect(lr, Color(0.09, 0.075, 0.06, 0.9))
	if shown.is_empty():
		draw_string(font, lr.position + Vector2(0, 40), "Nothing here matches" if not rows.is_empty() else "You own nothing yet", HORIZONTAL_ALIGNMENT_CENTER, lr.size.x, 14, DIM)
	var i0: int = maxi(0, int(scroll / ROW_H))
	var i1: int = mini(shown.size(), int((scroll + lr.size.y) / ROW_H) + 1)
	for i in range(i0, i1):
		var r: Dictionary = shown[i]
		var rr: Rect2 = _entry_rect(i).intersection(lr)
		if rr.size.y < 2.0:
			continue
		var full: Rect2 = _entry_rect(i)
		var on: bool = r.key == sel_key
		if on:
			draw_rect(rr, Color(AMBER, 0.22))
		elif i == _hover:
			draw_rect(rr, Color(1, 1, 1, 0.05))
		elif i % 2 == 1:
			draw_rect(rr, Color(1, 1, 1, 0.025))
		if full.position.y < lr.position.y or full.end.y > lr.end.y + 0.5:
			continue   # half-hidden rows at the edges: only their band
		_icon(Rect2(full.position + Vector2(4, 2), Vector2(24, 24)), r, 1.0)
		var ty: float = full.position.y + 19.0
		draw_string(font, Vector2(cx[0][0] + 4.0, ty), r.name, HORIZONTAL_ALIGNMENT_LEFT, cx[0][1] - 8.0, 14, AMBER if on else TEXT)
		draw_string(font, Vector2(cx[1][0], ty), _qty(r), HORIZONTAL_ALIGNMENT_RIGHT, cx[1][1] - 6.0, 13, TEXT)
		draw_string(font, Vector2(cx[2][0] + 4.0, ty), r.family if r.part else r.group, HORIZONTAL_ALIGNMENT_LEFT, cx[2][1] - 8.0, 12, DIM)
		draw_rect(Rect2(cx[3][0] + 4.0, full.position.y + 10.0, 6, 8), LOC_COL.get(r.loc, DIM))
		draw_string(font, Vector2(cx[3][0] + 14.0, ty), LOC_NAME.get(r.loc, r.loc), HORIZONTAL_ALIGNMENT_LEFT, cx[3][1] - 18.0, 12, TEXT)
		if r.part:
			draw_string(font, Vector2(cx[4][0] + 4.0, ty), "★".repeat(r.stars) + "☆".repeat(3 - r.stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER)
		draw_string(font, Vector2(cx[5][0], ty), _kg(r.mass), HORIZONTAL_ALIGNMENT_RIGHT, cx[5][1] - 8.0, 12, DIM)
	_scrollbar(lr)

func _draw_grid(font: Font) -> void:
	var lr: Rect2 = _list_rect()
	draw_rect(lr, Color(0.09, 0.075, 0.06, 0.9))
	if shown.is_empty():
		draw_string(font, lr.position + Vector2(0, 40), "Nothing here matches" if not rows.is_empty() else "You own nothing yet", HORIZONTAL_ALIGNMENT_CENTER, lr.size.x, 14, DIM)
	for i in shown.size():
		var t: Rect2 = _entry_rect(i)
		if t.end.y < lr.position.y or t.position.y > lr.end.y:
			continue
		if t.position.y < lr.position.y - 0.5 or t.end.y > lr.end.y + 0.5:
			continue
		var r: Dictionary = shown[i]
		var on: bool = r.key == sel_key
		draw_rect(t, Color(AMBER, 0.2) if on else (Color(0.2, 0.17, 0.13, 0.95) if i == _hover else Color(0.13, 0.11, 0.09, 0.95)))
		draw_rect(t, Color(AMBER, 0.9) if on else Color(AMBER, 0.22), false, 1.0)
		draw_rect(Rect2(t.position, Vector2(t.size.x, 3)), LOC_COL.get(r.loc, DIM))
		_icon(Rect2(t.position + Vector2(12, 10), Vector2(t.size.x - 24, t.size.y - 38)), r, 1.0)
		draw_string(font, Vector2(t.position.x + 3, t.end.y - 7), r.name, HORIZONTAL_ALIGNMENT_CENTER, t.size.x - 6, 10, TEXT)
		draw_string(font, Vector2(t.position.x, t.position.y + 17), _qty(r), HORIZONTAL_ALIGNMENT_RIGHT, t.size.x - 5, 13, AMBER)
		if r.part:
			draw_string(font, Vector2(t.position.x + 4, t.position.y + 17), "★".repeat(r.stars), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, AMBER)
	_scrollbar(lr)

func _scrollbar(lr: Rect2) -> void:
	var ch: float = _content_h()
	if ch <= lr.size.y:
		return
	var tr := Rect2(Vector2(lr.end.x - 5.0, lr.position.y), Vector2(4.0, lr.size.y))
	draw_rect(tr, Color(1, 1, 1, 0.06))
	var h: float = maxf(24.0, lr.size.y * lr.size.y / ch)
	var y: float = lr.position.y + (lr.size.y - h) * (scroll / (ch - lr.size.y))
	draw_rect(Rect2(tr.position.x, y, 4.0, h), Color(AMBER, 0.6))

func _draw_footer(font: Font) -> void:
	var fr := Rect2(LEFT_W + 22.0, size.y - 78.0, size.x - LEFT_W - 34.0, 66.0)
	draw_rect(fr, PANE)
	draw_rect(fr, Color(AMBER, 0.25), false, 1.0)
	var units := 0
	var kg := 0.0
	for r in shown:
		units += int(r.n)
		kg += float(r.mass)
	draw_string(font, fr.position + Vector2(10, 20), "%d entries · %d units · %s" % [shown.size(), units, _kg(kg)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	var s: Dictionary = selected()
	if s.is_empty():
		draw_string(font, fr.position + Vector2(10, 44), "Click an entry for its details. Locations on the left, groups above; chips add up, search narrows them down.", HORIZONTAL_ALIGNMENT_LEFT, fr.size.x - 20, 12, Color(DIM, 0.8))
		return
	_icon(Rect2(fr.position + Vector2(fr.size.x - 60.0, 6), Vector2(52, 52)), s, 1.0)
	var line: String = "%s  ×%s  ·  %s  ·  %s" % [s.name, _qty(s), s.family if s.part else s.group, LOC_NAME.get(s.loc, s.loc)]
	draw_string(font, fr.position + Vector2(10, 42), line, HORIZONTAL_ALIGNMENT_LEFT, fr.size.x - 330.0, 14, AMBER)
	var info: String
	if s.part:
		var d: Dictionary = Parts.def(String(s.id))
		info = "%s kg each · %s hp · %s" % [str(snappedf(float(d.mass), 0.1)), str(int(d.hp)), "★".repeat(s.stars) + "☆".repeat(3 - s.stars)]
		if s.loc == "hangar":
			info += " · fit it in build mode (B)"
	else:
		info = "%s kg a unit%s" % [str(item_unit_mass(String(s.id))), " · bulk: fills the hold" if Catalog.is_bulk(String(s.id)) else (" · fluid: goes in tanks" if Catalog.is_fluid(String(s.id)) else "")]
	draw_string(font, fr.position + Vector2(10, 60), info, HORIZONTAL_ALIGNMENT_LEFT, fr.size.x - 330.0, 11, DIM)
	if s.loc == "cargo" and not s.part:
		_button(Rect2(fr.end.x - 300.0, fr.position.y + 20.0, 100.0, 28.0), "Dump 5", "dump", 5)
		_button(Rect2(fr.end.x - 194.0, fr.position.y + 20.0, 120.0, 28.0), "Dump all", "dump", 0)

func _qty(r: Dictionary) -> String:
	if not r.part and Catalog.is_fluid(String(r.id)):
		return "%d L" % int(r.n)
	return str(int(r.n))

static func _kg(m: float) -> String:
	if m >= 1000.0:
		return "%.1f t" % (m / 1000.0)
	return "%d kg" % int(round(m))

func _part_tex(t: String) -> Texture2D:
	if _art_tex.has(t):
		return _art_tex[t]
	var d: Dictionary = Parts.def(t)
	var tex: Texture2D = null
	var st: Dictionary = d.get("stats", {})
	var path: String = String(st.get("art", ""))
	if path == "" and st.get("gun_rig", null) is Dictionary:
		path = String(st.gun_rig.get("gun", st.gun_rig.get("mount", "")))
	if path != "" and ResourceLoader.exists(path):
		tex = load(path)
	_art_tex[t] = tex
	return tex

## an entry's picture: a part's painted art (or a block in its colour), an item's drawn icon
func _icon(r: Rect2, e: Dictionary, a: float) -> void:
	if not e.part:
		ItemIcon.draw(self, r, String(e.id), a)
		return
	var tex: Texture2D = _part_tex(String(e.id))
	if tex != null:
		var ts := Vector2(tex.get_width(), tex.get_height())
		var sc: float = minf(r.size.x / ts.x, r.size.y / ts.y)
		var ds: Vector2 = ts * sc
		draw_texture_rect(tex, Rect2(r.get_center() - ds * 0.5, ds), false, Color(1, 1, 1, a))
		return
	# no painting: the game's own drawing of the part (wheels with their tyre and rim, tanks, guns...), drawn by the
	# VehicleView child with the part's footprint fitted into the box, as the build menu's tiles are
	var d: Dictionary = Parts.def(String(e.id))
	var box := r.grow(-1)
	var wm: float = maxf(0.1, float(d.get("w", 1)) * Parts.PG)
	var hm: float = maxf(0.1, float(d.get("h", 1)) * Parts.PG)
	var sc: float = minf(box.size.x / wm, box.size.y / hm)
	_thumb_list.append({"t": String(e.id), "origin": Vector2(box.position.x + (box.size.x - wm * sc) / 2.0, box.position.y + (box.size.y + hm * sc) / 2.0), "s": sc, "alpha": a})
