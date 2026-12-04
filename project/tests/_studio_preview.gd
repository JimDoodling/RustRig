extends SceneTree
## dev: the Asset Studio preview tab (animation, backdrop parallax, part on cells), used-by, and the new filters
var s: Control
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _pick(dir: String, name: String) -> void:
	s.cur_dir = dir; s._fill_grid()
	for i in s.grid.item_count:
		var it: Dictionary = s.grid.get_item_metadata(i)
		if it.name == name:
			s.grid.select(i); s._on_grid_selected(i); return
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		_pick("res://art/driver", "run_3.png")
		s.show_preview(true)
		print("STUDIO driver preview ", s.preview.mode, " frames ", s.preview.frames.size())
		print("STUDIO used by run_3: ", s.idx.usages(s.cur).size(), " first ", s.idx.usages(s.cur).slice(0, 2).map(func(u): return "%s:%d" % [u.file, u.line]))
	if f == 25:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_prev_anim.png")
		_pick("res://art/backdrop", "pinewood_far.png")
		print("STUDIO backdrop preview ", s.preview.mode, " layers ", s.preview.layers.keys())
		print("STUDIO used by highway_mid: ", s.idx.usages(s.cur).slice(0, 3).map(func(u): return "%s:%d %s" % [u.file, u.line, u.how]))
	if f == 45:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_prev_backdrop.png")
		_pick("res://art/parts", "pp_cab_orange_truck.png")
		print("STUDIO part preview ", s.preview.mode)
		s._show_side("Asset")
	if f == 50:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_prev_part.png")
		var d := StudioDoc.open(ProjectSettings.globalize_path("res://art/parts/pp_cab_orange_truck.png"))
		var t0 := Time.get_ticks_msec()
		d.sharpen(1, 0.6); d.add_noise(0.05, true); d.pixelate(4); d.posterize(6)
		print("STUDIO filters ms ", Time.get_ticks_msec() - t0, " history ", d.history().map(func(h): return h[0]))
		quit()
	return false
