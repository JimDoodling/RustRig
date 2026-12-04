extends SceneTree
## dev: the foreground at a few spots in the forest (finds one with a silhouette tree in view). -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var shots := 0
var x0 := 0.0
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
		x0 = main.dev_find_biome("forest")
		main.dev_teleport(x0)
	if f > 100 and f % 40 == 0 and shots < 3:
		root.get_viewport().get_texture().get_image().save_png("%s_fg%d.png" % [out, shots])
		shots += 1
		main.dev_teleport(x0 + shots * 23.0)
	if shots >= 3:
		quit()
	return false
