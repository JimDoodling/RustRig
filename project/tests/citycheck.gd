extends SceneTree
## mobile cities: the first roams 12-15 km out and moves; parked alongside it the rig finds the city's market (9+
## parts, higher tiers, better sale prices); it repairs and refuels for scrap; reaching it names it, and that saves.
## Run: godot --headless --path project --script res://tests/citycheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0
func _check(ok: bool, what: String) -> void:
	print(("CITYCHECK PASS  " if ok else "CITYCHECK FAIL  ") + what)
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
		var h: float = MobileCity.home_x(0)
		_check(h > 12000.0 and h < 15000.0 and MobileCity.home_x(1) > h + 6000.0, "the first city's home is 12-15 km out, the next several km on (%.0f, %.0f)" % [h, MobileCity.home_x(1)])
		x0 = main.city.city_x(0)
		main.trade.clock += 600.0
		_check(absf(main.city.city_x(0) - x0) > 1.0, "the city moves (%.1f m in 10 min)" % absf(main.city.city_x(0) - x0))
		main.dev_teleport(main.city.city_x(0) + 10.0)
	if f == 80:
		var tr: Dictionary = main.trade.trader_at(float(main.sim.vehicle_state().pos.x))
		_check(tr.get("kind", "") == "city", "parked alongside, the rig finds the city's market (%s)" % tr.get("kind", "none"))
		if tr.get("kind", "") == "city":
			var offers: Array = main.trade.offers(tr)
			_check(offers.size() >= 9, "it sells 9 or more parts (%d)" % offers.size())
			var id: String = String(offers[0].t)
			_check(Trade.sell_price_at(id, tr) > Trade.sell_price_at(id, {"kind": "post"}), "it pays more for salvage than a post")
			main.econ.cargo["scrap_metal"] = 500
			main.parts[0]["hp_left"] = 1.0
			var s0: int = int(main.econ.cargo.scrap_metal)
			main.city.repair()
			_check(float(main.parts[0].hp_left) >= Parts.def(main.parts[0].t).hp and int(main.econ.cargo.scrap_metal) < s0, "its smiths repair the rig for scrap")
			main.econ.cargo["diesel"] = 0
			main.city.refuel()
			_check(int(main.econ.cargo.get("diesel", 0)) > 0, "it sells diesel")
		_check(main.city.found.has(0), "reaching it names it")
		# raiders that only leave (culled out of range, no kill) win nothing
		main.city.start_siege(0)
		var st_free: int = main.econ.stock.size()
		for r in main.combat.raiders.filter(func(r): return int(r.get("besiege_city", -1)) == 0):
			main.combat.kill_raider(r, false)
		main.city._sieges(0.1, float(main.sim.vehicle_state().pos.x))
		_check(main.city.siege == -1 and not main.city.friends.has(0) and main.econ.stock.size() == st_free, "a siege that drives off unbeaten pays nothing")
		# a siege: raiders at the city; kill them all and it rewards you and trades at a friend's prices
		main.city.start_siege(0)
		var band: Array = main.combat.raiders.filter(func(r): return int(r.get("besiege_city", -1)) == 0)
		_check(band.size() >= 4 and main.city.siege == 0, "a siege brings a war band to the city (%d raiders)" % band.size())
		var p0: int = int(Trade.price(String(main.trade.offers(tr)[0].t)))
		var st0: int = main.econ.stock.size()
		for r in band:
			main.combat.kill_raider(r, true)
		main.city._sieges(0.1, float(main.sim.vehicle_state().pos.x))
		_check(main.city.siege == -1 and main.city.friends.has(0) and main.econ.stock.size() == st0 + 1, "breaking it pays a part and makes the city a friend")
		_check(int(main.trade.offers(tr)[0].price) < int(round(p0 * 1.15)), "a friend city sells cheaper (%d)" % int(main.trade.offers(tr)[0].price))
		var sv: Dictionary = main.city.to_save()
		main.city.from_save({})
		main.city.from_save(sv)
		_check(main.city.found.has(0) and main.city.friends.has(0), "the save keeps it found, and a friend")
		print("CITYCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
		quit(1 if not fails.is_empty() else 0)
	return false
