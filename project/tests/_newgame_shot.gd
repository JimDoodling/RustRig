extends SceneTree
## dev: a new game with the build panel open (only the parts you know) and the starter rig. -- --out=<prefix>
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
		main.combat.set_process(false)
		main.set("mode", "build")
		main._rebuild()
	if f == 60:
		main.zoom = 1.6
	if f == 110:
		root.get_viewport().get_texture().get_image().save_png(out + "_newgame.png")
		main.set("mode", "drive")
		main._rebuild()
		main.research_open = true
	if f == 150:
		root.get_viewport().get_texture().get_image().save_png(out + "_research.png")
		quit()
	return false
