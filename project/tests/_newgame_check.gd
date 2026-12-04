extends SceneTree
## dev: "Delete save and start over": save a game that has gone somewhere, press the button, and look at what comes
## back after the reload.
var f := 0
var main: Node
func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		main = current_scene
		main.esc_menu.visible = false
		paused = false
		main.dev_teleport(900.0)
		main.econ.cargo["scrap_metal"] = 777
		main.mode = "drive"
		main.save_game()
		print("NEWGAME saved: ", FileAccess.file_exists(main.save_path), " at ", main.save_path, " x ", int(main.sim.vehicle_state().pos.x))
	if f == 40:
		main.esc_menu.visible = true
		main.esc_menu._act("new_confirm", 0)
	if f == 41:
		print("NEWGAME after the button: save exists ", FileAccess.file_exists("user://ironroad_test_save.dat"), " ", FileAccess.file_exists(ProjectSettings.globalize_path("user://ironroad_test_save.dat")))
	if f == 120:
		var m = current_scene
		print("NEWGAME after reload: scene ", m != null and m != main, " x ", int(m.sim.vehicle_state().pos.x) if m != null else -1, " scrap ", m.econ.cargo.get("scrap_metal", 0) if m != null else -1)
		quit()
	return false
