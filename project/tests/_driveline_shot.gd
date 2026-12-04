extends SceneTree
## dev: build mode with the driveline selected, a roof wheel (not connected) and the popup
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var wt := ""
		var top := -INF
		var xs := []
		for p in main.parts:
			if Parts.def(String(p.t)).role == "wheel": wt = String(p.t)
			elif not Parts.is_wheel(String(p.t)):
				top = maxf(top, Parts.rig_rect(p).end.y); xs.append(Parts.rig_rect(p).get_center().x)
		var r: float = float(Parts.def(wt).wheel_r)
		var hub := Vector2((xs.min() + xs.max()) * 0.5, top + r * 0.8)
		main.welds.append({"t": wt, "x": hub.x / Parts.PG, "y": hub.y / Parts.PG, "a": 0.0, "flip": false, "layer": 1, "hp_left": Parts.def(wt).hp, "drive": false})
		main.vehicle_view.welds = main.welds
		main._key_event(KEY_B)
	if f == 60:
		for c in main.vehicle_view.get_children():
			if c is DrivelineTool:
				c._select(); c.connecting = true
	if f == 90:
		main.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
