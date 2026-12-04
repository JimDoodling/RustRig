extends SceneTree
## dev: a wildfire across the road ahead, wide and close. -- --out=<prefix>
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
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(400.0)
	if f == 40:
		main.events.wind_fixed = true
		main.events.wind = -0.6
		main.events.brush.get_fuel_at_x = func(_x): return 100.0
		main.events.brush.patchiness = 0.0
		main.events.start_fire(main.sim.vehicle_state().pos.x + 16.0)
		for k in 500:   # 25 s of fire: two fronts apart, ash between, a smoke bank
			main.events.brush._tick(BrushFireSystem.TICK)
		main.zoom = 0.55
	if f == 120:
		root.get_viewport().get_texture().get_image().save_png(out + "_fire_wide.png")
		main.zoom = 1.3
	if f == 170:
		root.get_viewport().get_texture().get_image().save_png(out + "_fire_close.png")
		quit()
	return false
