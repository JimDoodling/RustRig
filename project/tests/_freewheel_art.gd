extends SceneTree
## dev: a painted wheel set down freely (a weld) is drawn as its painting and still drives
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		# swap the rear wheel for a free-placed painted one
		for k in main.parts.size():
			if main.parts[k].t == "wheel_salvage_r50" and int(main.parts[k].x) < 0:
				main.parts.remove_at(k)
				break
		main.welds.append({"t": "pp_wheel_offroad", "x": -3.5, "y": -1.2, "a": 0.0, "flip": false, "layer": 1})
		main.vehicle_view.welds = main.welds
		main._rebuild()
		main.zoom = 1.6
	if f == 30:
		print("FWA free wheel types ", main.sim_wheel_t, " physics wheels ", main.sim.vehicle_state().wheels.size())
	if f == 90:
		root.get_viewport().get_texture().get_image().save_png("C:/Users/jimew/AppData/Local/Temp/claude/0120923be45011c0/12aa658e-25ba-4fae-80c9-b57820e6a596/scratchpad/fwa.png")
		quit()
	return false
