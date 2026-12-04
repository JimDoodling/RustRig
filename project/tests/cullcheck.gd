extends SceneTree
## the world behind the frontier is forgotten: dig a hole and leave a wreck near the start, push the frontier 3 km on,
## and Main.cull_behind drops the dug chunk (gone from the save's terrain), the wreck, and nothing ahead of the cut.
## Run: godot --headless --path project --script res://tests/cullcheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("CULLCHECK PASS  " if ok else "CULLCHECK FAIL  ") + what)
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
		main.dev_teleport(300.0)
	if f == 60:
		var g: float = main.sim.surface_height(305.0)
		main.sim.dig(Vector2(305.0, g - 0.5), 1.2, 50.0, 5.0)
		_check(main.sim.export_terrain().size() > 0, "digging marks a chunk for the save (%d)" % main.sim.export_terrain().size())
		main.wrecks.list.append({"x": 320.0, "y": null, "kind": "field", "parts": [], "mats": {"scrap_metal": 3}})
		main.wrecks.list.append({"x": 2900.0, "y": null, "kind": "field", "parts": [], "mats": {"scrap_metal": 3}})
		main.dev_teleport(3000.0)
		main.road_log.counts["max_x"] = 3000.0
	if f == 120:
		var n: int = main.cull_behind()
		_check(n > 0, "culling drops things behind the frontier (%d)" % n)
		var dug := false
		for k in main.sim.export_terrain().keys():
			if int(k) * 32 * 0.25 < 400.0:
				dug = true
		_check(not dug, "the dug chunk 2.7 km back is forgotten: not in the save")
		var near := false
		var far := false
		for w in main.wrecks.list:
			if is_equal_approx(float(w.x), 320.0):
				near = true
			if is_equal_approx(float(w.x), 2900.0):
				far = true
		_check(not near, "the wreck left 2.7 km back is gone")
		_check(far, "a wreck 100 m back (inside the kept stretch) stays")
		var ahead: float = main.sim.surface_height(3010.0)
		_check(ahead > -50.0, "the land around the rig is still there (%.1f m)" % ahead)
		var back: float = main.sim.surface_height(305.0)
		_check(back > -50.0, "going back, the land regenerates from the seed (%.1f m at 305 m)" % back)
		print("CULLCHECK OK" if fails.is_empty() else "CULLCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
