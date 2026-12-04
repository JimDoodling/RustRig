extends SceneTree
## dev: a trading post, its trade panel, and a parked caravan
##   godot --path project --resolution 1600x900 -s tests/_trade_shot.gd -- --out=<prefix>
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
		main.dev_teleport(main.trade.post_x(0) + 2.0)
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_post.png")
		main.econ.cargo["scrap_metal"] = 240
		main.econ.stock.append({"t": "wheel_scrap_s", "stars": 1})
		var st: Dictionary = main.sim.vehicle_state()
		main.trade_panel.open(main.trade.trader_at(float(st.pos.x)))
	if f == 150:
		root.get_viewport().get_texture().get_image().save_png(out + "_panel.png")
		main.trade_panel.close()
		var st: Dictionary = main.sim.vehicle_state()
		main.trade.spawn_caravan(float(st.pos.x) + 1500.0)
		main.dev_teleport(float(st.pos.x) + 1490.0)
	if f == 270:
		root.get_viewport().get_texture().get_image().save_png(out + "_caravan.png")
		quit()
	return false
