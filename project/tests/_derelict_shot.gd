extends SceneTree
## dev shot: an abandoned rig, then beaten raiders' wrecks in their own looks: a burning car or truck, an abandoned one and a
## burnt-out truck. --out=<png>
var main: Node
var f := 0
var out := "user://derelict_shot.png"
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(400.0)
	if f == 70:
		var x: float = main.sim.vehicle_state().pos.x
		for e in [[9.0, "abandoned", "road", ""], [-7.0, "burning", "raider", "raider"], [-14.0, "abandoned", "raider", "raider"], [-20.0, "burnt", "raider", "gunner"]]:
			# a beaten raider's wreck wears that raider's own painted body
			var lk := {}
			if e[3] != "":
				var r: Dictionary = main.combat.spawn_raider(x + 60.0, null, 1.0, e[3])
				lk = main.combat.raider_look_of(r)
				main.combat.kill_raider(r, false)
			main.wrecks.list.append(Derelicts.make(main.wrecks, x + e[0], e[1], e[2], 0.6, lk))
	if f == 130:
		get_root().get_texture().get_image().save_png(out)
		print("DSHOT saved ", out)
		return true
	return false
