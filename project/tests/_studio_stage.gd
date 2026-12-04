extends SceneTree
## dev: the Asset Studio backdrop stage: open pinewood, hide / show layers, switch the edited layer, place a layer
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
		s.cur_dir = "res://art/backdrop"; s._fill_grid()
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "ruincity_mid.png":
				s.grid.select(i); s._on_grid_selected(i); break
		s._open_current()
	if f == 20:
		var c: StudioCanvas = s.canvas
		print("STAGE in_stage=", c.in_stage(), " layers ", c.stage.map(func(e): return "%s %dx%d foot %.2f h %.2f" % [e.name, e.doc.w(), e.doc.h(), e.place.foot, e.place.height]), " editing ", c.stage[c.stage_active].name)
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_stage.png")
		# a mapping check: the active layer's pixel (0, h) (its bottom-left) lands on its foot line on the stage
		var e: Dictionary = c.stage[c.stage_active]
		var foot_stage: Vector2 = c.place_xf(e) * Vector2(0, e.doc.h())
		print("STAGE foot line y ", foot_stage.y, " expected ", float(e.place.foot) * SkyView.STAGE.y)
		var sp := c.to_scr(Vector2(100, 50)); var back := c.to_img(sp)
		print("STAGE screen round trip ", back)
		# hide far, edit near, paint on it
		c.stage[0].visible = false
		s._bd_edit(c.stage.size() - 1)
		print("STAGE now editing ", c.stage[c.stage_active].name, " doc ", s.doc.path.get_file())
		s.doc.snapshot("Brush"); s.doc.stroke(Vector2(200, 300), Vector2(900, 300), 20, 0.6, Color(1, 0.2, 0.2))
		s._show_side("Backdrop")
	if f == 30:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_stage_edit.png")
		for e in s.canvas.stage: e.doc.dirty = false
		quit()
	return false
