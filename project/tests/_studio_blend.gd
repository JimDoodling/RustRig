extends SceneTree
## dev: Asset Studio blend modes and layer masks, and timing of the selection edge operations
var s: Control
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _t(name: String, fn: Callable) -> void:
	var t0 := Time.get_ticks_msec(); fn.call(); print("STUDIO %-24s %5d ms" % [name, Time.get_ticks_msec() - t0])
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		s.cur_dir = "res://art/parts"; s._fill_grid()
	if f == 20:
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "pp_cab_orange_truck.png":
				s.grid.select(i); s._on_grid_selected(i); break
		s._open_current()
	if f == 30:
		var d: StudioDoc = s.doc
		# a blue "light" layer screened over the cab, and a dark band multiplied, masked to a stripe
		d.add_layer("Glow")
		d.select_ellipse(Rect2i(60, 20, 200, 160)); d.select_feather(12); d.fill(Color(0.3, 0.6, 1.0, 1.0)); d.select_none()
		d.set_layer_prop(d.active, "blend", "screen")
		d.add_layer("Shade")
		d.fill(Color(0.4, 0.2, 0.1, 1.0))
		d.set_layer_prop(d.active, "blend", "multiply")
		d.select_rect(Rect2i(0, 150, 384, 40)); d.mask_from_selection(); d.select_none()
		print("STUDIO needs_cpu ", d.needs_cpu(), " layers ", d.layers.map(func(L): return "%s %s mask=%s" % [L.name, L.blend, L.lmask != null]))
		s._show_side("Layers")
	if f == 40:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_blend.png")
		var d: StudioDoc = s.doc
		print("STUDIO save ", d.save(out + "/blend_test.png"))
		var r := StudioDoc.open(out + "/blend_test.png")
		print("STUDIO reopened ", r.layers.map(func(L): return "%s %s mask=%s" % [L.name, L.blend, L.lmask != null]))
		d.flip(true); d.crop(Rect2i(10, 10, 300, 200)); d.mask_apply(); d.merge_down(); d.flatten()
		print("STUDIO after flip/crop/apply/merge/flatten: ", d.layers.size(), " layer ", d.w(), "x", d.h())
		d.dirty = false
		s.cur_dir = "res://art/backdrop"; s._fill_grid()
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "highway_mid.png":
				s.grid.select(i); s._on_grid_selected(i); s._open_current(); break
	if f == 50:
		var d: StudioDoc = s.doc
		_t("big wand", func(): d.select_color(Vector2i(10, 10), 0.1, true))
		_t("big grow 3", func(): d.select_grow(3))
		_t("big shrink 2", func(): d.select_grow(-2))
		_t("big border 3", func(): d.select_border(3))
		_t("big feather 4", func(): d.select_feather(4))
		d.select_rect(Rect2i(500, 200, 300, 200))
		_t("rect grow 6", func(): d.select_grow(6))
		_t("rect feather 8", func(): d.select_feather(8))
		d.dirty = false
		quit()
	return false
