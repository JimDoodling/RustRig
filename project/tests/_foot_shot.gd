extends SceneTree
## dev: get out of the rig beside the cab and take a close shot, to judge the driver's size against the cab
## (and against the roadside camp people). -- --out=<prefix> [--camp]
var main: Node
var f := 0
var out := ""
var camp := false
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a == "--camp":
			camp = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(Roadside.camp_x(0) - 6.0 if camp else 60.0)
	if f == 70:
		main._toggle_foot()
		main.zoom = 1.6
	if f == 150:
		var ps: Dictionary = main.sim.player_state()
		print("FOOT player at ", ps.get("pos", "none"), " mode ", main.mode)
		root.get_viewport().get_texture().get_image().save_png(out + "_foot.png")
		quit()
	return false
