extends SceneTree
## steering instead of cabs: the new rig comes with a steering wheel and drives (D held); with the steering taken off
## it won't move under the player's keys; the seat (the old cab) comes off and the rig still holds together; a rig
## with no cab at all is a valid rig; an old save with no steering gets one welded on where its seat is.
## Run: godot --headless --path project --script res://tests/steercheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0
var moved_with := 0.0
func _check(ok: bool, what: String) -> void:
	print(("STEERCHECK PASS  " if ok else "STEERCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_D
	e.physical_keycode = KEY_D
	e.pressed = down
	Input.parse_input_event(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		_check(main.has_steering(), "the rig starts with steering (%s)" % str(main.welds.map(func(w): return w.t)))
	if f == 50:
		x0 = main.sim.vehicle_state().pos.x
		_key(true)
	if f == 140:
		_key(false)
		moved_with = main.sim.vehicle_state().pos.x - x0
		_check(moved_with > 1.0, "with steering, D drives the rig (%.1f m)" % moved_with)
		main.welds = main.welds.filter(func(w): return not Parts.is_controls(String(w.t)))
		main.vehicle_view.welds = main.welds
		_check(not main.has_steering(), "the steering wheel comes off")
	if f == 320:   # (after the first run has rolled to a stop)
		x0 = main.sim.vehicle_state().pos.x
		_key(true)
	if f == 410:
		_key(false)
		var m: float = absf(main.sim.vehicle_state().pos.x - x0)
		_check(m < 0.5, "without steering, D doesn't drive it (%.2f m)" % m)
		var seat := -1
		for k in main.parts.size():
			if Parts.def(main.parts[k].t).role == "cockpit":
				seat = k
		var rest: Array = main.parts.duplicate()
		rest.remove_at(seat)
		_check(Parts.connected_ok(rest), "the seat (the old cab) comes off and the rig still holds together")
		_check(Parts.prune(rest).size() == rest.size(), "nothing falls off a rig with no cab")
		main.parts = rest
		main.welds = []
		_check(main.ensure_steering() and main.has_steering(), "a rig with no steering (an old save) gets a wheel welded on")
		print("STEERCHECK OK" if fails.is_empty() else "STEERCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
