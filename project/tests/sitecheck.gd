extends SceneTree
## building on foot: build mode brings the rig to the ground in front of you (when it's within reach); M then a click
## moves the build site (near you, on open ground), not too far, not into the water.
## Run: godot --headless --path project --script res://tests/sitecheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("SITECHECK PASS  " if ok else "SITECHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(300.0)
	if f == 50:
		main._toggle_foot()
	if f == 70:
		var x: float = main.sim.vehicle_state().pos.x + 12.0
		main.sim.spawn_player(Vector2(x, main.sim.surface_height(x) + 1.0), true)
	if f == 110:
		main._key_event(KEY_B)
	if f == 130:
		var st: Dictionary = main.sim.vehicle_state()
		var ps: Dictionary = main.sim.player_state()
		_check(main.mode == "build" and absf(float(st.pos.x) - float(ps.pos.x)) < 5.0, "on foot, build mode brings the rig to you (rig %.1f, you %.1f)" % [st.pos.x, ps.pos.x])
		var tx: float = float(ps.pos.x) + 10.0
		main._key_event(KEY_M)
		_check(main.site_pick, "M starts moving the build site")
		var ok: bool = main._move_site(Vector2(tx, main.sim.surface_height(tx) + 0.5))
		var st2: Dictionary = main.sim.vehicle_state()
		_check(ok and absf(float(st2.pos.x) - tx) < 0.5, "a click on open ground moves the rig there (%.1f)" % st2.pos.x)
		var far: bool = main._move_site(Vector2(float(ps.pos.x) + 60.0, 5.0))
		_check(not far, "not too far from you")
		main._key_event(KEY_B)
	if f == 220:
		_check(main.mode == "foot", "leaving build mode, you're back on foot beside it")
		print("SITECHECK OK" if fails.is_empty() else "SITECHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
