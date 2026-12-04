extends SceneTree
## dev: the strip with the map's memory, and the road log (Tab), after a drive and a chart. -- --out=<prefix>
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
	var rm: RoadMap = main.road_map
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
	# hop east in steps so the memory fills in, like a drive
	if f >= 30 and f < 30 + 24 and f % 2 == 0:
		main.dev_teleport(float(f - 30) * 250.0 + 200.0)
	if f == 60:
		main.dev_teleport(2600.0)
	if f == 70:
		rm.chart(main.ref_pos.x)
		rm.add_pin(2950.0)
		rm.pins[0].note = "Stash under the ridge"
		rm.add_pin(4300.0)
		main.econ.cargo["diesel"] = 14
		rm.per_km = 4.5
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_strip.png")
		rm.open()
	if f == 100:
		root.get_viewport().get_texture().get_image().save_png(out + "_log.png")
		rm.view_w = 1500.0
		rm.view_x = 2700.0
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_log_zoom.png")
		quit()
	return false
