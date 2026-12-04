extends SceneTree
## dev: the Asset Studio's layers and history: build a few layers, jump through history, save layered and reopen
var s: Control
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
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
		d.select_rect(Rect2i(40, 30, 150, 110))
		d.layer_from_selection()                         # layer 2: a copy of the cab's window area
		d.hsv_shift(0.5, 0.3, 0.0)                       # recolour it
		d.set_layer_prop(d.active, "opacity", 0.7)
		d.add_layer("Paint")                             # layer 3: brush strokes
		d.select_none()
		d.snapshot("Brush"); d.stroke(Vector2(20, 200), Vector2(360, 60), 10, 0.7, Color(0.1, 0.8, 0.3))
		d.add_layer("Hidden")
		d.fill(Color(1, 0, 1, 1))
		d.set_layer_prop(d.active, "visible", false)
		print("STUDIO layers ", d.layers.map(func(L): return "%s v=%s o=%.1f" % [L.name, L.visible, L.opacity]))
		print("STUDIO history ", d.history().map(func(h): return h[0]))
		s._show_side("Layers")
	if f == 36:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_layers.png")
		var d: StudioDoc = s.doc
		d.history_jump(3)
		print("STUDIO after jump to 3: layers=", d.layers.size(), " pos=", d.history_pos(), " of ", d.history().size())
		s._show_side("Layers")
	if f == 40:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_history.png")
		var d: StudioDoc = s.doc
		d.history_jump(d.history().size() - 1)
		print("STUDIO back to the end: layers=", d.layers.size())
		print("STUDIO save ", d.save(out + "/layered_test.png"), " layers dir: ", FileAccess.file_exists(out + "/layered_test.layers/layers.json"))
		var r := StudioDoc.open(out + "/layered_test.png")
		print("STUDIO reopened layers=", r.layers.size(), " names=", r.layers.map(func(L): return L.name), " visible=", r.layers.map(func(L): return L.visible))
		d.merge_down(); d.flatten()
		print("STUDIO flattened layers=", d.layers.size())
		d.dirty = false
		quit()
	return false
