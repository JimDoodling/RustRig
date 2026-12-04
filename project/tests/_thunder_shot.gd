extends SceneTree
## dev: a lightning strike at night, mid-flash. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.settings.values["time_of_day"] = "night"
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(main.dev_find_biome("forest"))
	if f == 80:
		main.events.dev_thunder(true)
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_dark.png")
		main.events.strike(main.sim.vehicle_state().pos.x + 14.0)
	if f == 141 or f == 143:
		print("THUNDER f%d flash %.2f mod %s" % [f, main.events.flash, main.canvas_mod.color])
	if f == 143:
		root.get_viewport().get_texture().get_image().save_png(out + "_bolt.png")
		var hp0 := 0.0
		for p in main.parts:
			hp0 += float(p.get("hp_left", Parts.def(p.t).hp))
		main.events.strike(0.0, true)
		var hp1 := 0.0
		for p in main.parts:
			hp1 += float(p.get("hp_left", Parts.def(p.t).hp))
		print("THUNDER strike on the rig: hull %.0f -> %.0f" % [hp0, hp1])
		quit()
	return false
