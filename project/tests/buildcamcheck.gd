extends SceneTree
## build mode: the view holds still while parts go on and come off. It used to follow the rig's centre of mass,
## so the whole rig jumped on screen at every click.
## Run: godot --headless --path project --script res://tests/buildcamcheck.gd
var main: Node
var f := 0
var fails := []
var cam0 := Vector2.ZERO
var com0 := Vector2.ZERO
func _check(ok: bool, what: String) -> void:
	print(("BUILDCAMCHECK ok   " if ok else "BUILDCAMCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _key(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.pressed = true
	main._unhandled_input(ev)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		_key(KEY_B)
	if f == 60:
		_check(main.mode == "build", "B goes into build mode")
		# the driveline's buttons (Connect wheels) are always up in build mode, docked on the screen's left side
		var tool = null
		for c in main.vehicle_view.get_children():
			if c is DrivelineTool:
				tool = c
		var pop: Control = tool._pop if tool != null else null
		var vr: Rect2 = main.get_viewport().get_visible_rect()
		_check(pop != null and pop.visible and vr.encloses(pop.get_global_rect()) and pop.get_global_rect().position.x < 40.0, "Connect wheels is up on the left side of the screen (%s)" % (pop.get_global_rect() if pop != null else "none"))
		tool._btn_connect.pressed.emit()
		_check(tool.connecting, "and its button starts connecting wheels")
		tool._deselect()
		# the suspension is set from the same box
		tool._susp["stiff"][0].value = 1.6
		_check(is_equal_approx(float(main.suspension.get("stiff", 0.0)), 1.6), "its Stiff slider sets the suspension (%s)" % main.suspension.get("stiff"))
		tool._susp["stiff"][0].value = 1.0
		var wt := ""
		for p in main.parts:
			if Parts.def(String(p.t)).role == "wheel":
				wt = String(p.t)
		var xs := []
		for p in main.parts:
			xs.append(Parts.rig_rect(p).get_center().x)
		cam0 = main.camera.position
		com0 = main.sim.vehicle_state().com
		# a wheel set down loose off the rig's end, and a second one: the centre of mass moves, the view mustn't
		for dx in [2.0, 3.5]:
			var at := Vector2(xs.min() - dx, -1.5) / Parts.PG
			main.welds.append({"t": wt, "x": at.x, "y": at.y, "a": 0.0, "flip": false, "layer": 1, "hp_left": Parts.def(wt).hp, "drive": false})
		main.vehicle_view.welds = main.welds
		main._rebuild()
	if f == 90:
		var com1: Vector2 = main.sim.vehicle_state().com
		_check(absf(com1.x - com0.x) > 0.1, "placing parts moved the centre of mass (%.2f m)" % (com1.x - com0.x))
		_check(absf(main.camera.position.x - cam0.x) < 0.5, "the view didn't jump sideways (%.2f px)" % (main.camera.position.x - cam0.x))
		var h0: float = _ride(0.0)
		var h1: float = _ride(0.4)
		_check(h1 - h0 > 0.2, "Ride at its top setting lifts the rig visibly on its springs (%.2f m)" % (h1 - h0))
		print("BUILDCAMCHECK OK" if fails.is_empty() else "BUILDCAMCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false

## the starter rig settled on flat ground with ride height `lift`: how high its chassis sits
func _ride(lift: float) -> float:
	var s = IronSim.new()
	root.add_child(s)
	s.init_world(1)
	var x := 20.0
	while x < 2000.0:
		var h0: float = s.surface_height(x - 6.0)
		if absf(s.surface_height(x + 6.0) - h0) < 0.25 and absf(s.surface_height(x) - h0) < 0.25:
			break
		x += 4.0
	s.set_rig_suspension(1.0, 1.0, lift)
	s.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(x, s.surface_height(x) + 1.5), 0.0)
	for i in 360:
		s.step(1.0 / 60.0)
	var y: float = float(s.vehicle_state().pos.y) - s.surface_height(x)
	s.queue_free()
	return y
