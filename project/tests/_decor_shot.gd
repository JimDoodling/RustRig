extends SceneTree
## dev: the build menu's Weld and Decor tabs (how many tiles each holds), with a few decor pieces welded on the rig.
## -- --out=<prefix>
var main: Node
var f := 0
var out := ""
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
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		main.dev_free_build = true
	if f == 60:
		for w in [["pp_bits_1_0", -3.4, 1.6], ["pp_bits_1_14", -2.6, 1.7], ["pp_bits_2_47", -1.0, 2.6], ["pp_bits_1_63", 3.6, 1.4], ["pp_chair_crate_blue", -0.4, 1.4]]:
			if Catalog.parts.has(w[0]):
				main.welds.append({"t": w[0], "x": w[1], "y": w[2], "a": 0.0, "flip": false, "layer": 1, "hp_left": 10.0})
		main.vehicle_view.welds = main.welds
		main._key_event(KEY_B)
	if f == 90:
		for cat in ["weld", "decor", "structural", "painted"]:
			main.build_cat = Parts.CATEGORIES.find(cat)
			print("DECOR tab %-10s %d parts" % [cat, main.build_list().size()])
		main.build_cat = Parts.CATEGORIES.find("decor")
		main.build_sel = 0
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_decor.png")
		quit()
	return false
