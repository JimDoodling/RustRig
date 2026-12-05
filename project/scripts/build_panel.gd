class_name BuildPanel
extends Control
## Graphical build menu (build mode, B): every part the rig can take in one list, like the inventory: category chips
## (All, or one category) and a search box filter it, big or small icons, rig/ground and rotate buttons, a scrolling
## grid of part tiles with drawn thumbnails, and a detail strip. Clicks on the panel are consumed here; clicks elsewhere still go to the
## world (place / remove). The keyboard controls (TAB, G, R, 1-0, wheel over the world) keep working alongside.
## The panel can be dragged by its grip bar (or any empty spot) and resized from the bottom-right corner; a taller
## panel shows more rows of parts, a narrow one wraps its tabs. Double-click the grip to dock it back above the toolbar.
## Its place and size are kept in user://build_panel.cfg.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const GOOD := Color("8fd18a")
const BAD := Color("ff8060")
const PW := 1180.0          # default panel width
const GRIP_H := 16.0        # drag bar along the top
const DETAIL_H := 72.0      # detail strip under the tiles
const CORNER := 18.0        # resize handle size
const MIN_W := 560.0
const TAB_Y := GRIP_H + 6.0
const TAB_H := 26.0
const BIG := Vector2(104.0, 130.0)     # tile size, big icons
const SMALL := Vector2(72.0, 92.0)     # small icons
const SEARCH_W := 200.0
const TILE_GAP := 6.0
const ARROW_W := 20.0
const CFG := "user://build_panel.cfg"
const LABELS := {"structural": "Structure", "mobility": "Mobility", "power": "Power", "industry": "Industry", "storage": "Storage", "tool": "Tools",
	"weapon": "Weapons", "sensor_logic": "Logic", "lights": "Lights", "crew": "Crew", "steering": "Steering", "joint": "Joints", "drone": "Drones", "painted": "Painted", "weld": "Weld", "decor": "Decor"}

var main = null
var scroll := 0               # index of the first visible tile
var hover_tile := -1
var last_sel := -1
var thumbs: VehicleView       # draws the part thumbnails with the game's own part drawing
var _tabs: Array = []         # [Rect2, category index]
var _buttons: Array = []      # [Rect2, action]
var _groups: Array = []       # Painted sub-group chips: [Rect2, group ("" = all)]
var _list: Array = []         # buildable parts, then the locked ones the next research unlocks
var _n_ok := 0                # how many of _list are buildable (main.build_sel indexes those)
var pw := PW                  # current size
var ph := 0.0                 # 0 = the default height for the current width
var docked := true            # true = centred above the toolbar; false = where the player dragged it
var free_pos := Vector2.ZERO
var tile_y := 56.0            # where the tiles start (below the tabs, which may wrap)
var _drag := ""               # "", "move" or "size"
var _drag_from := Vector2.ZERO
var _drag_start := Vector2.ZERO   # panel position (move) or size (size) when the drag began
var big := false              # big icons (else small: more parts in view)
var search: LineEdit
var _search_r := Rect2()

var TILE_W: float:
	get: return BIG.x if big else SMALL.x
var TILE_H: float:
	get: return BIG.y if big else SMALL.y

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	thumbs = VehicleView.new()
	if main != null and main.has_method("grade_material"):
		thumbs.material = main.grade_material()
	add_child(thumbs)
	search = LineEdit.new()
	search.placeholder_text = "Search parts"
	search.clear_button_enabled = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.035, 0.03, 0.95)
	sb.border_color = Color(AMBER, 0.4)
	sb.set_border_width_all(1)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	search.add_theme_stylebox_override("normal", sb)
	var sf := sb.duplicate()
	sf.border_color = AMBER
	search.add_theme_stylebox_override("focus", sf)
	search.add_theme_font_size_override("font_size", 13)
	search.text_changed.connect(func(tx: String):
		main.build_query = tx.strip_edges()
		main.build_sel = -1
		scroll = 0)
	search.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			search.release_focus()
			search.accept_event())
	search.focus_exited.connect(func(): if main != null and main.keys != null: main.keys.typing = false)
	add_child(search)
	_load_cfg()

func _load_cfg() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG) == OK:
		pw = float(cf.get_value("panel", "w", PW))
		ph = float(cf.get_value("panel", "h", 0.0))
		docked = bool(cf.get_value("panel", "docked", true))
		free_pos = cf.get_value("panel", "pos", Vector2.ZERO)
		big = bool(cf.get_value("panel", "big", false))
		_cfg_ready = bool(cf.get_value("panel", "ready", false))
		if main != null and not _under_test():   # tests see every part (and leave the player's setting as it is)
			main.build_ready = _cfg_ready

var _cfg_ready := false
func _under_test() -> bool:
	return Engine.get_main_loop().get_script() != null

func _save_cfg() -> void:
	var cf := ConfigFile.new()
	cf.set_value("panel", "w", pw)
	cf.set_value("panel", "h", ph)
	cf.set_value("panel", "docked", docked)
	cf.set_value("panel", "pos", free_pos)
	cf.set_value("panel", "big", big)
	cf.set_value("panel", "ready", _cfg_ready if _under_test() else main.build_ready)
	cf.save(CFG)

## the shortest the panel goes: one row of tiles
func _min_h() -> float:
	return tile_y + TILE_H + DETAIL_H

## the tallest it goes: all the room above the toolbar (more rows of parts the taller it is)
func _max_h() -> float:
	return maxf(_default_h(), get_viewport_rect().size.y - Toolbar.H - 74.0)

func _default_h() -> float:
	return tile_y + (TILE_H if big else 2.0 * TILE_H + TILE_GAP) + DETAIL_H

func _process(_dt: float) -> void:
	visible = main != null and main.mode == "build" and not main.frame_builder_on   # the tube builder has its own panel
	if not visible:
		thumbs.thumbs = []
		_drag = ""
		if search.has_focus():
			search.release_focus()
		return
	if search.has_focus():
		main.keys.typing = true
	if search.text.strip_edges() != main.build_query:   # cleared from code (a part picked up)
		search.text = main.build_query
	var vp := get_viewport_rect().size
	pw = clampf(pw, MIN_W, maxf(MIN_W, vp.x - 8.0))
	_layout()
	var h := ph if ph > 0.0 else _default_h()
	h = clampf(h, _min_h(), _max_h())
	size = Vector2(pw, h)
	if docked:
		position = Vector2(floor((vp.x - pw) / 2.0), vp.y - h - 40.0 - Toolbar.H - 34.0)   # above the toolbar, clear of its rail
	else:
		# a dragged panel may go anywhere except over the toolbar (it would hide the panel's bottom lines)
		position = Vector2(clampf(free_pos.x, 0.0, maxf(0.0, vp.x - pw)), clampf(free_pos.y, 0.0, maxf(0.0, vp.y - h - Toolbar.H - 74.0))).floor()
	if Parts.def(main.build_part()).get("role", "") == "light" and main.build_rot % 2 == 1:
		main.build_rot = 0                      # lights only face front or back
	var ok: Array = main.build_list()
	_n_ok = ok.size()
	_list = ok + main.build_locked()
	# keep the selected part in view when it changes from the keyboard or the world mouse wheel
	if main.build_sel != last_sel and main.build_sel >= 0:
		last_sel = main.build_sel
		var n := _visible_count()
		if main.build_sel < scroll:
			scroll = main.build_sel - main.build_sel % _cols()
		elif main.build_sel >= scroll + n:
			scroll = main.build_sel - n + 1
	scroll = clampi(scroll, 0, maxi(0, _list.size() - _visible_count()))
	queue_redraw()

var _inside := false

## the cursor is over the panel (main hides the placement ghost then)
func mouse_over() -> bool:
	# the panel's own area, not the enter/exit flag (which can stay set after the cursor has left)
	return visible and (get_global_rect().has_point(get_global_mouse_position()) or _drag != "")

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_inside = true
	elif what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_inside = false
		hover_tile = -1

## lays out the tab and button rows for the current width, wrapping when narrow, and sets tile_y.
## Returns [[Rect2, category index, label] per tab, [Rect2, label, action] per button].
func _layout() -> Array:
	var font := ThemeDB.fallback_font
	var tabs := []
	var x := 10.0
	var y := TAB_Y
	for i in range(-1, Parts.CATEGORIES.size()):
		var label: String = "All parts" if i < 0 else LABELS.get(Parts.CATEGORIES[i], Parts.CATEGORIES[i])
		var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20.0
		if x + w > pw - 10.0 and x > 10.0:
			x = 10.0
			y += TAB_H + 4.0
		tabs.append([Rect2(x, y, w, TAB_H), i, label])
		x += w + 4.0
	var weld_tab: bool = main.free_place()
	var rot_label := "Rotate %d°  (R)" % (main.build_rot * 90)
	if weld_tab:
		rot_label = "Turn %d°  (R)" % int(main.weld_angle)
	if not weld_tab and Parts.def(main.build_part()).get("role", "") == "light":
		rot_label = "Facing %s  (R)" % ("back" if main.build_rot == 2 else "front")
	var rw: float = font.get_string_size(rot_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20.0
	var group := 86.0 + 86.0 + 86.0 + 84.0 + 10.0 + 52.0 + 70.0 + 10.0 + 84.0 + 10.0 + rw
	# the search box and the icon size go on a row of their own under the chips, with the buttons on its right
	# when they fit there
	y += TAB_H + 4.0
	_search_r = Rect2(10, y, SEARCH_W, TAB_H)
	var size_btn := [Rect2(16.0 + SEARCH_W, y, 92, TAB_H), "Icons: big" if big else "Icons: small", "icons"]
	var ready_btn := [Rect2(114.0 + SEARCH_W, y, 120, TAB_H), "Only buildable", "ready"]
	var tube_btn := [Rect2(240.0 + SEARCH_W, y, 112, TAB_H), "Tube builder", "tubes"]
	if 16.0 + SEARCH_W + 420.0 + group > pw - 10.0:
		y += TAB_H + 4.0
	var bx := pw - 10.0 - group + 258.0
	var btns := [[Rect2(bx - 172.0, y, 80, TAB_H), "Rebuild", "rebuild"], [Rect2(bx - 86.0, y, 80, TAB_H), "Presets", "presets"], [Rect2(bx, y, 84, TAB_H), "Strip rig", "strip"]]
	bx += 94.0
	btns += [[Rect2(bx, y, 52, TAB_H), "Rig", "rig"], [Rect2(bx + 52, y, 70, TAB_H), "Ground", "ground"],
		[Rect2(bx + 132, y, 84, TAB_H), ("Layer: %s" % Parts.LAYERS[main.weld_layer]) if weld_tab else "Move site", "layer" if weld_tab else "move_cab"], [Rect2(bx + 226, y, rw, TAB_H), rot_label, "rotate"]]
	btns.append(size_btn)
	btns.append(ready_btn)
	btns.append(tube_btn)
	# the Painted tab gets a row of sub-group chips (All, Bodies, Wheels ...) under the tabs
	var chips := []
	if not main.build_all and Parts.CATEGORIES[main.build_cat] == "painted":
		y += TAB_H + 4.0
		var cx := 10.0
		for g in [""] + Parts.PAINTED_GROUPS:
			var gl: String = "All" if g == "" else g
			var gw: float = font.get_string_size(gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
			if cx + gw > pw - 10.0 and cx > 10.0:
				cx = 10.0
				y += TAB_H + 4.0
			chips.append([Rect2(cx, y, gw, TAB_H - 4.0), g, gl])
			cx += gw + 4.0
	tile_y = y + TAB_H + 8.0
	return [tabs, btns, chips]

func _cols() -> int:
	return maxi(1, int((pw - 20.0 - 2.0 * ARROW_W + TILE_GAP) / (TILE_W + TILE_GAP)))

func _rows() -> int:
	return maxi(1, int((size.y - tile_y - DETAIL_H + TILE_GAP) / (TILE_H + TILE_GAP)))

func _visible_count() -> int:
	return _cols() * _rows()

func _tile_rect(k: int) -> Rect2:
	var c := k % _cols()
	var r := k / _cols()
	return Rect2(10.0 + ARROW_W + c * (TILE_W + TILE_GAP), tile_y + r * (TILE_H + TILE_GAP), TILE_W, TILE_H)

func _tiles_h() -> float:
	return _rows() * (TILE_H + TILE_GAP) - TILE_GAP

func _corner_rect() -> Rect2:
	return Rect2(size - Vector2(CORNER, CORNER), Vector2(CORNER, CORNER))

## the point is on nothing clickable, so a press there starts moving the panel
func _empty_at(at: Vector2) -> bool:
	for tb in _tabs:
		if tb[0].has_point(at):
			return false
	for b in _buttons:
		if b[0].has_point(at):
			return false
	for k in _visible_count():
		if _tile_rect(k).has_point(at) and scroll + k < _list.size():
			return false
	return true

## why part `t` can't be built right now ("" = it can: in stock, or affordable with the right machine in reach)
func _blocked(t: String) -> String:
	return main.build_blocked(t)

func _gui_input(event: InputEvent) -> void:
	# moving and resizing
	if event is InputEventMouseMotion and _drag != "":
		var vp := get_viewport_rect().size
		var d: Vector2 = event.global_position - _drag_from
		if _drag == "move":
			docked = false
			free_pos = Vector2(clampf(_drag_start.x + d.x, 0.0, maxf(0.0, vp.x - pw)), clampf(_drag_start.y + d.y, 0.0, vp.y - GRIP_H - 4.0))
		else:
			if docked:
				docked = false
				free_pos = position
			pw = clampf(_drag_start.x + d.x, MIN_W, maxf(MIN_W, vp.x - position.x))
			ph = clampf(_drag_start.y + d.y, _min_h(), _max_h())
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _drag != "":
			_drag = ""
			_save_cfg()
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		search.release_focus()
		var at: Vector2 = event.position
		if at.y < GRIP_H and event.double_click:
			docked = true
			pw = PW
			ph = 0.0
			_save_cfg()
			accept_event()
			return
		if _corner_rect().has_point(at):
			_drag = "size"
			_drag_from = event.global_position
			_drag_start = size
			accept_event()
			return
		if at.y < GRIP_H or _empty_at(at):
			_drag = "move"
			_drag_from = event.global_position
			_drag_start = position
			accept_event()
			return
	if event is InputEventMouseMotion:
		hover_tile = -1
		for k in _visible_count():
			if _tile_rect(k).has_point(event.position) and scroll + k < _list.size():
				hover_tile = scroll + k
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		var step := _cols() if _rows() > 1 else 1
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
				scroll = maxi(0, scroll - step)
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
				scroll = mini(maxi(0, _list.size() - _visible_count()), scroll + step)
			MOUSE_BUTTON_LEFT:
				_click(event.position)
		accept_event()
	elif event is InputEventMouseButton:
		accept_event()

func _click(at: Vector2) -> void:
	for tb in _tabs:
		if tb[0].has_point(at):
			if tb[1] < 0:
				main.build_all = true
			else:
				main.build_cat = tb[1]
			main.build_sel = -1
			scroll = 0
			return
	for g in _groups:
		if g[0].has_point(at):
			main.painted_group = g[1]
			main.build_sel = -1
			scroll = 0
			return
	for b in _buttons:
		if b[0].has_point(at):
			match b[1]:
				"rig":
					if main.build_target != "rig":
						main._key_event(KEY_G)
				"ground":
					if main.build_target != "ground":
						main._key_event(KEY_G)
				"rotate":
					main._key_event(KEY_R)
				"strip":
					main.strip_rig()
				"tubes":
					main.set_frame_builder(true)
				"rebuild":
					main.rebuild_last()
				"presets":
					main.preset_picker.open()
				"layer":
					main._key_event(KEY_L)
				"ready":
					main.build_ready = not main.build_ready
					main.build_sel = -1
					scroll = 0
					_save_cfg()
				"icons":
					big = not big
					ph = 0.0
					_save_cfg()
				"move_cab":
					main.start_site_move()   # (once "move cab": cabs move like any part now; this moves the build site)
				"left":
					scroll = maxi(0, scroll - _visible_count())
				"right":
					scroll = mini(maxi(0, _list.size() - _visible_count()), scroll + _visible_count())
			return
	for k in _visible_count():
		if _tile_rect(k).has_point(at) and scroll + k < _n_ok:
			main.carry_cab = -1
			main.build_sel = scroll + k
			last_sel = main.build_sel
			return

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.05, 0.04, 0.96))
	draw_rect(Rect2(Vector2.ZERO, size), Color(AMBER, 0.5), false, 1.0)
	# grip bar with a dot handle and a hint; the resize corner
	draw_rect(Rect2(0, 0, size.x, GRIP_H), Color(AMBER, 0.1))
	var dots := PackedVector2Array()
	for k in 12:
		var gx := size.x * 0.5 - 33.0 + k * 6.0
		dots.append_array([Vector2(gx, 5), Vector2(gx + 2, 5), Vector2(gx, 10), Vector2(gx + 2, 10)])
	draw_multiline(dots, Color(AMBER, 0.6), 2.0)
	draw_string(font, Vector2(8, 12), "drag to move · corner to resize · double-click to dock", HORIZONTAL_ALIGNMENT_LEFT, size.x * 0.5 - 50.0, 10, DIM)
	var cr := _corner_rect()
	for k in 3:
		var o := 4.0 + k * 4.5
		draw_line(Vector2(cr.end.x - o, cr.end.y - 2), Vector2(cr.end.x - 2, cr.end.y - o), Color(AMBER, 0.7), 1.5)
	# category tabs and the rig / ground / move cab / rotate buttons
	var lay := _layout()
	_tabs = []
	for tb in lay[0]:
		var r: Rect2 = tb[0]
		var on: bool = main.build_all if tb[1] < 0 else (not main.build_all and tb[1] == main.build_cat)
		draw_rect(r, Color(AMBER, 0.22) if on else Color(1, 1, 1, 0.04))
		draw_rect(r, Color(AMBER, 0.9) if on else Color(AMBER, 0.25), false, 1.0)
		draw_string(font, r.position + Vector2(10, 18), tb[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER if on else TEXT)
		_tabs.append([r, tb[1]])
	_buttons = []
	var ons := {"rig": main.build_target == "rig", "ground": main.build_target == "ground", "move_cab": main.site_pick, "rotate": false, "strip": false, "rebuild": false, "presets": main.preset_picker.visible, "layer": main.weld_layer != 1, "icons": false, "ready": main.build_ready, "tubes": false}
	for bt in lay[1]:
		_button(bt[0], bt[1], bt[2], ons[bt[2]])
	_groups = []
	for ch in lay[2]:
		var cr2: Rect2 = ch[0]
		var g_on: bool = ch[1] == main.painted_group
		draw_rect(cr2, Color(AMBER, 0.18) if g_on else Color(1, 1, 1, 0.03))
		draw_rect(cr2, Color(AMBER, 0.8) if g_on else Color(AMBER, 0.18), false, 1.0)
		draw_string(font, cr2.position + Vector2(9, 15), ch[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AMBER if g_on else DIM)
		_groups.append([cr2, ch[1]])
	# tiles
	var n := _visible_count()
	var thumb_list := []
	search.position = _search_r.position
	search.size = _search_r.size
	draw_string(font, Vector2(_search_r.position.x + SEARCH_W + 244.0, _search_r.position.y + 18), "%d parts" % _list.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	if _list.is_empty():
		var empty: String = ("No part matches \"%s\"." % main.build_query) if main.build_query != "" else ("Nothing you can build right now (Only buildable is on)." if main.build_ready else "Nothing researched in this category yet. Open research with U.")
		draw_string(font, Vector2(0, tile_y + TILE_H / 2.0), empty, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, DIM)
	for k in n:
		var i := scroll + k
		if i >= _list.size():
			break
		var t: String = _list[i]
		thumb_list.append(_draw_tile(_tile_rect(k), t, i))
	thumbs.thumbs = thumb_list
	thumbs.queue_redraw()
	if scroll > 0:
		_button(Rect2(10, tile_y, ARROW_W - 4, _tiles_h()), "<", "left", false)
	if scroll + n < _list.size():
		_button(Rect2(10 + ARROW_W + _cols() * (TILE_W + TILE_GAP) - TILE_GAP + 4, tile_y, ARROW_W - 4, _tiles_h()), ">", "right", false)
	# detail strip: the hovered part, else the selected one
	var shown: int = hover_tile if hover_tile >= 0 and hover_tile < _list.size() else main.build_sel
	var dy := tile_y + _tiles_h() + 8.0
	var tw := size.x - 28.0
	draw_line(Vector2(10, dy), Vector2(size.x - 10, dy), Color(AMBER, 0.25), 1.0)
	if shown >= 0 and shown < _list.size():
		var t: String = _list[shown]
		var d := Parts.def(t)
		# hit points read "toughness": "HP" next to an engine looked like its horsepower
		var stats := "%s   %dx%d · %d kg · toughness %d" % [d.name, d.w, d.h, int(d.mass), int(d.hp)]
		if d.role == "engine" and d.power_kw > 0.0:
			# an engine's real output, in horsepower (the sim works in kW and N m)
			stats += " · %d hp" % Catalog.hp_of(d.power_kw)
			var tq: float = float(d.get("stats", {}).get("torque_nm", 0.0))
			if tq > 0.0:
				stats += " · %d Nm" % roundi(tq)
		elif d.power_kw != 0.0:
			stats += " · %s%d kW" % ["+" if d.role in ["generator", "solar"] else "", int(d.power_kw)]
		draw_string(font, Vector2(14, dy + 18), stats, HORIZONTAL_ALIGNMENT_LEFT, tw, 14, AMBER)
		var cost := []
		for c in d.cost:
			cost.append("%d %s" % [d.cost[c], Catalog.item_name(c)])
		var desc: String = d.get("desc", "")
		var line2: String = ("Cost: " + ", ".join(cost)) if not cost.is_empty() else "Free"
		if desc != "":
			line2 += "   ·   " + desc
		draw_string(font, Vector2(14, dy + 36), line2, HORIZONTAL_ALIGNMENT_LEFT, tw, 12, TEXT)
	var g: Dictionary = main.vehicle_view.ghost
	var line3 := "Click a part, then click in the world to place it. Right click removes a part."
	var c3 := DIM
	var why: String = _blocked(_list[shown]) if shown >= 0 and shown < _list.size() else ""
	if why != "":
		line3 = "Can't build yet: " + why
		if why.begins_with("needs a "):   # a machine missing: say how to get one
			line3 += " (build one on the ground: G, Industry tab)"
		c3 = Color("e0b050")
	elif not g.is_empty() and not g.ok:
		line3 = "Can't place here: " + g.why
		c3 = BAD
	draw_string(font, Vector2(14, dy + 54), line3, HORIZONTAL_ALIGNMENT_LEFT, tw - CORNER, 12, c3)

func _button(r: Rect2, label: String, action: String, on: bool) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(r, Color(AMBER, 0.22) if on else Color(1, 1, 1, 0.05))
	draw_rect(r, Color(AMBER, 0.9) if on else Color(AMBER, 0.35), false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + r.size.y / 2.0 + 5.0), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, AMBER if on else TEXT)
	_buttons.append([r, action])

## one part tile; returns the thumbnail entry for the VehicleView that draws the part itself
func _draw_tile(r: Rect2, t: String, i: int) -> Dictionary:
	var font := ThemeDB.fallback_font
	var d := Parts.def(t)
	var locked: bool = i >= _n_ok
	var sel: bool = i == main.build_sel and not locked
	var why := _blocked(t)
	var can: bool = why == ""
	draw_rect(r, Color(AMBER, 0.16) if sel else (Color(1, 1, 1, 0.08) if i == hover_tile else Color(1, 1, 1, 0.03)))
	draw_rect(r, Color(AMBER, 0.95) if sel else Color(AMBER, 0.22), false, 2.0 if sel else 1.0)
	var a := 1.0 if can else 0.45
	# name (up to two lines), size and mass (big icons), then the cost line
	var thumb_h := 58.0 if big else 44.0
	var fs := 11 if big else 9
	var name_y := 76.0 if big else 58.0
	var last_y := 124.0 if big else 86.0
	draw_multiline_string(font, Vector2(r.position.x + 4, r.position.y + name_y), d.name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, fs, 2, Color(TEXT, a))
	if big:
		draw_string(font, Vector2(r.position.x + 6, r.position.y + 110), "%dx%d · %d kg" % [d.w, d.h, int(d.mass)], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, 10, Color(DIM, a))
	var stock: int = main.econ.stock.filter(func(it): return it.t == t).size()
	if locked:
		draw_string(font, Vector2(r.position.x + 6, r.position.y + last_y), " + ".join(main.missing_research(t)), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8, fs - 1 if not big else 10, Color("e0b050"))
	elif stock > 0:
		draw_string(font, Vector2(r.position.x + 6, r.position.y + last_y), "Salvaged x%d" % stock, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, 10, GOOD)
	else:
		# the first ingredient and how many more (the detail strip lists them all); green = enough of everything,
		# yellow = materials there but the machine is not in reach, red = short of something
		var keys: Array = d.cost.keys()
		var enough := true
		for c in keys:
			if main.econ.cargo.get(c, 0) < d.cost[c]:
				enough = false
		var line := "Free"
		if not keys.is_empty():
			line = "%d %s" % [d.cost[keys[0]], Catalog.item_name(keys[0])]
			if keys.size() > 1:
				line += " +%d" % (keys.size() - 1)
		var col := GOOD if enough else BAD
		if enough and not can:
			col = Color("e0b050")
			line = why.replace("needs a ", "needs ")   # the materials are there: say what is missing instead (a machine in reach, most often)
		draw_string(font, Vector2(r.position.x + 6, r.position.y + last_y), line, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, 10, Color(col, maxf(a, 0.75)))
	# thumbnail: fit the footprint into the box above the text (pixels per metre, capped so small parts stay small)
	var box := Rect2(r.position.x + 6, r.position.y + 5, r.size.x - 12, thumb_h)
	# painted art may overhang its footprint (car bodies do): fit the footprint and the art together
	var lo := Vector2.ZERO
	var hi := Vector2(d.w, d.h)
	if d.get("stats", {}).has("art") and d.stats.has("art_rect"):
		var ar: Array = d.stats.art_rect
		lo = Vector2(minf(0.0, float(ar[0])), minf(0.0, float(ar[1])))
		hi = Vector2(maxf(hi.x, float(ar[0]) + float(ar[2])), maxf(hi.y, float(ar[1]) + float(ar[3])))
	var wm: float = (hi.x - lo.x) * Parts.PG
	var hm: float = (hi.y - lo.y) * Parts.PG
	var s: float = minf(minf(box.size.x / wm, box.size.y / hm), 80.0)
	var origin := Vector2(box.position.x + (box.size.x - wm * s) / 2.0, box.position.y + (box.size.y + hm * s) / 2.0)
	origin += Vector2(-lo.x, lo.y) * Parts.PG * s   # back from the art's bottom-left to the footprint's (y up)
	return {"t": t, "origin": origin, "s": s, "alpha": a}
