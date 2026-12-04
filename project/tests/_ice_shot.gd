extends SceneTree
## dev: a frozen lake with a hole drilled through the ice. -- --out=<png>
var main: Node
var f := 0
var out := ""
var lk := {}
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
		for l in main.sim.lakes_between(0.0, 40000.0):
			if l.get("frozen", false) and l.x1 - l.x0 > 30.0:
				lk = l
				break
		if OS.get_cmdline_user_args().has("--heavy"):
			main.parts = Parts.starter() + [{"t": "cab_juggernaut", "x": -2, "y": 2, "rot": 0}]
			main._rebuild()
		main.dev_teleport((lk.x0 + lk.x1) * 0.5 - 6.0)
	if f == 90 and not OS.get_cmdline_user_args().has("--heavy"):
		var hx: float = (lk.x0 + lk.x1) * 0.5 + 6.0
		for k in 4:
			main.sim.dig(Vector2(hx + k * 0.5, lk.level - 0.3), 0.6, 99.0, 99.0)
	if f == (420 if OS.get_cmdline_user_args().has("--heavy") else 160):
		root.get_viewport().get_texture().get_image().save_png(out)
		quit()
	return false
