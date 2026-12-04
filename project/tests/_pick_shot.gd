extends SceneTree
## dev: the pickaxe on foot: at rest, winding up, and at the strike with chips flying. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var hold: Node   # runs after main each frame and holds the swing pose (main sets it from the mouse)
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
	if f == 40:
		main._toggle_foot()
		main.tool = 1
		main.zoom = 3.0
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_rest.png")
	if f == 100:
		var s := GDScript.new()
		s.source_code = "extends Node\nvar vv\nvar ph := 0.3\nvar at := Vector2.ZERO\nfunc _process(_d):\n\tvv.pick_on = true\n\tvv.pick_phase = ph\n\tvv.pick_at = at\n"
		s.reload()
		hold = Node.new()
		hold.set_script(s)
		hold.process_priority = 10000
		hold.vv = main.vehicle_view
		root.add_child(hold)
	if f >= 100 and f < 170:
		var pp: Vector2 = main.sim.player_state().pos
		var at: Vector2 = pp + Vector2(1.4, -0.75)
		hold.at = at
		hold.ph = 0.3 if f < 125 else (0.5 if f < 130 else 0.66)
		if f == 120:
			root.get_viewport().get_texture().get_image().save_png(out + "_windup.png")
		if f == 127:
			root.get_viewport().get_texture().get_image().save_png(out + "_blow.png")
		if f == 130:
			main.vehicle_view.pick_debris(at, [ItemIcon.colour("topsoil"), Color("6e5238"), ItemIcon.colour("iron")], false)
		if f == 136:
			root.get_viewport().get_texture().get_image().save_png(out + "_strike.png")
	if f == 175:
		print("PICK ok debris=%d" % main.vehicle_view.debris.size())
		quit()
	return false
