extends SceneTree
## the Road Log: goals open one at a time, finish on the right event, pay their rewards and survive a save; every
## reward is a real item; the opening chain closes at the old rail terminus (the world goes on).
## Run: godot --headless --path project --script res://tests/goalcheck.gd
var main: Node
var f := 0
var fails := []
var plates0 := 0

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	var rl = main.road_log
	if f == 10:
		var bad := []
		for g in rl.GOALS:
			for k in g[4]:
				if not Catalog.items.has(k):
					bad.append(k)
		_check(bad.is_empty(), "every reward is a real item %s" % str(bad))
		_check(rl.GOALS[rl.GOALS.size() - 1][0] == "end" and rl.GOALS[rl.GOALS.size() - 1][3] == rl.END_X, "the opening chain closes at the old rail terminus")
		_check(rl.index == 0 and rl.status().begins_with("GOAL 1/"), "the first goal is open: %s" % rl.status())
		plates0 = int(main.econ.cargo.get("scrap_plate", 0))
		main.dev_teleport(170.0)
	if f == 80:
		_check(rl.index == 1, "driving east finishes the first goal (now %s)" % rl.status())
		_check(int(main.econ.cargo.get("scrap_plate", 0)) == plates0 + 4, "and pays its reward")
		rl.count("salvaged")
	if f == 120:
		_check(rl.index == 2, "salvaging finishes the second")
		main.save_game(true)
		rl.index = 0
		main.load_game()
		_check(main.road_log.index == 2, "the log survives save and load")
		main.road_log.index = main.road_log.GOALS.size() - 1
		main.road_log.counts["max_x"] = main.road_log.END_X + 1.0
	if f == 170:
		_check(main.road_log.finished and main.hud.banner.size() == 3, "reaching 20 km ends the campaign: %s" % main.road_log.status())
		# beyond the terminus: a marker every 5 km pays out, warlords keep coming, New Game+ carries research and rig
		var sp0: int = int(main.econ.cargo.get("steel_plate", 0))
		main.road_log.counts["max_x"] = 25001.0
	if f == 200:
		_check(main.road_log.beyond == 1 and int(main.econ.cargo.get("steel_plate", 0)) > 0, "the 25 km marker pays out (%s)" % main.road_log.status())
		_check(Combat.warlord_x(4) == 25000.0 and Combat.warlord_hp(5) > Combat.warlord_hp(4), "warlords keep coming beyond the terminus, tougher each time")
		main.ng_level = 1
		_check(absf(main.combat.difficulty() - 1.5) < 0.01 and main.combat.make_drone("scout", Vector2.ZERO).hp > 8.0, "New Game+ makes enemies tougher")
		var done_n: int = main.research.done.size()
		main.research.done["test_node_xyz"] = true
		main.ng_carry = {"done": main.research.done.duplicate(), "parts": Parts.starter(), "ng": 2, "seed": 99}
		main.ng_level = 2
		main._ng_restore()
		_check(main.research.done.has("test_node_xyz") and main.ng_carry.is_empty() and main.parts.size() == Parts.starter().size(), "New Game+ keeps research and the rig")
		main.ng_level = 0
	if f == 210:
		print("GOALCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
