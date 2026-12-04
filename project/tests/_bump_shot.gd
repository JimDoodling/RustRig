extends SceneTree
## three crops: a panel over a wheel at its start (behind the wheel), bumped forward (over it), the wheel bumped forward
var main: Node
var f := 0
var imgs := []
var wc := Vector2.ZERO
var pc := Vector2.ZERO
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _grab() -> void:
	var st: Dictionary = main.sim.vehicle_state()
	var c: Vector2 = main.world_to_screen(st.pos + wc.rotated(st.angle))
	imgs.append(main.get_viewport().get_texture().get_image().get_region(Rect2i(Vector2i(c) - Vector2i(90, 70), Vector2i(180, 140))))
func _process(_d: float) -> bool:
	f += 1
	if f == 40:
		for p in main.parts:
			if Parts.is_wheel(String(p.t)):
				wc = Parts.center(p)
				break
		pc = wc + Vector2(0.6, 0.0)
		main.welds.append({"t": "plate_2x1_steel", "x": pc.x / main.PG, "y": pc.y / main.PG, "a": 0.0, "flip": false, "layer": 1, "hp_left": 50.0})
	if f == 50:
		_grab()
		main.mode = "build"
		main.build_target = "rig"
		main.bump_part(1, pc + Vector2(0.4, 0))
		main.mode = "drive"
	if f == 60:
		_grab()
		main.mode = "build"
		main.bump_part(1, wc - Vector2(0.45, 0))
		main.mode = "drive"
	if f == 70:
		_grab()
		var out := Image.create(540, 140, false, imgs[0].get_format())
		for k in 3:
			out.blit_rect(imgs[k], Rect2i(0, 0, 180, 140), Vector2i(180 * k, 0))
		out.resize(1080, 280)
		out.save_png(OS.get_cmdline_user_args()[0])
		quit()
	return false
