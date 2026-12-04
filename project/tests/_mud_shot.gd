extends SceneTree
## dev: drive the starter up the muddy slope at 638 m in low range (as the soak autopilot does) and watch.
## -- --out=<prefix> [--x=625]
var main: Node
var f := 0
var out := ""
var x0 := 625.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--x="):
			x0 = float(a.substr(4))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_D
	e.physical_keycode = KEY_D
	e.pressed = down
	Input.parse_input_event(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(x0)
		main.drivetrain["low"] = true
		main.apply_drivetrain()
		main.zoom = 1.6
	if f == 40:
		_key(true)
	if f % 60 == 0 and f > 40:
		var st: Dictionary = main.sim.vehicle_state()
		print("MUD t=%.0fs x=%.1f angle=%.2f vel=%s wheels %s" % [f / 60.0, st.pos.x, st.angle, st.vel, str(st.wheels.map(func(w): return [w.get("ground", ""), snappedf(float(w.get("slip", 0.0)), 0.01), w.get("contact", "?")]))])
	if f == 400:
		root.get_viewport().get_texture().get_image().save_png(out + "_mud1.png")
	if f == 900:
		root.get_viewport().get_texture().get_image().save_png(out + "_mud2.png")
		_key(false)
		quit()
	return false
