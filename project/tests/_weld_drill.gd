extends SceneTree
## dev: the Auger Drill welded onto the rig (off the grid) deploys, drills down and brings up ore. -- --out=<png>
var main: Node
var f := 0
var w: Dictionary
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.research.salvage = false
		for id in Catalog.nodes:
			main.research.done[id] = true
		main.dev_free_build = true
		main.build_cat = Parts.CATEGORIES.find(Parts.category("pp_auger"))
		main.build_sel = main.build_list().find("pp_auger")
		print("WDRILL free_place %s" % main.free_place())
		var minx := 99
		for p in main.parts:
			minx = mini(minx, int(p.x))
		var top := 0
		for p in main.parts:
			if int(p.x) <= minx + 1 and not Parts.is_wheel(p.t):
				top = maxi(top, int(p.y) + Parts.dims(p).y)
		w = {"t": "pp_auger", "x": float(minx) + 1.5, "y": float(top) + 0.0, "a": 0.0, "flip": false, "layer": 1}   # on the rear deck
		main.welds.append(w)
		main.vehicle_view.welds = main.welds
		main._toggle_drill()
	if f == 105:
		main.zoom = 5.0
	if f == 110:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				root.get_viewport().get_texture().get_image().save_png(a.substr(6).replace(".png", "_early.png"))
	if f == 600:
		print("WDRILL ext %.2f len %.2f arms %d" % [float(w.get("ext", 0.0)), float(w.get("len", 0.0)), main.drill_arms().size()])
		main.zoom = 2.2
	if f == 640:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				root.get_viewport().get_texture().get_image().save_png(a.substr(6))
		quit()
	return false
