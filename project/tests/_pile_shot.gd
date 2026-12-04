extends SceneTree
## dev: a row of dropped piles (scrap and materials) beside the rig. -- --out=<png>
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var x0: float = main.sim.vehicle_state().pos.x - 21.0
		var mats := [{"scrap_metal": 4}, {"stone": 12}, {"coal": 6}]
		for i in mats.size():
			main.wrecks.add(x0 + 2.3 * i, "pile", [], mats[i])
		for i in 4:
			main.wrecks.list.append(main.wrecks.make_wreck(x0 + 8.0 + 4.0 * i + 0.37 * i, ["field", "outpost", "cache", "lost"][i], 6))
		main.zoom = 1.6
	if f == 88:
		# hide any panel a stray key opened (this window takes the keyboard while it runs)
		for c in main.get_tree().root.find_children("*", "Control", true, false):
			if c is Control and c != main.hud and c.visible and c.size.x > 600.0:
				c.visible = false
	if f == 90:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				root.get_viewport().get_texture().get_image().save_png(a.substr(6))
		quit()
	return false
