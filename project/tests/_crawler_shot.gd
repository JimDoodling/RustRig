extends SceneTree
## dev: the Crawler Coupe preset (a tracked car) up close, to look at the track's suspension. -- --out=<png>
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
		main.dev_free_build = true
		main.research.salvage = false
		for id in Catalog.nodes:
			main.research.done[id] = true
	if f == 30:
		main._key_event(KEY_B)
	if f == 40:
		var e: Dictionary = {"id": "preset_crawler_coupe", "name": "Crawler Coupe", "json": "preset_crawler_coupe.json"}
		main.load_preset(PresetPicker.rows(e), e.name)
	if f == 70:
		main._key_event(KEY_B)
	if f == 100 and "--weld_test" in OS.get_cmdline_user_args():
		main.welds.append({"t": "pp_car_armour_fastback", "x": 5.0, "y": 6.5, "a": 0.0, "flip": false, "layer": 1})
		main.vehicle_view.welds = main.welds
	if f == 140:
		main.zoom = 3.2
	if f == 170:
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--out="):
				root.get_viewport().get_texture().get_image().save_png(a.substr(6))
		quit()
	return false
