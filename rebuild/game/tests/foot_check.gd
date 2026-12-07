extends SceneTree
## Test: the player on foot. A person walking over made ground (pace, kerbs, walls, drops, hills, water),
## then the real drive: stepping out of the buggy, walking away, and getting back in.
## godot --headless --path rebuild/game -s tests/foot_check.gd      (exit code 0 = all passed)

const TICK := 1.0 / 120.0
const PANELS := "user://foot_check_panels.json"
const TUNING := "user://foot_check_tuning.json"
const DUG := "user://foot_check_diggings.json"

var _failed := 0
var _driving: Driving
var _ticks := 0
var _rig_stood := Vector2.ZERO   # where the rig was when the driver stepped out
var _walked_from := 0.0
var _dug := Vector2i.ZERO        # the cell of ground the person digs
var _driven_was := 0.0           # how high the rig's ground stood there before
var _begin: Callable             # sets the drive going, once its scene is in the tree
var _press_ends := {}            # action: the tick at which the test lets it go


## Ground laid out to try a walker on. Going along: flat, a kerb up, a wall, a hill, a flat top, a bank too
## steep to walk, and a flat with a metre of water standing on it.
class Made extends GroundSource:
	const KERB := 20.0
	const WALL := 30.0
	const HILL := 40.0
	const HILL_TOP := 60.0
	const BANK := 70.0
	const BANK_TOP := 72.0
	const POOL := 76.0

	func _init() -> void:
		water = [{ "from": POOL, "to": POOL + 10.0, "level": height(POOL) + 1.0 }]

	func height(x: float) -> float:
		if x < KERB:
			return 0.0
		if x < WALL:
			return 0.25
		if x < HILL:
			return 1.25
		if x < BANK:
			return 1.25 + 0.3 * (minf(x, HILL_TOP) - HILL)
		return 7.25 + 2.0 * (minf(x, BANK_TOP) - BANK)


func _initialize() -> void:
	_a_person_walking()
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	rig.add_part("light_bar", Vector2(0.9, 1.61), false)   # on the roof, to work by at night
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PANELS))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DUG))
	_driving = load("res://scenes/driving.tscn").instantiate()
	root.add_child(_driving)
	_begin = _driving.begin.bind(soils, TUNING, track, track.start_x, rig, PanelPlaces.load_saved(PANELS), DigSites.load_saved(DUG))


func _a_person_walking() -> void:
	var ground := FrontGround.new(RigSim.new(), Made.new(), SoilTable.load_file("res://data/soils.json"))
	var person := Walker.new()

	person.stand_at(ground, 2.0)
	_walk(person, ground, 4.0, 1.0)
	_check(absf(person.speed * 3.6 - 5.04) < 0.01 and person.on_floor, "on the flat a person walks at 5 km/h (%.2f)" % (person.speed * 3.6))
	_check(person.x > 2.0 + 5.0 and person.x < 2.0 + 5.6, "and takes a moment to get up to pace (%.2f m in 4 s)" % (person.x - 2.0))
	_walk(person, ground, 1.0, 0.0)
	_check(person.speed == 0.0, "letting go, they stop")
	_walk(person, ground, 2.0, -1.0)
	_check(person.facing == -1.0 and absf(person.speed * 3.6 + 5.04) < 0.01, "they walk back the other way just the same")
	person.stand_at(ground, 2.0)
	_walk(person, ground, 3.0, 1.0, true)
	_check(absf(person.speed * 3.6 - 5.04 * Walker.JOG) < 0.01, "a jog is %.1f km/h" % (person.speed * 3.6))

	person.stand_at(ground, Made.KERB - 1.0)
	_walk(person, ground, 2.0, 1.0)
	_check(person.x > Made.KERB + 0.5 and person.y == 0.25 and person.on_floor and person.speed > 0.5 and person.speed < Walker.pace(0.0),
			"a kerb 25 cm high is stepped onto, at the cost of a stride (%.2f m in 2 s, not %.2f)" % [person.x - Made.KERB + 1.0, 2.0 * Walker.pace(0.0) - 0.16])
	_walk(person, ground, 8.0, 1.0)
	_check(person.x < Made.WALL and person.x > Made.WALL - 0.5 and person.speed == 0.0 and person.y == 0.25,
			"a wall a metre high stops them (%.2f m short of it)" % (Made.WALL - person.x))

	person.stand_at(ground, 10.0)
	var highest := 0.0
	person.step(ground, TICK, 0.0, false, true)
	for k in 240:
		person.step(ground, TICK, 0.0, false, false)
		highest = maxf(highest, person.y)
	_check(absf(highest - Walker.JUMP_HEIGHT) < 0.01 and person.on_floor and person.y == 0.0, "a standing jump lifts the feet %.2f m, and they come down again" % highest)
	person.stand_at(ground, Made.WALL - 0.5)
	person.step(ground, TICK, 1.0, false, true)
	_walk(person, ground, 2.0, 1.0)
	_check(person.x < Made.WALL and person.y == 0.25, "which is not enough to get up the wall")

	person.stand_at(ground, Made.WALL + 2.0)
	_walk(person, ground, 1.8, -1.0)
	_check(not person.on_floor and person.x < Made.WALL and person.y < 1.25 and person.y > 0.25, "walking off the top of the wall, they drop")
	_walk(person, ground, 1.0, 0.0)
	_check(person.on_floor and person.y == 0.25, "and land on the ground below")

	person.stand_at(ground, Made.HILL + 2.0)
	_walk(person, ground, 6.0, 1.0)
	_check(absf(person.speed - Walker.pace(0.3)) < 0.01 and person.speed * 3.6 < 2.0, "up a hill of 1 in 3.3 the pace falls to %.1f km/h" % (person.speed * 3.6))
	_check(absf(person.y - ground.top(person.x)) < 1e-9, "with the feet on the ground all the way")
	_walk(person, ground, 4.0, -1.0)
	_check(absf(person.speed + Walker.pace(-0.3)) < 0.01 and absf(person.speed) > Walker.pace(0.3), "down it is quicker than up, slower than the flat (%.1f km/h)" % (-person.speed * 3.6))

	person.stand_at(ground, Made.BANK - 3.0)
	_walk(person, ground, 8.0, 1.0)
	_check(person.x < Made.BANK + 0.3 and person.speed == 0.0, "a bank of 2 in 1 cannot be walked up (stopped %.2f m into it)" % (person.x - Made.BANK))

	person.stand_at(ground, Made.POOL + 2.0)
	_walk(person, ground, 3.0, 1.0)
	_check(absf(person.speed - Walker.pace(0.0) * (1.0 - Walker.WADE_SLOWS)) < 0.01, "wading through a metre of water is slow going (%.1f km/h)" % (person.speed * 3.6))


func _walk(person: Walker, ground: FrontGround, seconds: float, wish: float, jog: bool = false) -> void:
	for k in roundi(seconds / TICK):
		person.step(ground, TICK, wish, jog, false)


# The drive, tick by tick. A press made here is seen by the game in the same tick.
func _physics_process(_delta: float) -> bool:
	_ticks += 1
	for action: String in _press_ends.keys():
		if _ticks >= _press_ends[action]:
			Input.action_release(action)
			_press_ends.erase(action)
	var driving := _driving
	var person: Walker = driving.on_foot.walker if driving.on_foot != null else null
	match _ticks:
		1:
			_begin.call()
		60:
			_check(driving.driver.has_lamps and not driving.driver.lamps_on and not driving.lamps.on, "the buggy has a light bar on its roof, switched off")
			driving.clock.hour = 23.0   # night, and it stays night
			driving.clock.day_minutes = 0.0
			_press("lights", 1)
		110:
			var night: Color = driving._day_tint.color
			var from_eye := driving.position_x() - driving.camera.centre_x()
			var road := driving.sim.rig_bodies()[1] - 0.5
			var ahead := driving.lamps.lit_at(Vector3(from_eye + 8.0, road, 2.0))
			var behind := driving.lamps.lit_at(Vector3(from_eye - 8.0, road, 2.0))
			_check(driving.driver.lamps_on and driving.lamps.on and driving.lamps.is_visible_in_tree() and driving.dash._notice == "Lamps on" and driving.dash._shown["lamps_on"],
					"K switches the lamps on, and the dash says so and lights its lamp")
			_check(night.get_luminance() < 0.3 and ahead > 0.9 and behind == 0.0 and night.lerp(driving.lamps.warm, ahead).get_luminance() > 3.0 * night.lerp(driving.lamps.warm, behind).get_luminance(),
					"at night the land 8 m ahead of the rig is lit (%.2f of full lamplight) and the land behind it is as dark as the night left it" % ahead)
			var lights := 0
			for light in driving.lamps._lights:
				lights += int(light.is_visible_in_tree() and light.blend_mode == Light2D.BLEND_MODE_MIX and light.color.get_luminance() > 3.0 * night.get_luminance())
			_check(lights == 2 and driving.lamps.get_index() == driving.rig_view.get_index() + 1 and driving.lamps.get_index() < driving.ground_view.get_index(),
					"and the driven ground has the beam's two lights on it, mixing its colours toward full lamplight")
		120:
			_check(not driving.on_foot.out and not driving.on_foot.visible and driving.rig_view._driver.visible, "the drive begins with the driver in the seat")
			_press("go", 240)
		360:
			_check(driving.sim.rig_readings()["speed"] > 2.0, "(the buggy is under way: %.0f km/h)" % (driving.sim.rig_readings()["speed"] * 3.6))
			_press("door", 1)
		362:
			_check(not driving.on_foot.out and driving.dash._notice == "Stop to get out", "the driver cannot get out while the rig is moving, and is told so")
			_press("handbrake", 280)
		660:
			_check(absf(driving.sim.rig_readings()["speed"]) < Driving.DOOR_SPEED, "(the buggy has stopped)")
			_rig_stood = Vector2(driving.position_x(), driving.sim.rig_bodies()[1])
			_press("door", 1)
		662:
			var seat := driving.seat_place()
			_check(driving.on_foot.out and driving.on_foot.visible and not driving.rig_view._driver.visible, "stopped, E puts the driver out on the ground and leaves the seat empty")
			_check(absf(person.x - seat.x) < 0.01 and absf(person.y - driving.front.top(person.x)) < 1e-6 and person.y < seat.y,
					"they stand on the ground beside the seat (%.2f m below it)" % (seat.y - person.y))
			_check(not driving.dash.visible, "the dash is put away")
		840:
			_check(driving.sim.rig_readings()["engine_speed"] < 1.0, "the engine has stopped (%.0f rpm)" % (driving.sim.rig_readings()["engine_speed"] * 60.0 / TAU))
			_check(driving.prompt.text == "E: get in", "beside the rig the screen says how to get back in")
			_check(driving.driver.lamps_on and driving.lamps.on and driving.lamps.lit_at(Vector3(driving.position_x() - driving.camera.centre_x() + 8.0, driving.sim.rig_bodies()[1] - 0.5, 2.0)) > 0.9,
					"the lamps are left on, and still light the ground ahead of the parked rig")
			_check(absf(driving.camera.view_height - Driving.FOOT_VIEW) < 0.05, "and the view has moved in close (%.1f m top to bottom)" % driving.camera.view_height)
			_walked_from = person.x
			_press("foot_right", 480)
			_press("go", 480)   # the same key: it must move the person, not the rig
		1320:
			var gone := person.x - _walked_from
			_check(gone > 4.5 and gone < 6.5, "D walks the person away at walking pace (%.1f m in 4 s)" % gone)
			_check(absf(person.y - driving.front.top(person.x)) < 0.02, "with their feet on the ground the wheels have marked")
			_check(absf(driving.position_x() - _rig_stood.x) < 0.05, "the rig stays where it was parked (moved %.3f m)" % (driving.position_x() - _rig_stood.x))
			_check(absf(driving.camera.centre_x() - person.x) < 1.0, "the view follows the person, not the rig")
			_check(driving.prompt.text == "", "away from the rig there is no offer to get in")
			_press("door", 1)
		1322:
			_check(driving.on_foot.out, "and E does nothing")
			# the hands: break the ground a step ahead, lift it and throw it behind
			driving.on_foot.aim_with_mouse = false
			_dug = Diggings.cell_at(person.x + 0.8, person.y - 0.1)
			_driven_was = driving.sim.ground_height(Diggings.middle(_dug.x))
			driving.on_foot.aim_x = Diggings.middle(_dug.x)
			driving.on_foot.aim_y = Diggings.middle(_dug.y)
			driving.on_foot.digging = true
		1472:
			_check(driving.front.diggings.kind(_dug) == Diggings.LOOSE, "pointing at the ground ahead with the left button held breaks it loose")
			driving.on_foot.digging = false
			driving.on_foot.shovelling = true
		1474:
			_check(driving.on_foot.hands.load >= 0 and driving.front.diggings.kind(_dug) == Diggings.OPEN, "the right button lifts it on the shovel")
			driving.on_foot.aim_x = person.x - 2.0
			driving.on_foot.aim_y = person.y + 0.5
		1476:
			driving.on_foot.shovelling = false
		1560:
			var landed := Diggings.cell_at(person.x - 2.0, person.y + 0.1)
			_check(driving.on_foot.hands.load < 0 and driving.front.diggings.kind(landed) == Diggings.LOOSE, "letting go throws it where the player points, 2 m behind")
			_check(driving.diggings_view.chunks().has(driving.stream.chunk_at(person.x)), "the hole and the heap are drawn")
			_check(driving.sim.ground_height(Diggings.middle(_dug.x)) == _driven_was and driving.front.top(Diggings.middle(_dug.x)) < _driven_was - 0.1,
					"the hole is in the ground in front: the ground the rig drives on is as it was")
			_check(driving.keep_diggings() and not driving.keep_diggings(), "the diggings are saved when they have changed, and not again until they change")
			var again := FrontGround.new(driving.sim, driving.ground, driving.soils)
			DigSites.load_saved(DUG).lay_on(driving.ground, again)
			_check(again.diggings.kind(_dug) == Diggings.OPEN and again.diggings.kind(landed) == Diggings.LOOSE, "and are there again on the next drive past")
			person.stand_at(driving.front, 300.0)   # a long walk, done in no time
		1740:
			var loaded := driving.stream.loaded_chunks()
			_check(loaded.has(driving.stream.chunk_at(person.x)) and loaded.has(driving.stream.chunk_at(_rig_stood.x)),
					"far from the rig, the ground is laid under the person and kept under the rig")
			_check(absf(driving.sim.rig_bodies()[1] - _rig_stood.y) < 0.02 and absf(driving.position_x() - _rig_stood.x) < 0.05, "so the rig has not sunk or moved")
			driving.driver.reset_requested.emit()
		1742:
			_check(driving.on_foot.out and absf(person.x - driving.seat_place().x) < 0.01, "Backspace stands the rig up again and the person beside it")
			_press("door", 1)
		1744:
			_check(not driving.on_foot.out and not driving.on_foot.visible and driving.rig_view._driver.visible and driving.dash.visible, "beside the rig, E puts the driver back in the seat")
		1940:
			var rpm: float = driving.sim.rig_readings()["engine_speed"] * 60.0 / TAU
			_check(rpm > 500.0, "and the engine is started and running (%.0f rpm)" % rpm)
			_check(absf(driving.camera.view_height - 10.0) < 0.3, "the view is back where it was for driving (%.1f m)" % driving.camera.view_height)
			_walked_from = driving.position_x()
			_press("go", 300)
			_press("lights", 1)
		2240:
			_check(driving.position_x() > _walked_from + 5.0, "and the buggy drives on (%.0f m)" % (driving.position_x() - _walked_from))
			_check(not driving.driver.lamps_on and not driving.lamps.on and driving.lamps.lit_at(Vector3(driving.position_x() - driving.camera.centre_x() + 8.0, driving.sim.rig_bodies()[1] - 0.5, 2.0)) == 0.0,
					"with the lamps switched off again and the ground ahead dark")
			print("foot_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
			quit(1 if _failed > 0 else 0)
	return false


func _press(action: String, ticks: int) -> void:
	Input.action_press(action)
	_press_ends[action] = _ticks + ticks


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
