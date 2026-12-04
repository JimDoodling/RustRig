extends SceneTree
## dev: the Asset Studio's settings tab and placement markers on a raider car (axles in raiders.json)
var s: Control
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		s.cur_dir = "res://art/raiders"; s._fill_grid()
	if f == 20:
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "car_1.png":
				s.grid.select(i); s._on_grid_selected(i); break
		s._open_current()
	if f == 35:
		s._show_side("Data")
	if f == 40:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_settings.png")
		quit()
	return false
