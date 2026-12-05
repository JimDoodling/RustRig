extends SceneTree
## dev: hover descriptions on the dash, gauges, toolbar and Drive tuning. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var shots := []
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _hover(c: Control, local: Vector2) -> void:
	var p: Vector2 = c.get_global_transform() * local
	root.warp_mouse(p)
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
	if f == 40:
		var dc: Control = main.dash_controls
		var dg: Control = main.dash_gauges
		var tb: Control = main.toolbar
		for pt in [[dc, Vector2(619.5, 131.5) * 0.74], [dc, Vector2(400, 121.5) * 0.74 + Vector2(30, 0)], [dc, Vector2(184.5, 235) * 0.74], [dc, Vector2(150, 121.5) * 0.74], [dc, Vector2(380, 235) * 0.74], [dc, Vector2(600, 235) * 0.74], [dg, Vector2(213.5, 128) * 0.72], [dg, Vector2(213, 273) * 0.72], [dg, Vector2(489, 152) * 0.72]]:
			print("TIP ", pt[0].get_class(), " ", pt[0].get_tooltip(pt[1]))
		for i in tb._rects.size():
			print("TIP toolbar ", tb.get_tooltip(tb._rects[i].get_center()).replace("\n", " | "))
		_hover(dc, Vector2(619.5, 131.5) * 0.74)
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_dash.png")
		_hover(main.toolbar, main.toolbar._rects[0].get_center())
	if f == 240:
		root.get_viewport().get_texture().get_image().save_png(out + "_toolbar.png")
		main.drive_tuner.toggle()
	if f == 260:
		var s: Control = main.drive_tuner._sliders["drv_roll"]
		_hover(s, s.size * 0.5)
	if f == 360:
		root.get_viewport().get_texture().get_image().save_png(out + "_tuner.png")
		quit()
	return false
