extends SceneTree
## dev: the Drive tuning window (F11) open while driving. -- --out=<prefix>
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
		main.drive_tuner.toggle()
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)
	if f == 60:
		main.drive_tuner.set_value("drv_up", 0.9, null)
		print("TUNER drv_up now %.2f" % float(main.sim.get_tuning().drv_up))
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out + "_tuner.png")
		quit()
	return false
