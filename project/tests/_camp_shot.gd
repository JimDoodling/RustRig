extends SceneTree
## dev: drive into the first roadside camp: a shot of the camp (wagons both sides, a walker), the trade panel with its
## rumour, then take the rumour and check the destination is set and its wreck exists. -- --out=<prefix>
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
		var k := 0
		while not main.roadside.camp_ok(k):
			k += 1
		print("CAMP first good camp ", k, " at ", int(Roadside.camp_x(k)))
		main.dev_teleport(Roadside.camp_x(k) - 3.0)
	if f == 60:
		main.zoom = 0.75
	if f == 150:
		root.get_viewport().get_texture().get_image().save_png(out + "_camp.png")
		var tr: Dictionary = main.trade.trader_at(main.sim.vehicle_state().pos.x)
		print("CAMP trader ", tr.get("kind", "none"), " ", tr.get("name", ""), " offers ", main.trade.offers(tr).size() if not tr.is_empty() else 0)
		if not tr.is_empty():
			main.trade_panel.open(tr)
	if f == 180:
		root.get_viewport().get_texture().get_image().save_png(out + "_camptrade.png")
		var tr2: Dictionary = main.trade_panel.tr
		if not tr2.is_empty():
			var n0: int = main.wrecks.list.size()
			main.roadside.head_there(int(tr2.k))
			var d: Dictionary = main.roadside.destination
			print("CAMP destination ", d.get("kind", "none"), " at ", int(d.get("x", 0.0)), " wrecks +", main.wrecks.list.size() - n0)
	if f == 210:
		root.get_viewport().get_texture().get_image().save_png(out + "_campdest.png")
		quit()
	return false
