extends SceneTree
## turning the rig round and going back: the layout mirrors (twice is the original), the rig drives west in its
## forward gears, the turn saves, and wrecks set aside far behind come back on a return trip.
## Prints TURNCHECK lines and "TURNCHECK PASS" / "TURNCHECK FAIL"
var main: Node
var f := 0
var fails := []
var x0 := 0.0
var before: Array = []
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _check(ok: bool, what: String) -> void:
	print("TURNCHECK %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails.append(what)
func _layout() -> Array:
	return main.parts.map(func(p): return [p.t, p.x, p.y, int(p.get("rot", 0)), bool(p.get("flip", false))])
func _press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.econ.cargo["diesel"] = 60
	if f == 80:
		before = _layout()
		var welds0: Array = main.welds.map(func(w): return [w.t, float(w.x), float(w.a)])
		main._key_event(KEY_SLASH)
		_check(main.facing == -1.0 and main.sim.get_facing() == -1.0, "the rig faces west")
		# every cell lands on its mirror image across the rig's middle
		var lo := 99999
		var hi := -99999
		for p in main.parts:
			for c in Parts.cells(p):
				lo = mini(lo, c.x)
				hi = maxi(hi, c.x)
		var ok := true
		for i in before.size():
			var b: Array = before[i]
			var p: Dictionary = main.parts[i]
			var w: int = Parts.dims(p).x
			if int(p.x) + w - 1 != lo + hi - int(b[1]) or int(p.y) != int(b[2]) or bool(p.flip) == bool(b[4]):
				ok = false
		_check(ok, "each part sits at its mirror place, flipped")
		var wok := true
		for i in welds0.size():
			if absf(float(main.welds[i].x) + float(welds0[i][1]) - float(lo + hi)) > 0.01:
				wok = false
		_check(wok, "welded panels mirror across too (%d)" % welds0.size())
		main.sim.set_facing(-1.0)
		var d: Dictionary = bytes_to_var(var_to_bytes({"facing": main.facing}))
		_check(float(d.facing) == -1.0, "the facing goes in the save")
	if f == 140:
		x0 = main.sim.vehicle_state().pos.x
		_press(KEY_A, true)
	if f == 420:
		_press(KEY_A, false)
		var st: Dictionary = main.sim.vehicle_state()
		var gs: Dictionary = main.sim.gearbox_state()
		var went: float = x0 - float(st.pos.x)
		_check(went > 15.0, "it drives west (%.1f m)" % went)
		_check(int(gs.gear) >= 2, "in its forward gears, shifting up (gear %d)" % int(gs.gear))
	if f == 421:
		_press(KEY_SPACE, true)
	if f == 600:
		_press(KEY_SPACE, false)
		print("TURNCHECK (turning back: '%s')" % TurnAround.blocked(main))
		main._key_event(KEY_SLASH)
		_check(main.facing == 1.0 and _layout() == before, "turning round again gives back the rig as built")
		if _layout() != before:
			print("TURNCHECK  before ", before, "
TURNCHECK  after  ", _layout())
		# return trips: wrecks set aside far behind come back when the rig nears them
		var far := {"x": main.ref_pos.x - 5000.0, "y": null, "kind": "field", "parts": [{"t": "plate_4x1_scrap", "stars": 1}], "mats": {}}
		main.wrecks.shelve([far])
		_check(not main.wrecks.list.has(far), "a far wreck is shelved, out of the list")
		var d2: Dictionary = bytes_to_var(var_to_bytes({"a": main.wrecks.archive}))
		_check(d2.a.size() == main.wrecks.archive.size(), "the shelf saves")
		main.wrecks.unshelve(float(far.x) + 200.0)
		_check(main.wrecks.list.has(far), "and comes back on a return trip")
		print("TURNCHECK %s" % ("PASS" if fails.is_empty() else "FAIL: " + ", ".join(fails)))
		quit()
	return false
