extends SceneTree
## highway pileups: in the old-world lands (highway, town, ruins) there are clusters of 4-6 wrecks with loot; a
## guarded one has scavengers set on stripping it when you come near.
## Run: godot --headless --path project --script res://tests/pileupcheck.gd
var main: Node
var f := 0
var fails := []
var pu := {}
func _check(ok: bool, what: String) -> void:
	print(("PILEUPCHECK PASS  " if ok else "PILEUPCHECK FAIL  ") + what)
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
		# along the road a km at a time, as a drive would (ensure forgets wrecks far behind the x it's given)
		var seen := {}
		var xx := 1000.0
		while xx <= 20000.0:
			main.wrecks.ensure(xx)
			for w in main.wrecks.list:
				if w.get("pileup", false):
					seen[w] = true
			xx += 1000.0
		var ps: Array = main.wrecks.pileups
		print("PILEUPS ", ps.map(func(p): return [int(p.x), p.n, p.guard, String(main.sim.biome_at(float(p.x)))]))
		_check(ps.size() >= 2, "pileups in the first 20 km (%d)" % ps.size())
		var ok := true
		for p in ps:
			var n: int = seen.keys().filter(func(w): return float(w.x) >= float(p.x) - 1.0 and float(w.x) < float(p.x) + 40.0).size()
			if n < 4 or not Wrecks.PILEUP_LANDS.has(String(main.sim.biome_at(float(p.x)))):
				ok = false
		_check(ok, "each is 4+ wrecks, in the old-world lands")
		var guarded: Array = ps.filter(func(p): return p.guard)
		print("PILEUPCHECK %d of %d have scavengers (a 40%% chance each)" % [guarded.size(), ps.size()])
		if guarded.is_empty() and not ps.is_empty():
			ps[0].guard = true   # make one guarded to test the scavengers
			guarded = [ps[0]]
		if not guarded.is_empty():
			pu = guarded[0]
			main.wrecks.list = main.wrecks.list.filter(func(w): return not w.get("pileup", false))
			for w in seen:
				main.wrecks.list.append(w)
			main.dev_teleport(float(pu.x) - 60.0)
	if f == 60 and not pu.is_empty():
		var r0: int = main.combat.raiders.size()
		main.testing = false
		main._pileup_scavengers(main.sim.vehicle_state())
		main.testing = true
		var sc: Array = main.combat.raiders.filter(func(r): return r.get("scavenge") != null)
		_check(main.combat.raiders.size() > r0 and sc.size() >= 2, "coming near, scavengers turn up to strip it (%d)" % sc.size())
		_check(pu.sprung, "they turn up once")
		print("PILEUPCHECK OK" if fails.is_empty() else "PILEUPCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
