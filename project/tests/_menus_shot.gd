extends SceneTree
## dev: the drawn Workshop, Research and Logic windows. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(out + "_" + n + ".png")
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(60.0)
		main.craft_open = true
	if f == 50:
		_shot("workshop")
		main.craft_open = false
		main.camp.parts.append({"t": "research_lab_mk1", "x": 0, "y": 0, "rot": 0, "hp_left": 100.0, "sid": 0})
		for t in ["autocannon_20mm", "winch_m_scrap", "pp_seat_bucket", "radar_s", "battery_m_salvaged"]:
			if Catalog.parts.has(t):
				main.econ.stock.append(main.stock_ent(t, 50.0, 100.0))
		main.research.start_reverse("winch_m_scrap")
		main.research.rp = 12.0
		main.research_open = true
	if f == 80:
		_shot("research")
		main.research_open = false
		var y := 6
		for t in ["comparator", "math_unit", "controller_basic"]:
			if Catalog.parts.has(t):
				main.parts.append({"t": t, "x": 0, "y": y, "rot": 0, "hp_left": 10.0})
				y += 1
		print("MENUS logic parts: %d" % main.logic_parts().size())
		main.logic_open = true
	if f == 110:
		_shot("logic")
		quit()
	return false
