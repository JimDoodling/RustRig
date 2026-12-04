extends SceneTree
## dev: what a new game starts with (Parts.new_game_rig, a random preset car), driven a moment. -- --out=<png>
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
		for k in 4:
			var r: Array = Parts.new_game_rig()
			print("START pick ", r.filter(func(p): return Parts.def(p.t).role == "cockpit").map(func(p): return p.t), " connected ", Parts.connected_ok(r))
		main.parts = Parts.new_game_rig()
		main._rebuild()
	if f == 60:
		var ev := InputEventKey.new()
		ev.keycode = KEY_D
		ev.physical_keycode = KEY_D
		ev.pressed = true
		Input.parse_input_event(ev)
	if f == 200:
		print("START moved to x %.1f" % main.sim.vehicle_state().pos.x)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				root.get_viewport().get_texture().get_image().save_png(a.substr(6))
		quit()
	return false
