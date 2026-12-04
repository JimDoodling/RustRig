extends SceneTree
## dev: every painted skin look on a jacked-up showcase rig. godot --path project --resolution 1920x1080 -s tests/_skin_shot.gd -- --rows=<json> --out=<png>
var main: Node
var f := 0
var out := ""
var rows := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--rows="):
			rows = a.substr(7)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var ps: Array = JSON.parse_string(FileAccess.get_file_as_string(rows))
		var frame := []
		for k in 4:
			frame.append({"t": "chassis_12x2_steel", "x": -24 + k * 12, "y": 0, "rot": 0})
		main.parts = frame + ps
		main.dev_free_build = true
		main._rebuild()
		main.set("mode", "build")
		main._rebuild()
	if f == 60:
		main.zoom = 0.55
	if f == 120:
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
