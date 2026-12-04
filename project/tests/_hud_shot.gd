extends SceneTree
## dev: the status and cargo panels with a few salvaged parts. -- --out=<png>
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
		for t in ["autocannon_20mm", "winch_m_scrap", "radar_s"]:
			if Catalog.parts.has(t):
				main.econ.stock.append(main.stock_ent(t, 50.0 + randf() * 50.0, 100.0))
		main.parts[0]["hp_left"] = 1.0
	if f == 60:
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
