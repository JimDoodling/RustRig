extends SceneTree
## screenshot of the build menu on its Painted tab with a rig of painted library parts (dev: research unlocked, free build)
##   godot --path project --resolution 1600x900 -s tests/_painted_shot.gd -- --rig=<json> --out=<png>
var main: Node
var f := 0
var out := ""
var rig := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--rig="):
			rig = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		for id in Catalog.nodes:
			main.research.done[id] = true
		main.dev_free_build = true
		if rig != "":
			var j = JSON.parse_string(FileAccess.get_file_as_string(rig))
			var rows: Array = j.parts.duplicate()
			rows.sort_custom(func(a, b): return float(a.z) < float(b.z))
			var ps := []
			for a in rows:
				ps.append({"t": a.id, "x": int(a.x), "y": int(a.y), "rot": 0, "hp_left": Parts.def(a.id).hp})
			main.parts = ps
			var st: Dictionary = main.sim.vehicle_state()
			main.sim.build_vehicle(main._sim_parts(), st.pos + Vector2(0, 2.0), 0.0)
	if f == 140:
		main._key_event(KEY_B)
		main.build_cat = Parts.CATEGORIES.find("painted")
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--group="):
				main.painted_group = a.substr(8)
		main.build_sel = main.build_list().find("pp_cab_apc_front")
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out)
		print("PAINTED shot ", out, " mode ", main.mode, " list ", main.build_list().size())
		quit()
	return false
