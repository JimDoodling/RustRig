extends SceneTree
## hitchhikers: a traveller waits by the road; with only the driver's seat they can't ride; weld on a milk crate and
## they climb aboard; drop them at their stop and they pay (scrap metal, often a part); the save keeps them aboard.
## Run: godot --headless --path project --script res://tests/hitchcheck.gd
var main: Node
var f := 0
var fails := []
var k := 0
var scrap0 := 0
func _check(ok: bool, what: String) -> void:
	print(("HITCHCHECK PASS  " if ok else "HITCHCHECK FAIL  ") + what)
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
		while not main.hitch.spot_ok(k):
			k += 1
		_check(Hitch.hitch_x(k) > 1500.0 and Hitch.hitch_x(k + 1) > Hitch.hitch_x(k) + 1000.0, "travellers wait a few km apart (%.0f, %.0f m)" % [Hitch.hitch_x(k), Hitch.hitch_x(k + 1)])
		main.dev_teleport(Hitch.hitch_x(k) - 2.0)
	if f == 80:
		var x: float = main.sim.vehicle_state().pos.x
		_check(main.hitch.waiting_at(x) == k, "parked beside them, the traveller is there")
		main.hitch.talk(x)
		_check(main.hitch.aboard.is_empty(), "with only the driver's seat, they can't ride")
		var seat := -1
		for i in main.parts.size():
			if Parts.def(main.parts[i].t).role == "cockpit":
				seat = i
		var sp: Vector2 = Parts.center(main.parts[seat]) / Parts.PG
		main.welds.append({"t": "pp_chair_crate_red", "x": sp.x - 2.0, "y": sp.y - 0.2, "a": 0.0, "flip": false, "layer": 0, "hp_left": 30.0})
		main.vehicle_view.welds = main.welds
		main.hitch.talk(x)
		_check(not main.hitch.aboard.is_empty(), "with a milk crate welded on, they climb aboard (%s)" % str(main.hitch.aboard))
	if f == 100:
		_check(main.vehicle_view.passenger_at != Vector2.INF, "they're drawn sat on the crate")
		var data: Dictionary = main.hitch.to_save()
		main.hitch.aboard = {}
		main.hitch.from_save(data)
		_check(not main.hitch.aboard.is_empty(), "the save keeps them aboard")
		scrap0 = int(main.econ.cargo.get("scrap_metal", 0))
		main.dev_teleport(float(main.hitch.aboard.dest) - 3.0)
		var e := InputEventKey.new()
		e.keycode = KEY_SPACE
		e.physical_keycode = KEY_SPACE
		e.pressed = true
		Input.parse_input_event(e)   # brake at their stop, as a player would on a slope
	if f == 299:
		var st2: Dictionary = main.sim.vehicle_state()
		print("HITCHCHECK debug x=%.1f dest=%s vel=%s mode=%s" % [st2.pos.x, str(main.hitch.aboard.get("dest", -1)), st2.vel, main.mode])
	if f == 300:
		_check(main.hitch.aboard.is_empty() and main.hitch.done.has(k), "at their stop they hop off")
		_check(int(main.econ.cargo.get("scrap_metal", 0)) > scrap0, "and pay (%d -> %d scrap metal)" % [scrap0, int(main.econ.cargo.get("scrap_metal", 0))])
		print("HITCHCHECK OK" if fails.is_empty() else "HITCHCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
