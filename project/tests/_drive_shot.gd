extends SceneTree
## dev: the driver in his seat, then on foot running left (does the figure flip, full width?). -- --out=<prefix>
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
		main.zoom = 2.2
	if f == 80:
		print("DRIVESHOT pose ", main.vehicle_view.driver_pose, " seat ", main.vehicle_view.driver_seat)
		root.get_viewport().get_texture().get_image().save_png(out + "_seated.png")
		main._toggle_foot()
	if f == 100:
		var e := InputEventKey.new()
		e.keycode = KEY_A
		e.physical_keycode = KEY_A
		e.pressed = true
		Input.parse_input_event(e)
	if f == 160:
		var fr = main.vehicle_view._front
		print("DRIVESHOT turn %.2f facing %.1f" % [fr._turn, main.vehicle_view._facing])
		root.get_viewport().get_texture().get_image().save_png(out + "_left.png")
		quit()
	return false
