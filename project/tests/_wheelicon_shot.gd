extends SceneTree
## dev: the build window searched for wheels (big icons) beside a rig on painted wheels, so the icons can be
## compared with the wheels on the road. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var swap := false
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a == "--painted":
			swap = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
	if f == 40 and swap:
		# swap the rig's wheels for painted ones
		for p in main.parts:
			if Parts.def(String(p.t)).role == "wheel":
				var r: float = Parts.def(String(p.t)).wheel_r
				p.t = "pp_wheel_offroad" if r >= 0.7 else "pp_wheel_knobby"
		main._rebuild()
	if f == 60:
		# every wheel known, so the menu lists them all
		Catalog.ensure()
		for t in Catalog.parts:
			if Parts.def(t).has("wheel_r"):
				main.research.known[t] = true
	if f == 70:
		main._key_event(KEY_B)
	if f == 90:
		main.build_panel.big = true
		main.build_panel.ph = 0.0
		main.build_all = true
		if true:
			main.build_panel.search.text = "wheel"
			main.build_panel.search.text_changed.emit("wheel")
	if f == 130:
		root.get_viewport().get_texture().get_image().save_png(out + "_build.png")
		main._key_event(KEY_B)
	if f == 160:
		root.get_viewport().get_texture().get_image().save_png(out + "_rig.png")
		main.items_win.open()
		main.items_win.visible = true
	if f == 190:
		root.get_viewport().get_texture().get_image().save_png(out + "_items.png")
		quit()
	return false
