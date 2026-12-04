extends SceneTree
## end-game: platform frames and base modules exist; a rig with a market, a workshop machine, quarters, a hangar and
## 40+ parts is a mobile base; its market trades anywhere and pays 60%; the Titan rolls in, launches drones and counts;
## the end-game goal chain after the terminus advances and saves.
## Run: godot --headless --path project --script res://tests/endcheck.gd

var main: Node
var f := 0
var fails := []

func _check(ok: bool, what: String) -> void:
	print(("ENDCHECK PASS  " if ok else "ENDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _first(pred: Callable) -> String:
	for id in Catalog.parts:
		if pred.call(Parts.def(id)):
			return String(id)
	return ""

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		for id in ["chassis_16x2_alloy", "chassis_24x2_alloy", "chassis_8x4_composite", "module_market", "module_fuel_depot", "module_water_tower", "module_lookout", "module_crane", "module_refinery", "module_hangar"]:
			_check(Catalog.parts.has(id) and Parts.def(id).get("role", "") != "", "%s is in the catalog with a role (%s)" % [id, Parts.def(id).get("role", "")])
		_check(Parts.def("module_refinery").role == "machine" and Parts.def("module_hangar").role == "dronebay", "the refinery module refines and the hangar deck is a drone bay")
		_check(MobileBase.check([{"t": "module_market"}, {"t": "module_refinery"}, {"t": "module_hangar"}, {"t": "crew_crew_quarters"}]).has.values().all(func(v): return v), "a refinery and a hangar deck fill the workshop and hangar slots")
		_check(String(Parts.def("module_refinery").stats.get("machine_class", "")) == String(Catalog.recipes["refine_crude"].machine), "the refinery module runs crude-oil refining")
		_check(Parts.def("module_market").role == "market" and Parts.def("module_market").stats.has("art"), "the market module trades and is painted")
		# a mobile base, as a part list
		var machine := _first(func(d): return d.get("role", "") == "machine")
		var hangar := _first(func(d): return d.get("role", "") == "dronebay")
		var quarters := _first(func(d): return d.get("sub", "") == "habitation")
		var ps := [{"t": "module_market"}, {"t": machine}, {"t": hangar}, {"t": quarters}]
		var mb0: Dictionary = MobileBase.check(ps)
		_check(not mb0.ok and mb0.has.market and mb0.has.workshop and mb0.has.hangar and mb0.has.quarters, "the four base modules are recognised (%s)" % [mb0.has])
		for i in 40:
			ps.append({"t": "plate_4x1_scrap"})
		_check(MobileBase.check(ps).ok, "with 40+ parts it is a mobile base")
		# its market: trade anywhere
		main.parts = main.parts + [{"t": "module_market", "x": -2, "y": 2, "rot": 0}]
		var tr: Dictionary = main.trade.trader_at(123456.0)
		_check(tr.get("kind", "") == "market", "a rig with a market trades anywhere")
		var id: String = String(main.trade.offers(tr)[0].t)
		_check(Trade.sell_price_at(id, tr) > Trade.sell_price_at(id, {"kind": "post"}), "your market buys salvage for more than a post does")
		# the Titan
		main.dev_teleport(30000.0)
	if f == 60:
		main.combat.dev_encounter("titan")
		var ti: Array = main.combat.raiders.filter(func(r): return r.has("titan"))
		_check(ti.size() == 1 and ti[0].max > 1500.0 and float(ti[0].size) > 2.0, "a Titan rolls in: big and very tough")
		_check(main.combat._enc_weight(["titan", 1.5, 25000.0]) == 0.0, "only one Titan at a time")
		main.combat.set_process(true)
	if f == 700:
		_check(main.combat.drones.size() > 0, "the Titan launches drones (%d)" % main.combat.drones.size())
		var ti: Array = main.combat.raiders.filter(func(r): return r.has("titan"))
		if ti.size() > 0:
			ti[0].hp = 0.0
	if f == 710:
		_check(int(main.road_log.counts.get("titans", 0)) == 1, "killing it counts for the Road Log")
		# the end-game chain
		var rl = main.road_log
		rl.finished = true
		rl.index2 = 1
		rl.counts["traded"] = 15
		rl._beyond_goals()
		_check(rl.index2 == 2, "trading 15 parts completes that end-game goal")
		_check(rl.status().begins_with("END-GAME 3/"), "the goal line shows the end-game chain (%s)" % rl.status().substr(0, 40))
		_check(int(rl.to_save().get("index2", -1)) == 2, "the end-game chain saves")
		print("ENDCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
		quit(1 if not fails.is_empty() else 0)
	return false
