extends SceneTree
## Test: a river on a drive and the barge that crosses it. The rig drives down the bank onto the barge and
## stops; the barge takes it over by itself and it drives off up the far bank. A rig that ends up in the
## river is hauled out onto a bank. On the Mississippi at Memphis, on the North America map.
## godot --headless --path rebuild/game -s tests/barge_check.gd      (exit code 0 = all passed)

const ROUTE := [-90.25, 35.10, -90.02, 35.16]
const SAVE := "user://barge_check_trip.json"

enum { BOARDING, STOPPING, RIDING, LANDED, LEAVING, SWAMPING, DONE }

var _failed := 0
var _main: Node
var _frames := 0
var _stage := BOARDING
var _since := 0            # the frame the stage began
var _river: RiverCrossing
var _stood := Vector2.ZERO # how high the rig stood on the deck and its pitch, before the barge left
var _clock := 0.0          # the physics' clock when the barge took the rig
var _ticks := 0            # and the engine's count of physics steps
var _fastest := 0.0
var _said := PackedStringArray()
var _creek := {}           # a creek on the route


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 2:
		return false
	if _frames == 2:
		_main.save_path = SAVE   # the player's own trip and rig are left alone
		_main.garage.save_path = "user://barge_check_rig.json"
		_main.rig.read(JsonFile.read(_main.STARTING_RIG))
		_main.change_pack("north_america")
		_main.trip.route.clear()
		for n in range(0, ROUTE.size(), 2):
			_main.trip.route.add(ROUTE[n], ROUTE[n + 1])
		_main.trip.at_km = 0.0
		_main.planner.show_trip()
		_main.drive_route()
		var ground: GroundSource = _main.driving.ground
		_check(ground.rivers.size() >= 1, "the route across the Mississippi has a river on it (%d)" % ground.rivers.size())
		if ground.rivers.is_empty():
			return _done()
		_river = ground.rivers[0]
		_the_river_is_shaped(_main.driving)
		_main.driving.barges.told.connect(func(line: String) -> void: _said.append(line))
		# first a creek: the rig is set down in one, and stands in its water
		for pool in ground.pools_between(0.0, ground.end_x):
			if not ground.water.has(pool) and _creek.is_empty():
				_creek = pool
		_check(not _creek.is_empty(), "the route has a creek on it as well")
		_main.driving.place_rig_at(0.5 * (_creek["from"] + _creek["to"]) if not _creek.is_empty() else _river.near - 8.0)
		return false
	if _frames == 40 and not _creek.is_empty():
		var wading: Driving = _main.driving
		var under := 0.0
		for station: Dictionary in wading.sim.rig_readings()["stations"]:
			under = maxf(under, station["submerged"])
		_check(under > 0.1 and under < 0.9, "set down in the creek, the rig stands in its water (a wheel %d%% under)" % roundi(under * 100.0))
		_check(wading.water_view._sheets.has(_creek["from"]) and wading.front.water_over(0.5 * (_creek["from"] + _creek["to"]), _creek["level"] - 0.2) > 0.19, "the creek is drawn, and a person on foot would be in it too")
		wading.place_rig_at(_river.near - 8.0)
		_since = _frames
	if _frames <= 40:
		return false
	var driving: Driving = _main.driving
	var bodies := driving.sim.rig_bodies()
	var speed: float = driving.sim.rig_readings()["speed"]
	var deck := driving.barges.deck_from(0)
	match _stage:
		BOARDING:
			Input.action_press("go", 0.45)
			if _wheels(bodies).x >= deck + 1.5:
				Input.action_release("go")
				Input.action_press("handbrake")
				_next(STOPPING)
			elif _frames - _since > 1200:
				_check(false, "the rig drives down the bank onto the barge (it is at %.1f, the deck begins at %.1f)" % [bodies[0], deck])
				return _done()
		STOPPING:
			if driving.barges.holding():
				Input.action_release("handbrake")
				var wheels := _wheels(bodies)
				_check(wheels.x >= deck + BargeRide.WHEEL_CLEAR and wheels.y <= deck + RiverCrossing.DECK, "the barge leaves with every wheel on its deck")
				_check(not driving.barges._at_far[0] and is_equal_approx(deck, _river.deck_from(false)), "from the near bank")
				_check(driving.barge_view.visible and driving.barge_view.front.visible, "the barge is drawn")
				_stood = Vector2(bodies[1] - _river.deck, bodies[2])
				_clock = driving.sim.time()
				_ticks = Engine.get_physics_frames()
				_next(RIDING)
			elif _frames - _since > 600:
				_check(false, "the barge leaves once the rig is parked on it (speed %.2f m/s)" % speed)
				return _done()
		RIDING:
			_fastest = maxf(_fastest, absf(driving.barges.speed))
			Input.action_press("go", 1.0)   # a foot on the pedal does nothing while the barge has the rig
			if not driving.barges.holding():
				Input.action_release("go")
				var took := float(Engine.get_physics_frames() - _ticks) / Engine.physics_ticks_per_second
				var wheels := _wheels(bodies)
				_check(driving.barges._at_far[0] and is_equal_approx(deck, _river.deck_from(true)), "the barge lies at the far bank")
				_check(wheels.x >= deck and wheels.y <= deck + RiverCrossing.DECK - BargeRide.WHEEL_CLEAR, "with the rig on its deck")
				_check(absf(bodies[1] - _river.deck - _stood.x) < 0.01 and absf(bodies[2] - _stood.y) < 0.005, "standing as it stood (%.3f m higher, %.4f rad more nose-up)" % [bodies[1] - _river.deck - _stood.x, bodies[2] - _stood.y])
				_check(driving.sim.time() - _clock < 0.05, "the physics stood still for the ride (%.2f s went by)" % (driving.sim.time() - _clock))
				_check(took < maxf(BargeRide.RIDE_TAKES, _river.ride() / BargeRide.FASTEST) + BargeRide.GATHERS + 2.0 * BargeRide.RAMP_TAKES + 1.0, "%.0f m of river took %.0f s (%.0f km/h at its fastest)" % [_river.ride(), took, _fastest * 3.6])
				_check(driving.barges.ramps(0).is_equal_approx(Vector2(1.0, 0.0)), "its ramp is down on the far bank and the other is up")
				_check(_said.size() == 2, "the dash said it was leaving and that it had landed (%s)" % ", ".join(_said))
				_next(LANDED)
			elif _frames - _since > 60 * 120:
				_check(false, "the barge gets across (%.0f m of %.0f gone)" % [driving.barges._gone, _river.ride()])
				return _done()
		LANDED:
			# left alone on the deck, the barge does not set off back with it
			if _frames - _since > 240:
				_check(not driving.barges.holding(), "the barge does not take a rig back that it has just brought")
				_next(LEAVING)
		LEAVING:
			Input.action_press("go", 0.6)
			if bodies[0] > _river.to + 2.0:
				Input.action_release("go")
				_check(true, "the rig drives off up the far bank")
				_check(not driving.barge_view.visible or bodies[0] < _river.far + Driving.BARGE_SEEN_FROM, "and the barge is left behind")
				# set down in midstream, it sinks and is hauled out
				driving.sim.carry_rig(0.5 * (_river.near + _river.far) - bodies[0], _river.level - bodies[1], true)
				driving.stream.load_all_around(0.5 * (_river.near + _river.far))
				_next(SWAMPING)
			elif _frames - _since > 1800:
				_check(false, "the rig drives off up the far bank (it is at %.1f, the bank's top at %.1f)" % [bodies[0], _river.to])
				return _done()
		SWAMPING:
			if not _river.holds(bodies[0]):
				_check(true, "a rig in the river is hauled out onto a bank (%.0f m from the water)" % minf(absf(bodies[0] - _river.near), absf(bodies[0] - _river.far)))
				return _done()
			if _frames - _since > 60 * 40:
				_check(false, "a rig in the river is hauled out onto a bank (it is %.1f m under)" % (_river.level - bodies[1]))
				return _done()
	return false


func _the_river_is_shaped(driving: Driving) -> void:
	var ground: GroundSource = driving.ground
	_check(_river.far - _river.near > 2.0 * RiverCrossing.berth(), "the river has room for a landing on each bank and water between (%.0f m)" % (_river.far - _river.near))
	_check(absf(ground.height(_river.from) - _river.high_from) < 0.3 and absf(ground.height(_river.to) - _river.high_to) < 0.3, "its banks begin where the land stood")
	var steepest := 0.0
	var x := _river.from
	while x < _river.near:
		steepest = maxf(steepest, absf(ground.height(x + 0.5) - ground.height(x)) / 0.5)
		x += 0.5
	_check(steepest <= RiverCrossing.GRADE * 1.05, "the cutting down to the landing is no steeper than %.0f degrees (%.0f)" % [rad_to_deg(atan(RiverCrossing.GRADE)), rad_to_deg(atan(steepest))])
	var mid := 0.5 * (_river.near + _river.far)
	_check(ground.height(mid) < _river.level - 2.0, "midstream is deep (%.1f m)" % (_river.level - ground.height(mid)))
	_check(absf(ground.height(_river.near + RiverCrossing.RAMP + 1.0) - _river.deck) < 1e-6 and absf(ground.height(_river.far - RiverCrossing.RAMP - 1.0) - _river.deck) < 1e-6, "each landing is level at the height of the deck")
	_check(ground.height(_river.near + RiverCrossing.RAMP + RiverCrossing.DECK + 0.1) > _river.deck + 0.5, "with a gate at its river end")
	var deck_soil := driving.soils.index_of("deck")
	_check(ground.stack(_river.near + 5.0, 0.0)[0][0] == deck_soil and ground.stack(mid, 0.0)[0][0] != deck_soil and ground.stack(_river.from + 1.0, 0.0)[0][0] != deck_soil, "the landings are deck and nothing else is")
	_check(ground.water.any(func(pool: Dictionary) -> bool: return is_equal_approx(pool["level"], _river.level) and pool["from"] <= _river.near and pool["to"] >= _river.far), "water stands from bank to bank")
	_check(is_equal_approx(ground.set_down_at(mid - 20.0), _river.ashore(mid - 20.0)) and ground.set_down_at(mid - 20.0) < _river.near and ground.set_down_at(_river.from - 3.0) == _river.from - 3.0,
			"a rig is never set down in the water")
	var land := ground.beside()
	_check(absf(ground.height(mid) - ground.height(mid)) < 1e-9 and land.shape(mid) + 0.0 >= -RouteRules.RIVER_ROOM - 1e-6 and land.shape(mid) <= RouteRules.RIVER_ROOM + 1e-6, "the land beside is shown the river's water, as near as its shapes have room for")
	# out on the river the land behind is water: inside the map's rounded edge, standing level, with nothing growing in it
	var by := land.place(mid, 10.0)
	var beyond := land.place(mid, 60.0)
	var grows := PackedFloat32Array()
	grows.resize(Flora.LOOK_ROOM)
	var flora := Flora.shared(land.map())
	_check(land.wet(by[0], by[1]) >= MapData.SHORE and land.wet(beyond[0], beyond[1]) >= MapData.SHORE, "beside the barge the map has water (%.2f and %.2f of the ground)" % [land.wet(by[0], by[1]), land.wet(beyond[0], beyond[1])])
	var level_by := land.water_level(by[0], by[1], mid, 10.0)
	var level_beyond := land.water_level(beyond[0], beyond[1], mid, 60.0)
	_check(absf(level_by - _river.level) < 1e-6 and absf(level_beyond - _river.level) < 1e-6,
			"it stands there at the height the barge floats at (%.2f m and %.2f m, the crossing %.2f m)" % [level_by, level_beyond, _river.level])
	_check(_river.level > minf(_river.high_from, _river.high_to) - 0.5, "which is up at the lower bank: the river is full (%.2f m under it)" % (minf(_river.high_from, _river.high_to) - _river.level))
	_check(flora == null or flora.look(by[0], by[1], grows) < 0, "and nothing grows in it")


func _wheels(bodies: PackedFloat64Array) -> Vector2:
	var from := INF
	var to := -INF
	for wheel in range(6, bodies.size(), 10):
		from = minf(from, bodies[wheel])
		to = maxf(to, bodies[wheel])
	return Vector2(from, to)


func _next(stage: int) -> void:
	_stage = stage
	_since = _frames


func _done() -> bool:
	Input.action_release("go")
	Input.action_release("handbrake")
	print("barge_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
