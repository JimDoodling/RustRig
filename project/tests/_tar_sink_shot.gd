extends SceneTree
## dev: the starter in a tar pit, its rear wheel bumped forward (z) and its front one normal; then both painted wheels.
## Shows bumped wheels sink into soft ground the same as the rest. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var mx := 0.0
var art_wheel := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _tar() -> float:
	var x := 600.0
	while x < 60000.0:
		if main.sim.ground_material(Vector2(x, main.sim.surface_height(x) - 0.15)) == "Tar" and main.sim.ground_material(Vector2(x + 4.0, main.sim.surface_height(x + 4.0) - 0.15)) == "Tar":
			return x + 1.5
		x += 7.0
	return 600.0
func _rig(art: bool) -> void:
	var ps: Array = Parts.starter()
	var first := true
	for p in ps:
		if Parts.is_wheel(p.t):
			if art and art_wheel != "":
				p.t = art_wheel
			if first:
				p["z"] = Parts.Z_FRONT + 1.0
			first = false
	main.parts = ps
	main._rebuild()
	main.dev_teleport(mx)
	main.zoom = 2.2
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		Catalog.ensure()
		for t in Catalog.parts:
			if Parts.is_wheel(t) and Parts.def(t).get("stats", {}).has("art"):
				art_wheel = t
				break
		print("art wheel: ", art_wheel)
		mx = _tar()
		_rig(false)
	if f == 220:
		root.get_viewport().get_texture().get_image().save_png(out + "_drawn.png")
		_rig(true)
	if f == 420:
		root.get_viewport().get_texture().get_image().save_png(out + "_painted.png")
		quit()
	return false
