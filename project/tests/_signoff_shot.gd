extends SceneTree
## dev: the Asset Studio grid with its sign-off tick boxes, one unticked
##   godot --path project --resolution 1600x900 -s tests/_signoff_shot.gd -- --out=<dir>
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
	if f == 10:
		var f1: Dictionary = s.grid.get_item_metadata(1)
		Signoff.set_signed(String(f1.path), false)
		s.grid.select(1); s._on_grid_selected(1); s.grid.queue_redraw()
	if f == 60:
		root.get_viewport().get_texture().get_image().save_png(out + "/signoff_grid.png")
		var f1: Dictionary = s.grid.get_item_metadata(1)
		Signoff.set_signed(String(f1.path), true)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Signoff.FILE))
		return true
	return false
