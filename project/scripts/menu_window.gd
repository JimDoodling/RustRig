class_name MenuWindow
extends Control
## The shared frame of the drawn menu windows (Workshop, Research, Logic): a centred window with a title, a key hint
## and a close button, a scrolling list area, and the drawing helpers they share (buttons, item icons with counts,
## part pictures, progress bars, tags). A window says when it is open (_is_open), how to close (_close), draws its
## list (_draw_body) and acts on its buttons (_do).

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const GOOD := Color("8fd18a")
const BAD := Color("ff8060")
const WARN := Color("e0b050")
const CYAN := Color("5ff0e0")
const BG := Color(0.06, 0.05, 0.04, 0.96)
const HEAD := 40.0

var main = null
var title := ""
var hint := ""
var win := Vector2(860, 470)
var scroll := 0.0
var content_h := 0.0          # how tall the body's content is (set while drawing), for scrolling
var _btns: Array = []         # [Rect2, action, arg]
var _hover_at := Vector2(-1, -1)
var _tex := {}
var thumbs: VehicleView
var _thumb_list := []
var grip: PanelGrip   # drag an empty spot to move the window, the corner to resize it

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	thumbs = VehicleView.new()
	if main != null and main.has_method("grade_material"):
		thumbs.material = main.grade_material()
	add_child(thumbs)

func _is_open() -> bool:
	return false

func _close() -> void:
	pass

func _draw_body(_font: Font, _area: Rect2) -> void:
	pass

func _do(_act: String, _arg) -> void:
	pass

func _process(_dt: float) -> void:
	var on: bool = main != null and _is_open()
	if on != visible:
		visible = on
		scroll = 0.0
		if on:
			PanelGrip.bring_to_front(self)
	if not visible:
		return
	if grip == null:
		grip = PanelGrip.new("win_" + title.to_lower(), "size", Vector2(420, 260))
	var vp := get_viewport_rect().size
	var sz := grip.size_for(self, Vector2(minf(win.x, vp.x - 16.0), minf(win.y, vp.y - Toolbar.H - 120.0)))
	grip.place(self, Vector2(floor((vp.x - sz.x) / 2.0), floor(maxf(8.0, (vp.y - Toolbar.H - 60.0 - sz.y) / 2.0 + 30.0))), sz)
	scroll = clampf(scroll, 0.0, maxf(0.0, content_h - body_rect().size.y))
	queue_redraw()

func body_rect() -> Rect2:
	return Rect2(12, HEAD + 8, size.x - 24, size.y - HEAD - 16)

func _gui_input(event: InputEvent) -> void:
	if grip != null and grip.drag_input(self, event):
		return
	if event is InputEventMouseMotion:
		_hover_at = event.position
		accept_event()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var d: float = -48.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 48.0
			scroll = clampf(scroll + d, 0.0, maxf(0.0, content_h - body_rect().size.y))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var hit := false
			for k in range(_btns.size() - 1, -1, -1):   # the last drawn is on top
				var b: Array = _btns[k]
				if b[0].has_point(event.position):
					if b[1] == "close":
						_close()
					else:
						_do(b[1], b[2])
					hit = true
					break
			if not hit and grip != null and not _clicks_at(event.position):
				grip.start_move(self, event)
		accept_event()
	elif event is InputEventMouseButton:
		accept_event()

func _draw() -> void:
	_btns = []
	_thumb_list = []
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	draw_rect(Rect2(Vector2.ZERO, size), Color(AMBER, 0.55), false, 1.5)
	draw_rect(Rect2(0, 0, size.x, HEAD), Color(AMBER, 0.08))
	draw_string(font, Vector2(14, 27), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, AMBER)
	var tw: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_string(font, Vector2(30 + tw, 26), hint, HORIZONTAL_ALIGNMENT_LEFT, size.x - tw - 90, 12, DIM)
	var xr := Rect2(size.x - 36, 7, 26, 26)
	draw_rect(xr, Color(1, 1, 1, 0.05))
	draw_rect(xr, Color(AMBER, 0.5), false, 1.0)
	draw_line(xr.position + Vector2(8, 8), xr.end - Vector2(8, 8), TEXT, 2.0)
	draw_line(Vector2(xr.end.x - 8, xr.position.y + 8), Vector2(xr.position.x + 8, xr.end.y - 8), TEXT, 2.0)
	_btns.append([xr, "close", null])
	_draw_body(font, body_rect())
	if content_h > body_rect().size.y + 1.0:
		# a scroll bar along the right edge
		var br := body_rect()
		var track := Rect2(size.x - 8, br.position.y, 4, br.size.y)
		draw_rect(track, Color(1, 1, 1, 0.06))
		var h: float = maxf(20.0, track.size.y * br.size.y / content_h)
		var y: float = track.position.y + (track.size.y - h) * (scroll / maxf(1.0, content_h - br.size.y))
		draw_rect(Rect2(track.position.x, y, 4, h), Color(AMBER, 0.6))
	PanelGrip.draw_corner(self, size)
	thumbs.thumbs = _thumb_list
	thumbs.queue_redraw()

## a window whose body takes clicks on its own (not through button()) says where, so a press there doesn't move it
func _clicks_at(_p: Vector2) -> bool:
	return false

## a row of the scrolling body is drawn only if it fits whole (no clipping in _draw)
func shown(r: Rect2) -> bool:
	var br := body_rect()
	return r.position.y >= br.position.y - 0.5 and r.end.y <= br.end.y + 0.5

func card(r: Rect2, on: bool, dim := false) -> void:
	var hov: bool = r.has_point(_hover_at)
	draw_rect(r, Color(AMBER, 0.15) if on else (Color(1, 1, 1, 0.07) if hov and not dim else Color(1, 1, 1, 0.035)))
	draw_rect(r, Color(AMBER, 0.9) if on else Color(AMBER, 0.32 if hov and not dim else 0.18), false, 2.0 if on else 1.0)

func button(r: Rect2, label: String, act: String, arg = null, enabled := true, col := AMBER, fs := 13) -> void:
	var font := ThemeDB.fallback_font
	var hov: bool = enabled and r.has_point(_hover_at)
	draw_rect(r, Color(col, 0.28 if hov else 0.16) if enabled else Color(1, 1, 1, 0.03))
	draw_rect(r, Color(col, 0.85) if enabled else Color(DIM, 0.3), false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + r.size.y / 2.0 + fs * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, TEXT if enabled else DIM)
	if enabled:
		_btns.append([r, act, arg])

func tag(font: Font, at: Vector2, label: String, c: Color) -> float:
	var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 12.0
	var r := Rect2(at, Vector2(w, 16))
	draw_rect(r, Color(c, 0.15))
	draw_rect(r, Color(c, 0.6), false, 1.0)
	draw_string(font, Vector2(r.position.x, r.position.y + 12), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, c)
	return r.end.x

func bar(r: Rect2, frac: float, c: Color) -> void:
	draw_rect(r, Color(1, 1, 1, 0.08))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), c)

func have(k: String) -> int:
	return int(main.econ.cargo.get(k, 0))

## an item cost: icon, "need" and what you have (green when enough, red when short). Returns its right edge
func cost_item(font: Font, at: Vector2, id: String, n: int, sz := 34.0) -> float:
	var ir := Rect2(at, Vector2(sz, sz))
	draw_rect(ir, Color(0, 0, 0, 0.25))
	ItemIcon.draw(self, ir.grow(-3), id, 1.0)
	var ok: bool = have(id) >= n
	draw_string(font, Vector2(ir.end.x + 4, at.y + 13), "%d %s" % [n, Catalog.item_name(id)], HORIZONTAL_ALIGNMENT_LEFT, 120, 11, TEXT)
	draw_string(font, Vector2(ir.end.x + 4, at.y + 28), "have %d" % have(id), HORIZONTAL_ALIGNMENT_LEFT, 120, 10, GOOD if ok else BAD)
	var w: float = maxf(font.get_string_size("%d %s" % [n, Catalog.item_name(id)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x, 44.0)
	return ir.end.x + 4.0 + minf(w, 120.0) + 12.0

## a part's picture: its painted art, else the game's own drawing of it (the VehicleView child)
func part_pic(r: Rect2, t: String, a := 1.0) -> void:
	draw_rect(r, Color(0, 0, 0, 0.3))
	if not _tex.has(t):
		var st: Dictionary = Parts.def(t).get("stats", {})
		var path: String = String(st.get("art", ""))
		if path == "" and st.get("gun_rig", null) is Dictionary:
			path = String(st.gun_rig.get("gun", st.gun_rig.get("mount", "")))
		_tex[t] = load(path) if path != "" and ResourceLoader.exists(path) else null
	var tex: Texture2D = _tex[t]
	if tex != null:
		var ts := Vector2(tex.get_width(), tex.get_height())
		var ds: Vector2 = ts * minf((r.size.x - 6) / ts.x, (r.size.y - 6) / ts.y)
		draw_texture_rect(tex, Rect2(r.get_center() - ds * 0.5, ds), false, Color(1, 1, 1, a))
		return
	var d: Dictionary = Parts.def(t)
	var box := r.grow(-4)
	var wm: float = maxf(0.1, d.w * Parts.PG)
	var hm: float = maxf(0.1, d.h * Parts.PG)
	var sc: float = minf(box.size.x / wm, box.size.y / hm)
	_thumb_list.append({"t": t, "origin": Vector2(box.position.x + (box.size.x - wm * sc) / 2.0, box.position.y + (box.size.y + hm * sc) / 2.0), "s": sc, "alpha": a})

func arrow(at: Vector2, w: float, c: Color) -> void:
	draw_line(at, at + Vector2(w, 0), c, 3.0)
	draw_colored_polygon(PackedVector2Array([at + Vector2(w + 6, 0), at + Vector2(w - 4, -7), at + Vector2(w - 4, 7)]), c)
