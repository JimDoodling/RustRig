extends SceneTree
## dev: the starter rig with a real engine swapped in, close up. Args: <engine id> <out png>
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	var a := OS.get_cmdline_user_args()
	if f == 20:
		for p in main.parts:
			if Parts.def(p.t).role == "engine":
				p.t = a[0]
		main._rebuild()
		main.zoom = 4.0
		for n in ["hud", "toolbar"]:
			if main.get(n) != null:
				main.get(n).visible = false
	if f == 120:
		root.get_viewport().get_texture().get_image().save_png(a[1])
		quit()
	return false
