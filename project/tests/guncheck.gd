extends SceneTree
## guns: an autocannon leads moving drones and shoots them down; a gun with no ammunition says so on the HUD.
## Run: godot --headless --path project --script res://tests/guncheck.gd
var main: Node
var f := 0
var fails := []
var n0 := 0

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	var c = main.combat
	if f == 10:
		main.parts = Parts.starter()
		main.parts.append({"t": "autocannon_20mm", "x": -2, "y": 3, "rot": 0})
		for p in main.parts:
			p["hp_left"] = Parts.def(p.t).hp
		main.parts = main.parts.filter(func(p): return p.t != "mg_light")   # the autocannon alone
		_check(Parts.connected_ok(main.parts), "autocannon mounted")
		main._rebuild()
		main.dev_teleport(400.0)
		main.econ.cargo["shell_ac"] = 40
		GameTune.god = true
	if f == 30:
		c.dev_clear()
		var p: Vector2 = main.sim.vehicle_state().com
		for k in 3:
			c.drones.append(c.make_drone("scout", p + Vector2(12 + k * 4, 7)))
		n0 = c.drones.size()
	if f == 750:
		var left: int = c.drones.size()
		_check(left < n0, "the autocannon shoots drones down (%d of %d left after 12 s)" % [left, n0])
		main.econ.cargo["shell_ac"] = 0
		for p in main.parts:
			p["rounds"] = 0
		c.drones.append(c.make_drone("scout", main.sim.vehicle_state().com + Vector2(10, 6)))
	if f == 820:
		main.hud.refresh(main, main.sim.vehicle_state())
		_check(main.hud.lines_left.any(func(l): return String(l).begins_with("NO AMMO")), "a dry gun is listed on the HUD")
		GameTune.god = false
		print("GUNCHECK %s (%d failures)" % ["OK" if fails.is_empty() else "FAILED", fails.size()])
		quit(1 if fails.size() > 0 else 0)
	return false
