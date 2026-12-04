extends SceneTree
## dev: the build window's All view, small icons then big icons, then a search. -- --out=<prefix>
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
	if f == 60:
		main._key_event(KEY_B)
	if f == 80:
		main.build_panel.big = false
		main.build_panel.ph = 0.0
		var n_all: int = main.build_list().size()
		var tot := 0
		var seen := {}
		for c in Parts.CATEGORIES:
			main.build_cat = Parts.CATEGORIES.find(c)
			for t in main.build_list():
				seen[t] = true
		main.build_all = true
		print("BUILDALL all=%d union_of_tabs=%d" % [n_all, seen.size()])
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_small.png")
		main.build_panel.big = true
		main.build_panel.ph = 0.0
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_big.png")
		main.build_panel.big = false
		main.build_panel.search.text = "wheel"
		main.build_panel.search.text_changed.emit("wheel")
	if f == 170:
		print("BUILDALL search wheel=%d first=%s" % [main.build_list().size(), main.build_list().slice(0, 4)])
		main.build_panel.search.text = ""
		main.build_panel.search.text_changed.emit("")
		main.build_ready = true
		print("BUILDALL ready=%d %s" % [main.build_list().size(), main.build_list().slice(0, 6)])
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out + "_ready.png")
		main.build_ready = false
		quit()
	return false
