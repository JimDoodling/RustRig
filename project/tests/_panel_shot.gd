extends SceneTree
## dev: weld body panels over the starter rig (front layer, covering its modules) and shoot it beside the bare rig,
## plus a contact sheet of every body panel in the catalog. -- --out=<prefix>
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
		var n := 0
		for id in Catalog.parts:
			if String(id).begins_with("pp_panel_"):
				n += 1
				if not Parts.weldable(String(id)):
					print("PANEL not weldable ", id)
		print("PANEL catalog has ", n, " body panels")
	if f == 60:
		main.zoom = 2.2
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_bare.png")
		var lo := Vector2i(999, 999)
		var hi := Vector2i(-999, -999)
		for p in main.parts:
			for c in Parts.cells(p):
				lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
				hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		print("PANEL rig cells ", lo, " .. ", hi)
		var mid := Vector2((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5 + 0.5)
		# a van body side over the whole bed and engine, a door over the cab
		main.welds.append({"t": "pp_panel_shell_van", "x": mid.x - 0.5, "y": mid.y, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
		main.welds.append({"t": "pp_panel_door_military", "x": hi.x - 0.5, "y": mid.y + 0.4, "a": 0.0, "flip": false, "layer": 1, "hp_left": 30.0})
		main.vehicle_view.welds = main.welds
		main._rebuild()
	if f == 170:
		root.get_viewport().get_texture().get_image().save_png(out + "_clad.png")
		quit()
	return false
