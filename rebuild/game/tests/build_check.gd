extends SceneTree
## Test: rigs as the builder makes them. What is held on is worked out from where things are, springs are
## fitted so a rig stands as drawn, and only what a shaft reaches is driven.
## godot --headless --path rebuild/game -s tests/build_check.gd      (exit code 0 = all passed)

var _failed := 0
var _soils: SoilTable
var _track: Track
var _catalog: PartsCatalog


func _init() -> void:
	_soils = SoilTable.load_file("res://data/soils.json")
	_soils.load_tuning("res://data/soil_tuning.json")
	_track = Track.load_file("res://data/tracks/proving_ground.json", _soils)
	_catalog = PartsCatalog.load_file("res://data/parts.json")

	# the shipped buggy, read as a builder's rig
	var buggy := RigModel.load_file("res://data/rigs/long_travel_buggy.json", _catalog)
	var check := RigCheck.new(buggy)
	_check(check.problems().is_empty(), "everything on the shipped buggy is held on: %s" % ", ".join(check.problems()))
	var driveline := RigDriveline.new(buggy)
	_check(driveline.shafts.size() == 2 and driveline.has_transfer_case(), "two shafts fit it with a transfer case")
	var again := RigModel.new(_catalog)
	again.read(buggy.to_data())
	_check(again.to_data() == buggy.to_data() and again.to_data().hash() == buggy.copy().to_data().hash(), "a rig saved and read back is the same rig")

	# the handbrake: as strong as the rig says, on the wheels the rig says
	var braked := 0
	while buggy.stations[braked]["handbrake_nm"] <= 0.0:
		braked += 1
	_check(_handbrake(_stand(buggy), braked) < 0.5, "the buggy's handbrake locks its wheels at speed (%.1f m/s, wheels %.1f rad/s)" % [_handbrake_from, _handbrake_result])
	var none := buggy.copy()
	none.stations[braked]["handbrake_nm"] = 0.0
	_check(_handbrake(_stand(none), braked) > 10.0, "turned right down it does nothing (wheels %.1f rad/s)" % _handbrake_result)
	var old := buggy.to_data()
	old["stations"][braked].erase("handbrake_nm")
	old["stations"][braked]["handbrake"] = true
	again.read(old)
	_check(again.stations[braked]["handbrake_nm"] == _catalog.axle(buggy.stations[braked]["axle"])["handbrake_nm"], "a rig saved before the handbrake had a strength gets its axle's own")

	# a rig welded up from nothing: a box of four tubes, engine, seat, two axles, one shaft
	var rig := RigModel.new(_catalog)
	var floor_rear := rig.add_node(Vector2(-1.4, 0.0))
	var floor_front := rig.add_node(Vector2(1.4, 0.0))
	var rear_tower := rig.add_node(Vector2(-1.5, 0.85))
	var front_tower := rig.add_node(Vector2(1.5, 0.85))
	for pair: Array in [[floor_rear, floor_front], [floor_rear, rear_tower], [floor_front, front_tower], [rear_tower, front_tower]]:
		rig.add_tube(pair[0], pair[1])
	_check(not rig.add_tube(floor_front, floor_rear), "two points take one tube, not two")
	var engine := rig.add_part("bbv8_74", Vector2(0.0, 0.4), false)
	rig.add_part("cockpit", Vector2(0.9, 0.42), false)
	var rear := rig.add_station(Vector2(-1.9, -0.05), Vector2(-0.9, 0.0), Vector2(-1.5, 0.85))
	var front := rig.add_station(Vector2(1.9, -0.05), Vector2(0.9, 0.0), Vector2(1.5, 0.85))
	rig.stations[rear]["shaft"] = PackedVector2Array()
	check = RigCheck.new(rig)
	_check(check.problems().is_empty(), "everything on a rig built from nothing is held on: %s" % ", ".join(check.problems()))
	_check(rig.fitted().size() == 4, "the engine brings its gearbox and the seat its driver")
	driveline = RigDriveline.new(rig)
	_check(driveline.shafts.size() == 1 and not driveline.has_transfer_case(), "one shaft needs no transfer case")
	var spec := RigPhysics.spec(rig)
	_check(spec["driveline"]["axles"][rear]["connected"] and not spec["driveline"]["axles"][front]["connected"], "only the axle with a shaft is driven")
	_check(spec["driveline"]["transfer"]["low"] == 1.0, "with no transfer case there is no low range")

	var sim := _stand(rig)
	var bodies := sim.rig_bodies()
	var readings := sim.rig_readings()
	_check(absf(rad_to_deg(bodies[2])) < 1.0, "it stands level, as drawn (%.2f deg)" % rad_to_deg(bodies[2]))
	for i in 2:
		var length: float = readings["stations"][i]["shock_length"]
		_check(absf(length - rig.shock_length(i)) < 0.015, "the %s springs hold it where it was drawn (coilover %.3f m, drawn %.3f m)" % [rig.station_names()[i].to_lower(), length, rig.shock_length(i)])
	_check(_drive(sim) > 10.0, "it drives on its one shaft (%.1f m in 6 s)" % _drive_result)

	# a second shaft
	rig.stations[front]["shaft"] = PackedVector2Array()
	driveline = RigDriveline.new(rig)
	_check(driveline.has_transfer_case() and driveline.shaft_to(front)["part_time"] and not driveline.shaft_to(rear)["part_time"],
			"a second shaft fits the transfer case; the front axle is the one that can be let go")
	_check(RigPhysics.spec(rig)["driveline"]["transfer"]["low"] > 2.0, "and with it comes low range")

	# no driveline, no drive
	var loose := rig.copy()
	loose.stations[rear]["shaft"] = null
	loose.stations[front]["shaft"] = null
	_check(RigCheck.new(loose).problems().size() == 1, "a rig with no shaft is told so: %s" % ", ".join(RigCheck.new(loose).problems()))
	sim = _stand(loose)
	_check(absf(_drive(sim)) < 0.3 and sim.rig_readings()["engine_speed"] > 300.0, "with no shaft the engine revs and the rig goes nowhere (%.2f m)" % _drive_result)

	# an engine that touches nothing
	loose = rig.copy()
	loose.parts[engine]["at"] = Vector2(0.0, 3.0)
	check = RigCheck.new(loose)
	_check(check.parts[engine] != "" and check.shafts[rear] != "", "an engine floating over the frame is not held, and its shafts turn nothing")
	var left := check.held_copy()
	_check(left.parts.size() == 1 and left.shafted().is_empty(), "it stays behind in the garage")
	sim = _stand(left)
	_check(absf(_drive(sim)) < 0.3 and sim.rig_readings()["engine_speed"] == 0.0, "the rig without it only sits there (%.2f m)" % _drive_result)
	_check(sim.rig_readings()["mass"] < RigWeights.new(rig, RigDriveline.new(rig)).mass - 390.0, "and is lighter by an engine and gearbox")

	# a wheel with no suspension
	loose = rig.copy()
	loose.stations[front]["shock_top"] = Vector2(1.9, 0.5)
	check = RigCheck.new(loose)
	_check(check.stations[front] != "" and check.held_copy().stations.size() == 1, "wheels whose coilover is bolted to nothing are not on the rig: %s" % check.stations[front])
	loose.stations[front]["shock_top"] = Vector2(1.5, 0.85)
	loose.stations[front]["hub"] = Vector2(2.6, -0.4)
	_check(RigCheck.new(loose).stations[front].contains("cannot reach"), "nor are wheels too far away for their coilover")

	# moving the frame takes its mounts along
	loose = rig.copy()
	loose.move_node(rear_tower, Vector2(-1.6, 1.0))
	_check(loose.stations[rear]["shock_top"].is_equal_approx(Vector2(-1.6, 1.0)), "a coilover mount moves with the node it is welded to")
	_check(loose.stations[rear]["arm_pivot"].is_equal_approx(Vector2(-0.9, 0.0)), "a mount on a tube that did not move stays put")
	loose.move_node(floor_rear, Vector2(-1.4, -0.2))
	_check(loose.is_on_tube(loose.stations[rear]["arm_pivot"]) and loose.stations[rear]["arm_pivot"].y < -0.1, "an arm pivot rides along with its tube")
	var new_node := loose.split_tube(0, Vector2(0.0, 0.3))
	_check(loose.tubes.size() == 5 and loose.is_on_tube(loose.nodes[new_node]), "a tube can be cut in two with a new point")
	loose.remove_node(new_node)
	_check(loose.tubes.size() == 3 and not loose.nodes.has(new_node), "taking a point away takes its tubes")
	loose.remove_part(engine)
	_check(loose.shafted().is_empty(), "taking the engine out takes the shafts with it")

	print("build_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


var _drive_result := 0.0


# Put what is held of a rig on the start pad with the brake on and let it settle.
func _stand(rig: RigModel) -> RigSim:
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	GroundStream.new(sim, _track).load_all_around(_track.start_x)
	sim.place_rig(RigPhysics.spec(RigCheck.new(rig).held_copy()), _track.start_x)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	return sim


# Six seconds at full throttle. Returns how far it got.
func _drive(sim: RigSim) -> float:
	var from: float = sim.rig_bodies()[0]
	sim.set_drive(1.0, 0.0, false)
	sim.step_fixed(120 * 6)
	_drive_result = sim.rig_bodies()[0] - from
	return _drive_result


var _handbrake_result := 0.0
var _handbrake_from := 0.0


# Full throttle, then lift off and pull the handbrake for half a second. Returns how fast the wheels of that station still turn.
func _handbrake(sim: RigSim, station: int) -> float:
	_drive(sim)
	_handbrake_from = sim.rig_readings()["speed"]
	sim.set_drive(0.0, 0.0, true)
	sim.step_fixed(60)
	_handbrake_result = absf(sim.rig_readings()["stations"][station]["wheel_speed"])
	return _handbrake_result


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
