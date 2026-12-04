extends SceneTree
## a wrecked rig: shot to pieces, its seat goes and the driver is thrown clear; the chassis stays (wrecked, 1 hp);
## many of the shot-off parts lie in the wreck pile, battered but whole; holding F on foot pulls them out; with them
## in the parts inventory the rig can be built back up.
## Run: godot --headless --path project --script res://tests/wreckcheck.gd
var main: Node
var f := 0
var fails := []
var stock0 := 0
func _check(ok: bool, what: String) -> void:
	print(("WRECKCHECK PASS  " if ok else "WRECKCHECK FAIL  ") + what)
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
		main.combat.set_process(false)
		main.dev_teleport(300.0)
	if f == 60:
		var n0: int = main.parts.size()
		var root_t: String = main.parts[Parts.root_part(main.parts)].t
		# shoot every part to pieces, a part at a time
		for round in 12:
			for i in range(main.parts.size() - 1, -1, -1):
				if i < main.parts.size():
					main.damage_part(i, 500.0)
		_check(main.parts.size() >= 1 and main.parts.size() < n0, "the rig is shot to pieces (%d of %d parts left)" % [main.parts.size(), n0])
		_check(main.parts.any(func(q): return q.t == root_t and float(q.hp_left) <= 1.0), "its chassis stays, wrecked (%s)" % root_t)
		_check(main.mode == "foot", "the seat is shot out and the driver thrown clear (mode %s)" % main.mode)
		_check(main._wreck_told, "the wreck hint is shown")
		var pile := 0
		for w in main.wrecks.list:
			if w.kind == "lost":
				pile += w.parts.size()
		_check(pile >= 2, "battered parts lie in the wreck pile (%d)" % pile)
		stock0 = main.econ.stock.size()
		var ps: Dictionary = main.sim.player_state()
		for w in main.wrecks.list:
			if w.kind == "lost":
				main.sim.spawn_player(Vector2(float(w.x), main.sim.surface_height(float(w.x)) + 1.0), true)
	if f == 75 or f == 900:
		var e := InputEventKey.new()
		e.keycode = KEY_F
		e.physical_keycode = KEY_F
		e.pressed = f == 75
		Input.parse_input_event(e)
	# the pile is a loose physics load that can slide after it lands: stay beside it, as a player walks up to it
	if f > 75 and f < 880 and f % 30 == 0:
		var pp: Vector2 = main.sim.player_state().get("pos", Vector2.ZERO)
		var best := {}
		for w in main.wrecks.list:
			if w.kind == "lost" and Wrecks.has_loot(w) and (best.is_empty() or absf(float(w.x) - pp.x) < absf(float(best.x) - pp.x)):
				best = w
		if not best.is_empty() and absf(float(best.x) - pp.x) > 1.2:
			main.sim.remove_player()
			main.sim.spawn_player(Vector2(float(best.x) - 0.6, main.sim.surface_height(float(best.x)) + 1.0), false)
	if f == 300:
		var nw: Dictionary = main.wrecks.nearest(main.sim.player_state().pos)
		print("WRECKCHECK debug nearest ", nw.get("kind", "none"), " at ", nw.get("x", 0), " player ", main.sim.player_state().get("pos"), " parts ", nw.get("parts", []).size(), " mats ", nw.get("mats", {}))
	if f == 900:
		_check(main.econ.stock.size() > stock0, "holding F on foot pulls the parts out (%d -> %d in stock)" % [stock0, main.econ.stock.size()])
		var wheel: bool = main.econ.stock.any(func(s): return Parts.is_wheel(String(s.t)))
		print("WRECKCHECK stock now: ", main.econ.stock.map(func(s): return s.t))
		_check(main.research.part_unlocked("pp_ctl_wheel_column"), "a steering wheel can always be built again")
		print("WRECKCHECK OK" if fails.is_empty() else "WRECKCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
