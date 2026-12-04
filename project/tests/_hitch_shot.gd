extends SceneTree
## dev: a hitchhiker by the road, then aboard on a welded milk crate. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var k := 0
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
		while not main.hitch.spot_ok(k):
			k += 1
		main.dev_teleport(Hitch.hitch_x(k) - 6.0)
		main.zoom = 2.2
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_waiting.png")
		var seat := -1
		for i in main.parts.size():
			if Parts.def(main.parts[i].t).role == "cockpit":
				seat = i
		var sp: Vector2 = Parts.center(main.parts[seat]) / Parts.PG
		main.welds.append({"t": "pp_chair_crate_red", "x": sp.x - 2.2, "y": sp.y - 0.2, "a": 0.0, "flip": false, "layer": 0, "hp_left": 30.0})
		main.vehicle_view.welds = main.welds
		main.dev_teleport(Hitch.hitch_x(k) - 1.0)
	if f == 160:
		main.hitch.talk(main.sim.vehicle_state().pos.x)
	if f == 220:
		root.get_viewport().get_texture().get_image().save_png(out + "_aboard.png")
		quit()
	return false
