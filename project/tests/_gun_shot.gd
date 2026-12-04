extends SceneTree
## dev: the rig's gun under player control (mouse aim, LMB), with its arc preview and rounds in flight. -- --out=<prefix>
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
		main.combat.set_process(true)
		main.testing = false
		main.zoom = 1.6
	if f == 60:
		var st: Dictionary = main.sim.vehicle_state()
		var tgt: Vector2 = Vector2(st.pos) + Vector2(14.0, 4.0)
		Input.warp_mouse(main.world_to_screen(tgt))
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = main.world_to_screen(tgt)
		Input.parse_input_event(e)
	if f == 75:
		root.get_viewport().get_texture().get_image().save_png(out + "_gun.png")
		print("GUN bullets ", main.combat.bullets.size(), " preview ", main.combat.gun_preview.size())
		quit()
	return false
