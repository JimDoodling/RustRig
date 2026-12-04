extends SceneTree
## dev: the dark land behind the frontier, and the gear panel. -- --out=<prefix>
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
		main.road_log.counts["max_x"] = 1300.0
		main.dev_teleport(800.0)
	if f == 120:
		root.get_viewport().get_texture().get_image().save_png(out + "_frontier.png")
		print("FRONT danger here %.2f" % main.frontier.danger(main.sim.vehicle_state().pos.x))
		quit()
	return false
