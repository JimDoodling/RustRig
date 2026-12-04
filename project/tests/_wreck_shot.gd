extends SceneTree
## dev: the rig shot to pieces, the driver thrown clear beside the wreck pile. -- --out=<prefix>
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
		main.dev_teleport(300.0)
	if f == 60:
		for round in 12:
			for i in range(main.parts.size() - 1, -1, -1):
				if i < main.parts.size() and Parts.def(main.parts[i].t).role != "struct":
					main.damage_part(i, 500.0)
		main.zoom = 2.0
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_wreck.png")
		quit()
	return false
