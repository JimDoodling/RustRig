extends SceneTree
## Test: a rig towing a trailer crosses a river by barge. The barge is made long enough for both; it waits
## until the trailer's wheels are on its deck too, carries the two over together, and the trailer comes off
## up the far bank still on the hitch. On the Mississippi at Memphis, on the North America map, with the
## buggy towing the ready-made tandem flat-deck.
## godot --headless --path rebuild/game -s tests/tow_barge_check.gd      (exit code 0 = all passed)

const ROUTE := [-90.25, 35.10, -90.02, 35.16]
const SAVE := "user://tow_barge_check_trip.json"

enum { HALF_ON, HELD_BACK, BOARDING, WAITING, RIDING, LEAVING }

var _failed := 0
var _main: Node
var _frames := 0
var _stage := HALF_ON
var _since := 0
var _river: RiverCrossing
var _said := PackedStringArray()
var _touched := 0   # the last frame a trailer wheel bore on the ground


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
		_main.garage.save_path = "user://tow_barge_check_rig.json"
		var rig: Dictionary = JsonFile.read(_main.STARTING_RIG)
		rig["parts"].append({ "part": "hitch_swivel", "at": _rear_of(rig) + Vector2(-0.1, 0.0), "flip": false })
		rig["trailer"] = JsonFile.read(RigHitch.READY_MADE_AT % "tandem_flatdeck")
		_main.rig.read(rig)
		_check(not RigHitch.of(_main.rig).is_empty() and RigHitch.towed(_main.rig) != null, "the buggy has a swivel hitch and tows the tandem flat-deck")
		_main.change_pack("north_america")
		_main.book.rig_at = {}
		_main.trip.route.clear()
		for n in range(0, ROUTE.size(), 2):
			_main.trip.route.add(ROUTE[n], ROUTE[n + 1])
		_main.trip.at_km = 0.0
		_main.planner.show_trip()
		_main.drive_route()
		var ground: GroundSource = _main.driving.ground
		if ground.rivers.is_empty():
			_check(false, "the route has a river on it")
			return _done()
		_river = ground.rivers[0]
		var train := RigHitch.train_long(_main.rig)
		_check(train > _main.rig.long() + 4.0 and RiverCrossing.deck_long >= train + RiverCrossing.DECK_SPARE - 0.01,
				"the barge has deck for the rig and its trailer: %.1f m for %.1f m of rig and trailer (the rig alone %.1f m)" % [RiverCrossing.deck_long, train, _main.rig.long()])
		_main.driving.barges.told.connect(func(line: String) -> void: _said.append(line))
		_main.driving.place_rig_at(_river.near - 4.0)
		return false
	if _frames <= 40:
		_since = _frames
		return false
	var driving: Driving = _main.driving
	var sim := driving.sim
	var bodies := sim.rig_bodies()
	var trailer := sim.trailer_bodies()
	var deck := driving.barges.deck_from(0)
	match _stage:
		HALF_ON:   # the rig all on the deck, its trailer still behind on the ramp and the bank: stop there
			Input.action_press("go", 0.4)
			if _wheels(bodies).x >= deck + 1.0:
				Input.action_release("go")
				Input.action_press("handbrake")
				_next(HELD_BACK)
			elif _frames - _since > 1500:
				_check(false, "the rig drives down onto the barge (rig at %.1f, deck %.1f)" % [bodies[0], deck])
				return _done()
		HELD_BACK:
			if driving.barges.holding():
				_check(false, "the barge does not leave with the trailer still on the bank (trailer wheels from %.1f, deck from %.1f)" % [_wheels(trailer).x, deck])
				return _done()
			if _frames - _since > 240:
				_check(_wheels(trailer).x < deck and _said.has("The trailer is not all on the barge yet: pull further on"),
						"with the rig on the deck and the trailer not, the barge waits and says to pull on (%s)" % ", ".join(_said))
				Input.action_release("handbrake")
				_next(BOARDING)
		BOARDING:   # on until the rig's front wheels are near the gate, then stop
			if not sim.hitched():
				_check(false, "the trailer stays on the hitch down the bank (%s)" % sim.trailer_readings())
				return _done()
			Input.action_press("go", 0.4)
			if _wheels(bodies).y >= deck + RiverCrossing.deck_long - 1.0:
				Input.action_release("go")
				Input.action_press("handbrake")
				_next(WAITING)
			elif _frames - _since > 1500:
				_check(false, "the rig and trailer drive down onto the barge (rig at %.1f, trailer at %.1f, deck %.1f to %.1f)" % [bodies[0], trailer[0], deck, deck + RiverCrossing.deck_long])
				return _done()
		WAITING:
			if driving.barges.holding():
				Input.action_release("handbrake")
				var wheels := _wheels(trailer)
				_check(sim.hitched() and wheels.x >= deck + BargeRide.WHEEL_CLEAR and _wheels(bodies).y <= deck + RiverCrossing.deck_long,
						"the barge leaves with the rig and every trailer wheel on its deck (trailer wheels from %.1f, deck from %.1f)" % [wheels.x, deck])
				_next(RIDING)
			elif _frames - _since > 600:
				_check(false, "the barge takes a rig and trailer parked on it (trailer wheels from %.1f, deck from %.1f; said: %s)" % [_wheels(trailer).x, deck, ", ".join(_said)])
				return _done()
		RIDING:
			if not driving.barges.holding():
				var wheels := _wheels(trailer)
				_check(sim.hitched() and not sim.trailer_readings()["torn"] and wheels.x >= deck and wheels.y <= deck + RiverCrossing.deck_long,
						"over the river the trailer is still on the hitch and on the deck (%.1f to %.1f, deck %.1f to %.1f)" % [wheels.x, wheels.y, deck, deck + RiverCrossing.deck_long])
				_next(LEAVING)
			elif _frames - _since > 3000:
				_check(false, "the barge gets across")
				return _done()
		LEAVING:
			Input.action_press("go", 0.5)
			if OS.get_environment("TOW_SAY") != "" and _frames % 20 == 0:
				var loads := []
				for station: Dictionary in sim.trailer_readings()["stations"]:
					loads.append(roundi(station["load"]))
				print("    rig %.1f trailer %.1f up %.2f loads %s deck %.1f far %.1f to %.1f h %.2f" % [bodies[0], trailer[0], trailer[1] - driving.ground.height(trailer[0]), loads, deck, _river.far, _river.to, driving.ground.height(trailer[0])])
			for station: Dictionary in sim.trailer_readings()["stations"]:
				if station["load"] > 0.0:
					_touched = _frames
			if _wheels(trailer).x > _river.to + 5.0:
				var touching := 1 if _frames - _touched < 30 else 0   # (over the bank's top it may hop for a moment)
				_check(sim.hitched() and touching > 0, "the trailer comes off up the far bank on the hitch, on its wheels (hitched %s, %d axles touching, trailer at %.1f, %.2f up from the ground)" % [sim.hitched(), touching, trailer[0], trailer[1] - driving.ground.height(trailer[0])])
				return _done()
			if not sim.hitched() or _frames - _since > 1500:
				_check(false, "the trailer comes off up the far bank on the hitch (hitched %s, trailer wheels at %.1f, bank at %.1f)" % [sim.hitched(), _wheels(trailer).x, _river.far])
				return _done()
	return false


func _rear_of(rig: Dictionary) -> Vector2:
	var rear := Vector2(INF, 0.0)
	for key: String in rig["nodes"]:
		var at := JsonFile.vec(rig["nodes"][key])
		if at.x < rear.x:
			rear = at
	return rear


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
	print("tow_barge_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failed += 1
