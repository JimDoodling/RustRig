extends SceneTree
## dev: build mode part moving: pick up the crate under the cursor, drop it a cell over; a part that holds the rig
## together can't be dropped where it would split it
var main: Node
var f := 0
var ci := -1
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _cell_screen(x: float, y: float) -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	return main.world_to_screen(Vector2(st.pos) + (Vector2(x, y) * Parts.PG).rotated(float(st.angle)))
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.set("mode", "build")
		main._rebuild()
		main.build_panel.set_process(false)
		main.build_panel.visible = false   # (here the window would sit over the rig)
		main.build_sel = 3   # a part from the window in hand: the click must still pick up the rig part
	if f == 60:
		for k in main.parts.size():
			if main.parts[k].t == "crate_s_scrap":
				ci = k
		Input.warp_mouse(_cell_screen(main.parts[ci].x, main.parts[ci].y))
	if f == 63:
		var st: Dictionary = main.sim.vehicle_state()
		var local: Vector2 = (main.mouse_world() - Vector2(st.pos)).rotated(-float(st.angle)) / Parts.PG
		print("MOVE rect ", main.build_panel.get_global_rect(), " mouse_screen ", main.build_panel.get_global_mouse_position(), " target ", main.build_target, " panel ", main.build_panel.mouse_over(), " presets ", main.preset_picker.mouse_over(), " mouse ", main.mouse_world(), " local cell ", local, " part ", main._part_at(int(round(local.x)), int(round(local.y))), " crate ", main.parts[ci].x, ",", main.parts[ci].y)
		var lifted: bool = main._lift_part_at_cursor()
		print("MOVE lifted ", lifted, " carry ", main.carry_cab, " = ", ci)
		Input.warp_mouse(_cell_screen(1.0, 1.0))   # the free cell between the gun and the seat
	if f == 66:
		main._place_part()
		print("MOVE crate now at ", main.parts[ci].x, ",", main.parts[ci].y, " carry ", main.carry_cab, " valid ", Parts.connected_ok(main.parts))
		quit()
	return false
