extends SceneTree
## abandoned rigs and raiders: raider buggies drive through the rig without touching; a beaten raider explodes, burns
## or is abandoned (loot table weights); an abandoned rig can be taken over (E: your old rig stays parked) or stripped
## (F); a burning one burns out; the loot table (data/loot/*.csv) is read. Prints DERELICTCHECK lines and
## "DERELICTCHECK OK" / "DERELICTCHECK FAILED"
var main: Node
var f := 0
var fails := []
var rid := -1
var x0 := 0.0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _check(ok: bool, what: String) -> void:
	print(("DERELICTCHECK PASS  " if ok else "DERELICTCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(400.0)
	if f == 60:
		LootTable.reload()
		_check(int(LootTable.counts().tiers) >= 6 and LootTable.tier_weight(1) > LootTable.tier_weight(6), "the tier sheet is read (tier 1 weighs %.1f, tier 6 %.1f)" % [LootTable.tier_weight(1), LootTable.tier_weight(6)])
		_check(LootTable.src("raider", "abandon", -1.0) > 0.0 and LootTable.src("derelict", "spawn_chance", -1.0) > 0.0, "the sources sheet is read")
		_check(int(LootTable.counts().parts) > 100, "the parts sheet is read (%d parts)" % int(LootTable.counts().parts))
		# loot doesn't depend on distance: any tier can drop at the start, the better ones rarely; a better find
		# (the rarest of a few rolls) runs to higher tiers than a plain one
		var tier_n := {}
		var plain := 0.0
		var better := 0.0
		for k in 600:
			var u := Wrecks.h1(float(k), 4242)
			var a: String = Wrecks.roll_part(100.0, u, "raider")
			var ta: int = LootTable.part_tier(a, int(Parts.def(a).get("tier", 1)))
			tier_n[ta] = int(tier_n.get(ta, 0)) + 1
			plain += ta
			var b: String = Wrecks.roll_better(u, "raider")
			better += LootTable.part_tier(b, int(Parts.def(b).get("tier", 1)))
		_check(tier_n.size() >= 4 and int(tier_n.get(1, 0)) > int(tier_n.get(3, 0)) and int(tier_n.get(3, 0)) > int(tier_n.get(5, 0)), "every tier can drop near the start, rarer the better (%s)" % tier_n)
		_check(Wrecks.roll_part(100.0, 0.37, "raider") == Wrecks.roll_part(25000.0, 0.37, "raider"), "where along the road doesn't change the roll")
		_check(better > plain * 1.15, "a better find runs to higher tiers (mean %.2f vs %.2f)" % [better / 600.0, plain / 600.0])
		# a raider buggy dropped right on the rig: they don't collide, so the rig isn't thrown about
		var st: Dictionary = main.sim.vehicle_state()
		x0 = st.pos.x
		rid = main.sim.spawn_raider(Vector2(st.pos.x, st.pos.y + 0.3), 1.0)
	if f == 150:
		var st: Dictionary = main.sim.vehicle_state()
		_check(Vector2(st.vel).length() < 2.0 and absf(st.pos.x - x0) < 1.5, "a raider buggy on top of the rig passes through it (rig moved %.2f m, %.1f m/s)" % [absf(st.pos.x - x0), Vector2(st.vel).length()])
		main.sim.remove_raider(rid)
		# fates
		var seen := {}
		for k in 200:
			seen[Derelicts.raider_fate(randf())] = true
		_check(seen.has("explode") and seen.has("burn") and seen.has("abandon"), "a beaten raider can explode, burn or be abandoned (%s)" % ", ".join(seen.keys()))
		# a burning raider burns out
		var bw: Dictionary = Derelicts.make(main.wrecks, x0 + 30.0, "burning", "raider", 0.5)
		main.wrecks.list.append(bw)
		var n0: int = bw.rig.parts.size()
		main.derelicts.tick(Derelicts.BURN_TIME + 1.0, main.ref_pos)
		_check(bw.state == "burnt" and bw.rig.parts.size() <= n0 and bw.rig.parts.size() > 0, "a burning buggy burns out (%d of %d parts left)" % [bw.rig.parts.size(), n0])
		# an abandoned rig beside the player: E takes it over
		var aw: Dictionary = Derelicts.make(main.wrecks, x0 + 14.0, "abandoned", "road", 0.7)
		main.wrecks.list.append(aw)
		_check(Derelicts.drivable(aw.rig.parts) and aw.parts.size() >= aw.rig.parts.size(), "an abandoned rig is drivable and strippable (%d parts, %d to strip)" % [aw.rig.parts.size(), aw.parts.size()])
		var want: int = aw.rig.parts.size()
		var trunk: int = aw.trunk.size()
		var stock0: int = main.econ.stock.size()
		var old_n: int = main.parts.size()
		main._toggle_foot()
		main.sim.spawn_player(Vector2(aw.x, main.wrecks.wreck_y(aw) + 1.0), true)
		main.derelicts.tick(0.0, main.ref_pos)
		_check(not main.derelicts.near(main.sim.player_state().pos).is_empty(), "the player stands beside it")
		var took: bool = main.derelicts.take_over()
		_check(took and main.mode == "drive" and main.parts.size() == want, "E takes it over: you drive it (%d parts, mode %s)" % [main.parts.size(), main.mode])
		_check(main.econ.stock.size() >= stock0 + trunk, "the loot in its boot is yours (%d)" % trunk)
		var parked: Array = main.wrecks.list.filter(func(w): return w.kind == "derelict" and w.get("state") == "parked")
		_check(parked.size() == 1 and parked[0].rig.parts.size() == old_n, "your old rig stays parked (%d parts)" % (parked[0].rig.parts.size() if not parked.is_empty() else -1))
		# strip a burnt one with F
		main._toggle_foot()
		main.sim.spawn_player(Vector2(bw.x, main.wrecks.wreck_y(bw) + 1.0), true)
		var r0: int = bw.rig.parts.size()
		var s0: int = main.econ.stock.size()
		for k in 40:
			main._salvage_tick(Wrecks.SALVAGE_TIME + 0.01, true)
		_check(main.econ.stock.size() > s0 and bw.rig.parts.size() < r0, "hold F strips it a part at a time (%d -> %d on the rig, +%d in stock)" % [r0, bw.rig.parts.size(), main.econ.stock.size() - s0])
		_check(not main.econ.stock.any(func(e): return e.has("from_rig")), "stripped parts are plain stock")
		# killing a raider leaves one of the three
		var before: int = main.wrecks.list.size()
		var r: Dictionary = main.combat.spawn_raider(x0 + 60.0, null)
		r.hp = 0.0
		main.combat.kill_raider(r, true)
		var last: Dictionary = main.wrecks.list[-1]
		_check(main.wrecks.list.size() > before and (last.kind == "raider" or (last.kind == "derelict" and last.state in ["burning", "abandoned"])), "a killed raider leaves a wreck, a burning buggy or an abandoned one (%s %s)" % [last.kind, last.get("state", "")])
		# a beaten raider's wreck is the same vehicle: a car stays a car (not a van), a truck a truck
		for kind in ["raider", "gunner"]:
			var rr: Dictionary = main.combat.spawn_raider(x0 + 70.0, null, 1.0, kind)
			var lk: Dictionary = main.combat.raider_look_of(rr)
			main.combat.kill_raider(rr, false)
			var dw: Dictionary = Derelicts.make(main.wrecks, x0 + 70.0, "abandoned", "raider", 0.6, lk)
			var ids: Array = dw.rig.parts.map(func(q): return String(q.t))
			var g: String = String(dw.get("look", {}).get("g", ""))
			var ok_g: bool = g in ["car", "truck"] and (kind != "gunner" or g == "truck") and String(dw.look.tex).contains("/" + g + "_")
			var pre: Array = []
			for pid in Derelicts.RAIDER_PRESETS.get(g, []):
				var k: int = Derelicts._preset_ids.find(pid)
				if k >= 0:
					pre.append(Derelicts._presets[k].map(func(q): return String(q.t)))
			_check(ok_g and ids in pre and not "pp_car_ambulance" in ids, "a beaten %s's wreck keeps its look (%s, %s) and its layout is a %s" % [kind, g, String(dw.get("look", {}).get("tex", "")).get_file(), g])
		# a beaten bike or quad (painted with its rider on) always explodes: never left behind as some other vehicle
		for kind in ["scout", "rammer"]:
			var ok := true
			for k in 12:
				var c0: int = main.wrecks.list.size()
				var rr: Dictionary = main.combat.spawn_raider(x0 + 80.0 + k, null, 1.0, kind)
				main.combat.kill_raider(rr, true)
				ok = ok and main.wrecks.list.size() > c0 and String(main.wrecks.list[-1].kind) == "raider"
			_check(ok, "a beaten %s always explodes (a wreck, never an abandoned rig)" % kind)
		# found on the road
		var found := 0
		for w in main.wrecks.list:
			if w.kind == "derelict" and w.get("src") == "road":
				found += 1
		main.wrecks.ensure(x0 + 6000.0)
		var found2 := 0
		for w in main.wrecks.list + main.wrecks.archive.values().reduce(func(a, b): return a + b, []):
			if w.kind == "derelict" and w.get("src") == "road":
				found2 += 1
		_check(found2 > found, "abandoned rigs turn up along the road (%d)" % found2)
		print("DERELICTCHECK OK" if fails.is_empty() else "DERELICTCHECK FAILED (%d failures)" % fails.size())
		return true
	return false
