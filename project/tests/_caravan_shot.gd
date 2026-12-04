extends SceneTree
## dev: trader caravans of each look parked beside the rig, to check their wheels sit in the arches. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
const LOOKS := [["box_truck", "pickup", "tanker", "bus_market"], ["flatbed", "workshop_van", "escort", "wagon"]]
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _place(set: Array) -> void:
	main.trade.caravans.clear()
	var x0: float = main.sim.vehicle_state().pos.x + 6.0
	for i in set.size():
		var c: Dictionary = main.trade.spawn_caravan(x0 + 7.0 * i)
		c.look = set[i]
		c.spd = 0.0
		c.dir = -1.0 if i % 2 == 0 else 1.0
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		_place(LOOKS[0])
		main.zoom = 0.9
	if f == 80 or f == 160:
		for c in main.get_tree().root.find_children("*", "Control", true, false):
			if c is Control and c.visible and c.size.x > 300:
				c.visible = false
	if f == 90:
		if out != "":
			root.get_viewport().get_texture().get_image().save_png(out + "_a.png")
		_place(LOOKS[1])
	if f == 170:
		if out != "":
			root.get_viewport().get_texture().get_image().save_png(out + "_b.png")
		quit()
	return false
