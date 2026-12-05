extends SceneTree
## rockets fire in volleys: a rocket pod (and a missile pod) looses 6 rockets close together, then waits 5 s.
## Run: godot --headless --path project --script res://tests/volleycheck.gd
var main: Node
var f := 0
var t := 0.0
var fails := []
var shots := {}   # weapon type -> [times its rockets left]
var gun := ""

func _check(ok: bool, what: String) -> void:
	print(("VOLLEY PASS  " if ok else "VOLLEY FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _mount(tp: String) -> void:
	gun = tp
	main.parts = Parts.starter().filter(func(p): return Parts.def(p.t).get("weapon", {}).is_empty())
	main.parts.append({"t": tp, "x": -2, "y": 3, "rot": 0})
	for p in main.parts:
		p["hp_left"] = Parts.def(p.t).hp
	main._rebuild()
	main.dev_teleport(400.0)
	shots[tp] = []

func _process(d: float) -> bool:
	f += 1
	var c = main.combat
	if f == 10:
		for tp in ["pp_rocket_pod", "missile_pod_4"]:
			var W: Dictionary = Parts.def(tp).get("weapon", {})
			_check(int(W.get("volley", 1)) == 6 and is_equal_approx(float(W.cool), 5.0), "%s: volley of 6 every 5 s" % tp)
		_check(int(Parts.def("mg_heavy").weapon.get("volley", 1)) == 1, "a heavy MG still fires one round at a time")
		main.econ.cargo["ammo_mg"] = 200
		main.econ.cargo["rocket_small"] = 200
		GameTune.god = true
		_mount("pp_rocket_pod")
	if f == 400:
		_mount("missile_pod_4")
	if f > 30 and gun != "":
		t += d
		if f == 31 or f == 431:
			c.dev_clear()
		if c.drones.is_empty():
			var drone = c.make_drone("gunship", main.sim.vehicle_state().com + Vector2(14, 7))
			drone.hp = 1e9
			drone.max = 1e9
			c.drones.append(drone)
		for b in c.bullets:
			if b.get("own", false) and not b.has("_seen"):
				b["_seen"] = true
				shots[gun].append(t)
	if f == 399 or f == 799:
		var ts: Array = shots[gun]
		print("%s shot times: %s" % [gun, str(ts.map(func(x): return snappedf(x, 0.01)))])
		# group shots into volleys: a gap of over a second starts a new one
		var volleys := []
		for x in ts:
			if volleys.is_empty() or x - float(volleys[-1][-1]) > 1.0:
				volleys.append([x])
			else:
				volleys[-1].append(x)
		_check(volleys.size() >= 2, "%s fired at least two volleys (%d)" % [gun, volleys.size()])
		for i in volleys.size() - 1:   # the last can be cut short by the end of the window
			_check(volleys[i].size() == 6, "%s volley %d had 6 rockets (%d)" % [gun, i + 1, volleys[i].size()])
		for i in range(1, volleys.size()):
			var gap: float = float(volleys[i][0]) - float(volleys[i - 1][-1])
			_check(gap > 4.5 and gap < 5.5, "%s waits ~5 s between volleys (%.2f)" % [gun, gap])
		t = 0.0
	if f == 800:
		GameTune.god = false
		print("VOLLEYCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
