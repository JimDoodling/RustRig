class_name StudioPreview
extends Control
## The Asset Studio's Preview tab: the picked asset shown the way the game uses it.
##   - a numbered frame sequence (name_0.png, name_1.png ...: the driver, walkers, guns): played as an animation
##   - a backdrop layer (<theme>_far / _mid / _near): the whole theme scrolling in parallax with the game's own
##     scroll rates, heights and horizon (SkyView.LAYER_H), so a repaint can be judged in motion
##   - a part with a library entry: drawn on its rig cells (64 px a cell) with its footprint marked
##   - anything else: the image on its own
## The space bar or the Play button pauses; the slider sets frames a second or scroll speed.

var mode := ""
var frames: Array = []        # Texture2D
var names: Array = []
var fps := 8.0
var playing := true
var flip := false
var t := 0.0
var bd_theme := ""
var layers := {}              # "far" / "mid" / "near" -> Texture2D
var part := {}                # {tex, w, h, art_rect}
var single: Texture2D
var bg := Color(0.55, 0.62, 0.7)
var speed := 120.0            # backdrop: camera pixels a second
var note := ""
var onion := false            # animation: the frames before (red) and after (blue) shown faintly
var paths := {}               # absolute file path -> where its texture sits: ["frame", i] / ["layer", name] / ["part"] / ["single"]
var _step_i := -1             # a frame picked with step() while paused

func _ready() -> void:
	clip_contents = true

static func _tex(p: String) -> Texture2D:
	var im := Image.load_from_file(p)
	return ImageTexture.create_from_image(im) if im != null and not im.is_empty() else null

## pick what to show for file f (a StudioIndex entry) and the JSON entries naming it
func show_asset(f: Dictionary, refs: Array) -> void:
	mode = ""; frames = []; names = []; layers = {}; part = {}; single = null; note = ""; t = 0.0; paths = {}; _step_i = -1
	if f.is_empty() or f.kind != "image":
		queue_redraw(); return
	var stem := String(f.name).get_basename()
	var dir := String(f.abs).get_base_dir()
	# a backdrop theme
	if String(f.dir).ends_with("art/backdrop"):
		for suf in ["_far", "_mid", "_near"]:
			if stem.ends_with(suf):
				bd_theme = stem.trim_suffix(suf)
				for l in ["far", "mid", "near"]:
					var p := dir.path_join("%s_%s.png" % [bd_theme, l])
					if FileAccess.file_exists(p): layers[l] = _tex(p); paths[p] = ["layer", l]
				mode = "backdrop"
				note = "Theme \"%s\": far, mid and near scroll at the game's rates (0.05, 0.16, 0.30). Placement from art/backdrop/layout.json (edit it on the backdrop stage)." % bd_theme
				queue_redraw(); return
	# a numbered sequence
	var re := RegEx.create_from_string("^(.*?)_?(\\d+)$")
	var m := re.search(stem)
	if m != null:
		var prefix := m.get_string(1)
		var found := {}
		for fn in DirAccess.get_files_at(dir):
			if fn.get_extension() != "png" or fn.ends_with(".bak.png"): continue
			var m2 := re.search(fn.get_basename())
			if m2 != null and m2.get_string(1) == prefix:
				found[int(m2.get_string(2))] = fn
		if found.size() >= 2:
			var ks := found.keys(); ks.sort()
			for k in ks:
				paths[dir.path_join(found[k])] = ["frame", frames.size()]
				frames.append(_tex(dir.path_join(found[k]))); names.append(found[k])
			mode = "anim"
			note = "%d frames of \"%s\" playing in order. Feet / anchors line up where the frames share a canvas." % [frames.size(), prefix]
			queue_redraw(); return
	# a part on its cells
	for r in refs:
		var n = r.node
		if n is Dictionary and n.has("w") and n.has("h"):
			paths[String(f.abs)] = ["part"]
			part = {"tex": _tex(f.abs), "w": int(n.w), "h": int(n.h), "art_rect": n.get("art_rect", [0, 0, n.w, n.h]),
				"id": String(n.get("id", "")), "stats": n.get("stats", {})}
			mode = "part"
			note = "On its %d x %d cell footprint (64 px a cell, as the rig draws it); the art spills over by its art_rect." % [part.w, part.h]
			queue_redraw(); return
	single = _tex(f.abs); mode = "single"; paths[String(f.abs)] = ["single"]
	queue_redraw()

## an open document's current pixels stand in for its file (the edit seen in place before it is saved)
func refresh_live(abs_path: String, im: Image) -> void:
	if not paths.has(abs_path) or im == null: return
	var tex := ImageTexture.create_from_image(im)
	var w = paths[abs_path]
	match w[0]:
		"frame": frames[w[1]] = tex
		"layer": layers[w[1]] = tex
		"part": part.tex = tex
		"single": single = tex
	queue_redraw()

## one frame on (1) or back (-1), pausing the animation
func step(dir: int) -> void:
	if frames.is_empty(): return
	playing = false
	var i := (_step_i if _step_i >= 0 else int(t * fps)) + dir
	_step_i = posmod(i, frames.size())
	t = float(_step_i) / fps + 0.0001
	queue_redraw()

func _process(d: float) -> void:
	if mode in ["anim", "backdrop"] and playing and is_visible_in_tree():
		t += d
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	var font := ThemeDB.fallback_font
	match mode:
		"anim": _draw_anim()
		"backdrop": _draw_backdrop()
		"part": _draw_part()
		"single":
			if single:
				var s := minf((size.x - 40) / single.get_width(), (size.y - 80) / single.get_height())
				var sz := single.get_size() * minf(s, 4.0)
				draw_texture_rect(single, Rect2((size - sz) * 0.5, sz), false)
		_:
			draw_string(font, Vector2(20, 40), "Pick an image in the Browser to preview it", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.1, 0.1, 0.1))
	if note != "":
		draw_rect(Rect2(0, size.y - 30, size.x, 30), Color(0, 0, 0, 0.55))
		draw_string(font, Vector2(10, size.y - 10), note, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 13, Color(1, 0.95, 0.85))

func _draw_anim() -> void:
	var i := int(t * fps) % frames.size()
	if playing: _step_i = -1
	var tex: Texture2D = frames[i]
	if tex == null: return
	var s := minf((size.x - 40) / tex.get_width(), (size.y - 80) / tex.get_height())
	s = minf(s, 3.0)
	var sz := tex.get_size() * s
	var pos := (size - sz) * 0.5
	var ground := pos.y + sz.y
	draw_line(Vector2(0, ground), Vector2(size.x, ground), Color(0.3, 0.25, 0.2), 2.0)
	if flip:
		draw_set_transform(Vector2(size.x * 0.5, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5, pos.y), sz), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		if onion and frames.size() > 2:
			for o in [[-1, Color(1, 0.3, 0.3, 0.3)], [1, Color(0.3, 0.5, 1, 0.3)]]:
				var ot: Texture2D = frames[posmod(i + o[0], frames.size())]
				if ot: draw_texture_rect(ot, Rect2(pos, sz), false, o[1])
		draw_texture_rect(tex, Rect2(pos, sz), false)
	draw_string(ThemeDB.fallback_font, Vector2(10, 22), "frame %d / %d   %s   %.0f fps" % [i, frames.size(), names[i], fps], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.05, 0.05))

## the bd_theme as the game lays it: each layer's height a share of the view, its foot near the horizon, tiled across
func _draw_backdrop() -> void:
	var full := size
	var vh := minf(full.y, full.x * SkyView.STAGE.y / SkyView.STAGE.x)
	var vw := vh * SkyView.STAGE.x / SkyView.STAGE.y
	var off := ((full - Vector2(vw, vh)) * 0.5).floor()
	draw_set_transform(off)
	var vs := Vector2(vw, vh)
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.62, 0.72, 0.82))
	var cam_x := t * speed
	for ln in SkyView.LAYERS:
		var tex: Texture2D = layers.get(ln)
		if tex == null: continue
		# exactly where the game draws it (SkyView.place: the layout saved from the backdrop stage, or the defaults)
		var pl: Dictionary = SkyView.place(bd_theme, ln, tex.get_size())
		var th: float = vs.y * float(pl.height)
		var base: float = pl.foot
		var tw: float = tex.get_width() * th / tex.get_height()
		var tint := Color.WHITE.lerp(Color(0.62, 0.72, 0.82), SkyView.LAYER_HAZE[ln])
		var x: float = -fposmod(cam_x * float(SkyView.LAYER_PAR[ln]) * 10.0 - float(pl.get("x", 0.0)) * vs.x, tw)
		while x < vs.x:
			draw_texture_rect(tex, Rect2(x, vs.y * base - th, tw + 1.0, th), false, tint)
			x += tw
		if pl.get("fill_below", false):
			draw_rect(Rect2(0, vs.y * base - 1.0, vs.x, vs.y * (1.0 - base) + 2.0), _foot_color(tex) * tint)
	draw_rect(Rect2(0, vs.y * 0.84, vs.x, vs.y * 0.16), Color(0.42, 0.33, 0.24))     # the ground in front
	draw_string(ThemeDB.fallback_font, Vector2(10, 22), "%s: %s" % [bd_theme, ", ".join(layers.keys())], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.05, 0.05))
	draw_set_transform(Vector2.ZERO)
	# outside the game screen's frame
	var bar := Color(0.09, 0.09, 0.1)
	draw_rect(Rect2(0, 0, off.x, full.y), bar); draw_rect(Rect2(off.x + vw, 0, full.x - off.x - vw, full.y), bar)
	draw_rect(Rect2(0, 0, full.x, off.y), bar); draw_rect(Rect2(0, off.y + vh, full.x, full.y - off.y - vh), bar)

var _foot := {}
## the layer's bottom colour, worked out the way SkyView does: the average of its bottom four rows (opaque pixels)
func _foot_color(tex: Texture2D) -> Color:
	if not _foot.has(tex):
		var img := tex.get_image()
		var acc := Color(0, 0, 0, 0); var n := 0
		for y in range(maxi(0, img.get_height() - 4), img.get_height()):
			for x in range(0, img.get_width(), 8):
				var px := img.get_pixel(x, y)
				if px.a > 0.5:
					acc += px; n += 1
		_foot[tex] = Color(acc.r / n, acc.g / n, acc.b / n, 1.0) if n > 0 else Color(0, 0, 0, 0)
	return _foot[tex]

## a seat: the driver sat in it as the game places him (upright or reclined, nudged by stats.seat_offset), so the
## Seat box's settings can be judged by eye. Mirrors vehicle_view: weld seats (stats.size_m) sit about their centre,
## grid seats on their footprint
const DRV_M_PER_PX := 0.0077143
const DRV_HIP_PX := {"upright": Vector2(128.0, 136.53), "recline": Vector2(126.49, 136.78)}
var _drv_tex := {}
func _draw_seat_driver(art: Rect2, origin: Vector2, cs: float) -> void:
	var st: Dictionary = part.get("stats", {})
	if not bool(st.get("seat", false)):
		return
	var pose := String(st.get("seat_pose", "recline"))
	var key := "sit_0" if pose == "upright" else "recline_0"
	if not _drv_tex.has(key):
		_drv_tex[key] = load("res://art/driver/%s.png" % key) if ResourceLoader.exists("res://art/driver/%s.png" % key) else null
	var tex: Texture2D = _drv_tex[key]
	if tex == null:
		return
	var off = st.get("seat_offset", [0, 0])
	var o := Vector2(float(off[0]), float(off[1])) if off is Array and off.size() == 2 else Vector2.ZERO
	var id := String(part.get("id", ""))
	var hip_scr: Vector2
	var ppm: float
	var sm = st.get("size_m", null)
	if sm is Array and sm.size() == 2:
		# welded seat: drawn at size_m about its weld point (the art's centre)
		ppm = art.size.x / maxf(0.01, float(sm[0]))
		var hh := float(sm[1])
		var top := "crate" in id or "stool" in id
		var hip := Vector2(-0.08, -hh * 0.5 + hh * (0.98 if top else 0.45)) + o
		hip_scr = art.get_center() + Vector2(hip.x, -hip.y) * ppm
	else:
		# grid seat: hips just above the footprint's floor, mid-cell
		ppm = cs / 0.5
		var hip2 := Vector2(part.w * 0.5 * 0.5 - 0.04, 0.22) + o
		hip_scr = origin + Vector2(hip2.x, -hip2.y) * ppm
	var k: float = DRV_M_PER_PX * ppm
	var a: Vector2 = DRV_HIP_PX.get(pose, DRV_HIP_PX.recline)
	draw_texture_rect(tex, Rect2(hip_scr - a * k, Vector2(256.0, 256.0) * k), false, Color(1, 1, 1, 0.85))
	if String(st.get("seat_layer", "front")) == "behind":
		draw_texture_rect(part.tex, art, false)   # the seat over him, as the game layers it
	draw_circle(hip_scr, 3.0, Color(1, 0.3, 0.3))

## a gun's pivot (a crosshair) and its muzzle (a line out to a ring), as the Weapon box sets them
func _draw_gun_marks(art: Rect2, origin: Vector2, cs: float) -> void:
	var id := String(part.get("id", ""))
	Catalog.ensure()
	if id == "" or not Catalog.parts.has(id) or Parts.def(id).role != "weapon":
		return
	var st: Dictionary = part.get("stats", {})
	var o = st.get("w_pivot", [0, 0])
	var off := Vector2(float(o[0]), float(o[1])) if o is Array and o.size() == 2 else Vector2.ZERO
	var ppm: float
	var pv: Vector2
	var mz: float = float(st.get("w_muzzle", 0.0))
	var sm = st.get("size_m", null)
	if sm is Array and sm.size() == 2:
		ppm = art.size.x / maxf(0.01, float(sm[0]))
		pv = art.get_center() + Vector2(off.x, -off.y) * ppm
		if mz <= 0.0: mz = 0.55
	else:
		ppm = cs / Parts.PG
		var gs: Dictionary = Parts.def(id).stats
		var cell := Vector2(part.w * 0.5, part.h * Parts.gun_pivot_h(id))
		if gs.has("gun_rig"):
			cell = Vector2(float(gs.gun_rig.pivot[0]), float(gs.gun_rig.pivot[1]))   # cells, from the footprint corner
		pv = origin + Vector2(cell.x, -cell.y) * cs + Vector2(off.x, -off.y) * ppm
		if mz <= 0.0: mz = maxf(0.5, part.w * Parts.PG * 0.45) + 0.05
	var col := Color(1.0, 0.25, 0.2)
	draw_line(pv, pv + Vector2(mz * ppm, 0), Color(col, 0.7), 2.0)
	draw_arc(pv + Vector2(mz * ppm, 0), 6.0, 0, TAU, 20, col, 2.0)
	draw_line(pv - Vector2(9, 0), pv + Vector2(9, 0), col, 2.0)
	draw_line(pv - Vector2(0, 9), pv + Vector2(0, 9), col, 2.0)
	draw_string(ThemeDB.fallback_font, pv + Vector2(8, -8), "pivot", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)

func _draw_part() -> void:
	var tex: Texture2D = part.tex
	if tex == null: return
	var ar: Array = part.art_rect
	var cells_w: float = maxf(float(part.w), float(ar[0]) + float(ar[2])) + 2.0
	var cells_h: float = maxf(float(part.h), float(ar[1]) + float(ar[3])) + 2.0
	var cs := minf((size.x - 40) / cells_w, (size.y - 80) / cells_h)
	var origin := Vector2((size.x - part.w * cs) * 0.5, (size.y + part.h * cs) * 0.5)     # footprint bottom-left
	# the deck cells around it
	for gx in range(-1, part.w + 1):
		for gy in range(-1, part.h + 1):
			var r := Rect2(origin + Vector2(gx * cs, -(gy + 1) * cs), Vector2(cs, cs))
			draw_rect(r, Color(0.3, 0.32, 0.34, 0.35) if gx < 0 or gy < 0 or gx >= part.w or gy >= part.h else Color(0.95, 0.75, 0.3, 0.18))
			draw_rect(r, Color(0, 0, 0, 0.25), false, 1.0)
	var art := Rect2(origin + Vector2(float(ar[0]) * cs, -(float(ar[1]) + float(ar[3])) * cs), Vector2(float(ar[2]) * cs, float(ar[3]) * cs))
	draw_texture_rect(tex, art, false)
	draw_rect(Rect2(origin + Vector2(0, -part.h * cs), Vector2(part.w * cs, part.h * cs)), Color(1, 0.8, 0.2), false, 2.0)
	_draw_seat_driver(art, origin, cs)
	_draw_gun_marks(art, origin, cs)
	draw_string(ThemeDB.fallback_font, Vector2(10, 22), "footprint %d x %d cells, art_rect %s" % [part.w, part.h, str(ar)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.05, 0.05))
