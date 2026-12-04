extends SceneTree
## dev: the part-find pop-ups: a discovery card and Found chips (one found three times). -- --out=<prefix>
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
		main.dev_teleport(60.0)
		main.testing = false
		main.part_found("autocannon_20mm", 2)
		main.part_found("plate_2x1_scrap", 1)
	if f == 40:
		main.part_found("plate_2x1_scrap", 2)
		main.part_found("wheel_salvage_r50", 3)
	if f == 50:
		main.part_found("plate_2x1_scrap", 1)
		main.part_found("autocannon_20mm", 3)   # found before, not learned: a chip
	if f == 80:
		print("FIND found=%d fresh-card=%d chips=%d" % [main.research.found.size(), main.part_popup._big.size(), main.part_popup._chips.size()])
		root.get_viewport().get_texture().get_image().save_png(out + ".png")
		quit()
	return false
