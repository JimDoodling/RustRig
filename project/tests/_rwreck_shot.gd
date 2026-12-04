extends SceneTree
## dev: a raider buggy killed beside the rig, screenshotted as it dies and after, to see what its wreck looks like. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var r: Dictionary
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
		main.zoom = 2.2
		main.hud.get_parent().visible = false
	if f == 40:
		r = main.combat.spawn_raider(main.sim.vehicle_state().pos.x - 9.0, null)
		main.combat._enc_t = 9999.0
	if f == 100:
		root.get_viewport().get_texture().get_image().save_png(out + "_alive.png")
		r.hp = 0.0
	for k in [104, 130, 250, 500]:
		if f == k:
			root.get_viewport().get_texture().get_image().save_png(out + "_%d.png" % k)
			print("RW f=%d wrecks=%s surf=%.2f rig=%s cam=%s" % [k, str(main.wrecks.list.filter(func(w): return w.kind == "raider").map(func(w): return [w.x, w.y, w.get("lid"), w.get("angle")])), main.sim.surface_height(main.sim.vehicle_state().pos.x - 9.0), str(main.sim.vehicle_state().pos), str(main.cam_m())])
	if f == 505:
		quit()
	return false
