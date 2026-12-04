extends SceneTree
## dev: the first waterfall and the first lava fall. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var spots := []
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
		var w = null
		var l = null
		for s in range(3, 200):
			for fl in main.falls.falls_in(s):
				if w == null and not fl.lava:
					w = fl
				if l == null and fl.lava:
					l = fl
		spots = [w, l]
		print("FALLS shot at ", spots.map(func(s): return int(s.x) if s != null else -1))
		main.dev_teleport(float(w.x) - float(w.dir) * 9.0)
		main.zoom = 1.1
	if f == 120:
		root.get_viewport().get_texture().get_image().save_png(out + "_waterfall.png")
		main.dev_teleport(float(spots[1].x) - float(spots[1].dir) * 9.0)
	if f == 220:
		root.get_viewport().get_texture().get_image().save_png(out + "_lavafall.png")
		quit()
	return false
