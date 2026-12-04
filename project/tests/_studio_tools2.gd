extends SceneTree
## dev: Asset Studio gradient, clone, mask painting, batch, sprite-sheet pack and slice -- on copies in --out
var s: Control
var f := 0
var out := ""
var tmp := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	tmp = out.path_join("studio_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	for n in ["pp_cab_orange_truck.png", "pp_anchor.png", "pp_antenna.png", "pp_alternator.png"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://art/parts/" + n), tmp.path_join(n))
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _last_dialog() -> ConfirmationDialog:
	for i in range(s.get_child_count() - 1, -1, -1):
		if s.get_child(i) is ConfirmationDialog: return s.get_child(i)
	return null
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		s.file_dlg.use_native_dialog = false        # the in-engine dialog: a native one would wait for a person
		s._open_path(tmp.path_join("pp_cab_orange_truck.png"))
	if f == 15:
		var d: StudioDoc = s.doc
		d.add_layer("Sky")
		d.gradient(Vector2(0, 0), Vector2(0, 256), Color(0.2, 0.4, 0.9, 1), Color(1, 0.8, 0.4, 0.0), false)
		d.move_layer(-1)                                  # behind the cab
		d.set_active(1)
		d.clone_begin(); d.snapshot("Clone")
		d.clone_stroke(Vector2(300, 200), Vector2(360, 200), Vector2(-200, 0), 14, 0.6, 1.0)
		d.edit_mask = true
		d.snapshot("Mask eraser"); d.stroke(Vector2(30, 60), Vector2(160, 60), 16, 0.5, Color(1, 1, 1, 1), true)
		d.edit_mask = false
		print("STUDIO layers ", d.layers.map(func(L): return "%s mask=%s" % [L.name, L.lmask != null]), " history ", d.history().map(func(h): return h[0]))
		s._show_side("Layers")
	if f == 22:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_tools2.png")
		print("STUDIO tiles ", s.doc.tiles(3, 2).size())
		s.doc.dirty = false
		# batch: show the copies in the browser, select them all, outline them
		for n in ["pp_anchor.png", "pp_antenna.png", "pp_alternator.png"]:
			s.idx.files.append({"path": tmp.path_join(n), "abs": tmp.path_join(n), "name": n, "dir": tmp, "ext": "png", "kind": "image"})
		s.cur_dir = tmp; s._fill_grid()
		for i in s.grid.item_count: s.grid.select(i, false)
		print("STUDIO selected ", s._selected_images().size())
		s._batch("Outline", [["Width px", 2, 1, 30]], func(d, v): d.outline(int(v[0]), Color.BLACK))
		_last_dialog().confirmed.emit()
	if f == 40:
		print("STUDIO backups ", FileAccess.file_exists(tmp.path_join("pp_anchor.bak.png")), " ", FileAccess.file_exists(tmp.path_join("pp_antenna.bak.png")))
		s._pack_sheet()
		var dlg := _last_dialog(); dlg.confirmed.emit()
	if f == 44:
		s.file_dlg.hide()
		s._file_cb.call(tmp.path_join("sheet.png"))
		var j = JSON.parse_string(FileAccess.get_file_as_string(tmp.path_join("sheet.json")))
		print("STUDIO sheet ", Image.load_from_file(tmp.path_join("sheet.png")).get_size(), " frames ", j.frames.size())
		s.doc.path = tmp.path_join("pp_cab_orange_truck.png")
		s._slice_tiles()
		_last_dialog().confirmed.emit()
		var n := 0
		for fn in DirAccess.get_files_at(tmp):
			if fn.begins_with("pp_cab_orange_truck_r"): n += 1
		print("STUDIO slices ", n)
		s.doc.dirty = false
		quit()
	return false
