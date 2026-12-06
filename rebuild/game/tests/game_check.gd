extends SceneTree
## Test: the game itself, from the map screen to a drive and back, and that the trip is kept.
## godot --headless --path rebuild/game -s tests/game_check.gd      (exit code 0 = all passed)

const SAVE := "user://game_check_trip.json"

var _failed := 0
var _main: Node
var _frames := 0
var _set_off_from := 0.0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = SAVE  # the player's own trip is left alone
		_main.trip.route.clear()
		_main.trip.at_km = 0.0
		var planner: RoutePlanner = _main.planner
		planner.show_trip()
		_check(planner._drive.disabled, "with no route there is nowhere to drive")
		planner._add(120.0, -40.0)
		_check(_main.trip.route.waypoints() == 0, "a click on the sea is not taken")
		planner._add(133.88, -23.70)
		planner._add(134.19, -19.65)
		_check(not planner._drive.disabled and planner._numbers.text.contains("km to drive"), "two clicks on land make a route that can be driven")
		planner._add(147.33, -42.88)
		_check(planner._drive.disabled, "a leg across the sea cannot be driven")
		planner._take_back()
		_main.trip.at_km = 100.0
		_main.drive_route()
		_check(_main.driving != null and not _main.map_layer.visible, "Drive leaves the map for the drive")
		_set_off_from = _main.driving.position_x()
		_check(absf(_set_off_from - 100.0 * _main.rules.game_m_per_real_km) < 0.01, "the drive starts where the trip had got to")
		Input.action_press("go", 0.6)
	if _frames == 400:
		Input.action_release("go")
		var x: float = _main.driving.position_x()
		_check(x > _set_off_from + 5.0, "the rig drives along the route (%.0f m in %d frames)" % [x - _set_off_from, _frames])
		_main.back_to_map()
		_check(_main.driving == null and _main.map_layer.visible, "M brings the map back")
		var kept := Trip.load_saved(SAVE)
		_check(kept.route.waypoints() == 2 and absf(kept.at_km - x / _main.rules.game_m_per_real_km) < 0.001 and kept.at_km > 100.0,
				"the trip is saved where the rig got to (%.2f km)" % kept.at_km)
		_check(_main.planner._drive.text == "Carry on", "the map offers to carry on")
		_main.drive_track()
		_check(_main.driving.ground is Track, "the proving ground still opens")
	if _frames == 430:
		_main.back_to_map()
		_check(Trip.load_saved(SAVE).at_km > 100.0, "a spin on the test track leaves the trip alone")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		print("game_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
		return true
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
