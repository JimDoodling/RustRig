extends SceneTree
## dev: the weapons panel on the dash: fuel, each gun's belt and boxes, one gun made safe. -- --out=<prefix>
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
		main.welds.append({"t": "pp_gatling", "x": 1.0, "y": 3.2, "a": 0.0, "flip": false, "layer": 1})
		main.vehicle_view.welds = main.welds
	if f == 40:
		print("WEAPONS guns %d" % main.weapon_panel.guns().size())
		main.weapon_panel.toggle(1)
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_weapons.png")
		quit()
	return false
