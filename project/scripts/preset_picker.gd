class_name PresetPicker
extends Control
## Preset rigs (build mode, the build menu's "Presets" button): a scrolling strip of ready-made rigs built from the
## painted parts, each with its thumbnail, name, size and what it still needs. Click a card to pick it, Load to swap
## your rig for it: the old rig goes into the parts inventory, the preset takes parts from the inventory first, then
## pays for the rest from cargo (free with dev free build). Wheel or the arrows scroll; Esc or Close shuts it.
## Your own builds come first: "Save current rig" keeps the rig being built (weld parts too) with a thumbnail cut from
## the screen, in user://my_rigs.json. "Save over" writes the rig being built over the picked card: one of yours, or a
## ready-made rig (your version replaces it in the list, marked EDITED; the original stays in the game files).
## "Delete" (a second click confirms) removes one of yours, puts an edited ready-made rig back to the original, or hides
## an unedited ready-made rig; "Restore" brings the hidden ones back.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const GOOD := Color("8fd18a")
const BAD := Color("ff8060")
const DIR := "res://art/rig/presets/"
const CARD_W := 250.0
const CARD_H := 190.0
const GAP := 10.0
const PAD := 14.0

var main = null
var presets: Array = []       # [{id, name, json, thumb, parts}]
var _tex := {}                # id -> Texture2D
var scroll := 0
var sel := 0
var _cards: Array = []        # [Rect2, index]
var _btns: Array = []         # [Rect2, action]
var builtin: Array = []       # the ready-made rigs (index.json)
var mine: Array = []          # your saved builds: [{id, name, mine: true, rows, welds, parts}]
var overrides := {}           # ready-made rig id -> your edited version {rows, welds, parts, thumb}
var hidden_ids: Array = []        # ready-made rig ids you deleted (hidden; Restore brings them back)
var _confirm_del := -1        # the card a first Delete click armed
const MY_RIGS := "user://my_rigs.json"
const MY_THUMBS := "user://rig_thumbs/"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	if FileAccess.file_exists(DIR + "index.json"):
		builtin = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json")).get("presets", [])
	_load_mine()

func _load_mine() -> void:
	mine = []
	overrides = {}
	hidden_ids = []
	if FileAccess.file_exists(MY_RIGS):
		var j = JSON.parse_string(FileAccess.get_file_as_string(MY_RIGS))
		if j is Dictionary:
			for e in j.get("rigs", []):
				e["mine"] = true
				mine.append(e)
			overrides = j.get("overrides", {})
			hidden_ids = j.get("hidden_ids", [])
	_rebuild_list()

## your builds first, then the ready-made rigs (your edited version in place of an original, hidden ones left out)
func _rebuild_list() -> void:
	var shown := []
	for e in builtin:
		if hidden_ids.has(String(e.id)):
			continue
		if overrides.has(String(e.id)):
			var o: Dictionary = overrides[String(e.id)]
			var q: Dictionary = e.duplicate()
			q["rows"] = o.rows
			q["welds"] = o.get("welds", [])
			q["parts"] = o.get("parts", o.rows.size())
			q["edited"] = true
			if String(o.get("thumb", "")) != "":
				q["thumb_user"] = o.thumb
			shown.append(q)
		else:
			shown.append(e)
	presets = mine + shown

func _save_mine() -> void:
	var out := []
	for e in mine:
		var q: Dictionary = e.duplicate(true)
		q.erase("mine")
		out.append(q)
	var f := FileAccess.open(MY_RIGS, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"rigs": out, "overrides": overrides, "hidden_ids": hidden_ids}, " "))

## the rig being built, as saved rows and weld rows
func _current_rows() -> Array:
	return main.parts.map(func(p): return {"t": p.t, "x": int(p.x), "y": int(p.y), "rot": int(p.get("rot", 0))})

func _current_welds() -> Array:
	return main.welds.map(func(w): return {"t": w.t, "x": w.x, "y": w.y, "a": w.get("a", 0.0), "flip": w.get("flip", false), "layer": w.get("layer", 1)})

## a thumbnail of the rig being built, saved as `id` (the menus step aside for the frame it is taken); "" if none
func _snap(id: String) -> String:
	var bp_vis: bool = main.build_panel.visible
	main.build_panel.visible = false
	visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = main.rig_snapshot()
	main.build_panel.visible = bp_vis
	visible = true
	if img == null:
		return ""
	DirAccess.make_dir_recursive_absolute(MY_THUMBS)
	var tp := MY_THUMBS + id + ".png"
	img.save_png(tp)
	return tp

## write the rig being built over the picked card: one of yours is updated, a ready-made one gets your version
func save_over() -> void:
	if main == null or main.parts.is_empty() or sel < 0 or sel >= presets.size():
		return
	var e: Dictionary = presets[sel]
	var rs := _current_rows()
	var ws := _current_welds()
	var tid := "%s_%d" % [String(e.id), Time.get_unix_time_from_system()]
	var tp: String = await _snap(tid)
	if e.get("mine", false):
		var old_t := String(e.get("thumb", ""))
		e.rows = rs
		e.welds = ws
		e.parts = rs.size() + ws.size()
		if tp != "":
			if old_t != "" and FileAccess.file_exists(old_t):
				DirAccess.remove_absolute(old_t)
			e.thumb = tp
	else:
		var prev: Dictionary = overrides.get(String(e.id), {})
		if String(prev.get("thumb", "")) != "" and FileAccess.file_exists(String(prev.thumb)):
			DirAccess.remove_absolute(String(prev.thumb))
		overrides[String(e.id)] = {"rows": rs, "welds": ws, "parts": rs.size() + ws.size(), "thumb": tp}
	_tex.erase(e.id)
	var keep_id := String(e.id)
	_rebuild_list()
	for i in presets.size():
		if String(presets[i].id) == keep_id:
			sel = i
	_save_mine()
	main.hud.toast("Saved over %s" % e.name)

## bring back every ready-made rig you hid
func restore_hidden() -> void:
	hidden_ids = []
	_rebuild_list()
	_save_mine()
	main.hud.toast("The hidden ready-made rigs are back")

## keep the rig being built as one of your builds: its parts and weld parts, and a thumbnail cut from the screen
func save_current() -> void:
	if main == null or main.parts.is_empty():
		return
	var cab := "Rig"
	for p in main.parts:
		if Parts.def(p.t).role == "cockpit":
			cab = String(Parts.def(p.t).name)
			break
	var n := 1
	var names: Array = mine.map(func(e): return String(e.name))
	while names.has("My %s %d" % [cab, n]):
		n += 1
	var id := "my_%d" % Time.get_unix_time_from_system()
	var rs := _current_rows()
	var ws := _current_welds()
	var e := {"id": id, "name": "My %s %d" % [cab, n], "rows": rs, "welds": ws, "parts": rs.size() + ws.size(), "thumb": "", "mine": true}
	e.thumb = await _snap(id)
	mine.push_front(e)
	_rebuild_list()
	_save_mine()
	sel = 0
	scroll = 0
	main.hud.toast("Saved your build as %s" % e.name)

func _delete_sel() -> void:
	if sel < 0 or sel >= presets.size():
		return
	var e: Dictionary = presets[sel]
	var what := "delete" if e.get("mine", false) else ("put back the original" if e.get("edited", false) else "hide")
	if _confirm_del != sel:
		_confirm_del = sel
		main.hud.toast("Click again to %s: %s" % [what, e.name])
		return
	if e.get("mine", false):
		mine.erase(e)
		if String(e.get("thumb", "")) != "" and FileAccess.file_exists(String(e.thumb)):
			DirAccess.remove_absolute(String(e.thumb))
		main.hud.toast("Deleted %s" % e.name)
	elif e.get("edited", false):
		var o: Dictionary = overrides.get(String(e.id), {})
		if String(o.get("thumb", "")) != "" and FileAccess.file_exists(String(o.thumb)):
			DirAccess.remove_absolute(String(o.thumb))
		overrides.erase(String(e.id))
		main.hud.toast("%s is back to the original" % e.name)
	else:
		hidden_ids.append(String(e.id))
		main.hud.toast("Hid %s (Restore brings it back)" % e.name)
	_tex.erase(e.id)
	_rebuild_list()
	_save_mine()
	_confirm_del = -1
	sel = clampi(sel, 0, presets.size() - 1)

func open() -> void:
	visible = true
	_layout()
	queue_redraw()
	PanelGrip.bring_to_front(self)

func close() -> void:
	visible = false

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

func _thumb(e: Dictionary) -> Texture2D:
	if not _tex.has(e.id):
		if e.get("mine", false) or e.has("thumb_user"):
			var tp := String(e.get("thumb_user", e.get("thumb", "")))
			_tex[e.id] = ImageTexture.create_from_image(Image.load_from_file(tp)) if tp != "" and FileAccess.file_exists(tp) else null
		else:
			_tex[e.id] = load(DIR + String(e.thumb)) if ResourceLoader.exists(DIR + String(e.thumb)) else null
	return _tex[e.id]

## the preset's part list as rig parts
static func rows(e: Dictionary) -> Array:
	if e.has("rows"):
		return e.rows.map(func(a): return {"t": String(a.t), "x": int(a.x), "y": int(a.y), "rot": int(a.get("rot", 0))})
	var j = JSON.parse_string(FileAccess.get_file_as_string(DIR + String(e.json)))
	var rs: Array = j.parts.duplicate()
	rs.sort_custom(func(a, b): return float(a.get("z", 0)) < float(b.get("z", 0)))   # draw order; some files have none
	return rs.map(func(a): return {"t": a.id, "x": int(a.x), "y": int(a.y), "rot": int(a.get("rot", 0))})

func _cols() -> int:
	return maxi(1, int((size.x - 2.0 * PAD - 60.0 + GAP) / (CARD_W + GAP)))

var grip := PanelGrip.new("presets", "zoom")   # drag an empty spot to move, the corner to scale it

func _layout() -> void:
	var vp := get_viewport_rect().size
	var w: float = minf(vp.x - 40.0, PAD * 2.0 + 60.0 + 5.0 * (CARD_W + GAP))
	grip.place(self, Vector2(floor((vp.x - w) / 2.0), floor(vp.y * 0.18)), Vector2(w, CARD_H + 150.0))

func _process(_d: float) -> void:
	if visible:
		if main == null or main.mode != "build":
			close()
		_layout()
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
				scroll = maxi(0, scroll - 1)
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
				scroll = mini(maxi(0, presets.size() - _cols()), scroll + 1)
			MOUSE_BUTTON_LEFT:
				if not _click(event.position):
					grip.start_move(self, event)
		accept_event()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		accept_event()

## a click on a card or button; false when it hit neither (an empty spot: the panel moves)
func _click(at: Vector2) -> bool:
	for c in _cards:
		if c[0].has_point(at):
			if sel == c[1]:
				_load()   # a second click on the picked card loads it
			sel = c[1]
			_confirm_del = -1
			return true
	for b in _btns:
		if b[0].has_point(at):
			match b[1]:
				"left":
					scroll = maxi(0, scroll - _cols())
				"right":
					scroll = mini(maxi(0, presets.size() - _cols()), scroll + _cols())
				"load":
					_load()
				"save":
					save_current()
				"delete":
					_delete_sel()
				"over":
					save_over()
				"restore":
					restore_hidden()
				"close":
					close()
			return true
	return false

func _load() -> void:
	if sel < 0 or sel >= presets.size():
		return
	var why: String = main.load_preset(rows(presets[sel]), String(presets[sel].name), presets[sel].get("welds", []))
	if why == "":
		close()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.05, 0.04, 0.97))
	draw_rect(Rect2(Vector2.ZERO, size), Color(AMBER, 0.6), false, 1.5)
	draw_string(font, Vector2(PAD, 26), "PRESET RIGS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	draw_string(font, Vector2(PAD + 150, 25), "%d of your builds · %d ready-made · click to pick, click again or Load to build it · Save over keeps your changes" % [mine.size(), builtin.size() - hidden_ids.size()], HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2 - 160, 12, DIM)
	_cards = []
	_btns = []
	var n := _cols()
	scroll = clampi(scroll, 0, maxi(0, presets.size() - n))
	var x0 := PAD + 30.0
	for k in n:
		var i := scroll + k
		if i >= presets.size():
			break
		var e: Dictionary = presets[i]
		var r := Rect2(x0 + k * (CARD_W + GAP), 44, CARD_W, CARD_H)
		var on := i == sel
		draw_rect(r, Color(AMBER, 0.16) if on else Color(1, 1, 1, 0.04))
		draw_rect(r, Color(AMBER, 0.9) if on else Color(AMBER, 0.22), false, 1.0)
		var t := _thumb(e)
		if t != null:
			var ts := Vector2(t.get_width(), t.get_height())
			var sc: float = minf((CARD_W - 16.0) / ts.x, (CARD_H - 56.0) / ts.y)
			var dsz := ts * sc
			draw_texture_rect(t, Rect2(r.position + Vector2((CARD_W - dsz.x) / 2.0, 8.0 + (CARD_H - 56.0 - dsz.y)), dsz), false)
		draw_string(font, r.position + Vector2(10, CARD_H - 30), String(e.name), HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 20, 14, AMBER if on else TEXT)
		if e.get("mine", false) or e.get("edited", false):
			var tag := "MY" if e.get("mine", false) else "EDITED"
			var tw: float = 38.0 if tag == "MY" else 66.0
			draw_rect(Rect2(r.position + Vector2(CARD_W - tw - 6, 6), Vector2(tw, 18)), Color(GOOD, 0.25))
			draw_string(font, r.position + Vector2(CARD_W - tw - 2, 20), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOOD)
		var need: Array = main.preset_needs(rows(e))
		var line := "%d parts · ready" % int(e.parts) if need.is_empty() else "needs " + ", ".join(need.slice(0, 2)) + (" …" if need.size() > 2 else "")
		draw_string(font, r.position + Vector2(10, CARD_H - 12), line, HORIZONTAL_ALIGNMENT_LEFT, CARD_W - 20, 11, GOOD if need.is_empty() else BAD)
		_cards.append([r, i])
	# scroll arrows, a position line, Load and Close
	var ay := 44.0
	if scroll > 0:
		_btn(Rect2(PAD, ay, 24, CARD_H), "<", "left")
	if scroll + n < presets.size():
		_btn(Rect2(x0 + n * (CARD_W + GAP) - GAP + 6, ay, 24, CARD_H), ">", "right")
	var by := 44.0 + CARD_H + 14.0
	draw_string(font, Vector2(PAD, by + 18), "%d-%d of %d" % [scroll + 1, mini(scroll + n, presets.size()), presets.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
	_btn(Rect2(size.x - PAD - 690, by, 150, 28), "Save as new", "save")
	var can_del: bool = sel >= 0 and sel < presets.size()
	if can_del:
		_btn(Rect2(size.x - PAD - 530, by, 120, 28), "Save over", "over")
		_btn(Rect2(size.x - PAD - 400, by, 160, 28), "Delete?  click again" if _confirm_del == sel else "Delete", "delete")
	if not hidden_ids.is_empty():
		_btn(Rect2(PAD + 80, by, 130, 28), "Restore (%d)" % hidden_ids.size(), "restore")
	_btn(Rect2(size.x - PAD - 230, by, 120, 28), "Load rig", "load")
	_btn(Rect2(size.x - PAD - 100, by, 100, 28), "Close", "close")
	if false:
		draw_string(font, Vector2(PAD + 90, by + 18), "Loading puts your current rig in the parts inventory.", HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2 - 680, 12, DIM)
	PanelGrip.draw_corner(self, size)

func _btn(r: Rect2, label: String, action: String) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(r, Color(1, 1, 1, 0.05))
	draw_rect(r, Color(AMBER, 0.5), false, 1.0)
	draw_string(font, r.position + Vector2(0, r.size.y / 2 + 5), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, TEXT)
	_btns.append([r, action])
