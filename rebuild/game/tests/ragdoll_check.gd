extends SceneTree
## Test: the ragdoll driver. A limp body dropped, thrown and sunk on made ground; what the seat and belt feel;
## the belt setting; a person dropping off a wall too high to land on their feet; then the real drive: the
## driver thrown out of the buggy, lying limp, getting up and back in.
## godot --headless --path rebuild/game -s tests/ragdoll_check.gd      (exit code 0 = all passed)

const TICK := 1.0 / 120.0
const PANELS := "user://ragdoll_check_panels.json"
const TUNING := "user://ragdoll_check_tuning.json"
const DUG := "user://ragdoll_check_diggings.json"
const SITTING := { "size": 1.0, "hips": [0.0, 0.0], "back_deg": 20, "hands": [0.45, 0.2], "feet": [0.75, -0.35] }   # a full-sized person in a roomy seat

var _failed := 0
var _driving: Driving
var _ticks := 0
var _begin: Callable
var _thrown_tick := -1
var _up_tick := -1
var _in_tick := -1
var _leaned := Vector2.ZERO   # how far the driver leaned back and forward in the seat while driving, radians
var _sat := Vector2.ZERO      # and sat down into the seat and up off it, metres
var _speed_when_thrown := 0.0
var _person: OnFoot              # a person on foot by themselves, to fall off a wall


## Flat ground with a wall 3 m high to fall off and a pool of water 4 m deep.
class Made extends GroundSource:
	const WALL := 20.0
	const WALL_TOP := 30.0
	const POOL := 50.0

	func _init() -> void:
		water = [{ "from": POOL, "to": POOL + 10.0, "level": 0.0 }]

	func height(x: float) -> float:
		if x >= WALL and x < WALL_TOP:
			return 3.0
		if x >= POOL and x < POOL + 10.0:
			return -4.0
		return 0.0


func _initialize() -> void:
	_a_seated_body()
	_a_limp_body()
	_the_seat()
	_the_belt_setting()
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PANELS))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DUG))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TUNING.get_base_dir().path_join(DamageTuning.FILE)))
	_driving = load("res://scenes/driving.tscn").instantiate()
	root.add_child(_driving)
	var scene: Node = load("res://scenes/driving.tscn").instantiate()
	_person = scene.get_node("World/OnFoot")
	_person.get_parent().remove_child(_person)
	_person.owner = null
	scene.free()
	root.add_child(_person)
	_begin = _driving.begin.bind(soils, TUNING, track, track.start_x, rig, PanelPlaces.load_saved(PANELS), DigSites.load_saved(DUG))


func _ground() -> FrontGround:
	return FrontGround.new(RigSim.new(), Made.new(), SoilTable.load_file("res://data/soils.json"))


func _a_seated_body() -> void:
	var catalog := PartsCatalog.load_file("res://data/parts.json")
	var body: Dictionary = catalog.part("driver")["body"]
	var wheel := JsonFile.vec(body["hands"])
	var pedal := JsonFile.vec(body["feet"])
	for sway: Vector3 in [Vector3.ZERO, Vector3(0.3, 0.4, -0.04), Vector3(-0.3, -0.4, 0.04)]:
		var p := SeatedBody.pose(body, sway.x, sway.y, sway.z)
		var words := "sitting still" if sway == Vector3.ZERO else ("leaning %.0f degrees, head %.0f, %.0f mm %s" % [rad_to_deg(sway.x), rad_to_deg(sway.y), absf(sway.z) * 1000.0, "down" if sway.z < 0.0 else "up"])
		_check(p[Ragdoll.HAND].distance_to(wheel) < 1e-3 and p[Ragdoll.FOOT].distance_to(pedal) < 1e-3, "%s, the driver's hands are on the wheel and feet on the pedals" % words)
		_check(_bones_of(p, body["size"], 1e-3) and _joints_of(p, 1.0), "  with every bone its length and every joint bent the way it bends")
		_check(p[Ragdoll.HIP].distance_to(JsonFile.vec(body["hips"]) + Vector2(0.0, sway.z)) < 1e-6, "  and the hips on the seat")
	var still := SeatedBody.pose(body, 0.0, 0.0, 0.0)
	var forward := SeatedBody.pose(body, 0.3, 0.0, 0.0)
	var bend := func(p: Array[Vector2]) -> float: return absf((p[Ragdoll.ELBOW] - p[Ragdoll.SHOULDER]).angle_to(p[Ragdoll.HAND] - p[Ragdoll.ELBOW]))
	_check(forward[Ragdoll.SHOULDER].x > still[Ragdoll.SHOULDER].x + 0.05 and bend.call(forward) > bend.call(still) + deg_to_rad(5.0),
			"leaning forward, the shoulders come forward and the elbows bend to keep the hands on the wheel")


func _a_limp_body() -> void:
	var ground := _ground()
	var body := Ragdoll.new()
	var still := func(_at: Vector2) -> Vector2: return Vector2.ZERO
	body.go_limp(Ragdoll.standing(), Vector2(5.0, 0.0), 0.0, 1.0, still, TICK)
	_check(_bones_hold(body, 1e-3) and absf(body.at[Ragdoll.HEAD].y - 1.64) < 0.02, "a body stood up is 1.64 m to the middle of its head (1.75 to the top), its bones the lengths of a person's")
	var seconds := _settle(body, ground, 10.0)
	_check(body.at_rest() and seconds < Ragdoll.GIVE_UP_AFTER, "let go limp where it stands, it crumples and comes to rest (%.1f s)" % seconds)
	_check(body.at[Ragdoll.HEAD].y < 0.5 and body.hips().y < 0.4, "lying down: head %.2f m, hips %.2f m off the ground" % [body.at[Ragdoll.HEAD].y, body.hips().y])
	_check(_above_ground(body, ground), "no part of it is in the ground")
	_check(_bones_hold(body, 0.02), "and it is still in one piece, every bone within 2 cm of its length")
	_check(_joints_bend_right(body), "with knees bent only backward and elbows only forward")

	body.go_limp(SeatedBody.pose(SITTING, 0.0, 0.0, 0.0), Vector2(5.0, 1.0), 0.0, 1.0, func(_at: Vector2) -> Vector2: return Vector2(15.0, 0.0), TICK)
	seconds = _settle(body, ground, 10.0)
	var gone := body.hips().x - 5.0
	_check(gone > 4.0 and gone < 40.0 and body.at_rest(), "thrown at 54 km/h it tumbles and slides %.0f m before it stops (%.1f s)" % [gone, seconds])
	_check(_above_ground(body, ground) and _bones_hold(body, 0.03) and _joints_bend_right(body), "and comes to rest whole, on the ground, bending only the ways a body bends")
	_check(body.hardest > 4.0, "it hit the ground at %.1f m/s" % body.hardest)

	body.go_limp(SeatedBody.pose(SITTING, 0.0, 0.0, 0.0), Vector2(5.0, 1.0), 0.0, -1.0, func(_at: Vector2) -> Vector2: return Vector2(-15.0, 0.0), TICK)
	_settle(body, ground, 10.0)
	var back := 5.0 - body.hips().x
	_check(back > 4.0 and back < 40.0 and _joints_bend_right(body), "facing and thrown the other way, it goes the other way (%.0f m: a tumble never goes the same way twice)" % back)

	body.go_limp(Ragdoll.standing(), Vector2(Made.POOL + 5.0, -3.5), 0.0, 1.0, still, TICK)
	for k in 120:
		body.step(ground, TICK)
	var sunk := -3.5 - body.hips().y + (Ragdoll.SHIN + Ragdoll.THIGH)
	_check(sunk > 0.0 and sunk < 0.3, "in water it sinks slowly, nearly as heavy as the water (%.2f m in a second, not 4.9)" % sunk)


func _the_seat() -> void:
	var jolts := SeatJolts.new()
	var seat := Vector2(0.3, 0.5)
	for k in 30:
		jolts.feel(PackedFloat64Array([k * 0.0, 1.0, 0.0]), seat, 1.0, TICK)
	_check(absf(jolts.g - 1.0) < 1e-6 and jolts.belt == 0.0 and absf(jolts.lean) < 1e-6, "sitting still the seat holds the driver up with 1 g, and the belt takes nothing")
	jolts.forget()
	var x := 0.0
	var most := 0.0
	for k in 50:   # 20 m/s, then stopped dead in a tenth of a second: 20 g
		var speed := 20.0 if k < 28 else maxf(20.0 - 200.0 * (k - 27) * TICK, 0.0)
		x += speed * TICK
		jolts.feel(PackedFloat64Array([x, 1.0, 0.0]), seat, 1.0, TICK)
		most = maxf(most, jolts.belt)
		if k == 31:
			var before := jolts.speed_before(Vector2(x, 1.5))
			_check(absf(before.x - 20.0) < 0.5 and absf(before.y) < 0.1, "a driver let go as the rig is stopped goes on at the speed they had before it (%.1f m/s)" % before.x)
	_check(most > 15.0 and most < 21.0, "a rig stopped from 72 km/h in a tenth of a second puts %.0f g on the belt" % most)
	_check(jolts.lean > 0.05, "the body leans forward on the belt as the rig stops (%.0f degrees)" % rad_to_deg(jolts.lean))
	jolts.forget()
	x = 0.0
	for k in 40:   # flat out away from a standstill at 1 g
		x += 0.5 * 9.81 * TICK * TICK * (2 * k + 1)
		jolts.feel(PackedFloat64Array([x, 1.0, 0.0]), seat, 1.0, TICK)
	_check(jolts.belt < 1e-6 and absf(jolts.g - sqrt(2.0)) < 0.01, "pushed hard from behind the seat's back holds the driver (%.2f g in all), not the belt" % jolts.g)
	jolts.forget()
	for k in 30:
		jolts.feel(PackedFloat64Array([0.0, 1.0, PI]), seat, 1.0, TICK)
	_check(absf(jolts.belt - 1.0) < 1e-6, "upside down, the belt holds the driver's whole weight")


func _the_belt_setting() -> void:
	var tuning := DamageTuning.new()
	_check(tuning.thrown and tuning.belt_g == DamageTuning.BELT_AS_BUILT and not tuning.throws(DamageTuning.BELT_AS_BUILT - 0.5) and tuning.throws(DamageTuning.BELT_AS_BUILT + 0.5),
			"as built, a belt holds through %.0f g and no more" % DamageTuning.BELT_AS_BUILT)
	tuning.set_belt(DamageTuning.BELT_MOST)
	_check(not tuning.throws(1000.0), "at the top of its range it never lets go")
	tuning.set_belt(8.0)
	tuning.thrown = false
	_check(not tuning.throws(50.0), "and with throwing out turned off, nothing throws the driver out")
	var path := "user://ragdoll_check_damage.json"
	tuning.save(path)
	var again := DamageTuning.new()
	again.load_file(path)
	_check(not again.thrown and again.belt_g == 8.0, "the setting is kept in the damage tuning file")
	var panel := DamagePanel.new()
	panel.setup(again, path)
	_check(not panel.thrown_box.button_pressed and panel.belt.value == 8.0, "and shown in the Damage panel")
	panel.free()


# A person on foot, by themselves (called once they are in the tree and a frame has passed).
func _a_fall(on_foot: OnFoot) -> void:
	on_foot.aim_with_mouse = false
	var ground := _ground()
	on_foot.setup(ground, ViewSpace.new(), SoilTable.load_file("res://data/soils.json"))
	on_foot.step_out(Made.WALL + 1.0)
	_check(on_foot.walker.y == 3.0, "(a person on top of a wall 3 m high)")
	Input.action_press("foot_left")
	for k in 480:
		on_foot.walk(TICK)
		if on_foot.limp:
			break
	Input.action_release("foot_left")
	_check(on_foot.limp and on_foot.walker.x < Made.WALL, "walking off it, they land too hard to stay on their feet and go limp")
	var got_up := [false]
	on_foot.got_up.connect(func() -> void: got_up[0] = true)
	for k in 1200:
		on_foot.walk(TICK)
		if not on_foot.limp:
			break
	_check(got_up[0] and not on_foot.limp and on_foot.walker.on_floor and on_foot.walker.y == 0.0, "then come to rest and get up on the ground below")
	on_foot.step_out(Made.WALL - 3.0)
	Input.action_press("foot_jump")
	for k in 120:
		on_foot.walk(TICK)
	Input.action_release("foot_jump")
	_check(not on_foot.limp, "a standing jump on the flat lands them on their feet")
	on_foot.queue_free()


# The drive, tick by tick.
func _physics_process(_delta: float) -> bool:
	_ticks += 1
	var driving := _driving
	match _ticks:
		1:
			_a_fall(_person)
			_begin.call()
		60:
			_check(not driving.on_foot.out and driving.damage.thrown and driving.damage.belt_g == DamageTuning.BELT_AS_BUILT, "the drive begins with the driver in the seat, a belt holding them to %.0f g" % driving.damage.belt_g)
			driving.damage.set_belt(6.0)   # a weak belt, so the first hard knock throws them
			Input.action_press("go")
	if _ticks > 60 and _thrown_tick < 0 and not driving.on_foot.out:
		_leaned = Vector2(minf(_leaned.x, driving.jolts.lean), maxf(_leaned.y, driving.jolts.lean))
		_sat = Vector2(minf(_sat.x, driving.jolts.bob), maxf(_sat.y, driving.jolts.bob))
	if _ticks > 60 and _thrown_tick < 0 and driving.on_foot.limp:
		_check(_leaned.y - _leaned.x > deg_to_rad(10.0) and _sat.y - _sat.x > 0.03,
				"over the bumps the driver leaned from %.0f to %.0f degrees in the seat, and sat from %.0f mm down to %.0f mm up" % [rad_to_deg(_leaned.x), rad_to_deg(_leaned.y), -_sat.x * 1000.0, _sat.y * 1000.0])
		var view := driving.rig_view
		var body := driving.rig.seat_body()
		var points := view.driver_points(driving.jolts.lean, driving.jolts.nod, driving.jolts.bob)
		_check(view._driver is RagdollView and points[Ragdoll.HAND].distance_to(driving._seat + JsonFile.vec(body["hands"])) < 1e-3
				and points[Ragdoll.FOOT].distance_to(driving._seat + JsonFile.vec(body["feet"])) < 1e-3,
				"the driver in the seat is drawn as a body with joints, hands on the wheel and feet on the pedals as it moves")
		_thrown_tick = _ticks
		Input.action_release("go")
		_speed_when_thrown = driving.on_foot.body.speed(TICK).length()
		_check(driving.thrown_at > 6.0, "driving hard, a %.1f g knock throws the driver out of the seat" % driving.thrown_at)
		_check(driving.on_foot.out and not driving.rig_view._driver.visible and driving.on_foot.limp_view.visible and not driving.on_foot.view.visible,
				"the seat is empty and the driver is drawn limp")
		_check(_speed_when_thrown > 2.0, "flying out at %.0f km/h" % (_speed_when_thrown * 3.6))
		_check(not driving.get_in(), "lying there, they cannot get back in")
	if _thrown_tick > 0 and _ticks == _thrown_tick + 180:
		_check(driving.sim.rig_readings()["engine_speed"] < 30.0, "with nobody in the seat the engine stops (%.0f rpm)" % (driving.sim.rig_readings()["engine_speed"] * 60.0 / TAU))
		_check(absf(driving.camera.centre_x() - driving.on_foot.walker.x) < 3.0, "the view follows the driver, not the rig")
	if _thrown_tick > 0 and _up_tick < 0 and not driving.on_foot.limp:
		_up_tick = _ticks
		var person := driving.on_foot.walker
		_check(driving.on_foot.out and driving.on_foot.view.visible and not driving.on_foot.limp_view.visible and absf(person.y - driving.front.top(person.x)) < 1e-6,
				"after %.1f s they come to rest and get up on their feet" % ((_ticks - _thrown_tick) * TICK))
		_check(driving._said.begins_with("Back on your feet"), "and are told how to get back in")
	if _up_tick > 0 and _in_tick < 0 and absf(driving.sim.rig_readings()["speed"]) < 0.05:
		# once the rig has stopped where it went, walk them to its seat (put there, as a player would walk) and get in
		_in_tick = _ticks
		driving.on_foot.walker.stand_at(driving.front, driving.seat_place().x)
		_check(driving.get_in(), "beside the seat, E gets them back in")
		_check(not driving.on_foot.out and driving.rig_view._driver.visible and not driving.on_foot.visible, "and the driver sits in the seat again")
	if _ticks == 120 * 60 or (_in_tick > 0 and _ticks == _in_tick + 10):
		_check(_thrown_tick > 0, "(the driver was thrown out within a minute)")
		_check(_up_tick > 0, "(and got up again)")
		_check(_in_tick > 0, "(and got back in once the rig had stopped)")
		print("%s" % ("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
	return false


func _settle(body: Ragdoll, ground: FrontGround, most: float) -> float:
	for k in roundi(most / TICK):
		body.step(ground, TICK)
		if body.at_rest():
			return k * TICK
	return most


func _bones_of(points: Array[Vector2], size: float, within: float) -> bool:
	for bone: Array in Ragdoll.BONES:
		if absf(points[bone[0]].distance_to(points[bone[1]]) - bone[2] * size) > within:
			return false
	return true


func _joints_of(points: Array[Vector2], facing: float) -> bool:
	var body := Ragdoll.new()
	body.at = points
	body.facing = facing
	return _joints_bend_right(body)


func _bones_hold(body: Ragdoll, within: float) -> bool:
	for bone: Array in Ragdoll.BONES:
		if absf(body.at[bone[0]].distance_to(body.at[bone[1]]) - bone[2] * body.size) > within:
			return false
	return true


func _above_ground(body: Ragdoll, ground: FrontGround) -> bool:
	for i in body.at.size():
		if body.at[i].y - Ragdoll.RADIUS[i] < ground.top(body.at[i].x) - 0.01:
			return false
	return true


func _joints_bend_right(body: Ragdoll) -> bool:
	for limb: Array in [[Ragdoll.HIP, Ragdoll.KNEE, Ragdoll.FOOT, -1.0], [Ragdoll.HIP, Ragdoll.KNEE_FAR, Ragdoll.FOOT_FAR, -1.0],
			[Ragdoll.SHOULDER, Ragdoll.ELBOW, Ragdoll.HAND, 1.0], [Ragdoll.SHOULDER, Ragdoll.ELBOW_FAR, Ragdoll.HAND_FAR, 1.0]]:
		var upper: Vector2 = body.at[limb[1]] - body.at[limb[0]]
		var lower: Vector2 = body.at[limb[2]] - body.at[limb[1]]
		if upper.cross(lower) * limb[3] * body.facing < -0.01:   # within about 3 degrees of straight
			return false
	return true


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
