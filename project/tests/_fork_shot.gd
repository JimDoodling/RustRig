extends SceneTree
## dev: the junction card coming up to the first fork, and the road log after taking the highway. -- --out=<prefix>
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
		main.forks_in_test = true
		main.dev_teleport(RoadMap.fork_x(0) - 400.0)
	if f == 80:
		root.get_viewport().get_texture().get_image().save_png(out + "_card.png")
		main.road_map.take_fork(0, "highway")
		main.road_map.chart(main.ref_pos.x, 3.0)
	if f == 100:
		main.road_map.open()
		main.road_map.view_w = 4000.0
		main.road_map.view_x = RoadMap.fork_x(0) + 800.0
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_log.png")
		main.road_map.close()
		main.dev_teleport(RoadMap.fork_x(0) + 600.0)
	if f == 170:
		root.get_viewport().get_texture().get_image().save_png(out + "_highway.png")
		quit()
	return false
