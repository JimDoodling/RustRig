extends SceneTree
## dev: no snapping: lift a grid part, set it down off the grid at an angle, then click where it is drawn and lift it again
var main: Node
var f := 0
var ci := -1
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _cell_screen(c: Vector2) -> Vector2:
	var st: Dictionary = main.sim.vehicle_state()
	return main.world_to_screen(Vector2(st.pos) + (c * Parts.PG).rotated(float(st.angle)))
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.set("mode", "build")
		main._rebuild()
		main.build_panel.set_process(false)
		main.build_panel.visible = false
		main.dev_no_snap = true
		main.dev_free_build = true
	if f == 40:
		for k in main.parts.size():
			if main.parts[k].t == "wheel_salvage_r50":
				Input.warp_mouse(_cell_screen(Vector2(main.parts[k].x, main.parts[k].y)))
	if f == 43:
		print("NS rig before ", main.sim.vehicle_state().pos)
		print("NS lifted grid part: ", main._lift_part_at_cursor(), " in hand ", main.build_part(), " free ", main.free_place())
		main.weld_angle = 30.0
		Input.warp_mouse(_cell_screen(Vector2(-1.3, 3.4)))   # off the grid, above the rig
	if f == 46:
		print("NS rig after lift ", main.sim.vehicle_state().pos)
		main._place_part()
		print("NS welds ", main.welds.map(func(w): return [w.t, w.x, w.y, w.a]))
		Input.warp_mouse(_cell_screen(Vector2(-1.3, 3.4)))
	if f == 49:
		print("NS rig after place ", main.sim.vehicle_state().pos)
		main.build_sel = -1
		print("NS lift it again where it is drawn: ", main._lift_part_at_cursor(), " welds left ", main.welds.size())
	if f == 52:
		main._place_part()
	if f == 70:
		root.get_viewport().get_texture().get_image().save_png("C:/Users/jimew/AppData/Local/Temp/claude/0120923be45011c0/12aa658e-25ba-4fae-80c9-b57820e6a596/scratchpad/ns_wheel.png")
		quit()
	return false
