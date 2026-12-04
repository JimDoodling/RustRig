class_name StudioDoc
extends RefCounted
## One open image in the Asset Studio: the pixels (RGBA8), a selection mask (one byte a pixel, 0..255 so it can be
## feathered), an optional floating layer (pasted or lifted pixels being moved and transformed before they are
## anchored), and undo / redo. Every edit goes through here; the canvas only draws and turns mouse input into calls.
##
## Selection modes for the select tools: REPLACE, ADD (shift), SUBTRACT (alt / ctrl), INTERSECT (shift + alt).

signal changed            # pixels changed: the canvas rebuilds its textures
signal mask_changed       # the selection changed
signal float_changed      # the floating layer moved, transformed, appeared or was anchored
signal layers_changed     # a layer was added, removed, reordered, renamed, shown / hidden or its opacity changed
signal history_changed    # a step was added, undone or redone

enum {REPLACE, ADD, SUBTRACT, INTERSECT}

var path := ""            # the file on disk (absolute), "" for a new unsaved image
## the layer stack, bottom first: {name, img, visible, opacity, blend, lmask}; all the same size. Edits go to the
## active layer. blend is one of BLENDS; lmask is null or an L8 image the size of the layer (white shows, black hides).
var layers: Array = []
var active := 0
## the active layer's pixels (every edit and the selection tools work on these)
var img: Image:
	get: return layers[active].img
	set(v): layers[active].img = v
var mask := PackedByteArray()
var has_sel := false
var dirty := false
# floating layer
var flt: Image = null
var flt_pos := Vector2.ZERO      # where the floating image's centre sits, in image pixels
var flt_scale := Vector2.ONE
var flt_rot := 0.0               # radians
var flt_skew := Vector2.ZERO     # radians: x shears horizontally, y vertically
var flt_flip := Vector2i(1, 1)
# history: each undo entry is {s: the state before a step, label: the step}; redo entries the same, the other way
var _undo: Array = []
var _redo: Array = []
var _op := "Edit"                # the name the next step is recorded under
var edit_mask := false           # brush and eraser paint the active layer's mask (white shows, black hides)
var _clone_src: Image = null     # the layer as it was when a clone stroke began (what it copies from)
var wrap_x := false              # a tiled backdrop layer: a brush near one edge also paints the other
var dirty_rect := Rect2i()       # the area brush-type tools changed since the canvas last looked (empty: everything)
var saved_sel := {}              # slot -> a saved selection mask
const UNDO_MAX := 40

func w() -> int: return img.get_width()
func h() -> int: return img.get_height()

const BLENDS := ["normal", "multiply", "screen", "overlay", "add", "subtract", "darken", "lighten", "difference"]

static func _layer(name: String, im: Image) -> Dictionary:
	return {"name": name, "img": im, "visible": true, "opacity": 1.0, "blend": "normal", "lmask": null}

static func blank(wi: int, he: int, fill := Color(0, 0, 0, 0)) -> StudioDoc:
	var d := StudioDoc.new()
	var im := Image.create_empty(wi, he, false, Image.FORMAT_RGBA8)
	im.fill(fill)
	d.layers = [_layer("Background", im)]
	d._reset_mask()
	return d

## an image file; if a layered copy was saved beside it (<name>.layers/) its layers are opened instead
static func open(p: String) -> StudioDoc:
	var d := StudioDoc.new()
	d.path = p
	var ld := p.get_basename() + ".layers"
	var lj := ld.path_join("layers.json")
	if FileAccess.file_exists(lj) and (not FileAccess.file_exists(p) or FileAccess.get_modified_time(lj) >= FileAccess.get_modified_time(p)):
		var j = JSON.parse_string(FileAccess.get_file_as_string(ld.path_join("layers.json")))
		if j is Dictionary:
			for e in j.get("layers", []):
				var li := Image.load_from_file(ld.path_join(String(e.file)))
				if li == null or li.is_empty(): continue
				li.convert(Image.FORMAT_RGBA8)
				var L := _layer(String(e.name), li)
				L.visible = bool(e.get("visible", true)); L.opacity = float(e.get("opacity", 1.0)); L.blend = String(e.get("blend", "normal"))
				if e.has("mask"):
					var mi := Image.load_from_file(ld.path_join(String(e.mask)))
					if mi != null and not mi.is_empty():
						mi.convert(Image.FORMAT_L8); L.lmask = mi
				d.layers.append(L)
			d.active = clampi(int(j.get("active", 0)), 0, maxi(0, d.layers.size() - 1))
	if d.layers.is_empty():
		var im := Image.load_from_file(p)
		if im == null or im.is_empty():
			return null
		im.convert(Image.FORMAT_RGBA8)
		d.layers = [_layer("Background", im)]
	d._reset_mask()
	return d

func _reset_mask() -> void:
	mask = PackedByteArray()
	mask.resize(w() * h())
	has_sel = false

# ---------------- history ----------------
## call before any change: records the state as it is now under the step's name (`label`, or the current operation)
var lift_pending := false        # a lift was the last step: the first drag after it belongs to the same step
func snapshot(label := "") -> void:
	lift_pending = false
	_undo.append({"s": _state(), "label": label if label != "" else _op})
	# the state just kept holds these very images: paint goes on to fresh copies of the active layer (and its mask)
	var L: Dictionary = layers[active]
	L.img = L.img.duplicate()
	if L.get("lmask") != null: L.lmask = L.lmask.duplicate()
	if _undo.size() > UNDO_MAX:
		_undo.pop_front()
	_redo.clear()
	dirty = true
	history_changed.emit()

func _state() -> Dictionary:
	var ls: Array = []
	for L in layers:
		# references: nothing changes an image the history holds (edits replace images, or copy them first)
		ls.append({"name": L.name, "img": L.img, "visible": L.visible, "opacity": L.opacity, "blend": L.get("blend", "normal"),
			"lmask": L.get("lmask")})
	return {"layers": ls, "active": active, "mask": mask.duplicate(), "sel": has_sel,
		"flt": flt.duplicate() if flt != null else null, "fp": flt_pos, "fs": flt_scale, "fr": flt_rot, "fk": flt_skew, "ff": flt_flip}

func _restore(st: Dictionary) -> void:
	# a fresh list of fresh layer records, so later changes to records don't reach back into the history
	layers = []
	for L in st.layers: layers.append(L.duplicate())
	active = st.active; mask = st.mask.duplicate(); has_sel = st.sel
	flt = st.flt; flt_pos = st.fp; flt_scale = st.fs; flt_rot = st.fr; flt_skew = st.fk; flt_flip = st.ff
	layers_changed.emit(); changed.emit(); mask_changed.emit(); float_changed.emit()

func undo(restore := true) -> bool:
	if _undo.is_empty():
		return false
	var e: Dictionary = _undo.pop_back()
	_redo.append({"s": _state(), "label": e.label})
	_pending = e.s
	if restore:
		_restore(_pending); _pending = {}
	dirty = true
	history_changed.emit()
	return true

func redo(restore := true) -> bool:
	if _redo.is_empty():
		return false
	var e: Dictionary = _redo.pop_back()
	_undo.append({"s": _state(), "label": e.label})
	_pending = e.s
	if restore:
		_restore(_pending); _pending = {}
	dirty = true
	history_changed.emit()
	return true

var _pending := {}        # the state a multi-step history jump is heading for (restored once at the end)

## the steps so far, oldest first: [label, done?]; the first is the image as opened
func history() -> Array:
	var out: Array = [["Opened", true]]
	for e in _undo:
		out.append([e.label, true])
	for i in range(_redo.size() - 1, -1, -1):
		out.append([_redo[i].label, false])
	return out

## how many steps are done (the history row that is the current state)
func history_pos() -> int:
	return _undo.size()

## go back or forward to history row k
func history_jump(k: int) -> void:
	# step the stacks without redrawing each step; the state the jump lands on is restored once.
	# _state() during the steps must see where we are, so each step's state is applied quietly first
	while _undo.size() > k:
		var e: Dictionary = _undo.pop_back()
		_redo.append({"s": _state(), "label": e.label})
		_apply_quiet(e.s)
	while _undo.size() < k and not _redo.is_empty():
		var e: Dictionary = _redo.pop_back()
		_undo.append({"s": _state(), "label": e.label})
		_apply_quiet(e.s)
	dirty = true
	layers_changed.emit(); changed.emit(); mask_changed.emit(); float_changed.emit(); history_changed.emit()

func _apply_quiet(st: Dictionary) -> void:
	layers = []
	for L in st.layers: layers.append(L.duplicate())
	active = st.active; mask = st.mask.duplicate(); has_sel = st.sel
	flt = st.flt; flt_pos = st.fp; flt_scale = st.fs; flt_rot = st.fr; flt_skew = st.fk; flt_flip = st.ff

## Esc: take back a floating layer that hasn't been anchored (a lift puts its pixels back, a paste goes away)
func cancel_float() -> bool:
	if flt == null: return false
	while flt != null and undo(false):
		_apply_quiet(_pending); _pending = {}
	layers_changed.emit(); changed.emit(); mask_changed.emit(); float_changed.emit()
	return true

# ---------------- layers ----------------
func add_layer(name := "", im: Image = null) -> void:
	_op = "New layer"; snapshot()
	if im == null:
		im = Image.create_empty(w(), h(), false, Image.FORMAT_RGBA8)
	layers.insert(active + 1, _layer(name if name != "" else "Layer %d" % (layers.size() + 1), im))
	active += 1
	layers_changed.emit(); changed.emit()

func duplicate_layer() -> void:
	_op = "Duplicate layer"; snapshot()
	var L: Dictionary = layers[active]
	layers.insert(active + 1, {"name": L.name + " copy", "img": L.img.duplicate(), "visible": L.visible, "opacity": L.opacity, "blend": L.blend,
		"lmask": L.lmask.duplicate() if L.lmask != null else null})
	active += 1
	layers_changed.emit(); changed.emit()

func delete_layer() -> void:
	if layers.size() <= 1: return
	_op = "Delete layer"; snapshot()
	layers.remove_at(active)
	active = clampi(active - 1, 0, layers.size() - 1)
	layers_changed.emit(); changed.emit()

func move_layer(dir: int) -> void:
	var t := active + dir
	if t < 0 or t >= layers.size(): return
	_op = "Move layer"; snapshot()
	var L = layers[active]; layers[active] = layers[t]; layers[t] = L
	active = t
	layers_changed.emit(); changed.emit()

func set_active(i: int) -> void:
	if clampi(i, 0, layers.size() - 1) == active: return
	anchor()
	active = clampi(i, 0, layers.size() - 1)
	layers_changed.emit()

func set_layer_prop(i: int, key: String, v) -> void:
	_op = {"visible": "Show / hide layer", "opacity": "Layer opacity", "name": "Rename layer", "blend": "Blend mode"}.get(key, "Layer")
	snapshot()
	layers[i][key] = v
	layers_changed.emit(); changed.emit()

## true when the picture needs the slow composite to look right (a blend mode other than normal, or a mask)
func needs_cpu() -> bool:
	for L in layers:
		if L.visible and (L.blend != "normal" or L.lmask != null):
			return true
	return false

## one layer's pixels with its opacity (and mask) applied
static func _faded(L: Dictionary) -> Image:
	if float(L.opacity) >= 0.999 and L.get("lmask") == null:
		return L.img
	var d: PackedByteArray = L.img.get_data()
	var k := float(L.opacity)
	var md: PackedByteArray = L.lmask.get_data() if L.get("lmask") != null else PackedByteArray()
	for i in range(3, d.size(), 4):
		var m := 255 if md.is_empty() else md[i / 4]
		d[i] = int(d[i] * k * m / 255.0)
	return Image.create_from_data(L.img.get_width(), L.img.get_height(), false, Image.FORMAT_RGBA8, d)

static func _bl(mode: String, s: float, d: float) -> float:
	match mode:
		"multiply": return s * d
		"screen": return 1.0 - (1.0 - s) * (1.0 - d)
		"overlay": return 2.0 * s * d if d < 0.5 else 1.0 - 2.0 * (1.0 - s) * (1.0 - d)
		"add": return minf(1.0, s + d)
		"subtract": return maxf(0.0, d - s)
		"darken": return minf(s, d)
		"lighten": return maxf(s, d)
		"difference": return absf(s - d)
	return s

## lay layer L over the pixels `o` (RGBA8 bytes) with its blend mode, opacity and mask
func _blend_into(o: PackedByteArray, L: Dictionary, W := -1, H := -1) -> void:
	if W < 0:
		W = w(); H = h()
	var src := _faded(L)
	if L.blend == "normal":
		var tmp := Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, o)
		tmp.blend_rect(src, Rect2i(0, 0, W, H), Vector2i.ZERO)
		var nd := tmp.get_data()
		for i in o.size(): o[i] = nd[i]
		return
	var sd := src.get_data()
	var mode: String = L.blend
	for i in range(0, sd.size(), 4):
		var sa := sd[i + 3] / 255.0
		if sa <= 0.0: continue
		var da := o[i + 3] / 255.0
		for c in 3:
			var sc := sd[i + c] / 255.0; var dc := o[i + c] / 255.0
			var mixed := _bl(mode, sc, dc) if da > 0.0 else sc
			mixed = lerpf(sc, mixed, da)
			o[i + c] = int(clampf(lerpf(dc, mixed, sa), 0, 1) * 255.0 + 0.5)
		o[i + 3] = int((sa + da * (1.0 - sa)) * 255.0 + 0.5)

## every visible layer blended together (each layer's blend mode, opacity and mask)
func composite(only_visible := true) -> Image:
	var o := PackedByteArray(); o.resize(w() * h() * 4)
	for L in layers:
		if only_visible and not L.visible: continue
		_blend_into(o, L)
	return Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, o)

## the composite of just rectangle r (for redrawing what a brush touched)
func composite_region(r: Rect2i) -> Image:
	r = r.intersection(Rect2i(0, 0, w(), h()))
	var o := PackedByteArray(); o.resize(maxi(1, r.size.x * r.size.y) * 4)
	if r.size.x <= 0 or r.size.y <= 0:
		return Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	for L in layers:
		if not L.visible: continue
		var sub := {"img": L.img.get_region(r), "opacity": L.opacity, "blend": L.blend, "lmask": L.lmask.get_region(r) if L.lmask != null else null}
		_blend_into(o, sub, r.size.x, r.size.y)
	return Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, o)

func _touch(r: Rect2i) -> void:
	dirty_rect = r if dirty_rect.size.x <= 0 else dirty_rect.merge(r)

func merge_down() -> void:
	if active == 0: return
	_op = "Merge down"; snapshot()
	var top: Dictionary = layers[active]; var below: Dictionary = layers[active - 1]
	if top.visible:
		var o: PackedByteArray = below.img.get_data()
		if below.lmask != null:
			o = _faded({"img": below.img, "opacity": 1.0, "lmask": below.lmask}).get_data()
			below.lmask = null
		_blend_into(o, top)
		below.img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, o)
	layers.remove_at(active)
	active -= 1
	layers_changed.emit(); changed.emit()

func flatten() -> void:
	_op = "Flatten"; snapshot()
	layers = [_layer("Background", composite())]
	active = 0
	layers_changed.emit(); changed.emit()

## a mask on the active layer from the selection: what is selected shows, the rest is hidden (not erased)
func mask_from_selection() -> void:
	_op = "Layer mask from selection"; snapshot()
	var m := mask.duplicate()
	if not has_sel: m.fill(255)
	layers[active].lmask = Image.create_from_data(w(), h(), false, Image.FORMAT_L8, m)
	layers_changed.emit(); changed.emit()

## hide the selected part of the active layer (a mask showing everything else)
func mask_hide_selection() -> void:
	_op = "Hide selection on layer"; snapshot()
	var L: Dictionary = layers[active]
	var m: PackedByteArray = L.lmask.get_data() if L.lmask != null else PackedByteArray()
	if m.is_empty():
		m.resize(w() * h()); m.fill(255)
	for i in m.size():
		m[i] = mini(m[i], 255 - mask[i])
	L.lmask = Image.create_from_data(w(), h(), false, Image.FORMAT_L8, m)
	layers_changed.emit(); changed.emit()

func mask_to_selection() -> void:
	var L: Dictionary = layers[active]
	if L.lmask == null: return
	_op = "Selection from layer mask"; snapshot()
	mask = L.lmask.get_data(); _check_sel(); mask_changed.emit()

func mask_invert() -> void:
	var L: Dictionary = layers[active]
	if L.lmask == null: return
	_op = "Invert layer mask"; snapshot()
	var m: PackedByteArray = L.lmask.get_data()
	for i in m.size(): m[i] = 255 - m[i]
	L.lmask = Image.create_from_data(w(), h(), false, Image.FORMAT_L8, m)
	layers_changed.emit(); changed.emit()

## bake the mask into the layer's own transparency
func mask_apply() -> void:
	var L: Dictionary = layers[active]
	if L.lmask == null: return
	_op = "Apply layer mask"; snapshot()
	L.img = _faded({"img": L.img, "opacity": 1.0, "lmask": L.lmask}); L.lmask = null
	layers_changed.emit(); changed.emit()

func mask_delete() -> void:
	var L: Dictionary = layers[active]
	if L.lmask == null: return
	_op = "Delete layer mask"; snapshot()
	L.lmask = null
	layers_changed.emit(); changed.emit()

## the selected pixels copied onto a new layer above
func layer_from_selection() -> void:
	var c := copy_sel(); var r := sel_bounds()
	var im := Image.create_empty(w(), h(), false, Image.FORMAT_RGBA8)
	im.blit_rect(c, Rect2i(Vector2i.ZERO, c.get_size()), r.position)
	add_layer("From selection", im)

# ---------------- saving ----------------
## save the flattened picture to `p` (default: where it came from); an existing file is copied to <name>.bak.png
## first, once. With more than one layer the layers are also kept beside it in <name>.layers/
func save(p := "") -> Error:
	if p == "":
		p = path
	if p == "":
		return ERR_FILE_BAD_PATH
	var ext := p.get_extension().to_lower()
	if not ext in ["png", "jpg", "jpeg", "webp"]:
		return ERR_FILE_UNRECOGNIZED       # svg, bmp, tga ...: Save As to png instead of writing png bytes under that name
	anchor()
	var bak := "%s.bak.%s" % [p.get_basename(), ext]
	if FileAccess.file_exists(p) and not FileAccess.file_exists(bak):
		DirAccess.copy_absolute(p, bak)
	var flat := composite()
	var e: Error
	match ext:
		"jpg", "jpeg": e = flat.save_jpg(p, 0.92)
		"webp": e = flat.save_webp(p)
		_: e = flat.save_png(p)
	var ld := p.get_basename() + ".layers"
	if e == OK and layers.size() > 1:
		e = save_layers(ld)
	elif e == OK and DirAccess.dir_exists_absolute(ld):
		# down to one layer: the old layered copy must not come back over this picture on the next open
		var old := ld + ".bak"
		if DirAccess.dir_exists_absolute(old):
			for fn in DirAccess.get_files_at(old): DirAccess.remove_absolute(old.path_join(fn))
			DirAccess.remove_absolute(old)
		DirAccess.rename_absolute(ld, old)
	if e == OK:
		path = p
		dirty = false
	return e

## each layer as its own PNG in `dir`, with layers.json listing name, visibility and opacity
func save_layers(dir: String) -> Error:
	DirAccess.make_dir_recursive_absolute(dir)
	var list: Array = []
	for i in layers.size():
		var fn := "layer_%02d.png" % i
		var e: Error = layers[i].img.save_png(dir.path_join(fn))
		if e != OK: return e
		var e2 := {"file": fn, "name": layers[i].name, "visible": layers[i].visible, "opacity": layers[i].opacity, "blend": layers[i].blend}
		if layers[i].lmask != null:
			var mf := "layer_%02d_mask.png" % i
			layers[i].lmask.save_png(dir.path_join(mf)); e2["mask"] = mf
		list.append(e2)
	var f := FileAccess.open(dir.path_join("layers.json"), FileAccess.WRITE)
	if f == null: return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"layers": list, "active": active}, " "))
	return OK

# ---------------- selection ----------------
func _combine(nm: PackedByteArray, mode: int) -> void:
	var n := mask.size()
	match mode:
		REPLACE:
			mask = nm
		ADD:
			for i in n:
				mask[i] = maxi(mask[i], nm[i])
		SUBTRACT:
			for i in n:
				mask[i] = maxi(0, mask[i] - nm[i])
		INTERSECT:
			for i in n:
				mask[i] = mini(mask[i], nm[i])
	_check_sel()
	mask_changed.emit()

func _check_sel() -> void:
	has_sel = false
	for v in mask:
		if v > 0:
			has_sel = true
			return

func _empty() -> PackedByteArray:
	var m := PackedByteArray(); m.resize(w() * h()); return m

func select_all() -> void:
	_op = "Select all"
	snapshot(); mask = _empty(); mask.fill(255); has_sel = true; mask_changed.emit()

func select_none() -> void:
	_op = "Select none"
	snapshot(); _reset_mask(); mask_changed.emit()

func select_invert() -> void:
	_op = "Invert selection"
	snapshot()
	for i in mask.size():
		mask[i] = 255 - mask[i]
	_check_sel(); mask_changed.emit()

func select_rect(r: Rect2i, mode := REPLACE) -> void:
	_op = "Rectangle select"
	snapshot()
	var m := _empty()
	r = r.intersection(Rect2i(0, 0, w(), h()))
	for y in range(r.position.y, r.end.y):
		var row := y * w()
		for x in range(r.position.x, r.end.x):
			m[row + x] = 255
	_combine(m, mode)

func select_ellipse(r: Rect2i, mode := REPLACE) -> void:
	_op = "Ellipse select"
	snapshot()
	var m := _empty()
	var c := Vector2(r.position) + Vector2(r.size) * 0.5
	var rx := maxf(0.5, r.size.x * 0.5); var ry := maxf(0.5, r.size.y * 0.5)
	var b := r.intersection(Rect2i(0, 0, w(), h()))
	for y in range(b.position.y, b.end.y):
		var dy := (y + 0.5 - c.y) / ry
		for x in range(b.position.x, b.end.x):
			var dx := (x + 0.5 - c.x) / rx
			if dx * dx + dy * dy <= 1.0:
				m[y * w() + x] = 255
	_combine(m, mode)

func select_polygon(pts: PackedVector2Array, mode := REPLACE) -> void:
	_op = "Lasso select"
	if pts.size() < 3:
		return
	snapshot()
	var m := _empty()
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for p in pts:
		lo = lo.min(p); hi = hi.max(p)
	var x0 := maxi(0, int(lo.x)); var x1 := mini(w(), int(ceil(hi.x)))
	# scanline fill: crossings of each row's centre with the polygon's edges
	for y in range(maxi(0, int(lo.y)), mini(h(), int(ceil(hi.y)))):
		var cy := y + 0.5
		var xs: Array = []
		for i in pts.size():
			var a := pts[i]; var b := pts[(i + 1) % pts.size()]
			if (a.y <= cy and b.y > cy) or (b.y <= cy and a.y > cy):
				xs.append(a.x + (cy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			for x in range(maxi(x0, int(ceil(xs[k] - 0.5))), mini(x1, int(floor(xs[k + 1] - 0.5)) + 1)):
				m[y * w() + x] = 255
	_combine(m, mode)

func _px(d: PackedByteArray, i: int) -> Color:
	return Color8(d[i * 4], d[i * 4 + 1], d[i * 4 + 2], d[i * 4 + 3])

## magic wand (contiguous) or select-by-colour (every matching pixel): tolerance 0..1 on RGBA distance
func select_color(at: Vector2i, tol: float, contiguous: bool, mode := REPLACE) -> void:
	_op = "Magic wand / colour select"
	if not Rect2i(0, 0, w(), h()).has_point(at):
		return
	snapshot()
	var d := img.get_data()
	var W := w(); var H := h()
	var s := at.y * W + at.x
	var r0 := d[s * 4]; var g0 := d[s * 4 + 1]; var b0 := d[s * 4 + 2]; var a0 := d[s * 4 + 3]
	var lim := int(tol * tol * 4.0 * 255.0 * 255.0)
	var m := _empty()
	var match_px := func(i: int) -> bool:
		var j := i * 4
		var dr: int = d[j] - r0; var dg: int = d[j + 1] - g0; var db: int = d[j + 2] - b0; var da: int = d[j + 3] - a0
		if a0 == 0 and d[j + 3] == 0:
			return true
		return dr * dr + dg * dg + db * db + da * da <= lim
	if contiguous:
		var stack := PackedInt32Array([s])
		var seen := PackedByteArray(); seen.resize(W * H)
		seen[s] = 1
		while not stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			if not match_px.call(i):
				continue
			m[i] = 255
			var x := i % W; var y := i / W
			if x > 0 and seen[i - 1] == 0: seen[i - 1] = 1; stack.append(i - 1)
			if x < W - 1 and seen[i + 1] == 0: seen[i + 1] = 1; stack.append(i + 1)
			if y > 0 and seen[i - W] == 0: seen[i - W] = 1; stack.append(i - W)
			if y < H - 1 and seen[i + W] == 0: seen[i + W] = 1; stack.append(i + W)
	else:
		for i in W * H:
			if match_px.call(i):
				m[i] = 255
	_combine(m, mode)

## select what's drawn (alpha above the threshold)
func select_opaque(thr := 8, mode := REPLACE) -> void:
	_op = "Select opaque"
	snapshot()
	var d := img.get_data(); var m := _empty()
	for i in m.size():
		if d[i * 4 + 3] > thr:
			m[i] = 255
	_combine(m, mode)

## distance (chamfer, in pixels) from every pixel of a W x H grid to the nearest pixel where ins[i] == 1
static func _dist(ins: PackedByteArray, W: int, H: int) -> PackedFloat32Array:
	var BIG := 1e9
	var dist := PackedFloat32Array(); dist.resize(W * H)
	for i in W * H:
		dist[i] = 0.0 if ins[i] == 1 else BIG
	for y in H:
		for x in W:
			var i := y * W + x; var v := dist[i]
			if v == 0.0: continue
			if x > 0: v = minf(v, dist[i - 1] + 1.0)
			if y > 0:
				v = minf(v, dist[i - W] + 1.0)
				if x > 0: v = minf(v, dist[i - W - 1] + 1.4142)
				if x < W - 1: v = minf(v, dist[i - W + 1] + 1.4142)
			dist[i] = v
	for y in range(H - 1, -1, -1):
		for x in range(W - 1, -1, -1):
			var i := y * W + x; var v := dist[i]
			if v == 0.0: continue
			if x < W - 1: v = minf(v, dist[i + 1] + 1.0)
			if y < H - 1:
				v = minf(v, dist[i + W] + 1.0)
				if x < W - 1: v = minf(v, dist[i + W + 1] + 1.4142)
				if x > 0: v = minf(v, dist[i + W - 1] + 1.4142)
			dist[i] = v
	return dist

## the selection's box widened by `margin`, clipped to the image
func _work_rect(margin: int) -> Rect2i:
	return sel_bounds().grow(margin).intersection(Rect2i(0, 0, w(), h()))

## a rectangle of the selection mask as its own array (rw x rh)
func _sub(r: Rect2i) -> PackedByteArray:
	var o := PackedByteArray(); o.resize(r.size.x * r.size.y)
	for y in r.size.y:
		var src := (r.position.y + y) * w() + r.position.x
		for x in r.size.x:
			o[y * r.size.x + x] = mask[src + x]
	return o

func _put(r: Rect2i, a: PackedByteArray) -> void:
	for y in r.size.y:
		var dst := (r.position.y + y) * w() + r.position.x
		for x in r.size.x:
			mask[dst + x] = a[y * r.size.x + x]

## grow (n > 0) or shrink (n < 0) the selection by n pixels
func select_grow(n: int) -> void:
	_op = "Grow / shrink selection"
	if n == 0 or not has_sel:
		return
	snapshot()
	var r := _work_rect(absi(n) + 2)
	var sub := _sub(r); var ins := PackedByteArray(); ins.resize(sub.size())
	for i in sub.size():
		ins[i] = 1 if (sub[i] >= 128) == (n > 0) else 0
	var dist := _dist(ins, r.size.x, r.size.y)
	for i in sub.size():
		sub[i] = (255 if dist[i] <= n else 0) if n > 0 else (255 if dist[i] > -n else 0)
	_put(r, sub)
	_check_sel(); mask_changed.emit()

## a border band of n pixels around the selection's edge
func select_border(n: int) -> void:
	_op = "Border selection"
	if not has_sel:
		return
	snapshot()
	var r := _work_rect(n + 2)
	var sub := _sub(r); var a := PackedByteArray(); var b := PackedByteArray(); a.resize(sub.size()); b.resize(sub.size())
	for i in sub.size():
		a[i] = 1 if sub[i] >= 128 else 0
		b[i] = 1 - a[i]
	var dout := _dist(a, r.size.x, r.size.y); var din := _dist(b, r.size.x, r.size.y)
	for i in sub.size():
		sub[i] = 255 if (dout[i] > 0.0 and dout[i] <= n) or (din[i] > 0.0 and din[i] <= n) else 0
	_put(r, sub)
	_check_sel(); mask_changed.emit()

## soften the selection's edge: a box blur of radius r, three passes (close to a gaussian)
func select_feather(rad: int) -> void:
	_op = "Feather selection"
	if rad <= 0 or not has_sel:
		return
	snapshot()
	var r := _work_rect(rad * 3 + 2)
	var sub := _sub(r); var W := r.size.x; var H := r.size.y
	var f := PackedFloat32Array(); f.resize(W * H)
	for i in W * H:
		f[i] = sub[i]
	for pass_i in 3:
		f = _box(f, W, H, rad, true)
		f = _box(f, W, H, rad, false)
	for i in W * H:
		sub[i] = clampi(int(f[i] + 0.5), 0, 255)
	_put(r, sub)
	_check_sel(); mask_changed.emit()

static func _box(f: PackedFloat32Array, W: int, H: int, r: int, horiz: bool) -> PackedFloat32Array:
	var o := PackedFloat32Array(); o.resize(W * H)
	var n := 2 * r + 1
	if horiz:
		for y in H:
			var row := y * W; var acc := 0.0
			for k in range(-r, r + 1):
				acc += f[row + clampi(k, 0, W - 1)]
			for x in W:
				o[row + x] = acc / n
				acc += f[row + clampi(x + r + 1, 0, W - 1)] - f[row + clampi(x - r, 0, W - 1)]
	else:
		for x in W:
			var acc := 0.0
			for k in range(-r, r + 1):
				acc += f[clampi(k, 0, H - 1) * W + x]
			for y in H:
				o[y * W + x] = acc / n
				acc += f[clampi(y + r + 1, 0, H - 1) * W + x] - f[clampi(y - r, 0, H - 1) * W + x]
	return o

## the selection's bounding box (the whole image when nothing is selected)
func sel_bounds() -> Rect2i:
	if not has_sel:
		return Rect2i(0, 0, w(), h())
	var W := w(); var x0 := W; var y0 := h(); var x1 := -1; var y1 := -1
	for i in mask.size():
		if mask[i] > 0:
			var x := i % W; var y := i / W
			x0 = mini(x0, x); x1 = maxi(x1, x); y0 = mini(y0, y); y1 = maxi(y1, y)
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)

## how strongly pixel i is affected by an edit (the whole image when nothing is selected)
func _wt(i: int) -> float:
	return mask[i] / 255.0 if has_sel else 1.0

# ---------------- pixel edits (inside the selection, or everywhere without one) ----------------
func _edit(fn: Callable) -> void:
	snapshot()
	var d := img.get_data()
	var r := sel_bounds(); var W := w()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i := y * W + x
			var k := _wt(i)
			if k <= 0.0:
				continue
			var j := i * 4
			var c := Color8(d[j], d[j + 1], d[j + 2], d[j + 3])
			var n: Color = fn.call(c)
			if k < 1.0:
				n = c.lerp(n, k)
			d[j] = int(clampf(n.r, 0, 1) * 255.0 + 0.5); d[j + 1] = int(clampf(n.g, 0, 1) * 255.0 + 0.5)
			d[j + 2] = int(clampf(n.b, 0, 1) * 255.0 + 0.5); d[j + 3] = int(clampf(n.a, 0, 1) * 255.0 + 0.5)
	img = Image.create_from_data(W, h(), false, Image.FORMAT_RGBA8, d)
	changed.emit()

func clear_sel() -> void:
	_op = "Delete"
	_edit(func(c): return Color(c, 0.0))

func fill(col: Color) -> void:
	_op = "Fill"
	_edit(func(c): return Color(c.lerp(col, col.a), maxf(c.a, col.a)) if c.a > 0.0 else col)

func hsv_shift(dh: float, ds: float, dv: float) -> void:
	_op = "Hue / saturation / value"
	_edit(func(c): return Color.from_hsv(fposmod(c.h + dh, 1.0), clampf(c.s * (1.0 + ds), 0, 1), clampf(c.v * (1.0 + dv), 0, 1), c.a))

func brightness_contrast(b: float, ct: float) -> void:
	_op = "Brightness / contrast"
	_edit(func(c):
		var f := 1.0 + ct
		return Color((c.r - 0.5) * f + 0.5 + b, (c.g - 0.5) * f + 0.5 + b, (c.b - 0.5) * f + 0.5 + b, c.a))

func colorize(col: Color, amt: float) -> void:
	_op = "Colorize"
	_edit(func(c):
		var l: float = c.get_luminance()
		return Color(c.lerp(Color(col.r * l * 2.0, col.g * l * 2.0, col.b * l * 2.0), amt), c.a))

func invert_colors() -> void:
	_op = "Invert colours"
	_edit(func(c): return Color(1.0 - c.r, 1.0 - c.g, 1.0 - c.b, c.a))

func desaturate() -> void:
	_op = "Desaturate"
	_edit(func(c):
		var l: float = c.get_luminance()
		return Color(l, l, l, c.a))

func levels(lo: float, hi: float, gamma: float) -> void:
	_op = "Levels"
	_edit(func(c):
		var f := func(v: float) -> float: return pow(clampf((v - lo) / maxf(0.001, hi - lo), 0, 1), 1.0 / maxf(0.01, gamma))
		return Color(f.call(c.r), f.call(c.g), f.call(c.b), c.a))

## sharpen: push each pixel away from its blurred surroundings (unsharp mask, radius r, amount k)
func sharpen(r: int, k: float) -> void:
	_op = "Sharpen"
	var W := w(); var H := h()
	var d := img.get_data()
	var bl: Array = []
	for c in 3:
		var f := PackedFloat32Array(); f.resize(W * H)
		for i in W * H: f[i] = d[i * 4 + c]
		bl.append(_box(_box(f, W, H, r, true), W, H, r, false))
	snapshot()
	var rb := sel_bounds()
	for y in range(rb.position.y, rb.end.y):
		for x in range(rb.position.x, rb.end.x):
			var i := y * W + x; var wt := _wt(i)
			if wt <= 0.0: continue
			for c in 3:
				var v: float = d[i * 4 + c] + (d[i * 4 + c] - bl[c][i]) * k * wt
				d[i * 4 + c] = clampi(int(v + 0.5), 0, 255)
	img = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, d)
	changed.emit()

## film grain: random light and dark (mono, or a little colour)
func add_noise(amount: float, mono: bool) -> void:
	_op = "Noise"
	var rng := RandomNumberGenerator.new(); rng.seed = 12345
	_edit(func(c):
		if c.a <= 0.0: return c
		var n := rng.randf_range(-amount, amount)
		if mono: return Color(c.r + n, c.g + n, c.b + n, c.a)
		return Color(c.r + rng.randf_range(-amount, amount), c.g + rng.randf_range(-amount, amount), c.b + rng.randf_range(-amount, amount), c.a))

## big square pixels: each block takes its average colour
func pixelate(n: int) -> void:
	_op = "Pixelate"
	if n < 2: return
	snapshot()
	var W := w(); var H := h(); var d := img.get_data()
	var rb := sel_bounds()
	var by := rb.position.y - rb.position.y % n
	while by < rb.end.y:
		var bx := rb.position.x - rb.position.x % n
		while bx < rb.end.x:
			var acc := [0.0, 0.0, 0.0, 0.0]; var cnt := 0
			for y in range(by, mini(by + n, H)):
				for x in range(bx, mini(bx + n, W)):
					var j := (y * W + x) * 4
					var a := d[j + 3] / 255.0
					acc[0] += d[j] * a; acc[1] += d[j + 1] * a; acc[2] += d[j + 2] * a; acc[3] += d[j + 3]; cnt += 1
			var aa: float = acc[3] / maxf(1, cnt) / 255.0
			for y in range(by, mini(by + n, H)):
				for x in range(bx, mini(bx + n, W)):
					var i := y * W + x; var wt := _wt(i)
					if wt <= 0.0: continue
					var j := i * 4
					for c in 3:
						d[j + c] = int(lerpf(d[j + c], acc[c] / maxf(0.001, aa * cnt), wt))
					d[j + 3] = int(lerpf(d[j + 3], acc[3] / maxf(1, cnt), wt))
			bx += n
		by += n
	img = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, d)
	changed.emit()

## fewer colours: each channel rounded to `levels` steps
func posterize(levels: int) -> void:
	_op = "Posterize"
	var q := float(maxi(2, levels) - 1)
	_edit(func(c): return Color(round(c.r * q) / q, round(c.g * q) / q, round(c.b * q) / q, c.a))

## make a colour see-through: full within the tolerance, fading out over `soft`
func color_to_alpha(col: Color, tol: float, soft: float) -> void:
	_op = "Colour to alpha"
	_edit(func(c):
		var dd: float = Vector3(c.r - col.r, c.g - col.g, c.b - col.b).length() / 1.732
		var k: float = clampf((dd - tol) / maxf(0.001, soft), 0.0, 1.0)
		return Color(c, c.a * k))

func replace_color(src: Color, dst: Color, tol: float) -> void:
	_op = "Replace colour"
	_edit(func(c):
		var dd: float = Vector3(c.r - src.r, c.g - src.g, c.b - src.b).length() / 1.732
		return Color(dst, c.a) if dd <= tol else c)

func alpha_scale(k: float) -> void:
	_op = "Opacity"
	_edit(func(c): return Color(c, c.a * k))

## an outline of n pixels in `col` round everything drawn (behind it)
func outline(n: int, col: Color) -> void:
	_op = "Outline"
	snapshot()
	var d := img.get_data()
	var ins := PackedByteArray(); ins.resize(w() * h())
	for i in ins.size():
		ins[i] = 1 if d[i * 4 + 3] > 40 else 0
	var dist := _dist(ins, w(), h())
	for i in w() * h():
		if dist[i] > 0.0 and dist[i] <= n and (_wt(i) > 0.0):
			var j := i * 4
			var a := clampf(n + 0.5 - dist[i], 0, 1) * col.a
			if a > d[j + 3] / 255.0:
				d[j] = int(col.r8); d[j + 1] = int(col.g8); d[j + 2] = int(col.b8); d[j + 3] = int(a * 255)
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d)
	changed.emit()

func blur(r: int) -> void:
	_op = "Blur"
	if r <= 0:
		return
	snapshot()
	var src: Image = img.duplicate()
	var W := w(); var H := h()
	var d := src.get_data()
	var chans: Array = []
	for c in 4:
		var f := PackedFloat32Array(); f.resize(W * H)
		for i in W * H:
			f[i] = d[i * 4 + c] * (d[i * 4 + 3] / 255.0 if c < 3 else 1.0)
		f = _box(_box(f, W, H, r, true), W, H, r, false)
		chans.append(f)
	var o := img.get_data()
	for i in W * H:
		var k := _wt(i)
		if k <= 0.0: continue
		var a: float = chans[3][i]
		for c in 4:
			var v: float = chans[c][i] / maxf(0.001, a / 255.0) if c < 3 else a
			o[i * 4 + c] = int(lerpf(o[i * 4 + c], clampf(v, 0, 255), k))
	img = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, o)
	changed.emit()

# ---------------- paint ----------------
## a soft round dab of `col` (alpha = opacity), radius r, hardness 0..1; erase lowers alpha instead
func dab(at: Vector2, r: float, hardness: float, col: Color, erase := false) -> void:
	if edit_mask:
		_mask_dab(at, r, hardness, col.a, erase); return
	var x0 := maxi(0, int(at.x - r)); var x1 := mini(w() - 1, int(at.x + r))
	var y0 := maxi(0, int(at.y - r)); var y1 := mini(h() - 1, int(at.y + r))
	_touch(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dd := Vector2(x + 0.5, y + 0.5).distance_to(at) / maxf(0.5, r)
			if dd > 1.0: continue
			var k := 1.0 if dd < hardness else 1.0 - (dd - hardness) / maxf(0.001, 1.0 - hardness)
			k *= col.a * _wt(y * w() + x)
			if k <= 0.0: continue
			var c := img.get_pixel(x, y)
			if erase:
				c.a = c.a * (1.0 - k)
			else:
				var a := c.a + k * (1.0 - c.a)
				c = Color(c.lerp(col, k / maxf(0.001, a)) if c.a > 0.0 else col, a)
			img.set_pixel(x, y, c)

static func _falloff(dd: float, hardness: float) -> float:
	return 1.0 if dd < hardness else 1.0 - (dd - hardness) / maxf(0.001, 1.0 - hardness)

## paint the active layer's mask: the brush reveals (towards white), the eraser hides (towards black)
func _mask_dab(at: Vector2, r: float, hardness: float, strength: float, hide: bool) -> void:
	var L: Dictionary = layers[active]
	if L.lmask == null:
		L.lmask = Image.create_empty(w(), h(), false, Image.FORMAT_L8); L.lmask.fill(Color.WHITE)
		layers_changed.emit()
	var x0 := maxi(0, int(at.x - r)); var x1 := mini(w() - 1, int(at.x + r))
	var y0 := maxi(0, int(at.y - r)); var y1 := mini(h() - 1, int(at.y + r))
	_touch(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dd := Vector2(x + 0.5, y + 0.5).distance_to(at) / maxf(0.5, r)
			if dd > 1.0: continue
			var k := _falloff(dd, hardness) * strength * _wt(y * w() + x)
			if k <= 0.0: continue
			var v: float = L.lmask.get_pixel(x, y).r
			v = lerpf(v, 0.0 if hide else 1.0, k)
			L.lmask.set_pixel(x, y, Color(v, v, v))

## clone stamp: start a stroke copying from `offset` away (the source is the layer as it is now)
func clone_begin() -> void:
	_clone_src = img.duplicate()

func clone_dab(at: Vector2, offset: Vector2, r: float, hardness: float, strength: float) -> void:
	if _clone_src == null: return
	var x0 := maxi(0, int(at.x - r)); var x1 := mini(w() - 1, int(at.x + r))
	var y0 := maxi(0, int(at.y - r)); var y1 := mini(h() - 1, int(at.y + r))
	_touch(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dd := Vector2(x + 0.5, y + 0.5).distance_to(at) / maxf(0.5, r)
			if dd > 1.0: continue
			var sx := x + int(round(offset.x)); var sy := y + int(round(offset.y))
			if sx < 0 or sy < 0 or sx >= w() or sy >= h(): continue
			var k := _falloff(dd, hardness) * strength * _wt(y * w() + x)
			if k <= 0.0: continue
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_clone_src.get_pixel(sx, sy), k))

func clone_stroke(a: Vector2, b: Vector2, offset: Vector2, r: float, hardness: float, strength: float) -> void:
	var n := maxi(1, int(a.distance_to(b) / maxf(0.5, r * 0.3)))
	for k in n + 1:
		clone_dab(a.lerp(b, float(k) / n), offset, r, hardness, strength)
	changed.emit()

## a gradient from c1 at `a` to c2 at `b` (radial: a is the centre, b on the rim), laid over the active layer
## inside the selection (or everywhere)
func gradient(a: Vector2, b: Vector2, c1: Color, c2: Color, radial: bool) -> void:
	_op = "Gradient"
	var ab := b - a; var L2 := maxf(0.0001, ab.length_squared()); var R := maxf(0.5, ab.length())
	snapshot()
	var d := img.get_data(); var rb := sel_bounds(); var W := w()
	for y in range(rb.position.y, rb.end.y):
		for x in range(rb.position.x, rb.end.x):
			var i := y * W + x; var k := _wt(i)
			if k <= 0.0: continue
			var p := Vector2(x + 0.5, y + 0.5)
			var t := clampf((p - a).length() / R, 0, 1) if radial else clampf((p - a).dot(ab) / L2, 0, 1)
			var g := c1.lerp(c2, t)
			var j := i * 4
			var dc := Color8(d[j], d[j + 1], d[j + 2], d[j + 3])
			var ga := g.a * k
			var oa := ga + dc.a * (1.0 - ga)
			var oc := (Color(g.r, g.g, g.b) * ga + Color(dc.r, dc.g, dc.b) * dc.a * (1.0 - ga)) / maxf(0.0001, oa)
			d[j] = int(clampf(oc.r, 0, 1) * 255 + 0.5); d[j + 1] = int(clampf(oc.g, 0, 1) * 255 + 0.5); d[j + 2] = int(clampf(oc.b, 0, 1) * 255 + 0.5)
			d[j + 3] = int(oa * 255 + 0.5)
	img = Image.create_from_data(W, h(), false, Image.FORMAT_RGBA8, d)
	changed.emit()

## smudge: drag the colours under the brush along the stroke (from `prev` towards `at`)
func smudge_dab(prev: Vector2, at: Vector2, r: float, hardness: float, strength: float) -> void:
	var dv := at - prev
	var x0 := maxi(0, int(at.x - r)); var x1 := mini(w() - 1, int(at.x + r))
	var y0 := maxi(0, int(at.y - r)); var y1 := mini(h() - 1, int(at.y + r))
	_touch(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))
	var src: Image = img
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dd := Vector2(x + 0.5, y + 0.5).distance_to(at) / maxf(0.5, r)
			if dd > 1.0: continue
			var sx := clampi(int(round(x - dv.x)), 0, w() - 1); var sy := clampi(int(round(y - dv.y)), 0, h() - 1)
			var k := _falloff(dd, hardness) * strength * _wt(y * w() + x)
			if k <= 0.0: continue
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(src.get_pixel(sx, sy), k))

func smudge_stroke(a: Vector2, b: Vector2, r: float, hardness: float, strength: float) -> void:
	var n := maxi(1, int(a.distance_to(b) / maxf(0.5, r * 0.2)))
	var prev := a
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		smudge_dab(prev, p, r, hardness, strength)
		prev = p
	changed.emit()

## dodge (lighten) or burn (darken) under the brush
func tone_dab(at: Vector2, r: float, hardness: float, amount: float, burn: bool) -> void:
	var x0 := maxi(0, int(at.x - r)); var x1 := mini(w() - 1, int(at.x + r))
	var y0 := maxi(0, int(at.y - r)); var y1 := mini(h() - 1, int(at.y + r))
	_touch(Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dd := Vector2(x + 0.5, y + 0.5).distance_to(at) / maxf(0.5, r)
			if dd > 1.0: continue
			var k := _falloff(dd, hardness) * amount * 0.25 * _wt(y * w() + x)
			if k <= 0.0: continue
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.darkened(k), c.a) if burn else Color(c.lightened(k), c.a))

func tone_stroke(a: Vector2, b: Vector2, r: float, hardness: float, amount: float, burn: bool) -> void:
	var n := maxi(1, int(a.distance_to(b) / maxf(0.5, r * 0.5)))
	for k in n + 1:
		tone_dab(a.lerp(b, float(k) / n), r, hardness, amount, burn)
	changed.emit()

## a shape in `col` from a to b: "line" (width px), "rect" or "ellipse" (filled, or an outline width px wide)
func shape(kind: String, a: Vector2, b: Vector2, col: Color, width: float, filled: bool) -> void:
	var keep := mask.duplicate(); var keep_sel := has_sel
	var r := Rect2i(Vector2i(a.min(b).floor()), Vector2i((a.max(b) - a.min(b)).ceil()))
	if kind == "line" or not filled:
		snapshot("Shape")
		var pts: Array = []
		match kind:
			"line": pts = [a, b]
			"rect": pts = [Vector2(r.position), Vector2(r.end.x, r.position.y), Vector2(r.end), Vector2(r.position.x, r.end.y), Vector2(r.position)]
			"ellipse":
				var c := Vector2(r.position) + Vector2(r.size) * 0.5
				for k in 65:
					var t := TAU * k / 64.0
					pts.append(c + Vector2(cos(t) * r.size.x * 0.5, sin(t) * r.size.y * 0.5))
		for k in range(pts.size() - 1):
			var n := maxi(1, int(pts[k].distance_to(pts[k + 1]) / maxf(0.5, width * 0.3)))
			for q in n + 1:
				dab(pts[k].lerp(pts[k + 1], float(q) / n), maxf(0.5, width * 0.5), 0.85, col)
		changed.emit()
		return
	# filled: the shape as a selection (inside any selection there was), filled, and the selection put back
	if kind == "rect":
		select_rect(r)
	else:
		select_ellipse(r)
	var region := mask.duplicate()
	if keep_sel:
		for i in region.size(): region[i] = mini(region[i], keep[i])
	mask = region; has_sel = true
	_op = "Shape"; fill(col)
	_undo.pop_back()
	_undo[_undo.size() - 1].label = "Shape"
	mask = keep; has_sel = keep_sel
	mask_changed.emit(); history_changed.emit()

## keep the selection in slot n / bring it back
func store_selection(n: int) -> void:
	saved_sel[n] = mask.duplicate()

func load_selection(n: int, mode := REPLACE) -> void:
	if not saved_sel.has(n) or (saved_sel[n] as PackedByteArray).size() != mask.size(): return
	_op = "Load selection %d" % n; snapshot()
	_combine((saved_sel[n] as PackedByteArray).duplicate(), mode)

## the selected part of what is seen (every visible layer blended), not just the active layer
func copy_merged() -> Image:
	anchor()
	var r := sel_bounds()
	var c := composite_region(r)
	if has_sel:
		for y in r.size.y:
			for x in r.size.x:
				var a := mask[(r.position.y + y) * w() + r.position.x + x]
				var p := c.get_pixel(x, y); p.a *= a / 255.0; c.set_pixel(x, y, p)
	return c

## cut the picture into cols x rows tiles: [[row, col, Image], ...] (empty tiles left out when skip_empty)
func tiles(cols: int, rows: int, skip_empty := true) -> Array:
	var flat := composite(); var out: Array = []
	var tw := w() / maxi(1, cols); var th := h() / maxi(1, rows)
	for r in rows:
		for c in cols:
			var t := flat.get_region(Rect2i(c * tw, r * th, tw, th))
			if skip_empty and t.get_used_rect().size.x == 0: continue
			out.append([r, c, t])
	return out

func stroke(a: Vector2, b: Vector2, r: float, hardness: float, col: Color, erase := false) -> void:
	var n := maxi(1, int(a.distance_to(b) / maxf(0.5, r * 0.35)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		dab(p, r, hardness, col, erase)
		if wrap_x:
			if p.x - r < 0.0: dab(p + Vector2(w(), 0), r, hardness, col, erase)
			if p.x + r > w(): dab(p - Vector2(w(), 0), r, hardness, col, erase)
	changed.emit()

func bucket(at: Vector2i, tol: float, col: Color) -> void:
	_op = "Bucket fill"
	if not Rect2i(0, 0, w(), h()).has_point(at):
		return
	var keep := mask.duplicate(); var keep_sel := has_sel
	select_color(at, tol, true, REPLACE)
	var region := mask.duplicate()
	if keep_sel:
		for i in region.size():
			region[i] = mini(region[i], keep[i])
	mask = region; has_sel = true
	_edit(func(c): return col)
	_undo.pop_back()                 # the two steps above are one undo
	if not _undo.is_empty(): _undo[_undo.size() - 1].label = "Bucket fill"
	history_changed.emit()
	mask = keep; has_sel = keep_sel
	mask_changed.emit()

# ---------------- whole image ----------------
func flip(horiz: bool) -> void:
	_op = "Flip"
	snapshot()
	for L in layers:
		L.img = L.img.duplicate()
		if L.lmask != null: L.lmask = L.lmask.duplicate()
		for im in [L.img, L.lmask]:
			if im == null: continue
			if horiz:
				im.flip_x()
			else:
				im.flip_y()
	var m := _empty(); var W := w(); var H := h()
	for y in H:
		for x in W:
			m[y * W + x] = mask[y * W + (W - 1 - x)] if horiz else mask[(H - 1 - y) * W + x]
	mask = m
	changed.emit(); mask_changed.emit()

func rotate90(cw: bool) -> void:
	_op = "Rotate 90"
	snapshot()
	for L in layers:
		L.img = L.img.duplicate()
		if L.lmask != null: L.lmask = L.lmask.duplicate()
		L.img.rotate_90(CLOCKWISE if cw else COUNTERCLOCKWISE)
		if L.lmask != null: L.lmask.rotate_90(CLOCKWISE if cw else COUNTERCLOCKWISE)
	_reset_mask()
	changed.emit(); mask_changed.emit()

func crop(r: Rect2i) -> void:
	_op = "Crop"
	r = r.intersection(Rect2i(0, 0, w(), h()))
	if r.size.x < 1 or r.size.y < 1:
		return
	snapshot()
	for L in layers:
		L.img = L.img.get_region(r)
		if L.lmask != null: L.lmask = L.lmask.get_region(r)
	_reset_mask()
	changed.emit(); mask_changed.emit()

func trim() -> void:
	_op = "Trim"
	var r := composite(false).get_used_rect()
	if r.size.x > 0:
		crop(r)

func resize_image(nw: int, nh: int, interp := Image.INTERPOLATE_LANCZOS) -> void:
	_op = "Resize image"
	snapshot()
	for L in layers:
		L.img = L.img.duplicate()
		if L.lmask != null: L.lmask = L.lmask.duplicate()
		L.img.resize(maxi(1, nw), maxi(1, nh), interp)
		if L.lmask != null: L.lmask.resize(maxi(1, nw), maxi(1, nh), interp)
	_reset_mask()
	changed.emit(); mask_changed.emit()

## a new canvas size, the old image placed by `anchor` (0..1 on each axis: 0,0 top-left .. 0.5,0.5 centre)
func canvas_size(nw: int, nh: int, anchor_at := Vector2(0.5, 0.5)) -> void:
	_op = "Canvas size"
	snapshot()
	var off := Vector2i(int((nw - w()) * anchor_at.x), int((nh - h()) * anchor_at.y))
	var ow := w(); var oh := h()
	for L in layers:
		var n := Image.create_empty(maxi(1, nw), maxi(1, nh), false, Image.FORMAT_RGBA8)
		n.blit_rect(L.img, Rect2i(0, 0, ow, oh), off)
		L.img = n
		if L.lmask != null:
			var nm := Image.create_empty(maxi(1, nw), maxi(1, nh), false, Image.FORMAT_L8)
			nm.fill(Color.WHITE)
			nm.blit_rect(L.lmask, Rect2i(0, 0, ow, oh), off)
			L.lmask = nm
	_reset_mask()
	changed.emit(); mask_changed.emit()

# ---------------- clipboard and the floating layer ----------------
## the selected pixels as their own image (alpha scaled by the selection), cropped to the selection
func copy_sel() -> Image:
	anchor()
	var r := sel_bounds()
	var c := img.get_region(r)
	if has_sel:
		var d := c.get_data()
		for y in r.size.y:
			for x in r.size.x:
				var a := mask[(r.position.y + y) * w() + r.position.x + x]
				var j := (y * r.size.x + x) * 4 + 3
				d[j] = d[j] * a / 255
		c = Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, d)
	return c

## put `src` down as a floating layer centred on `at` (image pixels); it is merged by anchor()
func paste(src: Image, at: Vector2) -> void:
	_op = "Paste"
	anchor()
	snapshot()
	flt = src.duplicate(); flt.convert(Image.FORMAT_RGBA8)
	flt_pos = at; flt_scale = Vector2.ONE; flt_rot = 0.0; flt_skew = Vector2.ZERO; flt_flip = Vector2i(1, 1)
	float_changed.emit()

## lift the selection out into a floating layer (for moving and transforming), leaving transparency behind
func lift() -> void:
	_op = "Lift selection"
	if flt != null:
		return
	var r := sel_bounds()
	var c := copy_sel()
	snapshot()
	lift_pending = true
	var d := img.get_data()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i := y * w() + x
			var k := _wt(i)
			d[i * 4 + 3] = int(d[i * 4 + 3] * (1.0 - k))
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d)
	flt = c
	flt_pos = Vector2(r.position) + Vector2(r.size) * 0.5
	flt_scale = Vector2.ONE; flt_rot = 0.0; flt_skew = Vector2.ZERO; flt_flip = Vector2i(1, 1)
	changed.emit(); float_changed.emit()

## the floating layer's transform: its own pixels (centred on 0,0) -> image pixels
func flt_xf() -> Transform2D:
	var sk := Transform2D(Vector2(1, tan(flt_skew.y)), Vector2(tan(flt_skew.x), 1), Vector2.ZERO)
	var sc := Transform2D(Vector2(flt_scale.x * flt_flip.x, 0), Vector2(0, flt_scale.y * flt_flip.y), Vector2.ZERO)
	return Transform2D(flt_rot, flt_pos) * sk * sc

## merge the floating layer down (bilinear resampling through its transform) and select what it covered
func anchor() -> void:
	if flt == null:
		return
	_op = "Anchor"; snapshot()
	var xf := flt_xf(); var inv := xf.affine_inverse()
	var fw := flt.get_width(); var fh := flt.get_height()
	var half := Vector2(fw, fh) * 0.5
	var tl := flt_pos - half
	if absf(absf(flt_scale.x) - 1.0) < 0.0001 and absf(absf(flt_scale.y) - 1.0) < 0.0001 and absf(flt_rot) < 0.0001 \
			and flt_skew.length() < 0.0001 and tl.is_equal_approx(tl.round()):
		var src: Image = flt.duplicate()
		if flt_scale.x * flt_flip.x < 0.0: src.flip_x()
		if flt_scale.y * flt_flip.y < 0.0: src.flip_y()
		var at := Vector2i(tl.round())
		img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)
		var nm0 := _empty()
		var sd := src.get_data()
		for y in fh:
			var iy := at.y + y
			if iy < 0 or iy >= h(): continue
			for x in fw:
				var ix := at.x + x
				if ix < 0 or ix >= w(): continue
				nm0[iy * w() + ix] = sd[(y * fw + x) * 4 + 3]
		flt = null
		mask = nm0; _check_sel()
		changed.emit(); mask_changed.emit(); float_changed.emit()
		return
	var corners := [xf * (-half), xf * Vector2(half.x, -half.y), xf * half, xf * Vector2(-half.x, half.y)]
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for c in corners:
		lo = lo.min(c); hi = hi.max(c)
	var b := Rect2i(Vector2i(floori(lo.x), floori(lo.y)), Vector2i.ZERO).merge(Rect2i(Vector2i(ceili(hi.x), ceili(hi.y)), Vector2i.ZERO))
	b = b.intersection(Rect2i(0, 0, w(), h()))
	var fd := flt.get_data()
	var d := img.get_data()
	var nm := _empty()
	var smp := func(px: float, py: float) -> Color:
		# bilinear on premultiplied colour, transparent outside
		var x0 := floori(px - 0.5); var y0 := floori(py - 0.5)
		var tx := px - 0.5 - x0; var ty := py - 0.5 - y0
		var acc := Color(0, 0, 0, 0)
		for oy in 2:
			for ox in 2:
				var sx := x0 + ox; var sy := y0 + oy
				if sx < 0 or sy < 0 or sx >= fw or sy >= fh: continue
				var wgt := (tx if ox == 1 else 1.0 - tx) * (ty if oy == 1 else 1.0 - ty)
				var j := (sy * fw + sx) * 4
				var a := fd[j + 3] / 255.0
				acc += Color(fd[j] / 255.0 * a, fd[j + 1] / 255.0 * a, fd[j + 2] / 255.0 * a, a) * wgt
		return acc
	for y in range(b.position.y, b.end.y):
		for x in range(b.position.x, b.end.x):
			var s: Vector2 = inv * Vector2(x + 0.5, y + 0.5) + half
			if s.x < -1 or s.y < -1 or s.x > fw + 1 or s.y > fh + 1: continue
			var c: Color = smp.call(s.x, s.y)
			if c.a <= 0.002: continue
			var i := y * w() + x; var j := i * 4
			var da := d[j + 3] / 255.0
			var oa := c.a + da * (1.0 - c.a)
			for ch in 3:
				var dv := d[j + ch] / 255.0 * da
				var v: float = (float(c[ch]) + dv * (1.0 - c.a)) / maxf(0.0001, oa)
				d[j + ch] = int(clampf(v, 0, 1) * 255.0 + 0.5)
			d[j + 3] = int(oa * 255.0 + 0.5)
			nm[i] = int(c.a * 255.0)
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d)
	flt = null
	mask = nm; _check_sel()
	changed.emit(); mask_changed.emit(); float_changed.emit()

func drop_float() -> void:
	_op = "Drop floating layer"
	if flt == null: return
	snapshot(); flt = null; float_changed.emit()

# ---------------- edge clean-up (cut-out art: halos, soft fringes, stray pixels) ----------------
## alpha snapped to fully on / off at `t` (inside the selection, or everywhere)
func alpha_threshold(t: float) -> void:
	_op = "Alpha threshold"; snapshot()
	var d := img.get_data(); _threshold_d(d, t)
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d); changed.emit()

## the colours of the outer n pixels of the drawn area replaced by the colours just inside them (kills white or dark
## halos left by a background removal), alpha kept
func defringe(n: int) -> void:
	_op = "Defringe"; snapshot()
	var d := img.get_data(); _defringe_d(d, n)
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d); changed.emit()

## the drawn area shrunk by n pixels (its outer edge cleared)
func erode_alpha(n: int) -> void:
	_op = "Erode alpha"; snapshot()
	var d := img.get_data(); _erode_d(d, n)
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d); changed.emit()

## all three in one step: erode, threshold, defringe
func clean_edges(t: float, defringe_px: int, erode_px: int) -> void:
	_op = "Clean edges"; snapshot()
	var d := img.get_data()
	if erode_px > 0: _erode_d(d, erode_px)
	_threshold_d(d, t)
	if defringe_px > 0: _defringe_d(d, defringe_px)
	img = Image.create_from_data(w(), h(), false, Image.FORMAT_RGBA8, d); changed.emit()

func _threshold_d(d: PackedByteArray, t: float) -> void:
	var cut := int(t * 255.0)
	for i in w() * h():
		if _wt(i) <= 0.5: continue
		d[i * 4 + 3] = 255 if d[i * 4 + 3] >= cut else 0

func _erode_d(d: PackedByteArray, n: int) -> void:
	var W := w(); var H := h()
	var ins := PackedByteArray(); ins.resize(W * H)
	for i in W * H: ins[i] = 1 if d[i * 4 + 3] < 128 else 0
	var dist := _dist(ins, W, H)
	for i in W * H:
		if dist[i] > 0.0 and dist[i] <= n and _wt(i) > 0.5:
			d[i * 4 + 3] = 0

func _defringe_d(d: PackedByteArray, n: int) -> void:
	var W := w(); var H := h()
	# 0 empty, 1 edge (to recolour), 2 interior (a trusted colour)
	var st := PackedByteArray(); st.resize(W * H)
	for y in H:
		for x in W:
			var i := y * W + x
			if d[i * 4 + 3] == 0: continue
			var edge := false
			for oy in [-1, 0, 1]:
				for ox in [-1, 0, 1]:
					var xx: int = x + ox; var yy: int = y + oy
					if xx < 0 or yy < 0 or xx >= W or yy >= H or d[(yy * W + xx) * 4 + 3] < 128: edge = true
			st[i] = 1 if edge else 2
	for _pass in n:
		var done: Array = []
		for y in H:
			for x in W:
				var i := y * W + x
				if st[i] != 1 or _wt(i) <= 0.5: continue
				var r := 0; var g := 0; var b := 0; var c := 0
				for oy in [-1, 0, 1]:
					for ox in [-1, 0, 1]:
						var xx: int = x + ox; var yy: int = y + oy
						if xx < 0 or yy < 0 or xx >= W or yy >= H: continue
						var j: int = yy * W + xx
						if st[j] == 2:
							r += d[j * 4]; g += d[j * 4 + 1]; b += d[j * 4 + 2]; c += 1
				if c > 0:
					d[i * 4] = r / c; d[i * 4 + 1] = g / c; d[i * 4 + 2] = b / c
					done.append(i)
		for i in done: st[i] = 2
		if done.is_empty(): break

## every layer (and its mask) slid by dx, dy with wrap-round: brings a tile's left / right join to the middle to paint
## out the seam (offset by half again to put it back)
func offset_wrap(dx: int, dy: int) -> void:
	anchor()
	_op = "Offset"; snapshot()
	var W := w(); var H := h()
	dx = posmod(dx, W); dy = posmod(dy, H)
	if dx == 0 and dy == 0: return
	for L in layers:
		L.img = _rolled(L.img, dx, dy)
		if L.get("lmask") != null: L.lmask = _rolled(L.lmask, dx, dy)
	layers_changed.emit(); changed.emit()

static func _rolled(src: Image, dx: int, dy: int) -> Image:
	var W := src.get_width(); var H := src.get_height()
	var o := Image.create_empty(W, H, false, src.get_format())
	for q in [[0, 0], [1, 0], [0, 1], [1, 1]]:
		# the source quarter that lands at each corner
		var sx: int = 0 if q[0] == 0 else W - dx
		var sw: int = W - dx if q[0] == 0 else dx
		var sy: int = 0 if q[1] == 0 else H - dy
		var sh: int = H - dy if q[1] == 0 else dy
		var tx: int = dx if q[0] == 0 else 0
		var ty: int = dy if q[1] == 0 else 0
		if sw > 0 and sh > 0: o.blit_rect(src, Rect2i(sx, sy, sw, sh), Vector2i(tx, ty))
	return o
