extends SceneTree
## hiding: on foot by a wreck, X hides you; raiders nearby hold fire, then lose you and drive off; their shots
## miss you while hidden; away from any cover you can't hide; moving breaks cover.
## Run: godot --headless --path project --script res://tests/hidecheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("HIDECHECK PASS  " if ok else "HIDECHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_teleport(700.0)
	if f == 50:
		main._toggle_foot()
	if f == 80:
		var ps: Dictionary = main.sim.player_state()
		main.wrecks.list = main.wrecks.list.filter(func(w): return absf(float(w.x) - ps.pos.x) > 6.0)
		var c: float = main.cover_near(ps.pos.x)
		if not is_nan(c):
			print("HIDECHECK (scatter cover here at %.1f, testing a bare spot is skipped)" % c)
		else:
			main.toggle_hide()
			_check(not main.hiding, "with no cover near, you can't hide")
		main.wrecks.list.append({"x": float(ps.pos.x) + 1.0, "y": null, "kind": "lost", "parts": [], "mats": {"scrap_metal": 4}})
		main.toggle_hide()
		_check(main.hiding, "beside a wreck, X hides you")
		_check(not main.player_hit_test(ps.pos), "hidden, a round at you misses")
		for i in 3:
			var q: Dictionary = main.combat.spawn_raider(float(ps.pos.x) + 14.0 + i * 4.0, null, 1.0, "raider")
			q["cool"] = 0.0
		for i in 2:
			var dr: Dictionary = main.combat.make_drone("gunship" if i == 0 else "bomber", Vector2(float(ps.pos.x) + 8.0 + i * 3.0, float(ps.pos.y) + 6.0))
			dr["cool"] = 0.0
			main.combat.drones.append(dr)
	if f == 600:
		var gone := 0
		for r in main.combat.raiders:
			if r.flee:
				gone += 1
		_check(gone == main.combat.raiders.size() and gone > 0, "after a short search the raiders lose you and drive off (%d of %d)" % [gone, main.combat.raiders.size()])
		_check(main.player_hp >= 99.0, "they didn't shoot you while you hid (health %.0f)" % main.player_hp)
		var dfled: int = main.combat.drones.filter(func(d): return d.flee).size()
		_check(main.combat.drones.is_empty() or dfled == main.combat.drones.size(), "drones lose you too and fly off (%d of %d)" % [dfled, main.combat.drones.size()])
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)
	if f == 620:
		_check(not main.hiding, "moving breaks cover")
		var e2 := InputEventKey.new()
		e2.keycode = KEY_D
		e2.physical_keycode = KEY_D
		e2.pressed = false
		Input.parse_input_event(e2)
		print("HIDECHECK OK" if fails.is_empty() else "HIDECHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
