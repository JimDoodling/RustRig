extends SceneTree
## on foot by the rig: you walk straight past it (its sides don't stop you), E boards from beside any part, and its
## deck holds you when you come down onto it from above.
## Run: godot --headless --path project --script res://tests/boardcheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0
func _check(ok: bool, what: String) -> void:
	print(("BOARDCHECK PASS  " if ok else "BOARDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
	if f == 60:
		main._toggle_foot()
		var st: Dictionary = main.sim.vehicle_state()
		x0 = float(st.pos.x) - 6.0
		main.sim.spawn_player(Vector2(x0, main.sim.surface_height(x0) + 0.9), true)
		_key(KEY_D, true)
	if f == 300:
		_key(KEY_D, false)
		var st2: Dictionary = main.sim.vehicle_state()
		var ps: Dictionary = main.sim.player_state()
		_check(float(ps.pos.x) > float(st2.pos.x) + 2.0, "you walk straight past the rig (from %.1f to %.1f, the rig at %.1f)" % [x0, ps.pos.x, st2.pos.x])
		# back beside it, at ground level: E boards
		var bx: float = float(st2.pos.x) + 2.6
		main.sim.spawn_player(Vector2(bx, main.sim.surface_height(bx) + 0.9), true)
	if f == 330:
		_check(main.near_rig(Vector2(main.sim.player_state().pos), 1.6), "standing beside it counts as at the rig")
		main._toggle_foot()
		_check(main.mode == "drive", "E boards from beside it (mode %s)" % main.mode)
		main._toggle_foot()
		var st3: Dictionary = main.sim.vehicle_state()
		main.sim.spawn_player(Vector2(float(st3.pos.x) - 0.5, float(st3.pos.y) + 3.0), false)
	if f == 420:
		var ps2: Dictionary = main.sim.player_state()
		var st4: Dictionary = main.sim.vehicle_state()
		_check(float(ps2.pos.y) > float(st4.pos.y) - 0.2, "dropped onto it from above, you stand on the deck (you %.1f, rig %.1f)" % [ps2.pos.y, st4.pos.y])
		print("BOARDCHECK OK" if fails.is_empty() else "BOARDCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
