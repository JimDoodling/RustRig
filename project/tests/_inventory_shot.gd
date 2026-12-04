extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.econ.stock.append({"t": main.parts[0].t, "stars": 2, "contents": {"iron_ore": 7}})
		main.items_win.open()
		var a := OS.get_cmdline_user_args()
		if a.size() > 1:
			main.items_win.grid = a[1] == "grid"
			if a[1] == "parts":
				main.items_win.toggle_group("Parts")
		main.items_win.sel_key = "cargo:coal"
		main.drivetrain["park"] = true
	if f == 30:
		main.get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
