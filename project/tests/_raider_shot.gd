extends SceneTree
## painted raiders in game: a line-up of raider buggies (every body type), a warlord battle wagon and each drone type,
## parked beside the rig so they show up close; then a screenshot (and optionally a movie of them driving in)
##   godot --path project --resolution 1600x900 -s tests/_raider_shot.gd -- --out=<png> [--drive]
var main: Node
var f := 0
var out := ""
var drive := false
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a == "--drive": drive = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		if OS.get_cmdline_user_args().has("--night"):
			main.settings.values["time_of_day"] = "night"   # (not saved)
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var st: Dictionary = main.sim.vehicle_state()
		var x0: float = st.pos.x + 9.0
		for k in 6:
			main.combat.spawn_raider(x0 + k * 4.2, null)
		var w: Dictionary = main.combat.spawn_raider(x0 + 28.0, null, Combat.WARLORD_SIZE)
		w["boss"] = 1
		var gy: float = main.sim.surface_height(x0)
		for k in 4:
			main.combat.drones.append(main.combat.make_drone(["scout", "gunship", "bomber", "hunter"][k], Vector2(x0 + 2.0 + k * 5.0, gy + 6.0)))
		main.zoom = 1.4
	if f > 20 and not drive:
		# hold them still for the picture
		for d in main.combat.drones:
			d.cool = 9.0
		for r in main.combat.raiders:
			r.cool = 9.0
	if f == 100 and OS.get_cmdline_user_args().has("--blast"):
		# rock them about as a firefight would (physics only, no damage): a blast under each one's tail
		for r in main.combat.raiders:
			main.sim.explode(Vector2(r.pos) + Vector2(-1.2, -0.6), 2.4, 30.0)
	if f == 140:
		var cam: Camera2D = root.get_viewport().get_camera_2d()
		root.get_viewport().get_texture().get_image().save_png(out)
		print("RAIDERSHOT raiders %d drones %d" % [main.combat.raiders.size(), main.combat.drones.size()])
		if not drive:
			quit()
	if f >= 420:
		quit()
	return false
