extends SceneTree
## dev: a weld part on the Trash Hauler's cab roof (its body's painting stands taller than its one-row footprint)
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
		main.research.salvage = false
		for id in Catalog.nodes:
			main.research.done[id] = true
		main.dev_free_build = true
	if f == 40:
		main._key_event(KEY_B)
		var e: Dictionary = {"id": "preset_garbage", "name": "Trash Hauler", "json": "preset_garbage.json"}
		main.load_preset(PresetPicker.rows(e), e.name)
	if f == 100:
		main.build_cat = Parts.CATEGORIES.find("weld")
		main.build_sel = main.build_list().find("pp_armor_sign")
		var st: Dictionary = main.sim.vehicle_state()
		for at in [Vector2(8.0, 4.4), Vector2(2.0, 4.6), Vector2(8.0, 9.0)]:
			main.mouse_override = st.pos + (at * main.PG).rotated(st.angle)
			var g: Dictionary = main._ghost_info(st)
			print("GWELD at %s ok=%s %s" % [at, g.ok, g.why])
		quit()
	return false
