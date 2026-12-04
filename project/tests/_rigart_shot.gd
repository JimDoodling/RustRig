extends SceneTree
## dev: a close shot of a painted rig standing still (checks the part art sits right on the rig)
##   godot --path project --resolution 1600x900 -s tests/_rigart_shot.gd -- --rig=library_test --out=<png> [--zoom=2.6]
var main: Node
var f := 0
var out := ""
var rig_arg := "library_test"
var zoom := 2.6
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--rig="): rig_arg = a.substr(6)
		elif a.begins_with("--zoom="): zoom = float(a.substr(7))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var path := rig_arg if "/" in rig_arg else "res://art/rig/%s.json" % rig_arg
		var j = JSON.parse_string(FileAccess.get_file_as_string(path))
		var rows: Array = (j.parts if j is Dictionary else j).duplicate()
		if not rows.is_empty() and rows[0].has("z"):
			rows.sort_custom(func(a, b): return float(a.z) < float(b.z))
		var rig := []
		for a in rows:
			var t: String = a.get("id", a.get("t", ""))
			rig.append({"t": t, "x": int(a.x), "y": int(a.y), "rot": int(a.get("rot", 0)), "hp_left": Parts.def(t).hp})
		main.parts = rig
		main.dev_teleport(300.0)
		main.zoom = zoom
	if f == 150:
		root.get_viewport().get_texture().get_image().save_png(out)
		return true
	return false
