extends SceneTree
## dev: drive at far distances (20, 100, 500, 2000 km): does the land generate and does the rig drive smoothly there?
var main: Node
var f := 0
var spots := [2000.0, 1000000.0, 2000000.0]
var at := -1
var t0 := 0
var x0 := 0.0
var jit := 0.0
var last_a := 0.0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
	if f >= 30 and (at < 0 or f - t0 > 400):
		if at >= 0:
			var st: Dictionary = main.sim.vehicle_state()
			print("FAR %d km: drove %.1f m in 6.2 s, angle jitter %.4f rad/frame, ground %s at %.2f m" % [int(spots[at] / 1000.0), st.pos.x - x0, jit / 340.0, main.sim.ground_material(Vector2(st.pos.x, main.sim.surface_height(st.pos.x) - 0.2)), main.sim.surface_height(st.pos.x)])
			Input.action_release("ui_right")
		at += 1
		if at >= spots.size():
			quit()
			return false
		main.dev_teleport(spots[at])
		t0 = f
		jit = 0.0
	if at >= 0 and f - t0 == 60:
		x0 = main.sim.vehicle_state().pos.x
		var e := InputEventKey.new(); e.keycode = main.keys.key_for(KEY_D); e.physical_keycode = e.keycode; e.pressed = true
		Input.parse_input_event(e)
	if at >= 0 and f - t0 > 60:
		var a: float = main.sim.vehicle_state().angle
		jit += absf(a - last_a)
		last_a = a
	return false
