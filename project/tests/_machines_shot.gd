extends SceneTree
## dev: the Machines window (K) with a workbench and a smelter. -- --out=<png>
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
		for t in ["workbench_mk1", "smelter_mk1", "crusher_mk1"]:
			if Catalog.parts.has(t):
				main.camp.parts.append({"t": t, "x": 0, "y": 0, "rot": 0, "hp_left": Parts.def(t).hp, "sid": 0})
		main.camp.parts[0]["recipe"] = main.production.recipes_for(String(Parts.def(main.camp.parts[0].t).stats.get("machine_class", "")))[0].id
		main.camp.parts[0]["prog"] = 1.5
		main.prod_open = true
	if f == 60:
		print("MACHINES n=%d visible=%s" % [main.all_machines().size(), main.machine_win.visible])
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
