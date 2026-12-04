extends SceneTree
## dev: the first highway pileup, scavengers at it. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var px := 0.0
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
		var xx := 1000.0
		while main.wrecks.pileups.is_empty() and xx < 30000.0:
			main.wrecks.ensure(xx)
			xx += 500.0
		var pu: Dictionary = main.wrecks.pileups[0]
		px = float(pu.x)
		main.wrecks.list = main.wrecks.list.filter(func(w): return absf(float(w.x) - px) < 400.0 or not w.get("pileup", false))
		pu.guard = true
		main.dev_teleport(px - 3.0)
		main.zoom = 0.75
	if f == 50:
		main.testing = false
		main._pileup_scavengers(main.sim.vehicle_state())
		main.testing = true
	if f == 130:
		root.get_viewport().get_texture().get_image().save_png(out + "_pileup.png")
		quit()
	return false
