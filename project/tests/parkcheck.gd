extends SceneTree
## the parking brake: PARK on the gearbox (or its key, "." by default) holds the rig, driven or left standing; driving
## against it does nothing; it is kept with the rig's drivetrain (saved).
## Run: godot --headless --path project --script res://tests/parkcheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0
func _check(ok: bool, what: String) -> void:
	print(("PARKCHECK PASS  " if ok else "PARKCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	main._unhandled_input(e)
func _process(_d: float) -> bool:
	f += 1
	if f == 60:
		main.mode = "drive"
		_key(KEY_PERIOD)
		_check(bool(main.drivetrain.get("park", false)), "the key sets the parking brake")
		_check(main.keys.ACTIONS.any(func(a): return a[0] == "park"), "it is a rebindable action")
		x0 = float(main.sim.vehicle_state().pos.x)
	if f > 60 and f < 200:
		main.sim.set_controls(1.0, false, 0.0)   # what a held D would ask; the main loop overrides it each frame
	if f == 200:
		var moved: float = absf(float(main.sim.vehicle_state().pos.x) - x0)
		_check(moved < 1.0, "throttle against the parking brake doesn't move the rig (moved %.2f m)" % moved)
		_check(bool(main.sim.vehicle_state().get("brake", true)), "the sim holds the brake")
		main.gear_panel.act("park")
		_check(not bool(main.drivetrain.get("park", true)), "PARK on the gearbox lets it off")
		print("PARKCHECK OK" if fails.is_empty() else "PARKCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
