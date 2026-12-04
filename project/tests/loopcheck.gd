## the fight-and-loot loop (LOOPCHECK in run_tests.sh): no ore in the ground with mining off, raider and outpost
## wrecks carry scrap and found parts from across the catalog (rarer at higher tiers, more tiers further east), every
## mined raw material can be reclaimed from scrap, and a found part can be reverse-engineered and then made
##   godot --headless --path project -s tests/loopcheck.gd
extends SceneTree
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f != 30:
		return false
	main.esc_menu.visible = false
	_check(not main.MINING, "mining is off")
	# no ore in the ground: dig a big hole and get only dirt
	var st: Dictionary = main.sim.vehicle_state()
	var got: Dictionary = main.sim.dig(st.pos + Vector2(6, -3), 2.0, 99.0, 9.0)
	var ore := got.keys().filter(func(k): return k != "dirt" and k != "stone")
	_check(ore.is_empty(), "digging gives no ore (got %s)" % [got])
	# loot: raider wrecks near and far
	var tiers := {}
	var parts_seen := 0
	for i in 400:
		var x: float = 200.0 + i * 37.0
		var w: Dictionary = main.wrecks.make_wreck(x if i < 200 else 12000.0 + i * 31.0, "raider", 2)
		_check(w.mats.get("scrap_metal", 0) > 0, "raider wreck has scrap") if i == 0 else null
		for p in w.parts:
			parts_seen += 1
			tiers[int(Parts.def(p.t).get("tier", 1))] = int(tiers.get(int(Parts.def(p.t).get("tier", 1)), 0)) + 1
	print("LOOT parts %d by tier %s" % [parts_seen, tiers])
	_check(parts_seen > 60, "raiders drop parts often enough (%d of 400)" % parts_seen)
	_check(tiers.size() >= 2 and int(tiers.get(1, 0)) > int(tiers.get(3, 0)), "found parts span tiers, common ones most")
	var near := Wrecks.roll_part(100.0, 0.99)
	_check(int(Parts.def(near).get("tier", 1)) == 1, "near the start only tier 1 parts turn up (%s)" % near)
	# reclaim recipes for every mined raw material
	var missing := []
	for id in Catalog.raw:
		var m: Dictionary = Catalog.raw[id]
		if m.get("extraction", "") == "mine" and id != "stone" and id != "scrap_metal" and not Catalog.recipes.has("reclaim_" + id):
			missing.append(id)
	_check(missing.is_empty(), "every mined material can be reclaimed from scrap %s" % [missing])
	# reverse engineering: a found tier-3 part becomes makeable
	var t := ""
	for id in Catalog.parts:
		var d := Parts.def(id)
		if int(d.get("tier", 1)) == 3 and d.get("role", "") == "weapon" and not main.research.part_unlocked(id):
			t = id
			break
	main.econ.stock.append({"t": t, "stars": 2})
	var opts: Array = main.research.options(main.econ)
	_check(opts.size() > 0 and opts[0].kind == "re" and opts[0].part == t, "a found part is offered for reverse engineering first (%s)" % t)
	main.research.start_reverse(t)
	var fin := ""
	for k in 400:
		fin = main.research.add(5.0)
		if fin != "":
			break
	_check(fin == "re:" + t and main.research.part_unlocked(t), "reverse engineering finishes and the part is known")
	var rec: Dictionary = Catalog.recipes.get(String(Catalog.parts[t].get("recipe", "")), {})
	_check(not rec.is_empty() and main.research.recipe_unlocked(rec), "its recipe is open to make more")
	var sv: Dictionary = main.research.to_save()
	var r2 := Research.new(); r2.from_save(sv)
	_check(r2.part_unlocked(t), "what you reverse-engineered is kept in the save")
	print("LOOPCHECK " + ("OK (0 failures)" if fails.is_empty() else "FAIL %s" % [fails]))
	quit(1 if fails.size() else 0)
	return false
