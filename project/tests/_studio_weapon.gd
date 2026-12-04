extends SceneTree
## dev: the Asset Studio's Weapon box on a painted gun (pivot and muzzle marks on the preview)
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
		s.cur_dir = "res://art/parts"; s._fill_grid()
	if f == 20:
		for i in s.grid.item_count:
			var it: Dictionary = s.grid.get_item_metadata(i)
			if it.name == "pp_ballista.png":
				s.grid.select(i); s._on_grid_selected(i); break
	if f == 30:
		s._show_side("Data")
		print("WPN ref ", s._seat_ref, " id ", s._wpn_id(), " role ", Parts.def(s._wpn_id()).role if s._wpn_id() != "" else "-", " cur ", s.cur.get("name", "?"))
		print("WPN visible ", s.wpn_box.visible, " type ", s.wpn_type.selected, " look items ", s.wpn_look.item_count, " snd items ", s.wpn_snd.item_count)
		(s.wpn_piv[1] as SpinBox).value = 0.1
	if f == 45:
		root.get_viewport().get_texture().get_image().save_png(out + "/studio_weapon.png")
		quit()
	return false
