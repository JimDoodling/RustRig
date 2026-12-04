class_name StudioCanvas
extends Control
## The Asset Studio's editing view: draws the open image over a checkerboard with the selection (tinted, with a
## dotted edge), the floating layer through its transform with handles, an optional part-cell grid and pixel grid.
## Wheel zooms about the cursor, middle drag or space + drag pans; the left button runs the current tool.
## Select tools: shift adds, alt subtracts, shift + alt intersects.

signal hover(px: Vector2i, col: Color)     # the pixel under the mouse and its colour
signal picked(col: Color)                  # eyedropper
signal info(text: String)

var doc: StudioDoc
var zoom := 1.0
var pan := Vector2(40, 40)
var tool := "rect"
# tool options (set by the studio)
var tol := 0.12
var contiguous := true
var brush_r := 6.0
var hardness := 0.6
var col := Color(0.8, 0.2, 0.1, 1.0)
var col2 := Color(0.8, 0.2, 0.1, 0.0)      # the gradient's far colour
var radial := false                        # gradient shape
var clone_src := Vector2(-1, -1)           # clone stamp source (Alt+click), image px
var _clone_off := Vector2.ZERO
var keep_aspect := false
# overlays
var cell_grid := Vector2i.ZERO            # a part's cells across and down (0: off)
var cell_rect := Rect2()                  # the part's art_rect in cells, to place the grid on the image
var pixel_grid := true
var show_seams := true                     # backdrop stage: where the edited layer's tiles join
var markers: Array = []                   # [[image px, label], ...] placement points from the asset's metadata
var bg_mode := 0                          # 0 checker, 1 dark, 2 light, 3 sky

var _ltex: Array = []                    # one texture per layer, bottom first
var _limg: Array = []
# ---- backdrop stage: a whole theme on one canvas the size of the game's screen (SkyView.STAGE), each layer drawn
# where the game will draw it (its place: foot, height, x, fill_below) and tiled across like the game tiles it.
# One layer at a time is edited (stage_active); every tool works on it through its placement.
signal placement_changed                   # the active layer's place was dragged
var stage: Array = []                      # [{name, doc, place, visible, tex, foot_col}]
var stage_active := -1
var _place_from := Vector2.ZERO
var _place_start := {}
var _placing := false
var _comp_tex: ImageTexture               # the blended picture, when a layer has a blend mode or a mask
var _comp_img: Image
var shape_kind := "rect"                   # shape tool: line, rect, ellipse
var shape_fill := false
var shape_width := 3.0
var burn := false                          # tone tool: dodge (false) or burn
var strength := 0.6                        # smudge / tone strength
var _comp_dirty := false
var _comp_at := 0                    # the Image each texture was made from (a new Image means a new texture)
var _mask_tex: ImageTexture
var _flt_tex: ImageTexture
var _checker: ImageTexture
var _drag := false
var _drag_from := Vector2.ZERO           # image px
var _drag_now := Vector2.ZERO
var _lasso := PackedVector2Array()
var _panning := false
var _space := false
var _last_paint := Vector2.ZERO
var _xf_mode := ""                       # transform drag: "move", "scale", "rotate", "skew"
var _xf_start := {}

func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var c := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			c.set_pixel(x, y, Color(0.36, 0.36, 0.38) if (x / 8 + y / 8) % 2 == 0 else Color(0.28, 0.28, 0.3))
	_checker = ImageTexture.create_from_image(c)

func set_doc(d: StudioDoc, refit := true) -> void:
	if doc != null:
		for pair in [[doc.changed, _on_changed], [doc.mask_changed, _on_mask], [doc.float_changed, _on_float], [doc.layers_changed, _on_layers]]:
			if pair[0].is_connected(pair[1]): pair[0].disconnect(pair[1])
	doc = d
	_ltex = []; _limg = []; _mask_tex = null; _flt_tex = null
	_comp_tex = null; _comp_img = null; _comp_dirty = false
	if doc != null:
		doc.dirty_rect = Rect2i()
		doc.wrap_x = in_stage()
	if doc != null:
		doc.changed.connect(_on_changed)
		doc.mask_changed.connect(_on_mask)
		doc.float_changed.connect(_on_float)
		doc.layers_changed.connect(_on_layers)
		_on_changed(); _on_mask(); _on_float()
		if refit: fit()
	queue_redraw()

func fit() -> void:
	if doc == null:
		return
	if size.x < 10 or not is_visible_in_tree():
		auto_fit = true             # not laid out yet: fit when it gets its size
		return
	var sz := SkyView.STAGE if in_stage() else Vector2(doc.w(), doc.h())
	zoom = clampf(minf((size.x - 60) / sz.x, (size.y - 60) / sz.y), 0.05, 32.0)
	if zoom >= 1.0 and not in_stage():
		zoom = floorf(zoom)                 # whole pixels on screen
	pan = ((size - sz * zoom) * 0.5).round()
	auto_fit = true
	_filter()
	queue_redraw()

func _filter() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if zoom * (_axf().get_scale().x if in_stage() else 1.0) >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR

const ZOOM_STEPS := [1.0, 2.0, 3.0, 4.0, 6.0, 8.0, 12.0, 16.0, 24.0, 32.0, 48.0, 64.0]
## the next zoom in (dir 1) or out (-1): free below 100%, whole-number steps above
func zoom_step(dir: int) -> float:
	if dir > 0:
		if zoom < 1.0: return minf(1.0, zoom * 1.25)
		for z in ZOOM_STEPS:
			if z > zoom + 0.001: return z
		return 64.0
	if zoom <= 1.0: return zoom / 1.25
	for i in range(ZOOM_STEPS.size() - 1, -1, -1):
		if ZOOM_STEPS[i] < zoom - 0.001: return ZOOM_STEPS[i]
	return 1.0

## the window or a panel changed size: keep the view's centre where it was (no jump, no refit)
var _last_size := Vector2.ZERO
var auto_fit := false          # still as fit() left it: a resize fits again (until you zoom or pan)
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if auto_fit and doc != null:
			fit()
		elif _last_size != Vector2.ZERO:
			pan += (size - _last_size) * 0.5
		_last_size = size
		queue_redraw()

func set_zoom(z: float, about := Vector2(-1, -1)) -> void:
	if about.x < 0:
		about = size * 0.5
	var ip := to_stage(about)
	zoom = clampf(z, 0.05, 64.0)
	pan = (about - ip * zoom).round()
	auto_fit = false
	_filter()
	queue_redraw()

func in_stage() -> bool:
	return stage_active >= 0 and stage_active < stage.size()

## a layer's own pixels -> stage pixels: scaled to its height, its foot on its line, slid by x
func place_xf(e: Dictionary) -> Transform2D:
	var d: StudioDoc = e.doc
	var pl: Dictionary = e.place
	var sc: float = float(pl.height) * SkyView.STAGE.y / maxf(1.0, d.h())
	return Transform2D(0.0, Vector2(sc, sc), 0.0, Vector2(float(pl.get("x", 0.0)) * SkyView.STAGE.x, float(pl.foot) * SkyView.STAGE.y - d.h() * sc))

func _axf() -> Transform2D:
	return place_xf(stage[stage_active]) if in_stage() else Transform2D.IDENTITY

func _view() -> Transform2D:
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, pan)

func to_stage(p: Vector2) -> Vector2:
	return (p - pan) / zoom

## screen -> the active layer's pixels
func to_img(p: Vector2) -> Vector2:
	return _axf().affine_inverse() * to_stage(p)

## the active layer's pixels -> screen
func to_scr(p: Vector2) -> Vector2:
	return pan + (_axf() * p) * zoom

## open a backdrop theme: entries [{name, doc, place, visible}], editing entry `active`
func set_stage(entries: Array, active: int) -> void:
	stage = entries
	for e in stage:
		_stage_refresh(e)
	stage_active = active
	set_doc(stage[active].doc, false)
	fit()

func clear_stage() -> void:
	stage = []; stage_active = -1

func set_stage_active(i: int) -> void:
	if not in_stage() or i == stage_active: return
	_stage_refresh(stage[stage_active])
	stage_active = i
	set_doc(stage[i].doc, false)
	queue_redraw()

## a layer's picture as it is now (for drawing it while another layer is being edited), and its bottom colour
func _stage_refresh(e: Dictionary) -> void:
	var im: Image = e.doc.composite()
	e["tex"] = ImageTexture.create_from_image(im)
	var acc := Color(0, 0, 0, 0); var n := 0
	for y in range(maxi(0, im.get_height() - 4), im.get_height()):
		for x in range(0, im.get_width(), 8):
			var px := im.get_pixel(x, y)
			if px.a > 0.5:
				acc += px; n += 1
	e["foot_col"] = Color(acc.r / n, acc.g / n, acc.b / n, 1.0) if n > 0 else Color(0, 0, 0, 0)

func _on_changed() -> void:
	if doc == null: return
	var n: int = doc.layers.size()
	_ltex.resize(n); _limg.resize(n)
	for i in n:
		var im: Image = doc.layers[i].img
		if _ltex[i] == null or _limg[i] != im or _ltex[i].get_size() != Vector2(im.get_size()):
			_ltex[i] = ImageTexture.create_from_image(im)
		elif i == doc.active:
			_ltex[i].update(im)        # painted in place
		_limg[i] = im
	if doc.needs_cpu():
		var dr: Rect2i = doc.dirty_rect
		doc.dirty_rect = Rect2i()
		if _comp_tex == null or _comp_img == null or _comp_img.get_size() != Vector2i(doc.w(), doc.h()):
			_comp_img = doc.composite(); _comp_tex = ImageTexture.create_from_image(_comp_img)   # build it now
		elif dr.size.x > 0:
			# a brush touched just this area: recomposite it alone, live
			var reg := doc.composite_region(dr)
			_comp_img.blit_rect(reg, Rect2i(Vector2i.ZERO, reg.get_size()), dr.position.max(Vector2i.ZERO))
			_comp_tex.update(_comp_img)
		else:
			_comp_dirty = true; _comp_at = Time.get_ticks_msec()        # anything else: rebuild after a moment
	else:
		_comp_tex = null
	queue_redraw()

## a layer was added, removed, reordered, hidden, re-blended or masked: the blended picture is rebuilt at once
func _on_layers() -> void:
	_on_changed()
	if doc != null and doc.needs_cpu():
		_comp_dirty = false
		_comp_img = doc.composite(); _comp_tex = ImageTexture.create_from_image(_comp_img)
		queue_redraw()

## the blended picture is rebuilt a moment after the last change (it is slow on big images)
func _process(_d: float) -> void:
	if _comp_dirty and doc != null and Time.get_ticks_msec() - _comp_at > 60:
		_comp_dirty = false
		_comp_img = doc.composite(); _comp_tex = ImageTexture.create_from_image(_comp_img)
		queue_redraw()

## the selection as a picture: a faint blue wash inside, a dotted black-and-white edge
func _on_mask() -> void:
	if doc == null: return
	if not doc.has_sel:
		_mask_tex = null; queue_redraw(); return
	var W := doc.w(); var H := doc.h(); var m := doc.mask
	var d := PackedByteArray(); d.resize(W * H * 4)
	var sb := doc.sel_bounds()
	for y in range(sb.position.y, sb.end.y):
		for x in range(sb.position.x, sb.end.x):
			var i := y * W + x
			var v := m[i]
			if v == 0: continue
			var inside := v >= 128
			var edge := false
			if inside:
				edge = x == 0 or y == 0 or x == W - 1 or y == H - 1 or m[i - 1] < 128 or m[i + 1] < 128 or m[i - W] < 128 or m[i + W] < 128
			var j := i * 4
			if edge:
				var on := ((x + y) / 3) % 2 == 0
				d[j] = 255 if on else 0; d[j + 1] = 255 if on else 0; d[j + 2] = 255 if on else 0; d[j + 3] = 255
			else:
				d[j] = 80; d[j + 1] = 160; d[j + 2] = 255; d[j + 3] = int(v * 0.22)
	_mask_tex = ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, d))
	queue_redraw()

func _on_float() -> void:
	_flt_tex = ImageTexture.create_from_image(doc.flt) if doc != null and doc.flt != null else null
	queue_redraw()

# ---------------- drawing ----------------
func _draw() -> void:
	match bg_mode:
		1: draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.12, 0.13))
		2: draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.83, 0.78))
		3: draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.68, 0.8))
		_: draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.2, 0.22))
	if doc == null:
		draw_string(ThemeDB.fallback_font, size * 0.5 - Vector2(140, 0), "Pick an image in the browser to edit it", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.7, 0.7))
		return
	var lr := Rect2(Vector2.ZERO, Vector2(doc.w(), doc.h()))       # the active layer, in its own pixels
	var ax := _view() * _axf()
	if in_stage():
		_draw_stage()
	else:
		draw_set_transform_matrix(ax)
		if bg_mode == 0:
			draw_texture_rect(_checker, lr, true)
		_draw_active(lr, 0)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if _flt_tex != null:
		var half := Vector2(doc.flt.get_width(), doc.flt.get_height()) * 0.5
		draw_set_transform_matrix(ax * doc.flt_xf())
		draw_texture_rect(_flt_tex, Rect2(-half, half * 2.0), false, Color(1, 1, 1, 0.95))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_draw_handles()
	draw_set_transform_matrix(ax)
	if _mask_tex != null:
		draw_texture_rect(_mask_tex, lr, false)
	draw_rect(lr, Color(1, 0.8, 0.2, 0.9) if in_stage() else Color(0, 0, 0, 0.6), false, 1.0 / maxf(0.01, ax.get_scale().x))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if pixel_grid and px_scale() >= 8.0:
		var lo := to_img(Vector2.ZERO).floor().max(Vector2.ZERO); var hi := to_img(size).ceil().min(Vector2(doc.w(), doc.h()))
		for x in range(int(lo.x), int(hi.x) + 1):
			draw_line(to_scr(Vector2(x, lo.y)), to_scr(Vector2(x, hi.y)), Color(0, 0, 0, 0.15))
		for y in range(int(lo.y), int(hi.y) + 1):
			draw_line(to_scr(Vector2(lo.x, y)), to_scr(Vector2(hi.x, y)), Color(0, 0, 0, 0.15))
	_draw_cell_grid()
	if show_seams and in_stage():
		# the joins between copies of the tiled layer: paint across them with care (Shift+O brings one to the middle)
		var lo := to_img(Vector2.ZERO).x; var hi := to_img(Vector2(size.x, 0)).x
		for k in range(floori(minf(lo, hi) / doc.w()), ceili(maxf(lo, hi) / doc.w()) + 1):
			var a := to_scr(Vector2(k * doc.w(), 0)); var b := to_scr(Vector2(k * doc.w(), doc.h()))
			draw_dashed_line(a, b, Color(0.3, 0.9, 1.0, 0.8), 1.5, 8.0)
	for m in markers:
		var p := to_scr(m[0])
		draw_circle(p, 5.0, Color(1, 0.3, 0.3, 0.9))
		draw_line(p - Vector2(10, 0), p + Vector2(10, 0), Color(1, 1, 1, 0.8)); draw_line(p - Vector2(0, 10), p + Vector2(0, 10), Color(1, 1, 1, 0.8))
		draw_string(ThemeDB.fallback_font, p + Vector2(8, -8), String(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.9))
	# the tool's live shape
	if _drag:
		var a := to_scr(_drag_from); var b := to_scr(_drag_now)
		var rr := Rect2(a, b - a).abs()
		match tool:
			"rect", "crop": draw_rect(rr, Color(1, 1, 1, 0.9), false, 1.0)
			"shape":
				match shape_kind:
					"line": draw_line(a, b, col, maxf(1.0, shape_width * px_scale()))
					"rect": draw_rect(rr, col, shape_fill, -1.0 if shape_fill else maxf(1.0, shape_width * px_scale()))
					"ellipse": _draw_ellipse(rr)
			"gradient":
				draw_line(a, b, Color(1, 1, 1, 0.9), 1.5)
				draw_circle(a, 4.0, col); draw_circle(b, 4.0, Color(col2, maxf(col2.a, 0.4)))
				if radial: draw_arc(a, a.distance_to(b), 0, TAU, 48, Color(1, 1, 1, 0.6), 1.0)
			"ellipse": _draw_ellipse(rr)
	if tool == "lasso" and _lasso.size() > 1:
		var pts := PackedVector2Array()
		for p in _lasso: pts.append(to_scr(p))
		draw_polyline(pts, Color(1, 1, 1, 0.9), 1.0)
	if tool in ["brush", "eraser", "clone", "smudge", "tone"]:
		var mp := get_local_mouse_position()
		draw_arc(mp, brush_r * px_scale(), 0, TAU, 48, Color(0, 0, 0, 0.6), 3.0)
		draw_arc(mp, brush_r * px_scale(), 0, TAU, 48, Color(1, 1, 1, 0.9), 1.0)
		if tool == "clone" and clone_src.x >= 0:
			var sp := to_scr(clone_src) if not _drag else mp + _clone_off * px_scale()
			draw_line(sp - Vector2(8, 0), sp + Vector2(8, 0), Color(0.3, 1, 0.5)); draw_line(sp - Vector2(0, 8), sp + Vector2(0, 8), Color(0.3, 1, 0.5))

## the active layer's pixels (its live layer textures, or the blended picture); tile k is a copy slid k widths over
func _draw_active(lr: Rect2, k: int) -> void:
	var off := Vector2(k * lr.size.x, 0)
	var rr := Rect2(lr.position + off, lr.size)
	if _comp_tex != null and doc.needs_cpu():
		draw_texture_rect(_comp_tex, rr, false)
	else:
		for i in doc.layers.size():
			var L: Dictionary = doc.layers[i]
			if L.visible and i < _ltex.size() and _ltex[i] != null:
				draw_texture_rect(_ltex[i], rr, false, Color(1, 1, 1, float(L.opacity)))

## the theme on its stage, back to front: each shown layer tiled across the screen from its placement, the far
## layer's bottom colour carried on below it (as SkyView draws it), and the screen's edge
func _draw_stage() -> void:
	var st := SkyView.STAGE
	draw_set_transform_matrix(_view())
	draw_rect(Rect2(Vector2.ZERO, st), Color(0.62, 0.72, 0.82))
	for i in stage.size():
		var e: Dictionary = stage[i]
		if not e.visible: continue
		var d: StudioDoc = e.doc
		var pxf := place_xf(e)
		var tw: float = d.w() * pxf.get_scale().x
		var x0: float = pxf.origin.x
		var k0 := floori(-x0 / tw) ; var k1 := ceili((st.x - x0) / tw)
		draw_set_transform_matrix(_view() * pxf)
		var lr := Rect2(Vector2.ZERO, Vector2(d.w(), d.h()))
		for k in range(k0, k1 + 1):
			if i == stage_active:
				_draw_active(lr, k)
			elif e.get("tex") != null:
				draw_texture_rect(e.tex, Rect2(Vector2(k * d.w(), 0), lr.size), false)
		draw_set_transform_matrix(_view())
		if e.place.get("fill_below", false):
			var fc: Color = e.get("foot_col", Color(0, 0, 0, 0))
			var fy: float = float(e.place.foot) * st.y
			draw_rect(Rect2(0, fy - 1.0, st.x, st.y - fy + 1.0), fc)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# the game's screen is the frame: tiles past its edges are covered, as the window would cut them off
	var sr := Rect2(pan, st * zoom)
	var bgc := Color(0.2, 0.2, 0.22)
	draw_rect(Rect2(0, 0, size.x, sr.position.y), bgc)
	draw_rect(Rect2(0, sr.end.y, size.x, size.y - sr.end.y), bgc)
	draw_rect(Rect2(0, sr.position.y, sr.position.x, sr.size.y), bgc)
	draw_rect(Rect2(sr.end.x, sr.position.y, size.x - sr.end.x, sr.size.y), bgc)
	draw_rect(sr, Color(1, 1, 1, 0.5), false, 2.0)

func _draw_ellipse(rr: Rect2) -> void:
	var pts := PackedVector2Array()
	for k in 49:
		var a := TAU * k / 48.0
		pts.append(rr.get_center() + Vector2(cos(a) * rr.size.x * 0.5, sin(a) * rr.size.y * 0.5))
	draw_polyline(pts, Color(1, 1, 1, 0.9), 1.0)

## a part's grid of cells over the art, from its art_rect (cells) and footprint (w x h)
func _draw_cell_grid() -> void:
	if cell_grid.x <= 0 or cell_rect.size.x <= 0.0:
		return
	var ppc := Vector2(doc.w() / cell_rect.size.x, doc.h() / cell_rect.size.y)
	# art_rect: [x, y, w, h] in cells, y up from the footprint's bottom; the image's top is art_rect.y + h
	var top := cell_rect.position.y + cell_rect.size.y
	for i in cell_grid.x + 1:
		var x := (i - cell_rect.position.x) * ppc.x
		draw_line(to_scr(Vector2(x, (top - cell_grid.y) * ppc.y)), to_scr(Vector2(x, top * ppc.y)), Color(1, 0.8, 0.2, 0.6), 1.0)
	for j in cell_grid.y + 1:
		var y := (top - j) * ppc.y
		draw_line(to_scr(Vector2(-cell_rect.position.x * ppc.x, y)), to_scr(Vector2((cell_grid.x - cell_rect.position.x) * ppc.x, y)), Color(1, 0.8, 0.2, 0.6), 1.0)

func _flt_corners() -> Array:
	var half := Vector2(doc.flt.get_width(), doc.flt.get_height()) * 0.5
	var xf := doc.flt_xf()
	return [to_scr(xf * Vector2(-half.x, -half.y)), to_scr(xf * Vector2(half.x, -half.y)), to_scr(xf * Vector2(half.x, half.y)), to_scr(xf * Vector2(-half.x, half.y))]

func _draw_handles() -> void:
	var c := _flt_corners()
	draw_polyline(PackedVector2Array([c[0], c[1], c[2], c[3], c[0]]), Color(1, 0.85, 0.2), 1.0)
	for p in c:
		draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color(1, 0.85, 0.2))
	var m: Vector2 = (c[0] + c[1]) * 0.5
	draw_circle(m + (m - (c[2] + c[3]) * 0.5).normalized() * 18.0, 5.0, Color(0.3, 0.9, 1.0))   # rotate handle

# ---------------- input ----------------
func _sel_mode(ev: InputEventWithModifiers) -> int:
	if ev.shift_pressed and ev.alt_pressed: return StudioDoc.INTERSECT
	if ev.shift_pressed: return StudioDoc.ADD
	if ev.alt_pressed or ev.ctrl_pressed: return StudioDoc.SUBTRACT
	return StudioDoc.REPLACE

## the space bar held for panning (the studio passes it in from anywhere over the canvas)
func set_space(on: bool) -> void:
	_space = on
	if not on: _panning = false

func _gui_input(ev: InputEvent) -> void:
	if doc == null:
		return
	if ev is InputEventKey and ev.keycode == KEY_SPACE:
		_space = ev.pressed
		accept_event(); return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom(zoom_step(1), mb.position); accept_event(); return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom(zoom_step(-1), mb.position); accept_event(); return
		if mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_LEFT and (_space or tool == "pan")):
			_panning = mb.pressed; accept_event(); return
		if mb.button_index == MOUSE_BUTTON_LEFT and tool == "place":
			grab_focus()
			if in_stage():
				_placing = mb.pressed
				if mb.pressed:
					_place_from = to_stage(mb.position); _place_start = stage[stage_active].place.duplicate()
				else:
					placement_changed.emit()
			accept_event(); return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			var ip := _wrap(to_img(mb.position))
			if mb.pressed:
				_press(ip, mb)
			else:
				_release(ip, mb)
			accept_event()
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if _panning:
			pan += mm.relative; auto_fit = false; queue_redraw(); return
		if _placing and in_stage():
			var dd := to_stage(mm.position) - _place_from
			var pl: Dictionary = stage[stage_active].place
			if mm.alt_pressed:
				pl.height = maxf(0.02, float(_place_start.height) * (1.0 - dd.y / 300.0))    # taller dragging up; the foot stays
				pl.foot = _place_start.foot
			else:
				pl.foot = float(_place_start.foot) + dd.y / SkyView.STAGE.y
				pl.x = float(_place_start.get("x", 0.0)) + dd.x / SkyView.STAGE.x
				pl.height = _place_start.height
			placement_changed.emit()
			queue_redraw(); return
		var ip := _wrap(to_img(mm.position))
		var px := Vector2i(floori(ip.x), floori(ip.y))
		if Rect2i(0, 0, doc.w(), doc.h()).has_point(px):
			hover.emit(px, doc.img.get_pixelv(px))
		if _drag:
			_motion(ip, mm)
		if tool in ["brush", "eraser", "clone", "smudge", "tone"] or _drag or tool == "lasso":
			queue_redraw()

## a tiled backdrop layer: a point on any copy is the same pixel of the layer
func _wrap(ip: Vector2) -> Vector2:
	if in_stage() and doc != null and tool in ["brush", "eraser", "clone", "smudge", "tone", "bucket", "picker", "wand", "colorsel"]:
		ip.x = fposmod(ip.x, float(doc.w()))
	return ip

## screen pixels per pixel of the edited layer (zoom, times its scale on a backdrop stage)
func px_scale() -> float:
	return zoom * (_axf().get_scale().x if in_stage() else 1.0)

## the colour under a point of what is seen (every visible layer), for the eyedropper and Alt+click
func sample(px: Vector2i) -> Color:
	if doc == null or not Rect2i(0, 0, doc.w(), doc.h()).has_point(px): return Color(0, 0, 0, 0)
	return doc.composite_region(Rect2i(px, Vector2i.ONE)).get_pixel(0, 0)

func _press(ip: Vector2, ev: InputEventMouseButton) -> void:
	_drag = true; _drag_from = ip; _drag_now = ip
	# Alt+click with a painting tool picks the colour instead (clone keeps Alt for its source)
	if ev.alt_pressed and tool in ["brush", "eraser", "bucket", "shape", "gradient", "smudge", "tone"]:
		picked.emit(sample(Vector2i(ip.floor()))); _drag = false; return
	match tool:
		"wand":
			doc.select_color(Vector2i(ip.floor()), tol, contiguous, _sel_mode(ev)); _drag = false
		"colorsel":
			doc.select_color(Vector2i(ip.floor()), tol, false, _sel_mode(ev)); _drag = false
		"bucket":
			doc.bucket(Vector2i(ip.floor()), tol, col); _drag = false
		"picker":
			var px := Vector2i(ip.floor())
			if Rect2i(0, 0, doc.w(), doc.h()).has_point(px):
				picked.emit(sample(px))
			_drag = false
		"brush", "eraser":
			doc.snapshot(("Mask " if doc.edit_mask else "") + ("eraser" if tool == "eraser" else "brush")); _last_paint = ip
			doc.stroke(ip, ip, brush_r, hardness, col, tool == "eraser")
		"smudge":
			doc.snapshot("Smudge"); _last_paint = ip
		"tone":
			doc.snapshot("Burn" if burn else "Dodge"); _last_paint = ip
			doc.tone_stroke(ip, ip, brush_r, hardness, strength, burn)
		"clone":
			if ev.alt_pressed:
				clone_src = ip; _drag = false; info.emit("Clone source set"); queue_redraw(); return
			if clone_src.x < 0:
				info.emit("Alt+click to choose where to clone from first"); _drag = false; return
			doc.snapshot("Clone"); doc.clone_begin(); _clone_off = clone_src - ip; _last_paint = ip
			doc.clone_stroke(ip, ip, _clone_off, brush_r, hardness, col.a)
		"lasso":
			_lasso = PackedVector2Array([ip])
		"move", "transform":
			if doc.flt == null and doc.has_sel:
				doc.lift()
			elif doc.flt == null:
				# no selection: move the whole image (taken back on release if it never moved)
				doc.select_all(); doc.lift(); _auto_lift = true
			var just_lifted := doc.lift_pending
			doc.lift_pending = false
			_xf_mode = _pick_handle(to_scr(ip)) if tool == "transform" else "move"
			_xf_start = {"pos": doc.flt_pos, "scale": doc.flt_scale, "rot": doc.flt_rot, "skew": doc.flt_skew, "at": ip}
			if not just_lifted:
				doc.snapshot("Transform" if tool == "transform" else "Move")

func _pick_handle(sp: Vector2) -> String:
	if doc.flt == null: return "move"
	var c := _flt_corners()
	for p in c:
		if sp.distance_to(p) < 10.0:
			return "scale"
	var m: Vector2 = (c[0] + c[1]) * 0.5
	if sp.distance_to(m + (m - (c[2] + c[3]) * 0.5).normalized() * 18.0) < 10.0:
		return "rotate"
	if Input.is_key_pressed(KEY_ALT):
		return "skew"
	return "move"

func _motion(ip: Vector2, ev: InputEventMouseMotion) -> void:
	_drag_now = ip
	match tool:
		"brush", "eraser":
			doc.stroke(_last_paint, ip, brush_r, hardness, col, tool == "eraser"); _last_paint = ip
		"clone":
			doc.clone_stroke(_last_paint, ip, _clone_off, brush_r, hardness, col.a); _last_paint = ip
		"smudge":
			doc.smudge_stroke(_last_paint, ip, brush_r, hardness, strength); _last_paint = ip
		"tone":
			doc.tone_stroke(_last_paint, ip, brush_r, hardness, strength, burn); _last_paint = ip
		"lasso":
			if _lasso.is_empty() or _lasso[_lasso.size() - 1].distance_to(ip) > 2.0 / px_scale():
				_lasso.append(ip)
		"move", "transform":
			if doc.flt == null: return
			var s: Dictionary = _xf_start
			var d: Vector2 = ip - s.at
			match _xf_mode:
				"move":
					doc.flt_pos = s.pos + d.round()
				"scale":
					var a0: Vector2 = (s.at - s.pos).rotated(-s.rot); var a1: Vector2 = (ip - s.pos).rotated(-s.rot)
					var k := Vector2(a1.x / a0.x if absf(a0.x) > 0.5 else 1.0, a1.y / a0.y if absf(a0.y) > 0.5 else 1.0)
					if keep_aspect or ev.shift_pressed:
						var u := (absf(k.x) + absf(k.y)) * 0.5
						k = Vector2(u, u)
					doc.flt_scale = s.scale * k
				"rotate":
					var ang: float = (ip - s.pos).angle() - (s.at - s.pos).angle()
					if ev.shift_pressed:
						ang = snappedf(ang, deg_to_rad(15.0))
					doc.flt_rot = s.rot + ang
				"skew":
					doc.flt_skew = s.skew + Vector2(d.x, d.y) / maxf(20.0, float(doc.flt.get_height())) * 0.8
			doc.float_changed.emit()

var _auto_lift := false
func _release(ip: Vector2, ev: InputEventMouseButton) -> void:
	if not _drag:
		return
	_drag = false
	if _auto_lift:
		_auto_lift = false
		if tool in ["move", "transform"] and _drag_from.distance_to(ip) < 1.0 and _xf_mode == "move":
			# a click with nothing selected: no stray floating layer, no extra steps
			doc.cancel_float(); doc.undo()
			return
	var r := Rect2i(Vector2i(_drag_from.min(ip).floor()), Vector2i((_drag_from.max(ip) - _drag_from.min(ip)).ceil()))
	match tool:
		"shape":
			var b2 := ip
			if ev.shift_pressed and shape_kind != "line":
				var dd := ip - _drag_from; var m := maxf(absf(dd.x), absf(dd.y)); b2 = _drag_from + Vector2(signf(dd.x) * m, signf(dd.y) * m)
			if _drag_from.distance_to(b2) > 0.5:
				doc.shape(shape_kind, _drag_from, b2, col, shape_width, shape_fill)
		"gradient":
			if _drag_from.distance_to(ip) > 0.5:
				doc.gradient(_drag_from, ip, col, col2, radial)
		"rect":
			if r.size.x < 1 or r.size.y < 1:
				if _sel_mode(ev) == StudioDoc.REPLACE: doc.select_none()
			else:
				doc.select_rect(r, _sel_mode(ev))
		"ellipse":
			if r.size.x > 0 and r.size.y > 0: doc.select_ellipse(r, _sel_mode(ev))
		"lasso":
			_lasso.append(ip)
			doc.select_polygon(_lasso, _sel_mode(ev))
			_lasso = PackedVector2Array()
		"crop":
			if r.size.x > 1 and r.size.y > 1: doc.crop(r)
	queue_redraw()
