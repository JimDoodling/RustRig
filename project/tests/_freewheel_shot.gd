extends SceneTree
## snap is off by default; a wheel set down off the grid works if its hub hangs below the deck (driveline): the sim
## gets a real wheel for it, it isn't dropped as floating, and the drawn driveline reaches it. Too low, or up in the
## deck, it is refused.
## Run: godot --headless --path project --script res://tests/freewheelcheck.gd
var main: Node
var f := 0
var fails := []
var n0 := 0
var wt := ""
func _check(ok: bool, what: String) -> void:
	print(("FREEWHEEL PASS  " if ok else "FREEWHEEL FAIL  ") + what)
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
		_check(not main.snap_on, "build snap is off by default")
		for p in main.parts:
			if Parts.def(String(p.t)).role == "wheel":
				wt = String(p.t)
				break
		_check(wt != "", "the rig has a wheel type to copy (%s)" % wt)
		var xs := []
		for p in main.parts:
			if not Parts.is_wheel(String(p.t)):
				xs.append(Parts.rig_rect(p).get_center().x)
		var mx: float = (xs.min() + xs.max()) * 0.5
		var deck: float = Parts.deck_bottom_at(main.parts, mx)
		var r: float = float(Parts.def(wt).wheel_r)
		_check(Parts.free_wheel_why(main.parts, wt, Vector2(mx, deck - r * 0.8)) == "", "a hub just under the deck is fine")
		_check(Parts.free_wheel_why(main.parts, wt, Vector2(mx, deck + 0.2)) != "", "a hub up in the deck is refused")
		_check(Parts.free_wheel_why(main.parts, wt, Vector2(mx, deck - r - 3.0)) != "", "a hub far below the deck is refused")
		n0 = main.sim.vehicle_state().wheels.size()
		var hub := Vector2(mx, deck - r * 0.9)
		main.welds.append({"t": wt, "x": hub.x / Parts.PG, "y": hub.y / Parts.PG, "a": 0.0, "flip": false, "layer": 1, "hp_left": Parts.def(wt).hp})
		main.vehicle_view.welds = main.welds
		main._drop_floating_welds()
		_check(main.welds.any(func(w): return String(w.t) == wt), "the free wheel isn't dropped as floating")
		main.dev_teleport(main.sim.vehicle_state().pos.x)
	if f == 60:
		var n1: int = main.sim.vehicle_state().wheels.size()
		_check(n1 == n0 + 1, "the sim has a real wheel for it (%d -> %d)" % [n0, n1])
		main.vehicle_view.sim_src = main.sim_src
		main.vehicle_view.sim_wheel_t = main.sim_wheel_t
		var cw: Array = main.vehicle_view._chassis_wheels()
		_check(cw.any(func(w): return int(w[4]) in main.sim_wheel_t), "the drawn driveline reaches the free wheel (%d chassis wheels)" % cw.size())
		pass
		pass
	if f == 140:
		main.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
