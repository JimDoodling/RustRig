extends SceneTree
## Test: the game itself: from the map screen to a drive and back, that the trip is kept, and a rig built
## in the garage with its tools, test driven, saved and taken out on the route.
## godot --headless --path rebuild/game -s tests/game_check.gd      (exit code 0 = all passed)

const SAVE := "user://game_check_trip.json"
const RIG_SAVE := "user://game_check_rig.json"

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
		_main.save_path = SAVE  # the player's own trip and rig are left alone
		_main.garage.save_path = RIG_SAVE
		_main.rig.read(JsonFile.read(_main.STARTING_RIG))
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
		_check(_main.driving.backdrop.get_child_count() > 20, "the land beside the route is laid out behind the drive (%d strips)" % _main.driving.backdrop.get_child_count())
		Input.action_press("go", 0.6)
	if _frames == 400:
		Input.action_release("go")
		var x: float = _main.driving.position_x()
		_check(x > _set_off_from + 5.0, "the rig drives along the route (%.0f m in %d frames)" % [x - _set_off_from, _frames])
		_check(_land_meets_ground(_main.driving, x) < 0.3, "behind the rig the nearest land stands level with the ground it is driving on (%.2f m off)" % _land_meets_ground(_main.driving, x))
		_check(_land_lies_as_ground(_main.driving, x) < 1e-4, "and has the driven ground's own humps and dips, less its bumps (%.1f mm off)" % (_land_lies_as_ground(_main.driving, x) * 1000.0))
		# the ground under the rig is retuned from the tuning panel: it is laid again and the rig set down on it
		var driving: Driving = _main.driving
		var under: int = driving.sim.rig_readings()["stations"][0]["soil"]
		_main.soils.set_value(under, SoilTable.BUMPS, 2.5)
		_main.soils.set_value(under, SoilTable.HUMPS, 1.5)
		var off := _off_its_source(driving, x)
		driving.tuning.ground_shape_changed.emit()
		var laid := _off_its_source(driving, x)
		_check(off > 0.002 and laid < 1e-4 and absf(driving.position_x() - x) < 0.5 and absf(driving.sim.rig_readings()["speed"]) < 0.5,
				"retuning the bumps and humps lays the ground again under the rig (it was up to %.0f mm off the new shape, now %.1f mm)" % [off * 1000.0, laid * 1000.0])
		_check(_land_lies_as_ground(driving, x) < 1e-4, "and the land behind is laid again with it")
		_main.soils.set_value(under, SoilTable.BUMPS, 1.0)
		_main.soils.set_value(under, SoilTable.HUMPS, 1.0)
		_main.back_to_map()
		_check(_main.driving == null and _main.map_layer.visible, "M brings the map back")
		var kept := Trip.load_saved(SAVE)
		_check(kept.route.waypoints() == 2 and absf(kept.at_km - x / _main.rules.game_m_per_real_km) < 0.001 and kept.at_km > 100.0,
				"the trip is saved where the rig got to (%.2f km)" % kept.at_km)
		_check(_main.planner._drive.text == "Carry on", "the map offers to carry on")
		_main.drive_track()
		_check(_main.driving.ground is Track, "the proving ground still opens")
		_check(_main.driving.backdrop.get_child_count() == 0, "and has no land behind it, being nowhere on the map")
	if _frames == 430:
		_main.back_to_map()
		_check(Trip.load_saved(SAVE).at_km > 100.0, "a spin on the test track leaves the trip alone")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		_build_a_rig()
	if _frames == 440:
		Input.action_press("go", 0.8)
	if _frames == 740:
		Input.action_release("go")
		var x: float = _main.driving.position_x()
		_check(x > 12.0 + 8.0, "the rig built in the garage drives on the test track (%.0f m)" % (x - 12.0))
		_check(_main.driving.rig.parts.size() == 2, "the part that touched nothing stayed in the garage")
		_main.back_to_map()
		_check(_main.driving == null and _main.garage_layer.visible and not _main.map_layer.visible, "a test drive ends back in the garage")
		_main.garage._leave(_main.garage.done)
		_check(_main.map_layer.visible and not _main.garage_layer.visible, "and the garage leads back to the map")
		var kept := RigModel.load_file(RIG_SAVE, _main.catalog)
		_check(kept != null and kept.to_data() == _main.rig.to_data(), "the rig is saved as built")
		_main.drive_route()
		_check(_main.driving.rig.to_data() == RigCheck.new(_main.rig).held_copy().to_data(), "the built rig is the one that sets off along the route")
		_main.back_to_map()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RIG_SAVE))
		print("game_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
		return true
	return false


# How far the skyline of the nearest strip of land behind the drive is from the route's own smooth height at x.
func _land_meets_ground(driving: Driving, x: float) -> float:
	var nearest: BackdropSlice = driving.backdrop._slices[0]
	var reading := roundi((x - nearest.start_x()) / nearest.spacing)
	if reading < 0 or reading >= nearest._heights.size():
		return INF
	var route: RouteGround = driving.ground
	return absf(nearest._heights[reading] - route._smooth(reading * nearest.spacing + nearest.start_x()))


# The most the small shapes the backdrop holds differ from the driven ground's, over the 20 m around x.
func _land_lies_as_ground(driving: Driving, x: float) -> float:
	var backdrop := driving.backdrop
	var route: RouteGround = driving.ground
	var worst := 0.0
	for step in range(-100, 101):
		var reading := roundi(x / Backdrop.SHAPE_STEP) + step
		var held := reading - backdrop._shapes_first
		if held < 0 or held >= Backdrop.SHAPES:
			return INF
		worst = maxf(worst, absf(backdrop._shapes[held] - route.shape(reading * Backdrop.SHAPE_STEP, false)))
	return worst


# The most the physics' ground differs from what its source says now, over the 10 m ahead of the rig.
func _off_its_source(driving: Driving, x: float) -> float:
	var most := 0.0
	for k in 40:
		var at := x + 4.0 + k * 0.25
		most = maxf(most, absf(driving.sim.ground_height(at) - driving.ground.height(at)))
	return most


# Clear the garage floor and build a rig with the tools, click by click, the way a player would.
func _build_a_rig() -> void:
	var garage: Garage = _main.garage
	_main.open_garage()
	_check(_main.garage_layer.visible and not _main.map_layer.visible, "the map leads to the garage")
	garage._clear()
	_check(garage._test_drive.disabled, "an empty floor cannot be driven")
	garage.take_up(0)
	for point: Vector2 in [Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.5, 0.8), Vector2(0.3, 1.4), Vector2(-1.5, 0.85), Vector2(-1.3, 0.0)]:
		_click(garage, point)
	garage.in_hand.cancel()
	_check(_main.rig.tubes.size() == 5 and _main.rig.nodes.size() == 5, "six clicks weld a frame of five tubes that closes on its first point")
	garage.take_up(1)
	for point: Vector2 in [Vector2(-1.75, -0.1), Vector2(-0.7, 0.0), Vector2(-1.5, 0.85), Vector2(1.9, -0.1), Vector2(0.9, 0.0), Vector2(1.5, 0.8)]:
		_click(garage, point)
	_check(_main.rig.stations.size() == 2 and garage.check.stations[0] == "" and garage.check.stations[1] == "", "three clicks a pair hang two pairs of wheels that hold")
	var choosers := garage._tool_panel.find_children("*", "OptionButton", true, false)
	var tyres: PackedStringArray = _main.catalog.ids("tyres")
	choosers[0].select(2)
	choosers[0].item_selected.emit(2)
	_check(choosers.size() == 2 and _main.rig.stations[1]["tyre"] == tyres[2] and _main.rig.stations[0]["tyre"] == tyres[0], "the wheels in hand take the tyres picked from the list")
	garage.undo()
	_check(_main.rig.stations[1]["tyre"] == tyres[0], "and undo puts the old ones back")
	garage.take_up(2)
	garage.in_hand.pick_up("bbv8_74")
	garage.in_hand.turn_round()
	_click(garage, Vector2(-0.55, 0.42))
	garage.in_hand.pick_up("lsv8_53")
	_check(garage.in_hand._carrying == "" and _main.rig.parts.size() == 1, "a rig takes one engine: a second is not picked up")
	garage.in_hand.pick_up("cockpit")
	_click(garage, Vector2(0.75, 0.42))
	garage.in_hand.pick_up("fuel_cell_60")
	_click(garage, Vector2(0.2, 1.9))
	_check(garage.check.parts == PackedStringArray(["", "", "touches no tube"]), "parts on the frame hold; one put down in mid air does not")
	garage.take_up(3)
	_click(garage, Vector2(-1.75, -0.1))
	_check(RigDriveline.new(_main.rig).shafts.size() == 1, "a click on the wheels runs a shaft to them")
	_click(garage, Vector2(-0.55, 0.42))
	_click(garage, Vector2(0.6, 0.0))
	_click(garage, Vector2(1.9, -0.1))
	var driveline := RigDriveline.new(_main.rig)
	_check(driveline.shafts.size() == 2 and driveline.has_transfer_case() and _main.rig.stations[1]["shaft"].size() == 1, "a shaft drawn from the engine round a bend drives the other wheels, through a transfer case")
	garage.undo()
	_check(RigDriveline.new(_main.rig).shafts.size() == 1, "undo takes the last change back")
	_click(garage, Vector2(1.9, -0.1))
	_check(not garage._test_drive.disabled and garage._problems.text.contains("fuel cell"), "the garage says what is not held")
	garage._leave(garage.test_drive_requested)
	_check(_main.driving != null and _main.driving.ground is Track and not _main.garage_layer.visible, "Test drive goes out on the proving ground")


func _click(garage: Garage, at: Vector2) -> void:
	garage.in_hand.press(at)
	garage.in_hand.release(at)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
