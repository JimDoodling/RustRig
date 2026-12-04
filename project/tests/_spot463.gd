extends SceneTree
## dev: drive the starter from 440 m through the 463 m spot the soak sometimes stalls at; log position and contacts
var main: Node
var f := 0
var last_x := 0.0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.dev_teleport(440.0)
		var e := InputEventKey.new()
		e.keycode = KEY_D
		e.physical_keycode = KEY_D
		e.pressed = true
		Input.parse_input_event(e)
	if f > 30 and f % 30 == 0:
		var st: Dictionary = main.sim.vehicle_state()
		var c: Array = main.sim.rig_contacts()
		print("SPOT f=%d x=%.2f y=%.2f angle=%.2f vel=%s contacts=%s" % [f, st.pos.x, st.pos.y, st.angle, st.vel, str(c.map(func(k): return [k[0], snapped(k[1], Vector2(0.01, 0.01)), main.parts[main.src_of(k[2])].t if main.src_of(k[2]) >= 0 else k[2]]))])
	if f == 20:
		var line := ""
		for k in range(0, 24):
			var x := 456.0 + k * 0.5
			line += "%.1f:%.2f " % [x, main.sim.surface_height(x)]
		print("SPOT ground before: ", line)
	if f == 650:
		var line := ""
		for k in range(0, 24):
			var x := 456.0 + k * 0.5
			var gt: Vector2 = main.sim.ground_top(x, main.sim.surface_height(x) + 1.5)
			line += "%.1f:%.2f%s " % [x, gt.x, "r" if main.sim.rut_at(x) > 0.03 else ""]
		print("SPOT ground now:    ", line)
		print("SPOT outposts ", str(main.combat.outposts.map(func(o): return [o.x, o.get("variant", ""), o.dead])))
	if f == 345 or f == 560:
		root.get_viewport().get_texture().get_image().save_png("C:/Users/jimew/AppData/Local/Temp/claude/0120923be45011c0/12aa658e-25ba-4fae-80c9-b57820e6a596/scratchpad/spot_%d.png" % f)
		print("SPOT raiders ", str(main.combat.raiders.map(func(r): return [snapped(r.pos, Vector2(0.1, 0.1)), r.kind, r.hp])))
	if f == 900:
		quit()
	return false
