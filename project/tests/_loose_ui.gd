extends SceneTree
## dev: drive loose-part building through real clicks, print what happens, screenshot
var main: Node
var f := 0
var out := ""
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
func _btn(at: Vector2, pressed: bool, pos := Vector2.ZERO, button := MOUSE_BUTTON_LEFT) -> void:
	main.mouse_override = at
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	main._unhandled_input(e)
func _dump(tag: String) -> void:
	var r: int = Parts.root_part(main.parts)
	print("LUI %s: %d parts, %d welds, root %s, carry %d, sel %d, part '%s', mode %s" % [tag, main.parts.size(), main.welds.size(),
		main.parts[r].t + "@" + str(main.parts[r].x) + "," + str(main.parts[r].y) if r >= 0 else "-", main.carry_cab, main.build_sel, main.build_part(), main.mode])
	var st: Dictionary = main.sim.vehicle_state()
	if not st.is_empty():
		var g: Dictionary = main._ghost_info(st)
		print("LUI    ghost ok=%s why=%s" % [g.get("ok"), g.get("why")])
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_free_build = true
		main._key_event(KEY_B)
	if f == 60:
		main.build_sel = -1
		var st: Dictionary = main.sim.vehicle_state()
		var r: int = Parts.root_part(main.parts)
		var c: Vector2 = Parts.center(main.parts[r])
		print("LUI body center local ", c, " parts: ", main.parts.map(func(p): return "%s@%d,%d" % [p.t, p.x, p.y]))
		var at: Vector2 = Vector2(st.pos) + c.rotated(st.angle)
		_dump("before")
		_btn(at, true, Vector2(500, 500))
		_btn(at, false, Vector2(500, 500))
		_dump("after click on body")
		var b: Rect2 = LooseParts.bounds(main)
		main.mouse_override = Vector2(st.pos) + Vector2(c.x, b.end.y + 1.5).rotated(st.angle)
		_dump("hover above")
		_btn(main.mouse_override, true, Vector2(500, 300))
		_btn(main.mouse_override, false, Vector2(500, 300))
		_dump("after place above")
		main.mouse_override = null
	if f == 100:
		if out != "":
			get_root().get_texture().get_image().save_png(out)
		main._key_event(KEY_B)
		_dump("left build")
	if f == 140:
		_dump("driving")
		main._key_event(KEY_B)
	if f == 180:
		_dump("back in build")
		if out != "":
			get_root().get_texture().get_image().save_png(out.replace(".png", "_2.png"))
		return true
	return false
