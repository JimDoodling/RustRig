extends SceneTree
## dev: find level mud, drive the starter through it in low range, back up, and shoot the ruts it left.
## -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var mx := NAN
var high := false
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a == "--high":
			high = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func _find_mud() -> float:
	var sim = main.sim
	var x := 300.0
	while x < 40000.0:
		var ok := true
		for dx in [-4.0, 0.0, 4.0, 8.0, 12.0, 16.0]:
			var h: float = sim.surface_height(x + dx)
			if sim.ground_material(Vector2(x + dx, h - 0.15)) != "Mud" or absf(sim.surface_height(x + dx + 2.0) - h) > 0.4:
				ok = false
				break
		if ok:
			return x
		x += 4.0
	return NAN
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		mx = _find_mud()
		print("RUT mud at %.0f" % mx)
		main.dev_teleport(mx)
		main.drivetrain["low"] = not high
		main.apply_drivetrain()
		main.zoom = 1.9
	if f == 60:
		root.get_viewport().get_texture().get_image().save_png(out + "_rut0.png")
		_key(KEY_D, true)
	if f % 20 == 0 and f > 60 and f < 300:
		var st: Dictionary = main.sim.vehicle_state()
		print("RUT t=%.0fs x=%.1f clods %d gear %s wheels %s" % [f / 60.0, st.pos.x, st.clods.size(), str(st.get("gear", "?")), str(st.wheels.map(func(w): return [w.get("ground", ""), snappedf(float(w.get("rut", 0.0)), 0.01), snappedf(float(w.get("spin", 0.0)), 0.1)]))])
	if f == 150 or f == 200:
		root.get_viewport().get_texture().get_image().save_png(out + "_spin%d.png" % f)
	if f == 300:
		_key(KEY_D, false)
		_key(KEY_A, true)
	if f == 480:
		_key(KEY_A, false)
	if f == 560:
		root.get_viewport().get_texture().get_image().save_png(out + "_rut1.png")
		quit()
	return false
