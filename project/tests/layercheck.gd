extends SceneTree
## draw order: [ and ] (or Alt+wheel) over any part bump it back / forward just past the nearest thing it overlaps
## (another part, a wheel, the driver), one step a press; a wheel can go in front of a panel that is in front of it;
## with nothing under the mouse the keys set the layer for the part in hand. The view draws by that order.
## Run: godot --headless --path project --script res://tests/layercheck.gd
var main: Node
var f := 0
var fails := []
var gi := -1
var back: Dictionary = {}
func _check(ok: bool, what: String) -> void:
	print(("LAYERCHECK PASS  " if ok else "LAYERCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		main.mode = "build"
		main.build_target = "rig"
		# a wheel, and a plate laid over it
		var wheel: Dictionary = {}
		var wc := Vector2.ZERO
		for p in main.parts:
			if Parts.is_wheel(String(p.t)):
				wheel = p
				wc = Parts.center(p)
				break
		_check(not wheel.is_empty(), "the rig has a wheel")
		var pc: Vector2 = wc + Vector2(0.6, 0.0)   # the panel half over the wheel, half out past it
		var cell: Vector2 = pc / main.PG
		main.welds.append({"t": "plate_2x1_steel", "x": cell.x, "y": cell.y, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		var plate: Dictionary = main.welds[-1]
		_check(Parts.zof(plate, true) < Parts.zof(wheel, false), "a body panel starts behind the wheels")
		var on_plate: Vector2 = pc + Vector2(0.4, 0.0)
		main.bump_part(1, on_plate)
		_check(Parts.zof(plate, true) > Parts.Z_WHEEL, "] on the panel puts it in front of the wheel, one step")
		var z_after: float = Parts.zof(plate, true)
		main.bump_part(1, on_plate)
		_check(Parts.zof(plate, true) == z_after, "nothing more in front of it there: it stays")
		# now the wheel, under the panel's footprint: bump the wheel itself (point on the wheel's rim, off the plate)
		var rim: Vector2 = wc - Vector2(float(Parts.def(String(wheel.t)).get("wheel_r", 0.4)) - 0.05, 0.0)
		main.bump_part(1, rim)
		_check(Parts.zof(wheel, false) > Parts.zof(plate, true), "] on the wheel brings it back in front of the panel")
		main.bump_part(-1, rim)
		_check(Parts.zof(wheel, false) < Parts.zof(plate, true), "[ on the wheel puts it behind the panel again")
		var front_items: Array = main.vehicle_view._z_items(Parts.Z_WHEEL, INF, false)
		_check(front_items.any(func(it): return it[2] == "weld" and it[3] == plate), "the front pass draws the bumped panel")
		main.bump_part(-1, Vector2(-50, -50))
		_check(main.weld_layer == 0, "with nothing under the mouse, it sets the layer for the part in hand")
		# a panel bumped behind a plain grid part stays behind it once build mode is left (the cached art of the
		# rig's plain parts is drawn under everything, so that part must not be cached)
		gi = -1
		for i in main.parts.size():
			if main.vehicle_view._is_static(i):
				gi = i
				break
		_check(gi >= 0, "the rig has a plain (cacheable) grid part")
		var gc: Vector2 = Parts.center(main.parts[gi])
		main.welds.append({"t": "plate_1x1_steel" if Catalog.parts.has("plate_1x1_steel") else "plate_2x1_steel", "x": gc.x / main.PG, "y": gc.y / main.PG, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		back = main.welds[-1]
		main.vehicle_view.welds = main.welds
		main.bump_part(-1, gc)
		main.bump_part(-1, gc)
		_check(Parts.zof(back, true) < Parts.Z_GRID, "[ on a panel over a grid part puts it behind that part")
		main._key_event(KEY_B)
	if f == 50:
		_check(main.mode != "build", "build mode left")
		_check(main.welds.any(func(w): return w.t == back.t and w.get("z", null) != null and float(w.z) < Parts.Z_GRID), "the panel keeps its place in the order after build")
		_check(not main.vehicle_view._static.has(gi), "the grid part in front of it is not in the cached art (drawn in order instead)")
		var items: Array = main.vehicle_view._z_items(-INF, Parts.Z_WHEEL, true)
		var iw: int = items.find_custom(func(it): return it[2] == "weld" and float(it[0]) < Parts.Z_GRID)
		var ig: int = items.find_custom(func(it): return it[2] == "grid" and it[3] == gi)
		_check(iw >= 0 and ig > iw, "outside build the panel is drawn before (behind) the grid part")
		print("LAYERCHECK OK" if fails.is_empty() else "LAYERCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
