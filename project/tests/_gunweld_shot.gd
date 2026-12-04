extends SceneTree
## dev: the starter machine gun on its low mount, and a second one welded on with snap off, both aimed at the cursor.
## -- --out=<prefix>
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
		main.zoom = 3.2
	if f == 60:
		main.welds.append({"t": "mg_light", "x": -3.2, "y": 2.0, "a": 0.0, "flip": false, "layer": 1, "hp_left": 30.0})
		main.vehicle_view.welds = main.welds
		main._rebuild()
		main.combat.set_process(true)
	if f > 60:
		var st: Dictionary = main.sim.vehicle_state()
		main.mouse_override = st.pos + Vector2(-6.0, 5.0 + sin(f * 0.05) * 2.0)
	if f == 140:
		root.get_viewport().get_texture().get_image().save_png(out + "_guns.png")
		quit()
	return false
