extends SceneTree
## dev: the critic-review rework: modes, tool keys, brush keys, colour swap, nudge, Esc cancel, redo, edge clean-up,
## offset round trip, the unsaved-changes guard and the live preview -- on copies in --out
var s: Control
var f := 0
var out := ""
var tmp := ""
var fails := 0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	tmp = out.path_join("studio_tmp_rework")
	DirAccess.make_dir_recursive_absolute(tmp)
	for n in ["pp_cab_orange_truck.png", "pp_anchor.png"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://art/parts/" + n), tmp.path_join(n))
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)

func _ok(what: String, cond: bool) -> void:
	print("STUDIO %s %s" % ["ok  " if cond else "FAIL", what])
	if not cond: fails += 1

func _key(k: Key, shift := false, ctrl := false) -> void:
	for p in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; e.shift_pressed = shift; e.ctrl_pressed = ctrl
		root.push_input(e)

func _process(_d: float) -> bool:
	f += 1
	match f:
		5:
			s.file_dlg.use_native_dialog = false
			_ok("starts in Browse with the browser on the left", s.mode == 0 and s.left_browse.visible and not s.tool_strip.visible)
			s._open_path(tmp.path_join("pp_cab_orange_truck.png"))
		12:
			_ok("opening switches to Edit: tool strip and options bar", s.mode == 1 and s.tool_strip.visible and s.options_panel.visible and not s.left_browse.visible)
			_ok("Layers tab shown, Backdrop hidden off a stage", s._side.get_tab_title(s._side.current_tab) == "Layers")
			s.canvas.grab_focus()
			_key(KEY_B)
		14:
			_ok("B picks the brush", s.canvas.tool == "brush")
			s.canvas.brush_r = 10.0
			_key(KEY_BRACKETRIGHT)
		16:
			_ok("] grows the brush (%.1f)" % s.canvas.brush_r, s.canvas.brush_r > 10.0)
			s.canvas.col = Color(1, 0, 0, 1); s.canvas.col2 = Color(0, 0, 1, 1)
			_key(KEY_X)
		18:
			_ok("X swaps the colours", s.canvas.col.is_equal_approx(Color(0, 0, 1, 1)) and s.canvas.col2.is_equal_approx(Color(1, 0, 0, 1)))
			_key(KEY_W, true)
		20:
			_ok("Shift+W picks colour select", s.canvas.tool == "colorsel")
			s.doc.select_rect(Rect2i(100, 60, 80, 60))
			s.set_meta("before", s.doc.img.get_data())
			_key(KEY_RIGHT, true)
		22:
			_ok("Shift+Right lifts and nudges 10 px", s.doc.flt != null and is_equal_approx(s.doc.flt_pos.x, 150.0))
			_ok("the options bar shows the floating fields", s._xf_fields.has("x") and is_instance_valid(s._xf_fields.x))
			_key(KEY_ESCAPE)
		24:
			_ok("Esc cancels: nothing floating, pixels as before", s.doc.flt == null and s.doc.img.get_data() == s.get_meta("before"))
			s.doc.select_none(); s.doc.snapshot("Brush"); s.doc.stroke(Vector2(20, 20), Vector2(200, 20), 6, 1.0, Color(0, 1, 0))
			var after: PackedByteArray = s.doc.img.get_data()
			s.set_meta("after", after)
			_key(KEY_Z, false, true)
		26:
			_ok("Ctrl+Z undoes", s.doc.img.get_data() != s.get_meta("after"))
			_key(KEY_Z, true, true)
		28:
			_ok("Ctrl+Shift+Z redoes", s.doc.img.get_data() == s.get_meta("after"))
			# offset half and back: the same pixels
			var d0: PackedByteArray = s.doc.img.get_data()
			s.doc.offset_wrap(s.doc.w() / 2, 0); var mid: PackedByteArray = s.doc.img.get_data()
			s.doc.offset_wrap(s.doc.w() - s.doc.w() / 2, 0)
			_ok("offset by half moves pixels, twice is the original", mid != d0 and s.doc.img.get_data() == d0)
			# edge clean-up: alpha only fully on / off, and fewer drawn pixels after erode
			var im := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
			for y in 64:
				for x in 64:
					var r := Vector2(x, y).distance_to(Vector2(32, 32))
					im.set_pixel(x, y, Color(1, 1, 1, clampf(20.0 - r, 0.0, 1.0)) if r > 17.5 else Color(0.5, 0.2, 0.1, clampf(20.0 - r, 0.0, 1.0)))
			var dd := StudioDoc.blank(64, 64); dd.img = im
			var used0 := im.get_used_rect().size.x
			dd.clean_edges(0.5, 2, 1)
			var soft := 0; var white := 0
			var data := dd.img.get_data()
			for i in range(3, data.size(), 4):
				if data[i] != 0 and data[i] != 255: soft += 1
				if data[i] == 255 and data[i - 3] > 250 and data[i - 2] > 250: white += 1
			_ok("clean edges: no soft alpha (%d), halo recoloured (%d white left), eroded (%d -> %d)" % [soft, white, used0, dd.img.get_used_rect().size.x],
				soft == 0 and white == 0 and dd.img.get_used_rect().size.x < used0)
			_ok("unsaved shows in the title", s.doc_title.text.ends_with("•"))
		30:
			s.doc.select_rect(Rect2i(10, 10, 40, 40)); s.doc.lift()
			_ok("a lift marks the first drag as part of it", s.doc.lift_pending)
			s._set_tool("transform")
			var x0: float = s.doc.flt_pos.x
			var n0: int = s.doc.history().size()
			s._xf_fields.x.value = x0 + 25
			_ok("a floating field edit is its own undo step (%s)" % s.doc.history().back()[0], s.doc.history().size() == n0 + 1 and is_equal_approx(s.doc.flt_pos.x, x0 + 25))
			s.doc.undo()
			_ok("undo puts the field edit back", is_equal_approx(s.doc.flt_pos.x, x0) and s.doc.flt != null)
			s.doc.anchor()
			# opening another file with unsaved work asks first and changes nothing yet
			s._open_path(tmp.path_join("pp_anchor.png"))
		34:
			var dlg: ConfirmationDialog = null
			for c in s.get_children():
				if c is ConfirmationDialog and c.visible: dlg = c
			_ok("unsaved work: Save / Don't save / Cancel asked, same file still open", dlg != null and s.doc.path.ends_with("pp_cab_orange_truck.png"))
			if dlg: dlg.custom_action.emit("discard")
		38:
			_ok("Don't save opens the other file", s.doc.path.ends_with("pp_anchor.png") and not s._any_unsaved())
			s.show_preview(true)
		42:
			_ok("preview dock sits under the canvas in Edit", s.preview_dock.get_parent() == s.edit_split and s.preview.mode != "")
			var before = s.preview.single if s.preview.mode == "single" else s.preview.part.get("tex")
			s.doc.snapshot("Fill"); s.doc.fill(Color(0, 1, 0))
			s._preview_live()
			var now = s.preview.single if s.preview.mode == "single" else s.preview.part.get("tex")
			_ok("live preview follows the edit without saving", now != before)
			s._set_mode(0)
		46:
			_ok("Browse puts the preview under the thumbnails", s.preview_dock.get_parent() == s.browse_split and s.left_browse.visible)
			s.set_meta("tool", s.canvas.tool)
			_key(KEY_B)
		48:
			_ok("tool keys do nothing in Browse", s.canvas.tool == s.get_meta("tool"))
			root.get_viewport().get_texture().get_image().save_png(out + "/studio_rework.png")
			s.show_preview(false)
			s.doc.dirty = false
			print("STUDIO rework fails: ", fails)
			quit(1 if fails > 0 else 0)
	return false
