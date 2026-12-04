extends SceneTree
## dev: a caravan under raider attack. godot --path project --resolution 1600x900 -s tests/_raid_shot.gd -- --out=<png>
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
		main.dev_teleport(3000.0)
	if f == 80:
		var x: float = main.sim.vehicle_state().com.x
		var cv: Dictionary = main.trade.spawn_caravan(x + 16.0)
		cv.raid = true
		cv.hp = 38.0
		for k in 3:
			var q: Dictionary = main.combat.spawn_raider(x + 10.0 + k * 6.5, null, 1.0, ["raider", "scout", "gunner"][k])
			q["besiege"] = int(cv.id)
	if f == 130:
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
