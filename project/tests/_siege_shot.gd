extends SceneTree
## dev: drive up to the first mobile city: a wide shot and the trade panel. -- --out=<prefix>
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
		main.dev_teleport(main.city.city_x(0) - 30.0)
	if f == 60:
		main.zoom = 0.4
		main.city.start_siege(0)
		main.combat.set_process(true)
	if f == 61 or f == 200:
		print("SIEGE f%d raiders %s rig %.0f city %.0f" % [f, main.combat.raiders.map(func(r): return [int(r.pos.x), r.get("besiege_city", -1), int(r.hp)]), main.sim.vehicle_state().pos.x, main.city.city_x(0)])
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out + "_siege.png")
		quit()
		main.dev_teleport(main.city.city_x(0))
	if f == 200:
		var tr: Dictionary = main.trade.trader_at(main.sim.vehicle_state().pos.x)
		print("CITY trader ", tr.get("kind", "none"), " ", tr.get("name", ""), " offers ", main.trade.offers(tr).size() if not tr.is_empty() else 0)
		if not tr.is_empty():
			main.trade_panel.open(tr)
	if f == 230:
		root.get_viewport().get_texture().get_image().save_png(out + "_citytrade.png")
		quit()
	return false
