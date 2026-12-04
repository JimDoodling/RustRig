extends SceneTree
## trade: trading posts lie at scattered gaps; beside one the shop sells parts for scrap metal and buys salvage back;
## a bought offer stays sold until the restock; caravans park with their own stock; the state saves.
## Run: godot --headless --path project --script res://tests/tradecheck.gd

var main: Node
var f := 0
var fails := []

func _check(ok: bool, what: String) -> void:
	print(("TRADECHECK PASS  " if ok else "TRADECHECK FAIL  ") + what)
	if not ok:
		fails.append(what)

var mover := {}
var mover_x0 := 0.0
var raid := []
var stock0 := 0
var burn := {}

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var tr = main.trade
		var gaps := []
		for k in 6:
			gaps.append(tr.post_x(k + 1) - tr.post_x(k))
		var spread: float = gaps.max() - gaps.min()
		_check(gaps.min() > 1000.0 and spread > 200.0, "trading posts lie a km or more apart at scattered gaps %s" % [gaps.map(func(g): return int(g))])
		var clear := true
		for k in 6:
			for j in 12:
				if absf(main.combat.outpost_x(j) - tr.post_x(k)) < 300.0:
					clear = false
		_check(clear, "trading posts keep clear of raider camps")
		var px: float = tr.post_x(0)
		main.dev_teleport(px)
	if f == 80:
		var tr = main.trade
		var st: Dictionary = main.sim.vehicle_state()
		var at: Dictionary = tr.trader_at(float(st.pos.x))
		_check(not at.is_empty() and at.kind == "post", "the rig parked by post 0 finds the trader (%s)" % [at.get("kind", "none")])
		if at.is_empty():
			return _done()
		var offers: Array = tr.offers(at)
		_check(offers.size() >= 4 and offers.size() <= 6, "the post sells 4-6 parts (%d)" % offers.size())
		main.econ.cargo["scrap_metal"] = 5000
		var s0: int = main.econ.stock.size()
		var c0: int = main.econ.cargo.scrap_metal
		_check(tr.buy(at, 0), "buying the first offer works")
		_check(main.econ.stock.size() == s0 + 1 and main.econ.cargo.scrap_metal == c0 - int(offers[0].price), "it costs its price in scrap and lands in the parts inventory")
		_check(tr.offers(at)[0].get("sold", false) and not tr.buy(at, 0), "a bought offer is sold out")
		var saved: Dictionary = tr.to_save()
		tr.from_save({})
		_check(not tr.offers(at)[0].get("sold", false), "(a fresh trade state has it back)")
		tr.from_save(saved)
		_check(tr.offers(at)[0].get("sold", false), "the save keeps what was bought")
		tr.clock += Trade.RESTOCK_S
		_check(not tr.offers(at)[0].get("sold", false), "the post restocks after %d min" % int(Trade.RESTOCK_S / 60.0))
		var id: String = String(main.econ.stock[-1].t)
		var c1: int = main.econ.cargo.scrap_metal
		_check(tr.sell(id) and main.econ.cargo.scrap_metal == c1 + Trade.sell_price(id), "selling a part pays %d scrap" % Trade.sell_price(id))
		# a caravan
		var cv: Dictionary = tr.spawn_caravan(float(st.pos.x) + 60.0)
		_check(cv.stock.size() >= 3 and tr.trader_at(cv.x).kind == "caravan", "a caravan parks with its own stock")
		main.combat.dev_encounter("trader")
		_check(tr.caravans.size() == 2, "the trader encounter brings a caravan")
		# a bounty: take it, do it, claim it
		var off: Dictionary = tr.bounty_offer(at)
		_check(off.need > 0 and off.scrap > 0 and String(off.part) != "", "the trader offers a bounty: %s" % off.text)
		tr.take_bounty(at)
		_check(not tr.claim_bounty(), "an unfinished bounty doesn't pay")
		main.road_log.count(String(tr.bounty.kind), int(tr.bounty.need))
		var sc0: int = main.econ.cargo.scrap_metal
		var st0: int = main.econ.stock.size()
		_check(tr.claim_bounty() and main.econ.cargo.scrap_metal > sc0 and main.econ.stock.size() == st0 + 1, "a finished bounty pays scrap and a part")
		main.trade_panel.open(at)
		_check(main.trade_panel.visible, "the trade panel opens")
		main.trade_panel.close()
		# a far caravan rolls along
		mover = tr.spawn_caravan(float(st.pos.x) + 120.0)
		mover_x0 = float(mover.x)
		# a raid
		main.combat.dev_encounter("caravan_raid")
		raid = tr.caravans.filter(func(c): return c.raid)
		_check(raid.size() == 1 and main.combat.raiders.any(func(r): return int(r.get("besiege", -1)) == int(raid[0].id)), "a caravan raid brings a besieged caravan and its raiders")
	if f == 140:
		_check(absf(float(mover.x) - mover_x0) > 1.5, "a caravan on the road rolls along (%.0f m)" % absf(float(mover.x) - mover_x0))
		var s0: int = main.econ.stock.size()
		for r in main.combat.raiders.duplicate():
			if int(r.get("besiege", -1)) == int(raid[0].id):
				main.combat.kill_raider(r, true)
		stock0 = s0
	if f == 150:
		_check(not raid[0].raid and main.econ.stock.size() == stock0 + 1, "driving the raiders off saves the caravan and pays a part")
		# a raid lost: the caravan burns down to a cache
		var cv: Dictionary = main.trade.spawn_caravan(float(main.sim.vehicle_state().pos.x) + 200.0)
		cv.raid = true
		cv.hp = 0.01
		var q: Dictionary = main.combat.spawn_raider(float(cv.x) + 2.0, null)
		q["besiege"] = int(cv.id)
		burn = cv
	if f == 160:
		_check(not main.trade.caravans.has(burn) and main.wrecks.list.any(func(w): return w.kind == "cache" and absf(w.x - float(burn.x)) < 1.0), "a caravan the raiders burn leaves a cache")
		return _done()
	return false

func _done() -> bool:
	print("TRADECHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
	quit(1 if not fails.is_empty() else 0)
	return false
