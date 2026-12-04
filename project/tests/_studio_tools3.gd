extends SceneTree
## dev: Asset Studio shapes, smudge, dodge / burn, live mask preview, swatches, copy merged, saved selections (on a copy)
var s: Control
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out.path_join("studio_tmp3"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://art/parts/pp_cab_orange_truck.png"), out.path_join("studio_tmp3/cab.png"))
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		s.file_dlg.use_native_dialog = false
		s._open_path(out.path_join("studio_tmp3/cab.png"))
	if f == 12:
		var d: StudioDoc = s.doc
		var t0 := Time.get_ticks_msec()
		d.shape("rect", Vector2(10, 10), Vector2(120, 70), Color(0.9, 0.2, 0.1), 4, false)
		d.shape("ellipse", Vector2(150, 20), Vector2(230, 90), Color(0.2, 0.5, 0.9), 3, true)
		d.shape("line", Vector2(250, 30), Vector2(370, 120), Color(1, 0.8, 0.2), 6, false)
		d.snapshot("Smudge"); d.smudge_stroke(Vector2(60, 180), Vector2(160, 180), 14, 0.4, 0.8)
		d.snapshot("Burn"); d.tone_stroke(Vector2(200, 200), Vector2(330, 200), 16, 0.4, 0.8, true)
		d.snapshot("Dodge"); d.tone_stroke(Vector2(200, 150), Vector2(330, 150), 16, 0.4, 0.8, false)
		print("STUDIO tools ms ", Time.get_ticks_msec() - t0, " history ", d.history().map(func(h): return h[0]))
		# live mask preview: a mask brush stroke should change the canvas composite at once
		d.edit_mask = true
		d.snapshot("Mask eraser"); d.stroke(Vector2(40, 230), Vector2(340, 230), 12, 0.6, Color.WHITE, true)
		d.edit_mask = false
		var c: StudioCanvas = s.canvas
		print("STUDIO live preview alpha at stroke ", c._comp_img.get_pixel(190, 230).a if c._comp_img != null else -1.0)
		# saved selection and copy merged
		d.select_rect(Rect2i(0, 0, 100, 100)); d.store_selection(1); d.select_none(); d.load_selection(1)
		print("STUDIO selection back ", d.sel_bounds())
		var cm := d.copy_merged()
		print("STUDIO copy merged ", cm.get_size())
		d.select_none()
		s._set_tool("shape")
		s._remember_color(Color(0.1, 0.9, 0.4))
		s._build_opts()
	if f == 20:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_tools3.png")
		s.doc.dirty = false
		quit()
	return false
