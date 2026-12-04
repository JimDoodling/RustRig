extends SceneTree
## building in a pit: with the rig at the bottom of a deep hole, build mode jacks it up off the hole's floor (not up
## over the hole's rim), and leaving build mode sets it down there without a fall that breaks it.
## Run: godot --headless --path project --script res://tests/pitbuildcheck.gd
var main: Node
var f := 0
var fails := []
var floor_y := 0.0
var rim := 0.0
var hp0 := 0.0
func _check(ok: bool, what: String) -> void:
	print(("PITBUILDCHECK PASS  " if ok else "PITBUILDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _hp() -> float:
	var s := 0.0
	for p in main.parts:
		s += float(p.get("hp_left", 0.0))
	return s
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(300.0)
	if f == 40:
		var x: float = main.sim.vehicle_state().pos.x
		rim = main.sim.surface_height(x)
		# a hole 7 m deep with an overhanging lip, the rig down at its bottom
		for k in 16:
			main.sim.dig(Vector2(x, rim - 1.0 - float(k) * 0.45), 3.2, 99.0, 9.0)
		main.sim.dig(Vector2(x - 3.4, rim - 0.4), 0.0, 0.0, 0.0)
	if f == 60:
		var x2: float = main.sim.vehicle_state().pos.x
		main.sim.build_vehicle(main._sim_parts(), Vector2(x2, rim - 6.0), 0.0)
	if f == 200:
		var st: Dictionary = main.sim.vehicle_state()
		floor_y = float(st.pos.y)
		print("PITBUILDCHECK rig at y %.1f, rim %.1f, top surface %.1f" % [floor_y, rim, main.sim.surface_height(st.pos.x)])
		hp0 = _hp()
		main._key_event(KEY_B)
	if f == 230:
		var st2: Dictionary = main.sim.vehicle_state()
		_check(main.mode == "build", "build mode")
		_check(float(st2.pos.y) < floor_y + 2.5, "jacked up off the hole's floor, not up over its rim (%.1f, floor %.1f, rim %.1f)" % [st2.pos.y, floor_y, rim])
		main._key_event(KEY_B)
	if f == 330:
		var st3: Dictionary = main.sim.vehicle_state()
		_check(absf(float(st3.pos.y) - floor_y) < 1.0, "set back down at the bottom (%.1f)" % st3.pos.y)
		_check(_hp() >= hp0 - 1.0, "without a fall that breaks it (%.0f -> %.0f hp)" % [hp0, _hp()])
		print("PITBUILDCHECK OK" if fails.is_empty() else "PITBUILDCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
