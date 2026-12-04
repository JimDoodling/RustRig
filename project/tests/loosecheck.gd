extends SceneTree
## loose parts in build mode: any part (the main body too) can hang loose in the air near the rig; leaving build mode
## the unjoined ones fall to the ground; coming back they float up above the rig again.
## Prints LOOSECHECK lines and "LOOSECHECK PASS" / "LOOSECHECK FAIL"
var main: Node
var f := 0
var fails := []
var n_parts := 0
var n_welds := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _check(ok: bool, what: String) -> void:
	print("LOOSECHECK %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails.append(what)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_free_build = true
		main._key_event(KEY_B)
	if f == 60:
		var st: Dictionary = main.sim.vehicle_state()
		var b: Rect2 = LooseParts.bounds(main)
		# the main body can be picked up and set down in the air above the rig, joined to nothing
		var r: int = Parts.root_part(main.parts)
		main.carry_cab = r
		main.build_rot = int(main.parts[r].get("rot", 0))
		var above: Vector2 = Vector2(st.pos) + Vector2(b.get_center().x, b.end.y + 2.0).rotated(st.angle)
		main.mouse_override = above
		var g: Dictionary = main._ghost_info(st)
		_check(bool(g.get("ok", false)), "the main body can hang in the air above the rig (%s)" % g.get("why", ""))
		main.mouse_override = Vector2(st.pos) + Vector2(40.0, 10.0)
		g = main._ghost_info(st)
		_check(not bool(g.get("ok", true)), "but not 40 m off (%s)" % g.get("why", ""))
		main.carry_cab = -1
		main.mouse_override = null
		# a free part set loose in the air stays put while building
		main.welds.append({"t": "crate_s_scrap", "x": b.get_center().x / Parts.PG, "y": b.end.y / Parts.PG + 4.0, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		main._rebuild()
		_check(main.welds.any(func(w): return w.t == "crate_s_scrap" and float(w.y) > b.end.y / Parts.PG + 3.0), "a loose part hangs in the air while you build")
		n_parts = main.parts.size()
		n_welds = main.welds.size()
		main._key_event(KEY_B)   # drive
		var drops: Array = main.wrecks.list.filter(func(w): return w.get("build_drop", false))
		_check(main.mode == "drive" and main.welds.size() == n_welds - 1, "leaving build, the loose part comes off the rig")
		_check(drops.size() >= 1 and drops.any(func(w): return w.parts.any(func(e): return e.t == "crate_s_scrap")), "and lies on the ground as lost parts to pick up")
	if f == 120:
		main._key_event(KEY_B)   # build again
		pass #("LOOSECHECK  after: mode %s welds %s stock crates %d grid_only %s lost now %s" % [main.mode, main.welds.map(func(w): return w.t), main.econ.stock.filter(func(e): return e.t == "crate_s_scrap").size(), Parts.grid_only("crate_s_scrap"), main.wrecks.list.filter(func(w): return w.kind == "lost").map(func(w): return [w.x, w.parts.size()])])
		var drops: Array = main.wrecks.list.filter(func(w): return w.get("build_drop", false) and not w.parts.is_empty())
		_check(drops.is_empty(), "coming back into build, the dropped pieces leave the ground")
		var b: Rect2 = LooseParts.bounds(main)
		var up: Array = main.welds.filter(func(w): return w.t == "crate_s_scrap")
		_check(up.size() == 1, "and float back onto the rig's build")
		# lift the main body clear into the air: the group on the wheels stays the rig, the body falls
		var r: int = Parts.root_part(main.parts)
		var body: String = main.parts[r].t
		var wheels0: int = main.parts.filter(func(p): return Parts.is_wheel(p.t)).size()
		var top := -999
		for p in main.parts:
			for c in Parts.cells(p):
				top = maxi(top, c.y)
		main.parts[r].y = top + 4
		main._rebuild()
		main._key_event(KEY_B)
		var wheels1: int = main.parts.filter(func(p): return Parts.is_wheel(p.t)).size()
		print("LOOSECHECK  body %s, wheels %d -> %d, parts left %d" % [body, wheels0, wheels1, main.parts.size()])
		_check(main.mode == "drive" and not main.parts.any(func(p): return p.t == body and int(p.y) == top + 4), "a body lifted off on its own falls")
		print("LOOSECHECK %s" % ("PASS" if fails.is_empty() else "FAIL: " + ", ".join(fails)))
		quit()
	return false
