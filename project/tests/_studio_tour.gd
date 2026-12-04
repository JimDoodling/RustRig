extends SceneTree
## dev: screenshots of every Asset Studio view, for review
var s: Control
var f := 0
var out := ""
var shots := []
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
func _snap(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
func _process(_d: float) -> bool:
	f += 1
	match f:
		5: _pick("res://art/parts", "pp_cab_orange_truck.png"); s._show_side("Asset")
		40: _snap("01_browser_asset_tab")
		42: s._open_current()
		50: s._show_side("Layers"); s._set_tool("brush")
		55: _snap("02_editor_brush_tool_tab")
		56: s.doc.select_rect(Rect2i(40, 30, 150, 110)); s._set_tool("transform"); s.doc.lift(); s.doc.flt_rot = 0.3; s.doc.float_changed.emit()
		62: _snap("03_editor_transform_floating")
		63: s.doc.anchor(); s.doc.add_layer("Paint"); s._show_side("Layers")
		68: _snap("04_layers_tab")
		69: s._show_side("Layers")
		73: _snap("05_history_tab")
		74: s._show_side("Data")
		78: _snap("06_settings_tab")
		79: s.doc.dirty = false; _pick("res://art/backdrop", "ruincity_mid.png"); s._open_current()
		95: _snap("07_backdrop_stage")
		96: s.show_preview(true)
		110: _snap("08_preview_backdrop")
		111: s._set_mode(0); _pick("res://art/driver", "walk_2.png")
		125: _snap("09_preview_animation")
		126: s._set_mode(0); s.search.text = "cab"; s._fill_grid()
		150: _snap("10_browser_search")
		151:
			for e in s.canvas.stage: e.doc.dirty = false
			quit()
	return false
