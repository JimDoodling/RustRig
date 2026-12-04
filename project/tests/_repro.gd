extends SceneTree
## dev: load the player's save copy (ironroad_test_repro.dat) and step it, printing the rig and player state
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		print("REPRO load ", main.load_game())
	if f > 10 and f % 15 == 0:
		var st: Dictionary = main.sim.vehicle_state()
		var ps: Dictionary = main.sim.player_state() if main.sim.has_method("player_state") else {}
		print("REPRO f=%d mode=%s rig %s mass %s player %s clods %d" % [f, main.mode, st.get("pos"), st.get("mass"), ps.get("pos", "-"), st.get("clods", []).size()])
	if f == 400:
		quit()
	return false
