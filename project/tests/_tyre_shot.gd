extends SceneTree
## dev: the starter in mud on its salvage wheels, then on balloon wheels. -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var mx := 0.0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
var want := "Mud"
func _mud() -> float:
	if OS.get_cmdline_user_args().has("--tar"):
		want = "Tar"
	var x := 600.0
	while x < 60000.0:
		var ok := true
		for j in (2 if want == "Tar" else 6):
			var px := x + j * 1.5
			if main.sim.ground_material(Vector2(px, main.sim.surface_height(px) - 0.15)) != want:
				ok = false
				break
		if ok:
			return x + (1.5 if want == "Tar" else 12.0)
		x += 7.0
	return 600.0
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		mx = _mud()
		main.events.soak = 0.8
		main.dev_teleport(mx)
	if f == 200:
		root.get_viewport().get_texture().get_image().save_png(out + "_salvage.png")
		var ps: Array = Parts.starter()
		for p in ps:
			if Parts.is_wheel(p.t):
				p.t = "wheel_balloon_r50"
		main.parts = ps
		main._rebuild()
		main.dev_teleport(mx)
	if f == 380:
		root.get_viewport().get_texture().get_image().save_png(out + "_balloon.png")
		quit()
	return false
