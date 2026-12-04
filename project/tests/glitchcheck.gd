extends SceneTree
## physics glitch guard: a rig state with a NaN position is caught, the rig is put back where it last was (finite,
## near the last good spot), and a report is written. Run: godot --headless --path project --script res://tests/glitchcheck.gd
var main: Node
var f := 0
var fails := []
func _check(ok: bool, what: String) -> void:
	print(("GLITCHCHECK PASS  " if ok else "GLITCHCHECK FAIL  ") + what)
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
	if f == 80:
		var good: Vector2 = main.sim.vehicle_state().pos
		var bad: Dictionary = main.sim.vehicle_state()
		bad["pos"] = Vector2(NAN, NAN)
		if FileAccess.file_exists("user://physics_glitch.txt"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://physics_glitch.txt"))
		var caught: bool = main._nan_guard(bad, {})
		var now: Vector2 = main.sim.vehicle_state().pos
		_check(caught, "a NaN rig position is caught")
		_check(main._fin2(now) and now.distance_to(good) < 4.0, "the rig is put back near where it was (%s, was %s)" % [now, good])
		_check(FileAccess.file_exists("user://physics_glitch.txt"), "a glitch report is written")
		_check(not main._nan_guard(main.sim.vehicle_state(), {}), "a sound state passes")
	if f == 120:
		print("GLITCHCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
		quit(1 if not fails.is_empty() else 0)
	return false
