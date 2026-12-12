extends SceneTree
## Test: a river on a drive and the barge that crosses it. The rig drives down the bank onto the barge and
## stops; the barge takes it over by itself and it drives off up the far bank. A rig that ends up in the
## river is hauled out onto a bank. On the Mississippi at Memphis, on the North America map. Then the sea:
## a route over the Strait of Juan de Fuca is crossed by barge too, and the open water of so long a crossing
## is passed in one go while the clock goes on.
## godot --headless --path rebuild/game -s tests/barge_check.gd      (exit code 0 = all passed)

const ROUTE := [-90.25, 35.10, -90.02, 35.16]
const STRAIT := [-123.43, 48.08, -123.40, 48.46]   # Port Angeles to Victoria: 33 km of sea
const SAVE := "user://barge_check_trip.json"

enum { BOARDING, STOPPING, RIDING, LANDED, LEAVING, SWAMPING, STRAIT_WAITING, STRAIT_RIDING, DONE }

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
var _hour := 0.0           # the time of day when the barge left to cross the strait


func _initialize() -> void:
	Seasons.left_out = true  # this check is not about the seasons: the same on any real day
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
		_main.book.rig_at = {}   # the rig has not been anywhere yet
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
		# (the river winds along this route and is crossed three times: the nearest creek is on the ground past its end)
		for pool in ground.pools_between(0.0, ground.end_x + 3000.0):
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
		_check(not wading.water_view.sheets_over(0.5 * (_creek["from"] + _creek["to"])).is_empty() and wading.front.water_over(0.5 * (_creek["from"] + _creek["to"]), _creek["level"] - 0.2) > 0.19, "the creek is drawn, and a person on foot would be in it too")
		_the_creek_spreads(wading)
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
				_check(wheels.x >= deck + BargeRide.WHEEL_CLEAR and wheels.y <= deck + RiverCrossing.deck_long, "the barge leaves with every wheel on its deck")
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
				_check(wheels.x >= deck and wheels.y <= deck + RiverCrossing.deck_long - BargeRide.WHEEL_CLEAR, "with the rig on its deck")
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
				if not _to_the_strait():
					return _done()
				_next(STRAIT_WAITING)
			if _frames - _since > 60 * 40:
				_check(false, "a rig in the river is hauled out onto a bank (it is %.1f m under)" % (_river.level - bodies[1]))
				return _done()
		STRAIT_WAITING:
			if driving.barges.holding():
				_hour = driving.clock.hour
				_ticks = Engine.get_physics_frames()
				_next(STRAIT_RIDING)
			elif _frames - _since > 600:
				_check(false, "the barge leaves with the rig parked on it")
				return _done()
		STRAIT_RIDING:
			if not driving.barges.holding():
				var took := float(Engine.get_physics_frames() - _ticks) / Engine.physics_ticks_per_second
				var minutes := fposmod(driving.clock.hour - _hour, 24.0) * 60.0
				var wheels := _wheels(bodies)
				var landing := _river.deck_from(true)
				_check(driving.barges._at_far[0] and wheels.x >= landing and wheels.y <= landing + RiverCrossing.deck_long, "the barge lands the rig on the far shore, on its deck")
				_check(took < BargeRide.LONG, "%.1f km of sea took %.0f s to sit through: the open water was passed in one go" % [_river.ride() / 1000.0, took])
				_check(minutes > 0.8 * (_river.ride() - BargeRide.SEEN_OFF - BargeRide.SEEN_IN) / BargeRide.OPEN_WATER_SPEED / 60.0, "and the clock went on %.0f minutes for it" % minutes)
				_check(driving.stream.loaded_chunks().has(driving.stream.chunk_at(bodies[0])), "the ground is laid where the rig has come to")
				return _done()
			elif _frames - _since > 60 * 90:
				_check(false, "the barge gets across the strait (%.0f m of %.0f gone)" % [driving.barges._gone, _river.ride()])
				return _done()
	return false


# Back to the map, and a route over the sea: it can be driven, and has a barge. False if it has not.
func _to_the_strait() -> bool:
	_main.back_to_map()
	_main.trip.route.clear()
	_main.book.rig_at = {}   # this check sets its rig down where it likes: the rig has not been anywhere
	for n in range(0, STRAIT.size(), 2):
		_main.trip.route.add(STRAIT[n], STRAIT[n + 1])
	_main.trip.at_km = 0.0
	var planner: RoutePlanner = _main.planner
	planner.show_trip()
	_check(not planner._drive.disabled and planner._notice.text.contains("a barge takes you over"), "a route across the sea can be driven (%s)" % planner._notice.text)
	_main.drive_route()
	var ground: GroundSource = _main.driving.ground
	var on_route := ground.rivers.filter(func(river: RiverCrossing) -> bool: return river.from < ground.end_x).size()
	_check(on_route == 1, "and has a barge crossing on it (%d)" % on_route)
	if ground.rivers.is_empty():
		return false
	_river = ground.rivers[0]
	_check(is_zero_approx(_river.level) and _river.ride() > BargeRide.LONG * BargeRide.FASTEST, "the sea stands at the sea's level under its shores (%.2f m), %.1f km from landing to landing" % [_river.level, _river.ride() / 1000.0])
	Input.action_press("handbrake")
	_main.driving.place_rig_at(_river.deck_from(false) + 3.6)
	_main.driving.barges._boarded = true   # as if it had driven on
	return true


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
	_check(ground.height(_river.near + RiverCrossing.RAMP + RiverCrossing.deck_long + 0.1) > _river.deck + 0.5, "with a gate at its river end")
	var rig_long := driving.rig.long()
	RiverCrossing.room_for(13.3)
	var longer := RiverCrossing.deck_long
	var berth_longer := RiverCrossing.berth()
	RiverCrossing.room_for(rig_long)
	_check(rig_long > 2.5 and rig_long < RiverCrossing.DECK - RiverCrossing.DECK_SPARE and RiverCrossing.deck_long == RiverCrossing.DECK and longer == 14.5
			and is_equal_approx(berth_longer, RiverCrossing.RAMP + 14.5 + RiverCrossing.GATE),
			"the barge is as long as the rig it carries needs: %.0f m of deck for this one, %.1f m long, and %.1f m for one of 13.3 m" % [RiverCrossing.deck_long, rig_long, longer])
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


# Water finds its own level: ground cut away below a pool's water, beside it, is under that water too; the
# land behind has a creek's water at the creek's level, and of its colour.
func _the_creek_spreads(wading: Driving) -> void:
	# the rule by itself (GroundSource.fit_pool), on a made-up bed: water 0.5 deep from 10 to 14 m, banks 1 m high
	var cut := func(x: float) -> float: return 0.0 if x > 10.0 and x < 14.0 else 0.2 if x >= 14.0 and x < 17.0 else 1.0
	var pool := { "from": 10.0, "to": 14.0, "level": 0.5 }
	_check(GroundSource.fit_pool(pool, cut) and pool["to"] > 16.9 and pool["to"] < 17.5 and is_equal_approx(pool["from"], 10.0) and is_equal_approx(pool["level"], 0.5),
			"a trench cut 3 m on from a pool's bank, below its water, is under that water (it reaches to %.1f m)" % pool["to"])
	_check(not GroundSource.fit_pool(pool, cut), "and then the pool is at rest")
	var let_out := func(x: float) -> float: return 0.0 if x > 10.0 and x < 14.0 else 0.3 if x >= 14.0 else 1.0
	pool = { "from": 10.0, "to": 14.0, "level": 0.5, "creek": true }
	_check(GroundSource.fit_pool(pool, let_out) and absf(pool["level"] - 0.28) < 0.011 and pool["to"] < 15.0,
			"a creek whose bank is cut away for good runs out down to what still holds it (%.2f m)" % pool["level"])
	pool = { "from": 10.0, "to": 14.0, "level": 0.5 }
	_check(not GroundSource.fit_pool(pool, let_out) and is_equal_approx(pool["level"], 0.5) and is_equal_approx(pool["to"], 14.0), "other water does not empty")
	pool = { "from": 12.0, "to": 12.0, "level": 0.5, "ford": true }
	_check(GroundSource.fit_pool(pool, let_out, -INF, INF, 40.0) and absf(pool["level"] - 0.28) < 0.011 and pool["to"] < 15.0 and pool["from"] < 10.5,
			"a ford lies from bank to bank, and where the land falls away past it, no higher than what holds it (%.2f m)" % pool["level"])
	# on the drive: the ground past the creek's far bank is cut down under its water
	var from: float = _creek["from"]
	var to: float = _creek["to"]
	var level: float = _creek["level"]
	var wide := RigSim.column_width()
	var per := RigSim.chunk_columns()
	for chunk in range(floori((to - 0.5) / (per * wide)), floori((to + 3.0) / (per * wide)) + 1):
		var laid: Dictionary = wading.stream._laid[chunk]
		var tops: PackedFloat64Array = laid["tops"].duplicate()
		for k in per:
			var x := (chunk * per + k) * wide
			if x > to - 0.5 and x < to + 3.0:
				tops[k] = minf(tops[k], level - 0.3)
		wading.sim.set_ground_chunk(chunk, tops, laid["materials"], laid["thicknesses"])
	_check(wading.stream.tend_water(to, 10.0, wading._ground_now) and _creek["to"] > to + 2.5 and _creek["to"] < to + 4.0 and is_equal_approx(_creek["from"], from),
			"ground cut down beside the creek, under its water: the creek spreads over it (%.1f m further)" % (_creek["to"] - to))
	wading.water_view.pools_changed()
	var drawn := wading.water_view.sheets_over(0.5 * (from + to))
	var sheet: Polygon2D = drawn["sheet"] if not drawn.is_empty() else null
	# (drawn from bank to bank as the ground has them, to within the places the surface is looked at)
	_check(sheet != null and absf(drawn["pool"]["to"] - _creek["to"]) < 2.0 * GroundSource.RUN_CELL and absf(sheet.polygon[1].x - (drawn["pool"]["to"] - drawn["pool"]["from"] + WaterView.EDGE_PAST) * ViewSpace.PIXELS_PER_METRE) < 1.0 and wading.front.water_over(to + 2.0, level - 0.2) > 0.19,
			"it is drawn that wide, and a person on foot there would be in it (drawn %.2f to %.2f, the creek %.2f to %.2f, sheet to %.1f px)" % [drawn["pool"]["from"] if sheet else 0.0, drawn["pool"]["to"] if sheet else 0.0, _creek["from"], _creek["to"], sheet.polygon[1].x if sheet else 0.0])
	# the land behind: water of the map's by the creek stands at the creek's level, unless it is plainly other water
	var beside := (wading.ground as RouteGround).beside()
	var middle := 0.5 * (from + to)
	var wet := beside.place(_river.near + 10.0, 5.0)   # a place the map has water at: the river's
	var mapped: float = beside.map().water_level_at(wet[0], wet[1]) * _main.rules.height_scale
	_creek["level"] = mapped - 1.0
	_check(absf(beside.water_level(wet[0], wet[1], middle, 5.0) - (mapped - 1.0)) < 0.01, "water the map has behind a creek, a metre over its level, is let down to the creek's level")
	_creek["level"] = mapped + 1.0
	_check(absf(beside.water_level(wet[0], wet[1], middle, 5.0) - mapped) < 0.01, "but a metre under it, it is not lifted to the creek's: it would stand over the land about it")
	_creek["level"] = mapped + 10.0
	_check(absf(beside.water_level(wet[0], wet[1], middle, 5.0) - mapped) < 0.01, "and water ten metres off it is other water: it keeps its own")
	_creek["level"] = level
	# and its colour is the pool's own, wherever the rig is beside it
	var off := from - 30.0
	var alone := true
	for other in wading.ground.pools_between(off - WaterView.OWN_WITHIN, off + WaterView.OWN_WITHIN):
		alone = alone and (is_same(other, _creek) or maxf(other["from"] - off, off - other["to"]) > 31.0)
	_check(not alone or wading.water_view.own_about(off).is_equal_approx(wading.water_view.own_about(middle)), "the water behind takes the colour of the creek itself, not of the ground the rig stands on")

