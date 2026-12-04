extends SceneTree
## dev: screenshots of story landmarks. godot --path project --resolution 1600x900 -s tests/_story_shot.gd -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var shots := [2, 4]
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	var k := (f - 20) / 120
	var ph := (f - 20) % 120
	if f >= 20 and k < shots.size():
		if ph == 0:
			main.esc_menu.visible = false
			get_root().get_tree().paused = false
			main.combat.set_process(false)
			main.dev_teleport(Story.site_x(shots[k]) - 14.0)
		if ph == 40:
			root.get_viewport().get_texture().get_image().save_png("%s_story%d.png" % [out, shots[k]])
	elif f >= 20:
		quit()
	return false
