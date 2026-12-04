extends SceneTree
## two shots side by side of a plate welded over the driver: body layer (he sits over it), front layer (it covers him)
var main: Node
var f := 0
var imgs := []
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 40:
		var vv = main.vehicle_view
		var dp: Vector2 = Vector2.ZERO
		for w in main.welds:
			if String(w.t).contains("wheel_column") or String(w.t).contains("steer"):
				dp = Vector2(float(w.x), float(w.y))
		main.welds.append({"t": "plate_2x1_steel", "x": dp.x - 0.5, "y": dp.y + 0.7, "a": 90.0, "flip": false, "layer": 0, "hp_left": 50.0})
	if f == 50 or f == 62:
		var st: Dictionary = main.sim.vehicle_state()
		var c: Vector2 = main.world_to_screen(st.pos)
		var img: Image = main.get_viewport().get_texture().get_image()
		imgs.append(img.get_region(Rect2i(Vector2i(c) - Vector2i(260, 300), Vector2i(520, 380))))
		main.welds[-1]["layer"] = 2
	if f == 63:
		print("DRIVER_BEHIND ", main.vehicle_view.driver_behind, " seat ", main.vehicle_view.driver_seat, " welds ", main.welds.map(func(w): return w.t))
	if f == 64:
		var out := Image.create(1040, 380, false, imgs[0].get_format())
		out.blit_rect(imgs[0], Rect2i(0, 0, 520, 380), Vector2i(0, 0))
		out.blit_rect(imgs[1], Rect2i(0, 0, 520, 380), Vector2i(520, 0))
		out.save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
