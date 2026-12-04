extends SceneTree
## wildlife: hunters close in on the rig and bite, grazers move off, hostile animals are gun targets, bullets hurt
## them, vultures fly. Run: godot --headless --path project --script res://tests/wildcheck.gd

var main: Node
var f := 0
var fails := []
var hunt: Array = []
var graze: Array = []
var bird: Array = []
var d0h := 0.0
var d0g := 0.0
var hp0 := 0.0

func _check(ok: bool, what: String) -> void:
	print(("WILDCHECK PASS  " if ok else "WILDCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _hp() -> float:
	var t := 0.0
	for p in main.parts:
		t += float(p.get("hp_left", Parts.def(p.t).hp))
	return t

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(4200.0)
	if f == 60:
		var x: float = main.sim.vehicle_state().com.x
		hunt = main.wildlife.spawn("wolf", x + 22.0, 3)
		graze = main.wildlife.spawn("ox", x - 12.0, 2)
		bird = main.wildlife.spawn("vulture", x + 5.0, 1)
		d0h = absf(hunt[0].pos.x - x)
		d0g = absf(graze[0].pos.x - x)
		hp0 = _hp()
		var tg: Array = main.wildlife.targets()
		_check(tg.size() == 3, "the hunters (not the grazers or the bird) are gun targets (%d)" % tg.size())
	if f == 300:
		var x: float = main.sim.vehicle_state().com.x
		var dh: float = absf(hunt[0].pos.x - x)
		var dg: float = absf(graze[0].pos.x - x)
		_check(dh < d0h - 8.0, "wolves close in on the rig (%.0f -> %.0f m)" % [d0h, dh])
		_check(dg > d0g + 4.0, "oxen move off (%.0f -> %.0f m)" % [d0g, dg])
		_check(_hp() < hp0, "the pack bites the rig (%.0f -> %.0f HP)" % [hp0, _hp()])
		_check(bird[0].pos.y > main.sim.surface_height(bird[0].pos.x) + 4.0, "the vulture is in the air")
		# a lone dog away from the pack: a bullet hurts it, a kill renders it down
		var w: Dictionary = main.wildlife.spawn("dog", x + 40.0, 1)[0]
		hunt[1] = w
		var h0: float = w.hp
		_check(main.wildlife.hit(w.pos + Vector2(0, 0.4), 3.0) and w.hp < h0, "a bullet hurts an animal")
		main.econ.fluid_cap = 200   # tank room for the rendered fat
		main.research.known["refinery_mk1"] = true   # crude only comes once a refinery is known
		var oil0: int = int(main.econ.cargo.get("crude_oil", 0))
		main.wildlife.hit(w.pos + Vector2(0, 0.4), 999.0)
		_check(int(main.econ.cargo.get("crude_oil", 0)) > oil0, "a dog carcass renders down to crude oil (%d -> %d)" % [oil0, int(main.econ.cargo.get("crude_oil", 0))])
	if f == 305:
		_check(not main.wildlife.animals.has(hunt[1]), "a dead animal is gone")
		print("WILDCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
		quit(1 if not fails.is_empty() else 0)
	return false
