extends SceneTree
## dev: the cargo grid with a mix of cargo, one stack in hand. -- --out=<prefix>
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
		main.econ.cargo = {"scrap_metal": 64, "scrap_plate": 12, "coal": 20, "diesel": 35, "iron_gear": 4, "iron_rod": 4, "bolts": 8, "copper_wire": 6, "ammo_mg": 6, "wood": 9, "clay": 14, "iron_ore": 18}
		main.inventory.slots = []
		main.inventory.open()
	if f == 60:
		var inv = main.inventory
		inv.right_click(0)
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png(out + "_inv.png")
		quit()
	return false
