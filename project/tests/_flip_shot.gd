extends SceneTree
## dev: the starter with its engine flipped (exhaust and flywheel mirrored). -- --out=<prefix>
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
		main.zoom = 3.0
	if f == 60:
		root.get_viewport().get_texture().get_image().save_png(out + "_plain.png")
		for p in main.parts:
			if Parts.def(p.t).role == "engine" or p.t.begins_with("crate"):
				p["flip"] = true
		main._rebuild()
	if f == 100:
		root.get_viewport().get_texture().get_image().save_png(out + "_flipped.png")
		quit()
	return false
