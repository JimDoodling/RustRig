extends SceneTree
## dev: the build window's Painted tab, big then small icons (painted bodies fit their tiles), then the panel
## dragged down to one row; and whether the world holds still in build mode. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var t0 := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_teleport(60.0)
	if f == 60:
		main._key_event(KEY_B)
		main.build_all = false
		main.build_cat = Parts.CATEGORIES.find("painted")
		main.build_panel.big = true
		main.build_panel.ph = 0.0
		var n := 0
		for t in Catalog.parts:   # stock the painted parts whose art overhangs (car bodies), to see them fit
			var st: Dictionary = Parts.def(t).get("stats", {})
			if st.has("art_rect") and n < 12 and (float(st.art_rect[2]) > Parts.def(t).w + 0.5 or float(st.art_rect[3]) > Parts.def(t).h + 0.5):
				main.econ.stock.append({"t": t, "stars": 1})
				n += 1
		main._bl_cache.clear()
		main.testing = false   # the freeze is off in tests: look at the real game's
		t0 = main.sim_time
	if f == 100:
		print("BUILDFIT frozen=%s sim_time moved=%.3f" % [main.is_frozen(), main.sim_time - t0])
		main.testing = true
		root.get_viewport().get_texture().get_image().save_png(out + "_big.png")
		main.build_panel.big = false
	if f == 130:
		root.get_viewport().get_texture().get_image().save_png(out + "_small.png")
		main.build_panel.ph = 1.0   # as short as it goes
	if f == 160:
		print("BUILDFIT min height=%.0f default=%.0f" % [main.build_panel.size.y, main.build_panel._default_h()])
		root.get_viewport().get_texture().get_image().save_png(out + "_short.png")
		main.build_cat = Parts.CATEGORIES.find("steering")
		main.build_panel.ph = 0.0
		print("BUILDFIT steering tab=%s free_place=%s" % [main.build_list(), main.free_place()])
	if f == 190:
		root.get_viewport().get_texture().get_image().save_png(out + "_steering.png")
		return true
	return false
