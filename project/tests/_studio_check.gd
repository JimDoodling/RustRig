extends SceneTree
## dev: drive the Asset Studio through its operations and take screenshots
##   godot --path project --resolution 1600x900 -s tests/_studio_check.gd -- --out=<dir>
var s: Control
var f := 0
var out := ""
var log_lines: Array = []
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _t(name: String, fn: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	fn.call()
	log_lines.append("%-22s %5d ms" % [name, Time.get_ticks_msec() - t0])
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		s.cur_dir = "res://art/parts"; s._fill_grid()
	if f == 60:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_browser.png")
		# pick a painted part with a library entry
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "pp_cab_orange_truck.png":
				s.grid.select(i); s._on_grid_selected(i); break
		print("STUDIO refs: ", s.idx.refs(s.cur).size())
	if f == 64:
		s._open_current()
	if f == 75:
		var d: StudioDoc = s.doc
		print("STUDIO doc ", d.w(), "x", d.h())
		_t("select_rect", func(): d.select_rect(Rect2i(20, 20, 120, 80)))
		_t("select_ellipse add", func(): d.select_ellipse(Rect2i(100, 60, 90, 90), StudioDoc.ADD))
		_t("grow 4", func(): d.select_grow(4))
		_t("shrink 2", func(): d.select_grow(-2))
		_t("feather 3", func(): d.select_feather(3))
		_t("border 2", func(): d.select_border(2))
		_t("wand", func(): d.select_color(Vector2i(d.w() / 2, d.h() / 2), 0.15, true))
		_t("select colour", func(): d.select_color(Vector2i(d.w() / 2, d.h() / 2), 0.1, false))
		_t("lasso", func(): d.select_polygon(PackedVector2Array([Vector2(10, 10), Vector2(200, 30), Vector2(150, 150), Vector2(30, 120)])))
		_t("invert", func(): d.select_invert())
		_t("invert back", func(): d.select_invert())
		_t("hsv", func(): d.hsv_shift(0.1, 0.2, 0.0))
		_t("brightness", func(): d.brightness_contrast(0.05, 0.2))
		_t("copy", func(): s._copy())
		_t("lift", func(): d.lift())
		d.flt_scale = Vector2(1.4, 1.2); d.flt_rot = 0.4; d.flt_skew = Vector2(0.3, 0.0); d.flt_pos += Vector2(60, 20)
		d.float_changed.emit()
	if f == 80:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_float.png")
		var d: StudioDoc = s.doc
		_t("anchor", func(): d.anchor())
		_t("paste", func(): s._paste())
		_t("anchor 2", func(): d.anchor())
		_t("select none", func(): d.select_none())
		_t("colour to alpha", func(): d.color_to_alpha(Color.WHITE, 0.1, 0.1))
		_t("outline", func(): d.outline(2, Color.BLACK))
		_t("blur", func(): d.blur(2))
		_t("brush stroke", func(): d.snapshot(); d.stroke(Vector2(10, 10), Vector2(200, 100), 6, 0.6, Color.RED))
		_t("bucket", func(): d.bucket(Vector2i(5, 5), 0.1, Color(0, 0.6, 1)))
		_t("flip", func(): d.flip(true))
		_t("rotate90", func(): d.rotate90(true))
		_t("resize", func(): d.resize_image(300, 200))
		_t("canvas size", func(): d.canvas_size(340, 240))
		_t("trim", func(): d.trim())
		var n := 0
		while d.undo(): n += 1
		log_lines.append("undo steps: %d, back to %dx%d" % [n, d.w(), d.h()])
		var r := 0
		while d.redo(): r += 1
		log_lines.append("redo steps: %d" % r)
		_t("save copy", func(): print("STUDIO save ", d.save(out + "/studio_saved.png")))
		s.cur_dir = "res://art/backdrop"; s._fill_grid()
	if f == 86:
		# a big backdrop, to time the slow paths
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "highway_mid.png":
				s.grid.select(i); s._on_grid_selected(i); s.doc.dirty = false; s._open_current(); break
	if f == 95:
		var d: StudioDoc = s.doc
		log_lines.append("big image %dx%d" % [d.w(), d.h()])
		_t("big wand", func(): d.select_color(Vector2i(10, 10), 0.1, true))
		_t("big grow 3", func(): d.select_grow(3))
		_t("big feather 4", func(): d.select_feather(4))
		_t("big hsv", func(): d.hsv_shift(0.05, 0, 0))
		d.dirty = false
	if f == 100:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_editor.png")
		for l in log_lines: print("STUDIO ", l)
		quit()
	return false
