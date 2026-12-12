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
	_soils.stop_varying()   # what is measured here is the parts: the soils are held the same everywhere (drive_check measures how they vary)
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
	var shelf := RigShelf.new("user://build_check_rigs")
	for old in shelf.names():
		shelf.drop(old)
	var other := buggy.copy()
	other.name = "A/B: test? rig"   # marks no file name can hold
	other.rust = 0.5
	_check(shelf.names().is_empty() and shelf.keep(buggy) and shelf.keep(other) and shelf.names() == PackedStringArray(["A/B: test? rig", buggy.name]),
			"rigs are put by under their names, whatever is typed for one: %s" % ", ".join(shelf.names()))
	other.rust = 0.25
	_check(shelf.keep(other) and shelf.names().size() == 2 and _as_rig(shelf.take(other.name)) == other.to_data() and _as_rig(shelf.take(buggy.name)) == buggy.to_data() and shelf.take("no such rig") == null,
			"one put by again under its name takes the old one's place, and each comes back as it was put by")
	_check(shelf.drop(other.name) and not shelf.drop(other.name) and shelf.names() == PackedStringArray([buggy.name]) and shelf.drop(buggy.name), "and one thrown away is gone, the other left")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(shelf.folder))
	_mods(buggy)
	_mod_manager(buggy)
	_a_rig_carried(buggy)
	_the_workshop_by_the_job(buggy)

	# wheels: a tyre on a rim. Every one on the shelf has its pictures, and a rim's metal is weighed
	var drawn := true
	for id in _catalog.ids("tyres"):
		for layer: String in ["", "_finish", "_bumps"]:
			drawn = drawn and ResourceLoader.exists("res://art/wheels/tyre_%s%s.png" % [id, layer])
	for id in _catalog.ids("rims"):
		for layer: String in ["", "_finish", "_bumps"]:
			drawn = drawn and ResourceLoader.exists("res://art/wheels/rim_%s%s.png" % [id, layer])
	_check(drawn and _catalog.ids("tyres").size() >= 10 and _catalog.ids("rims").size() >= 6, "every tyre (%d) and rim (%d) on the shelf has its picture, its finish and its bumps" % [_catalog.ids("tyres").size(), _catalog.ids("rims").size()])
	_check(buggy.stations[0]["rim"] == _catalog.ids("rims")[0] and absf(buggy.wheel_mass(0) - 52.0) < 0.01 and absf(buggy.wheel_inertia(0) - 6.3) < 0.001,
			"the buggy, saved before there were rims to choose, stands on the plain steel wheel: %.1f kg a wheel with its tyre, as before" % buggy.wheel_mass(0))
	var alloy := buggy.copy()
	var locked := buggy.copy()
	for station in alloy.stations.size():
		alloy.stations[station]["rim"] = "spoke_6"
		locked.stations[station]["rim"] = "beadlock_steel"
	var steel_kg := RigWeights.new(buggy, RigDriveline.new(buggy)).mass
	var alloy_kg := RigWeights.new(alloy, RigDriveline.new(alloy)).mass
	var locked_kg := RigWeights.new(locked, RigDriveline.new(locked)).mass
	_check(alloy_kg < steel_kg - 15.0 and locked_kg > steel_kg + 20.0, "aluminium wheels take weight off the rig and steel bead locks put it on (%.0f, %.0f, %.0f kg)" % [alloy_kg, steel_kg, locked_kg])
	var big := buggy.copy()
	big.stations[0]["tyre"] = "tractor_50"
	_check(big.wheel_mass(0) - big.tyre_of(0)["mass"] > buggy.wheel_mass(0) - buggy.tyre_of(0)["mass"] + 8.0, "the same rim made for a bigger tyre is a heavier rim (%.1f kg against %.1f kg)" % [big.wheel_mass(0) - big.tyre_of(0)["mass"], buggy.wheel_mass(0) - buggy.tyre_of(0)["mass"]])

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

	_the_shelf(buggy)
	_damage(buggy)
	_power_out_of_the_gearbox()
	print("build_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


# What a blow does to the frame: nothing if the steel holds; a slight bow if it is a little more than the
# steel holds, and the rig drives on; a crumple if it is a lot more, which can stop the rig. The same to
# every copy of the rig, kept in its file, and all put right again in the workshop.
func _damage(buggy: RigModel) -> void:
	var weight: float = _stand(buggy).rig_readings()["mass"] * 9.81
	var least := RigBend.weakest(buggy)
	var metal := RigBend.steel(buggy)
	var roof := Vector2(0.5, 1.476)       # the middle of the roof tube,
	var down := Vector2(0.0, -1.0)        # which the ground pushes toward the floor when the rig lands on it
	_check(least > weight * 1.3 and RigBend.blow(buggy, roof, down, least * 0.9, 5000.0).is_empty(),
			"the rig's own weight bends nothing: the lightest blow that could is %.0f kN and it weighs %.0f kN" % [least / 1000.0, weight / 1000.0])
	# the mass and speed behind a blow count as much as its force
	var deeper := PackedFloat32Array()
	for work: float in [20.0, 800.0, 2500.0, 8000.0]:
		deeper.append(RigBend.blow(buggy, roof, down, 2e6, work).get("size", 0.0))
	_check(deeper[0] == 0.0 and deeper[1] > 0.0 and deeper[2] > deeper[1] * 2.0 and deeper[3] > deeper[2] * 1.5,
			"a 2000 kN knock with 20 J behind it only springs the roof tube; with 800 J, 2.5 kJ and 8 kJ it folds %.0f, %.0f and %.0f mm" % [deeper[1] * 1000.0, deeper[2] * 1000.0, deeper[3] * 1000.0])
	# and so does the way it pushes
	var along := RigBend.blow(buggy, roof, (buggy.nodes["roof_rear"] - buggy.nodes["roof_front"]).normalized(), 90000.0, 2500.0)
	_check(along.is_empty(), "the 90 kN that folds the roof tube square on does nothing to it end-on")

	# a slight bend: a bow in the tube, and the rig drives on
	var op := RigBend.blow(buggy, roof, down, 90000.0, 2500.0)
	var rig := buggy.copy()
	var kept := buggy.copy()
	_check(op.get("what", "") == "bend" and op["way"] == "fold" and float(op["held"]) < 90000.0 and float(op["size"]) > RigBend.LEAST and float(op["size"]) < 0.05 and op["cuts"].size() == 3,
			"a 90 kN blow with 2.5 kJ behind it is more than the roof tube holds (%.0f kN): it folds %.0f mm where it was hit, at %d new points" % [float(op.get("held", 0.0)) / 1000.0, float(op.get("size", 0.0)) * 1000.0, op.get("cuts", []).size()])
	if op.is_empty():
		return
	var with_the_push := true
	for move: Array in op["moves"]:
		with_the_push = with_the_push and (move[1] as Vector2).dot(down) > 0.0 and absf((move[1] as Vector2).x) < 0.2 * absf((move[1] as Vector2).y)
	_check(with_the_push, "and the steel goes the way the blow pushed it")
	RigBend.apply(rig, op)
	RigBend.apply(kept, op)
	var bows := 0
	var sharpest := 0.0
	for key: String in rig.nodes:
		if rig.is_bend(key):
			bows += 1
			sharpest = maxf(sharpest, RigBend.turn_at(rig, key))
			_check(not buggy.nodes.has(key) and rig.tubes_at(key).size() == 2 and not RigBend.is_kink(rig, key, metal), "the point %s is a bend in the tube, not a joint, and has not kinked" % key)
	_check(bows == 3 and rig.nodes.size() == buggy.nodes.size() + 3 and rig.runs().size() == buggy.tubes.size() and sharpest < deg_to_rad(5.0),
			"the tube is bowed through three points (turning %.1f degrees at the most) and is one length of tube still" % rad_to_deg(sharpest))
	_check(rig.is_damaged() and rig.to_data() == kept.to_data() and rig.to_data() != buggy.to_data() and rig.scars.size() == 1,
			"the same bend done to two copies of a rig leaves them the same, with a scar where the blow landed")
	_check(not RigHarm.take_stock(rig, buggy) and RigHarm.words(rig).is_empty() and RigHarm.engine_runs(rig), "so slight a bend breaks nothing")
	var back := _as_rig(JSON.parse_string(JSON.stringify(rig.to_data())))
	_check(back == rig.to_data(), "a bent rig comes back from its file as bent as it went in")
	_check(RigCheck.new(rig).problems().is_empty() and RigPhysics.spec(rig)["stations"][0]["coilover"] == RigPhysics.spec(buggy)["stations"][0]["coilover"],
			"a bend unbolts nothing, and the rig keeps the springs it was built with")
	var straight_run := _drive_held(buggy)
	_check(_drive_held(rig) > straight_run * 0.95 and _engine_speed > 100.0, "with its roof bowed the rig drives as it did (%.0f m in six seconds, %.0f m straight)" % [_drive_result, straight_run])
	_check(rig.copy().put_right() and rig.as_built().to_data() == buggy.to_data() and rig.as_built().nodes.size() == buggy.nodes.size(), "and put right it is exactly the rig that was built, with no bend left in it")

	# a crumple: the floor under the engine driven up into it
	var belly := Vector2(-0.5, 0.0)
	var up := Vector2(0.0, 1.0)
	var heavy := buggy.copy()
	var twin := buggy.copy()
	var folded := PackedFloat32Array()
	var ran := []
	for blow in 2:
		var next := RigBend.blow(heavy, belly, up, 400000.0, 6000.0)
		if next.is_empty():
			break
		for copy: RigModel in [heavy, twin]:
			RigBend.apply(copy, next)
			RigHarm.take_stock(copy, buggy)
		folded.append(RigBend.built_at(heavy, "k1").distance_to(heavy.nodes["k1"]) if heavy.nodes.has("k1") else 0.0)
		ran.append(RigHarm.engine_runs(heavy))
	_check(ran == [true, false] and folded[0] > 0.06 and folded[1] > folded[0] + 0.02 and RigBend.is_kink(heavy, "k1", metal),
			"a 400 kN blow with 6 kJ behind it kinks the floor tube %.0f mm up under the engine, which still runs; a second drives it to %.0f mm and tears the engine off its mounts"
			% [folded[0] * 1000.0, folded[folded.size() - 1] * 1000.0])
	_check(heavy.parts[_engine_index(heavy)]["broken"] and RigHarm.words(heavy).size() == 1 and RigHarm.words(heavy)[0].begins_with("Engine"), "the rig says so in plain words: '%s'" % ", ".join(RigHarm.words(heavy)))
	_check(heavy.to_data() == twin.to_data() and heavy.to_data()["damage"].get("broken_parts", []) == [_engine_index(heavy)], "both copies of the rig are crumpled and broken alike")
	back = _as_rig(JSON.parse_string(JSON.stringify(heavy.to_data())))
	_check(back == heavy.to_data() and back["damage"].get("broken_parts", []).size() == 1, "and what is broken is kept in the rig's file with the bends")
	var went := _drive_held(heavy)
	_check(absf(went) < 0.3 and _engine_speed < 1.0 and _told.begins_with("Engine"), "with its engine off its mounts the rig goes nowhere, foot flat down (%.2f m, engine turning at %.0f rpm), and the driver is told why: '%s'" % [went, _engine_speed * 60.0 / TAU, _told])
	_check(heavy.put_right() and heavy.to_data() == buggy.to_data() and RigHarm.engine_runs(heavy) and _drive_held(heavy) > straight_run * 0.99,
			"the workshop puts it right: exactly the rig that was built, and it drives again (%.0f m)" % _drive_result)

	# a harder crumple still: the rear shock tower hammered down and forward takes the front shaft out as well
	var wreck := buggy.copy()
	for blow in 4:
		var next := RigBend.blow(wreck, buggy.nodes["rear_tower"], Vector2(0.5, -1.0).normalized(), 2e6, 15000.0)
		if not next.is_empty():
			RigBend.apply(wreck, next)
			RigHarm.take_stock(wreck, buggy)
	var front := wreck.stations.size() - 1
	var driveline: Dictionary = RigPhysics.spec(wreck)["driveline"]
	_check(wreck.stations[front]["shaft_out"] and not wreck.stations[0]["shaft_out"] and not RigHarm.engine_runs(wreck) and not driveline["axles"][front]["connected"] and driveline["axles"][0]["connected"],
			"the rear shock tower hammered in four times: %s" % ";  ".join(RigHarm.words(wreck)))
	back = _as_rig(JSON.parse_string(JSON.stringify(wreck.to_data())))
	_check(back == wreck.to_data() and back["damage"].get("shafts_out", []) == [front], "a shaft out of line is kept in the rig's file too")
	# were the engine still on its mounts, it would drive on its rear wheels alone
	for placed in wreck.parts:
		placed["broken"] = false
	went = _drive_held(wreck)
	_check(went > 10.0 and _torque_most[front] == 0.0 and _torque_most[0] > 100.0 and _told.begins_with("Front shaft"),
			"with only its front shaft out the rig drives on its rear wheels alone (%.0f m in six seconds; the most torque at the front wheels %.0f N m, at the rear %.0f N m)" % [went, _torque_most[front], _torque_most[0]])
	_check(wreck.put_right() and wreck.to_data() == buggy.to_data(), "and the workshop puts the wreck right as well")

	# the same spots hammered over and over: steel folds only so far
	for blow in 40:
		for at: Vector2 in [roof, Vector2(-2.15, 0.9), Vector2(2.12, 0.4)]:
			var push := down if at == roof else Vector2(-signf(at.x), -0.5).normalized()
			var next := RigBend.blow(rig, at, push, 600000.0, 20000.0)
			if not next.is_empty():
				RigBend.apply(rig, next)
				RigBend.apply(kept, next)
				RigHarm.take_stock(rig, buggy)
				RigHarm.take_stock(kept, buggy)
	var furthest := 0.0
	var kinks := 0
	for key: String in rig.nodes:
		if rig.is_bend(key):
			kinks += 1 if RigBend.is_kink(rig, key, metal) else 0
		else:
			furthest = maxf(furthest, rig.nodes[key].distance_to(RigBend.built_at(rig, key)))
	var sound := true
	for i in rig.tubes.size():
		var ends := rig.tube_ends(i)
		sound = sound and ends[0].distance_to(ends[1]) > 0.02 and ends[0].is_finite() and ends[1].is_finite()
	_check(furthest > 0.1 and furthest <= RigBend.MOST_IN_ALL + 1e-4 and sound and kinks >= 2 and rig.scars.size() <= RigModel.MOST_SCARS,
			"hammered forty times over, no joint is driven more than %.0f cm from where it was built (%.0f cm), the tubes have kinked in %d places and none is crushed to nothing" % [RigBend.MOST_IN_ALL * 100.0, furthest * 100.0, kinks])
	_check(rig.to_data() == kept.to_data() and _as_rig(JSON.parse_string(JSON.stringify(rig.to_data()))) == rig.to_data(), "the two copies are still the same, and the battered rig comes back from its file exactly")
	var sim := _stand(rig)
	var bodies := sim.rig_bodies()
	_check(absf(bodies[2]) < 0.35 and RigHarm.engine_runs(rig) and _drive_held(rig) > 10.0, "roof, nose and tail are crumpled but nothing that drives it was touched: the battered rig stands on its wheels and drives (%.0f m in six seconds)" % _drive_result)
	var scraped := buggy.copy()
	var scrape := RigBend.scrape(scraped, Vector2(0.7, -0.06), 0.08)
	RigBend.apply(scraped, scrape)
	RigBend.apply(scraped, scrape)
	_check(scraped.scars.size() == 1 and scraped.scars[0]["size"] > 0.08 and absf(scraped.scars[0]["at"].y) < 1e-6 and scraped.straight.is_empty() and scraped.nodes == buggy.nodes,
			"a scrape marks the tube it ran along and bends nothing, and a second on the same spot grows the first")
	_check(rig.put_right() and scraped.put_right() and not rig.put_right() and rig.to_data() == buggy.to_data() and scraped.to_data() == buggy.to_data(),
			"the workshop puts both right: each is exactly the rig that was built")


# Where the engine is among a rig's placed parts.
func _engine_index(rig: RigModel) -> int:
	for i in rig.parts.size():
		if _catalog.part(rig.parts[i]["part"]).has("engine"):
			return i
	return -1


var _engine_speed := 0.0               # rad/s, at the end of _drive_held
var _torque_most := PackedFloat32Array()   # N m: the most each station's wheels were driven with in _drive_held
var _told := ""                        # what the driver was told as _drive_held set off


# Stand a rig on the track and hold the throttle flat for six seconds, with what is broken on it held
# broken as it is on a drive. Returns how far it got.
func _drive_held(rig: RigModel) -> float:
	var sim := _stand(rig)
	var blows := Blows.new(sim, [RigCheck.new(rig).held_copy()])
	_told = blows.tell()
	sim.set_four_wheel_drive(true)
	for step in 120:   # a second on the brake first: an engine that will not run has stopped turning
		blows.hold()
		sim.step_fixed(1)
	var from: float = sim.rig_bodies()[0]
	sim.set_drive(1.0, 0.0, false)
	_torque_most.resize(rig.stations.size())
	_torque_most.fill(0.0)
	for step in 120 * 6:
		blows.hold()
		sim.step_fixed(1)
		var stations: Array = sim.rig_readings()["stations"]
		for i in stations.size():
			_torque_most[i] = maxf(_torque_most[i], absf(stations[i]["drive_torque"]))
	_engine_speed = sim.rig_readings()["engine_speed"]
	_drive_result = sim.rig_bodies()[0] - from
	return _drive_result


# Every tyre, coilover and engine on the shelf, swapped onto the buggy: it fits or says why not, stands as
# drawn and drives. Then what the choices are for.
func _the_shelf(buggy: RigModel) -> void:
	for tyre in _catalog.ids("tyres"):
		_fits_and_drives(_with(buggy, "tyre", tyre), _catalog.tyre(tyre)["name"])
	var mass := {}
	for id in _catalog.placeable():
		if _catalog.part(id).has("engine"):
			var rig := _with(buggy, "engine", id)
			_fits_and_drives(rig, _catalog.part(id)["name"])
			mass[id] = RigWeights.new(rig, RigDriveline.new(rig)).mass
	_check(mass["lsv8_53"] < mass["bbv8_74"] - 90.0 and mass["v8_td_73"] > mass["bbv8_74"] + 120.0,
			"the 5.3 makes a lighter rig than the big block and the 7.3 diesel a heavier one (%d, %d, %d kg)" % [roundi(mass["lsv8_53"]), roundi(mass["bbv8_74"]), roundi(mass["v8_td_73"])])
	var lightest := ""
	var heaviest := ""
	for id: String in mass:
		lightest = id if lightest == "" or mass[id] < mass[lightest] else lightest
		heaviest = id if heaviest == "" or mass[id] > mass[heaviest] else heaviest
	_check(mass.size() >= 11 and lightest == "flat4_16" and heaviest == "v8_td_73", "of %d engines the flat four makes the lightest rig and the 7.3 diesel the heaviest (%d and %d kg)" % [mass.size(), roundi(mass[lightest]), roundi(mass[heaviest])])
	_engines_are_as_described()
	_engine_upgrades(buggy)
	_paint_and_rust(buggy)
	_panels(buggy)
	_bolt_ons_and_gearing(buggy)
	_crawl_hub_gears_and_six_wheels(buggy)
	_crawler_tracks()
	_track_pods(buggy)
	_lamps(buggy)
	_breakdowns(buggy)
	_winch(buggy)
	var fitted := 0
	for coilover in _catalog.ids("coilovers"):
		var rig := _with(buggy, "coilover", coilover)
		var why := RigCheck.new(rig).stations[0]
		if why == "":
			fitted += 1
			_fits_and_drives(rig, "coilover: " + _catalog.coilover(coilover)["name"])
		else:
			_check(why.contains("cannot reach") or why.contains("squashed"), "a coilover that does not fit the buggy's towers says so (%s: %s)" % [_catalog.coilover(coilover)["name"], why])
	_check(fitted >= 2 and fitted < _catalog.ids("coilovers").size(), "some coilovers fit the buggy's towers and some do not")
	var narrow := _rut_on_sand(_with(buggy, "tyre", "at_33"))
	var wide := _rut_on_sand(_with(buggy, "tyre", "sand_35"))
	_check(wide < 0.75 * narrow, "the wide sand tyre stands higher on sand than the narrow all-terrain (it presses %.0f mm, the other %.0f mm)" % [wide * 1000.0, narrow * 1000.0])


# What is written about each engine is what its torque curve makes, its gearbox changes up before the fuel
# is cut, and its converter lets it pull away without stalling it or letting it scream.
func _engines_are_as_described() -> void:
	var numbers := RegEx.create_from_string("([\\d,]+) hp at ([\\d,]+) rpm, ([\\d,]+) N m")
	for id in _catalog.placeable():
		var def := _catalog.part(id)
		if not def.has("engine"):
			continue
		var most := PartsCatalog.engine_peaks(def["engine"])
		var said := numbers.search(def.get("about", ""))
		var hp := float(said.get_string(1).replace(",", "")) if said else 0.0
		var at := float(said.get_string(2).replace(",", "")) if said else 0.0
		var nm := float(said.get_string(3).replace(",", "")) if said else 0.0
		var box := _catalog.part(def["with"][0]["part"])
		var up: float = box["gearbox"]["upshift_rpm_at_throttle"][-1][1]
		var redline: float = def["engine"]["redline_rpm"]
		var stall: float = box["converter"]["capacity_at_speed_ratio"][0][1] * sqrt(most["nm"]) * 60.0 / TAU
		_check(absf(most["hp"] - hp) < 0.02 * hp + 1.0 and absf(most["hp_rpm"] - at) < 1.0 and absf(most["nm"] - nm) < 1.0
				and up < redline and up > most["hp_rpm"] * 0.9 and stall > 1.5 * def["engine"]["idle_rpm"] and stall < 0.8 * most["hp_rpm"]
				and box.has("sprite") and box["sprite"].has("file") and box.has("transfer_case") and box["converter"].has("torque_ratio_at_speed_ratio"),
				"%s: its curve makes the %d hp at %d rpm and %d N m it is said to, it changes up at %d under a %d redline, its converter stalls near %d rpm" % [
				String(def["name"]).get_slice(" with ", 0), roundi(hp), roundi(at), roundi(nm), roundi(up), roundi(redline), roundi(stall)])


# Upgrade parts change the engine they are on by what they say, only fit the engines they say, and are kept
# with the rig.
func _engine_upgrades(buggy: RigModel) -> void:
	var stock := _with(buggy, "engine", "bbv8_74")
	var blown := _upgraded(stock, ["blower"])
	var before := PartsCatalog.engine_peaks(_engine_on(stock)["engine"])
	var after := PartsCatalog.engine_peaks(_engine_on(blown)["engine"])
	var heavier: float = RigWeights.new(blown, RigDriveline.new(blown)).mass - RigWeights.new(stock, RigDriveline.new(stock)).mass
	var blower_shows := false
	for piece in blown.fitted():
		blower_shows = blower_shows or piece["id"] == "blower"
	_check(after["nm"] > 1.35 * before["nm"] and after["nm"] < 1.45 * before["nm"] and absf(heavier - 45.0) < 0.5 and blower_shows and RigCheck.new(blown).problems().is_empty(),
			"a blower on the big block: %d N m becomes %d, the rig is %d kg heavier, and the blower sits on the engine" % [roundi(before["nm"]), roundi(after["nm"]), roundi(heavier)])
	var stock_climb := _up_the_hill(stock)
	var blown_climb := _up_the_hill(blown)
	_check(blown_climb < stock_climb - 0.8, "and at half throttle it is up the test hill in %.1f s, %.1f without (flat out on dirt both only spin their wheels)" % [blown_climb, stock_climb])

	var cammed: Dictionary = _engine_on(_upgraded(stock, ["cam"]))["engine"]
	var plain: Dictionary = _engine_on(stock)["engine"]
	var changes_up: float = RigPhysics.spec(RigCheck.new(_upgraded(stock, ["cam"])).held_copy())["driveline"]["gearbox"]["upshift"][-1][1]
	var changed_up: float = RigPhysics.spec(RigCheck.new(stock).held_copy())["driveline"]["gearbox"]["upshift"][-1][1]
	_check(cammed["torque_nm_at_rpm"][2][1] < 0.95 * plain["torque_nm_at_rpm"][2][1] and PartsCatalog.engine_peaks(cammed)["hp"] > 1.08 * before["hp"]
			and cammed["redline_rpm"] > plain["redline_rpm"] + 250.0 and cammed["idle_rpm"] > plain["idle_rpm"] and changes_up > changed_up * 1.04,
			"a hot camshaft gives up torque low down (%d N m at %d rpm, %d without) for power at the top (%d hp, %d without), revs to %d and has the gearbox change up later" % [
			roundi(cammed["torque_nm_at_rpm"][2][1]), roundi(plain["torque_nm_at_rpm"][2][0]), roundi(plain["torque_nm_at_rpm"][2][1]),
			roundi(PartsCatalog.engine_peaks(cammed)["hp"]), roundi(before["hp"]), roundi(cammed["redline_rpm"])])
	var light: Dictionary = _engine_on(_upgraded(stock, ["flywheel"]))["engine"]
	_check(absf(light["inertia_kg_m2"] - 0.7 * plain["inertia_kg_m2"]) < 0.001 and PartsCatalog.engine_peaks(light)["hp"] == before["hp"], "a light flywheel makes no more power, only less to spin up")

	var diesel := _with(buggy, "engine", "i6_d_42")
	var wrong := _upgraded(diesel, ["blower", "cam", "headers"])
	_check(_engine_on(wrong)["mass"] == _engine_on(diesel)["mass"] and _engine_on(wrong)["engine"]["torque_nm_at_rpm"] == _engine_on(diesel)["engine"]["torque_nm_at_rpm"],
			"petrol parts do nothing on a diesel")
	_check(EngineBuild.choices(_catalog.part("i6_d_42"), _catalog) == PackedStringArray(["turbo", "pump", "flywheel"])
			and EngineBuild.choices(_catalog.part("rotary_13"), _catalog) == PackedStringArray(["headers", "boost", "flywheel"])
			and EngineBuild.choices(_catalog.part("flat4_16"), _catalog) == PackedStringArray(["headers", "cam", "flywheel"]),
			"each engine is offered the upgrades that fit it: a diesel with no turbo can have one, a rotary has no camshaft to change, a flat four takes no blower")
	var turbo := PartsCatalog.engine_peaks(_engine_on(_upgraded(diesel, ["turbo", "pump"]))["engine"])
	var no_turbo := PartsCatalog.engine_peaks(_engine_on(diesel)["engine"])
	_check(turbo["nm"] > 1.45 * no_turbo["nm"] and _engine_on(_upgraded(diesel, ["turbo"]))["engine"]["torque_nm_at_rpm"][0][1] == _engine_on(diesel)["engine"]["torque_nm_at_rpm"][0][1],
			"a turbo and a turned-up pump take the 4.2 diesel from %d to %d N m, and the turbo adds nothing at idle" % [roundi(no_turbo["nm"]), roundi(turbo["nm"])])
	for id in _catalog.ids("engine_upgrades"):
		var takers := 0
		for part in _catalog.placeable():
			takers += int(EngineBuild.fits(_catalog.part(part), _catalog.entry("engine_upgrades", id)))
		_check(takers > 0, "%s fits %d of the engines" % [_catalog.entry("engine_upgrades", id)["name"], takers])
	var again := RigModel.new(_catalog)
	again.read(blown.to_data())
	_check(_engine_part(again)["upgrades"] == ["blower"] and _engine_part(buggy)["upgrades"] == [] and not buggy.to_data()["parts"][0].has("upgrades"),
			"upgrades are saved with the rig, and a rig file from before there were any reads as it did")


# Seconds from standing at the foot of the proving ground's 20 degree hill (444 m) to its top (486 m) at half
# throttle, or 30 if it does not get there.
func _up_the_hill(rig: RigModel) -> float:
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	var stream := GroundStream.new(sim, _track)
	stream.load_all_around(444.0)
	sim.place_rig(RigPhysics.spec(RigCheck.new(rig).held_copy()), 444.0)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)
	var began := sim.time()
	sim.set_drive(0.5, 0.0, false)
	while sim.time() - began < 30.0 and sim.rig_bodies()[0] < 486.0:
		sim.step_fixed(12)
		stream.update(sim.rig_bodies()[0])
	return sim.time() - began


# Parts, rims and the frame can be painted and rusted; the rig file keeps it; the pictures show it.
func _paint_and_rust(buggy: RigModel) -> void:
	var missing := PackedStringArray()
	for id in _catalog.ids("parts"):
		var def := _catalog.part(id)
		if def.has("sprite") and def["sprite"].has("file"):
			var path := PartArt.ART + String(def["sprite"]["file"]).get_basename()
			if Finish.has(path) != bool(def.get("paints", true)):
				missing.append(id)
	_check(missing.is_empty(), "every part's picture has its paint layer, but for the driver and the seats, which are not painted%s" % ("" if missing.is_empty() else " (wrong: " + ", ".join(missing) + ")"))
	_check(buggy.rust == 0.0 and not buggy.to_data()["parts"][0].has("paint") and not buggy.to_data()["stations"][0].has("rim_paint") and buggy.rim_paint(0) == _catalog.rim(buggy.stations[0]["rim"])["paint"],
			"a rig from before there was paint reads as it did: no rust, parts as they came, rims in their stock colour")
	var rig := buggy.copy()
	var engine := _engine_part(rig)
	engine["paint"] = "2a5db0"
	engine["wear"] = 0.4
	rig.stations[0]["rim_paint"] = "e8c020"
	rig.stations[0]["rim_wear"] = 0.25
	rig.rust = 0.6
	var again := RigModel.new(_catalog)
	again.read(rig.to_data())
	_check(_engine_part(again)["paint"] == "2a5db0" and is_equal_approx(_engine_part(again)["wear"], 0.4) and again.rim_paint(0) == "e8c020" and again.rim_paint(1) != "e8c020"
			and is_equal_approx(again.stations[0]["rim_wear"], 0.25) and is_equal_approx(again.rust, 0.6), "paint and rust on a part, a pair of rims and the frame are saved with the rig")
	var painted := 0
	var worn := 0
	var shown := 0
	for piece in again.fitted():
		if piece["of"] != again.parts.find(_engine_part(again)):
			continue
		painted += int(piece.get("paint", "") != "")
		worn += int(piece.get("wear", 0.0) > 0.0)
		var picture := PartArt.of(piece)
		if picture != null and picture.material is ShaderMaterial:
			shown += int(is_equal_approx(picture.material.get_shader_parameter("wear"), 0.4) and picture.material.get_shader_parameter("painted") == float(piece.get("paint", "") != ""))
		if picture != null:
			picture.free()
	_check(painted == 1 and worn >= 2 and shown == worn, "the engine alone takes the paint; it and the gearbox bolted to it rust together, and their pictures show it (%d painted, %d worn, %d shown so)" % [painted, worn, shown])
	var plain := PartArt.of(buggy.fitted()[0])
	_check(plain != null and plain.material == null, "a part with no paint and no rust is drawn as its painting, untouched")
	plain.free()
	var same := RigWeights.new(rig, RigDriveline.new(rig)).mass - RigWeights.new(buggy, RigDriveline.new(buggy)).mass
	_check(absf(same) < 0.001, "paint and rust weigh nothing and change nothing in how it drives")


# Panels cut from sheet: outlines that can be cut, what they weigh, what holds them, how they are kept and drawn.
func _panels(buggy: RigModel) -> void:
	var drawn := true
	for id in _catalog.ids("stickers"):
		drawn = drawn and ResourceLoader.exists(PanelArt.STICKERS + String(_catalog.entry("stickers", id)["file"]))
	var sheets := _catalog.ids("panel_stock")
	_check(drawn and _catalog.ids("stickers").size() >= 18 and sheets.size() >= 3, "every stencil on the shelf (%d) has its picture, and there are %d sheets to cut from" % [_catalog.ids("stickers").size(), sheets.size()])
	var square := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 0.5), Vector2(0.0, 0.5)])
	var bow := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.2, 0.6), Vector2(1.0, 0.5)])
	var speck := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.05)])
	_check(RigModel.outline_ok(square) and not RigModel.outline_ok(bow) and not RigModel.outline_ok(speck) and not RigModel.outline_ok(square.slice(0, 2)),
			"a panel can be cut to a plain outline, not to one that crosses itself, has two points or is smaller than a hand")
	_check(buggy.panels.is_empty() and not buggy.to_data().has("panels"), "a rig from before there were panels reads as it did, with none")

	var rig := buggy.copy()
	var door := rig.add_panel(PackedVector2Array([Vector2(1.15, 0.93), Vector2(0.22, 0.74), Vector2(0.26, 0.02), Vector2(1.28, 0.02)]))
	var loose := rig.add_panel(square)
	rig.move_panel(loose, Vector2(6.0, 3.0))
	var sheet := _catalog.entry("panel_stock", sheets[0])
	_check(is_equal_approx(rig.panel_area(loose), 0.5) and rig.panel_centre(loose).is_equal_approx(Vector2(6.5, 3.25)) and is_equal_approx(rig.panel_mass(loose), 0.5 * sheet["kg_per_m2"] * 2.0)
			and rig.panels[door]["paint"] == buggy.paint.to_html(false),
			"a panel is its outline's area of sheet, one each side of the rig (0.5 m2 of %s: %.1f kg the pair), and comes in the frame's colour" % [sheet["name"], rig.panel_mass(loose)])
	var check := RigCheck.new(rig)
	_check(check.panels[door] == "" and check.panels[loose] != "" and "Panel 2" in "; ".join(check.problems()) and check.held_copy().panels.size() == 1,
			"a panel laid on the frame is held; one that touches no tube is not, and is left behind in the garage")
	var before := RigWeights.new(buggy, RigDriveline.new(buggy))
	var held := check.held_copy()
	var after := RigWeights.new(held, RigDriveline.new(held))
	_check(absf(after.mass - before.mass - rig.panel_mass(door)) < 0.001 and after.centre.x > before.centre.x,
			"a door skin adds its %.1f kg to the rig and moves its balance toward it" % rig.panel_mass(door))
	rig.panels[door]["stickers"].append({ "art": "n7", "at": Vector2(0.56, 0.42), "size": 0.49999999821186, "turn": 10.0, "colour": "f2efe6" })
	rig.panels[door]["wear"] = 0.35
	rig.panels[door]["stock"] = sheets[1]
	rig.panels[loose]["behind"] = true
	rig.panels[loose]["paint"] = ""
	var was: Vector2 = rig.panels[door]["stickers"][0]["at"]
	rig.move_panel(door, Vector2(0.01, 0.0))
	_check(rig.panels[door]["stickers"][0]["at"].is_equal_approx(was + Vector2(0.01, 0.0)) and rig.panel_at(Vector2(0.7, 0.4)) == door and rig.panel_at(Vector2(6.5, 3.2)) == loose and rig.panel_at(Vector2(3.0, 3.0)) == -1,
			"a panel moved takes its stencils with it, and a point on a panel finds it")
	var again := RigModel.new(_catalog)
	again.read(JSON.parse_string(JSON.stringify(rig.to_data())))
	_check(again.to_data() == rig.to_data() and again.panels.size() == 2 and again.panels[door]["stickers"][0]["art"] == "n7" and again.panels[loose]["behind"] and again.panels[loose]["paint"] == ""
			and again.panels[door]["stock"] == sheets[1] and absf(again.panels[door]["wear"] - 0.35) < 1.0e-6,
			"panels are saved with the rig: outline, sheet, paint or bare, rust, which side, stencils")
	var picture := PanelArt.new()
	picture.setup(again.panels[door], _catalog)
	var look := picture.material as ShaderMaterial
	_check(picture.polygon.size() == 4 and look != null and look.get_shader_parameter("edge_count") == 4 and absf(look.get_shader_parameter("wear") - 0.35) < 1.0e-6
			and look.get_shader_parameter("rusts") == 0.0 and picture.get_child_count() == 1 and (picture.get_child(0) as Sprite2D).texture != null,
			"a panel's picture is its outline with its paint, wear and edges worked out by its shader, and its stencils on it")
	picture.free()
	var plated := buggy.copy()
	for outline: PackedVector2Array in [again.panels[door]["points"], PackedVector2Array([Vector2(0.18, 0.74), Vector2(-1.43, 0.79), Vector2(-1.06, 0.02), Vector2(0.22, 0.02)])]:
		plated.panels[plated.add_panel(outline)]["stock"] = "steel_3"
	_fits_and_drives(plated, "skinned in 3 mm plate (%d kg more)" % roundi(RigWeights.new(plated, RigDriveline.new(plated)).mass - before.mass))


# The bolt-on parts (weight where they are put), axle gear sets and transfer cases.
func _bolt_ons_and_gearing(buggy: RigModel) -> void:
	var grouped := PackedStringArray()
	var drawn := true
	for id in _catalog.placeable():
		var def := _catalog.part(id)
		if def.has("group"):
			grouped.append(id)
			var pictured: bool = def.has("track") or def.has("whip") or def.has("towbar") or ResourceLoader.exists(PartArt.ART + String(def["sprite"]["file"])) # a track's wheels are drawn by TrackWheelArt, a whip by WhipAntenna, a towbar by TowbarArt
			drawn = drawn and pictured and def["mass"] > 0.0 and def["size"][0] > 0.0
	_check(grouped.size() >= 17 and drawn, "the %d bolt-on parts each have a picture, a size and a weight" % grouped.size())
	var before := RigWeights.new(buggy, RigDriveline.new(buggy))
	var loaded := buggy.copy()
	loaded.parts.append({ "part": "drum_200", "at": Vector2(-1.75, 1.0), "flip": false, "paint": "", "wear": 0.0 })
	loaded.parts.append({ "part": "jerry_can", "at": Vector2(4.0, 3.0), "flip": false, "paint": "", "wear": 0.0 })
	var check := RigCheck.new(loaded)
	var held := check.held_copy()
	var after := RigWeights.new(held, RigDriveline.new(held))
	_check(check.parts[-2] == "" and check.parts[-1] != "" and absf(after.mass - before.mass - 185.0) < 0.001 and after.centre.x < before.centre.x - 0.05,
			"a full drum on the tail is held, adds its 185 kg and moves the rig's balance back %d cm; a jerry can in mid air is not held" % roundi((before.centre.x - after.centre.x) * 100.0))
	_fits_and_drives(held, "with the drum on the tail")

	var gears := _catalog.ids("axle_gears")
	_check(gears.size() >= 6 and buggy.gears_of(0) == "g456" and not buggy.to_data().has("transfer_case"), "the buggy as shipped has the standard 4.56 gears and its gearbox's own transfer case")
	var weak := _with(buggy, "engine", "i6_49")
	var tall := weak.copy()
	var short := weak.copy()
	for station in tall.stations:
		station["final_drive"] = _catalog.entry("axle_gears", "g373")["ratio"]
	for station in short.stations:
		station["final_drive"] = _catalog.entry("axle_gears", "g538")["ratio"]
	var tall_time := _up_the_hill(tall)
	var short_time := _up_the_hill(short)
	var standard_time := _up_the_hill(weak)
	_check(short_time < standard_time - 1.0 and standard_time < tall_time - 1.0 and short.gears_of(1) == "g538",
			"axle gears change how the truck six climbs at half throttle: %.1f s with 5.38, %.1f s with the standard 4.56, %s with 3.73" % [short_time, standard_time, "not at all" if tall_time >= 30.0 else "%.1f s" % tall_time])

	var cases := buggy.transfer_cases()
	var crawler := buggy.copy()
	crawler.transfer_case = "tcase_40"
	var again := RigModel.new(_catalog)
	again.read(JSON.parse_string(JSON.stringify(crawler.to_data())))
	var odd: Dictionary = crawler.to_data()
	odd["transfer_case"] = "no_such_case"
	var fallen := RigModel.new(_catalog)
	fallen.read(odd)
	_check(cases.size() == 4 and cases[0] == "tcase_272" and again.transfer_case == "tcase_40" and RigDriveline.new(again).transfer["id"] == "tcase_40"
			and is_equal_approx(RigPhysics.spec(again)["driveline"]["transfer"]["low"], 4.0) and is_equal_approx(RigPhysics.spec(buggy)["driveline"]["transfer"]["low"], 2.72)
			and absf(RigWeights.new(again, RigDriveline.new(again)).mass - before.mass - 7.0) < 0.001 and RigDriveline.new(fallen).transfer["id"] == "tcase_272",
			"a crawler transfer case chosen for the rig is fitted in place of the gearbox's own (4.0 low range, 7 kg more), is saved with it, and one not on the shelf falls back to the standard case")
	_fits_and_drives(again, "with the crawler transfer case")


# The driveline choices of a working truck: a third, crawl range under low; gears at the hubs; a third driven axle.
func _crawl_hub_gears_and_six_wheels(buggy: RigModel) -> void:
	var crawler := buggy.copy()
	crawler.transfer_case = "tcase_crawl"
	var driveline := RigDriveline.new(crawler)
	var spec := RigPhysics.spec(crawler)
	_check(is_equal_approx(driveline.crawl(), 10.9) and is_equal_approx(spec["driveline"]["transfer"]["crawl"], 10.9) and is_equal_approx(spec["driveline"]["transfer"]["low"], 2.72)
			and RigDriveline.new(buggy).crawl() == 0.0 and RigPhysics.spec(buggy)["driveline"]["transfer"]["crawl"] == 0.0,
			"the three-range transfer case has the standard low and a 10.9 to 1 crawl range; the standard case has no crawl")
	var fastest := PackedFloat64Array()
	for crawl: bool in [false, true]:
		var sim := _stand(crawler)
		sim.set_selector(RigSim.SELECT_FIRST)
		sim.set_low_range(true)
		sim.set_crawl_range(crawl)
		sim.step_fixed(120)
		sim.set_drive(1.0, 0.0, false)
		sim.step_fixed(120 * 5)
		fastest.append(sim.rig_readings()["speed"])
		_check(is_equal_approx(sim.rig_readings()["transfer_ratio"], 10.9 if crawl else 2.72), "the case is in %s: %.2f to 1" % ["crawl" if crawl else "low", sim.rig_readings()["transfer_ratio"]])
	_check(fastest[1] > 1.0 and fastest[1] < 0.35 * fastest[0], "flat out in first the buggy does %.0f km/h in low and %.0f km/h in crawl" % [fastest[0] * 3.6, fastest[1] * 3.6])
	var plain := _stand(buggy)
	plain.set_low_range(true)
	plain.set_crawl_range(true)
	plain.step_fixed(120)
	_check(is_equal_approx(plain.rig_readings()["transfer_ratio"], 2.72), "a case with no crawl range stays in low when asked to crawl")

	# gears at the hubs: slower still, and the same shafts stand twice the twist at the wheels
	var hubs := buggy.copy()
	for station in hubs.stations:
		station["final_drive"] = _catalog.entry("axle_gears", "h650")["ratio"]
	var hub_spec: Dictionary = RigPhysics.spec(hubs)["driveline"]["axles"][0]
	var own_spec: Dictionary = RigPhysics.spec(buggy)["driveline"]["axles"][0]
	_check(hubs.gears_of(0) == "h650" and is_equal_approx(hub_spec["final_drive"], 6.5) and is_equal_approx(hub_spec["shaft_strength"], 2.0 * own_spec["shaft_strength"]) and own_spec["shaft_strength"] > 0.0,
			"hub reduction axles gear the rig 6.5 to 1, and their shafts take twice the twist at the wheels to snap")
	_fits_and_drives(hubs, "with hub reduction axles")

	# three axles: the front on the case's front output, the middle on its rear one, the last driven through the middle
	var six := RigModel.new(_catalog)
	var tail := six.add_node(Vector2(-3.1, 0.0))
	var nose := six.add_node(Vector2(1.4, 0.0))
	var tail_tower := six.add_node(Vector2(-3.1, 0.85))
	var mid_tower := six.add_node(Vector2(-1.5, 0.85))
	var nose_tower := six.add_node(Vector2(1.5, 0.85))
	for pair: Array in [[tail, nose], [tail, tail_tower], [tail_tower, mid_tower], [mid_tower, nose_tower], [nose, nose_tower]]:
		six.add_tube(pair[0], pair[1])
	six.add_part("bbv8_74", Vector2(0.0, 0.4), false)
	six.add_part("cockpit", Vector2(0.9, 0.42), false)
	var middle := six.add_station(Vector2(-1.9, -0.05), Vector2(-0.9, 0.0), Vector2(-1.5, 0.85))
	var front := six.add_station(Vector2(1.9, -0.05), Vector2(0.9, 0.0), Vector2(1.5, 0.85))
	var last := six.add_station(Vector2(-3.5, -0.05), Vector2(-2.5, 0.0), Vector2(-3.1, 0.85))
	for station: int in [middle, front, last]:
		six.stations[station]["shaft"] = PackedVector2Array()
	driveline = RigDriveline.new(six)
	var check := RigCheck.new(six)
	var axles: Array = RigPhysics.spec(check.held_copy())["driveline"]["axles"]
	_check(check.problems().is_empty() and driveline.shafts.size() == 3 and driveline.spare.is_empty() and driveline.driven() == PackedInt32Array([3, 2])
			and driveline.shaft_to(front)["part_time"] and not driveline.shaft_to(front)["through"]
			and not driveline.shaft_to(middle)["part_time"] and not driveline.shaft_to(middle)["through"]
			and not driveline.shaft_to(last)["part_time"] and driveline.shaft_to(last)["through"] and driveline.shaft_to(last)["path"][0].is_equal_approx(six.pinion(middle))
			and axles[front]["connected"] and axles[middle]["connected"] and axles[last]["connected"] and axles[front]["part_time"] and not axles[last]["part_time"],
			"three axles can all be driven: the last through the middle one, and the front is the one let go%s" % ("" if check.problems().is_empty() else ": " + "; ".join(check.problems())))
	var driver := DriverInput.new()
	driver.driven = driveline.driven()
	var all_in := "%s, %s" % [driver.drive_chip(), driver.drive_words()]
	driver.four_wheel_drive = false
	_check(all_in == "6WD, Six wheel drive" and driver.drive_chip() == "4WD" and driver.drive_words() == "Front drive out: four wheel drive", "its dash says %s, and with the front let go %s" % [all_in, driver.drive_chip()])
	var said := PackedStringArray()
	driver.notice.connect(func(text: String) -> void: said.append(text))
	driver.has_crawl_range = true
	for speed: float in [0.0, 0.0, 5.0, 0.0]:
		driver.change_range(speed)
	_check(said == PackedStringArray(["Low range", "Crawl range", "Stop to change range", "High range"]) and not driver.low_range and not driver.crawl_range,
			"the range lever steps from high to low to crawl and back to high, and only when stopped (%s)" % ", ".join(said))
	driver.has_crawl_range = false
	driver.change_range(0.0)
	driver.change_range(0.0)
	_check(said.slice(4) == PackedStringArray(["Low range", "High range"]), "with no crawl range the lever goes from low straight back to high")
	driver.driven = RigDriveline.new(buggy).driven()
	_check(driver.drive_chip() == "2WD" and driver.drive_words() == "Rear wheel drive", "the buggy with its front let go is in rear wheel drive")
	driver.free()
	var sim := _stand(six)
	var turning := true
	sim.set_drive(0.4, 0.0, false)
	sim.step_fixed(120 * 3)
	for station: Dictionary in sim.rig_readings()["stations"]:
		turning = turning and station["drive_torque"] > 1.0
	_check(turning and sim.rig_readings()["speed"] > 2.0, "on the road all three of its axles pull (%.1f m/s after 3 s)" % sim.rig_readings()["speed"])


# The lamps: what the parts list says of them, where they sit on a rig, and the light they throw.
func _lamps(buggy: RigModel) -> void:
	var kinds := 0
	var sane := true
	for id in _catalog.placeable():
		var def := _catalog.part(id)
		if not def.has("lamp"):
			continue
		kinds += 1
		var lamp: Dictionary = def["lamp"]
		var picture: Texture2D = load(PartArt.ART + String(def["sprite"]["file"]))
		sane = sane and lamp["candela"] >= 1000.0 and lamp["candela"] <= 1e6 and lamp["spread_deg"] >= 2.0 and lamp["spread_deg"] <= 120.0 \
				and lamp["lens_m"] > 0.02 and lamp["lens_m"] < 0.5 and Rect2(Vector2.ZERO, picture.get_size()).has_point(JsonFile.vec(lamp["lens"])) \
				and is_equal_approx(JsonFile.vec(lamp["points"]).length(), 1.0)
	_check(kinds == 2 and sane and _catalog.part("spotlight")["lamp"]["spread_deg"] < _catalog.part("light_bar")["lamp"]["spread_deg"],
			"the light bar and the spotlight each have a lamp: its candela, its spread, a lens on its picture and a way to point; the spotlight's beam is the tighter")
	_check(RigLamps.of(buggy).is_empty() and RigLamps.beams(RigLamps.of(buggy)).is_empty(), "the buggy as shipped carries no lamp")

	var lit := buggy.copy()
	lit.add_part("light_bar", Vector2(0.9, 1.61), false)    # on the roof tube
	lit.add_part("spotlight", Vector2(2.05, 0.77), false)   # on the nose
	lit.add_part("spotlight", Vector2(2.05, 1.02), false)   # a second one on top of it
	lit.add_part("spotlight", Vector2(-2.2, 1.05), true)    # and one on the tail, turned round
	lit.add_part("spotlight", Vector2(4.0, 3.0), false)     # this one is bolted to nothing
	var lamps := RigLamps.of(RigCheck.new(lit).held_copy())
	_check(lamps.size() == 4 and lamps[0]["candela"] == 40000.0 and lamps[0]["at"].x > 0.95 and lamps[0]["at"].y > 1.61 and lamps[0]["aim"] == Vector2.RIGHT
			and lamps[3]["at"].x < -2.25 and lamps[3]["aim"] == Vector2.LEFT,
			"lamps bolted to the rig have their glass at the front of them and shine ahead; one turned round has it behind and shines back; one held by nothing is left in the garage")
	var beams := RigLamps.beams(lamps)
	_check(beams.size() == 3 and beams[0]["candela"] == 200000.0 and absf(beams[0]["at"].y - (lamps[1]["at"].y + lamps[2]["at"].y) * 0.5) < 1e-6
			and beams[1]["candela"] == 100000.0 and beams[1]["aim"] == Vector2.LEFT and beams[2]["spread_deg"] == 60.0,
			"on the land beside the route they shine as three beams, strongest first: the two spotlights on the nose are one beam of 200,000 candela from between them")
	var shown := RigLamps.shown(lamps)
	var from_glass := true
	for beam in shown:
		from_glass = from_glass and lamps.any(func(lamp: Dictionary) -> bool: return (lamp["at"] as Vector2).distance_to(beam["at"]) < 1e-6 and lamp["candela"] == beam["candela"])
	var side_by_side: Array[Dictionary] = [lamps[1].duplicate(), lamps[1].duplicate()]
	side_by_side[1]["at"] += Vector2(0.0, 0.1)
	_check(shown.size() == 4 and from_glass and RigLamps.shown(side_by_side).size() == 1 and RigLamps.shown(side_by_side)[0]["candela"] == 200000.0,
			"on the drive itself each lamp's beam leaves its own glass (four beams for the four lamps, none from the air between two); only lamps bolted within %d cm of each other shine as one" % roundi(RigLamps.TOGETHER * 100.0))

	var spot := RigLamps.tightness(10.0)
	var at_edge := RigLamps.lux(100000.0, spot, 10.0, 10.0 * tan(deg_to_rad(5.0)))
	_check(absf(RigLamps.lux(100000.0, spot, 10.0, 0.0) - 1000.0) < 0.01 and absf(RigLamps.lux(100000.0, spot, 100.0, 0.0) - 10.0) < 1e-4
			and absf(at_edge * (100.0 + pow(10.0 * tan(deg_to_rad(5.0)), 2.0)) / 100000.0 - 0.5) < 1e-6
			and RigLamps.lux(100000.0, spot, 10.0, 3.0) < 1.0 and RigLamps.lux(100000.0, spot, -1.0, 0.0) == 0.0 and RigLamps.lux(100000.0, spot, 0.0, 1.0) == 0.0,
			"a 100,000 candela spotlight puts 1,000 lux on a thing 10 m ahead and 10 lux at 100 m, is half as bright at the edge of its 10 degrees, and gives next to nothing well to the side and nothing behind")
	var flood := RigLamps.tightness(60.0)
	_check(RigLamps.lux(40000.0, flood, 10.0, 3.0) > 200.0 and RigLamps.lux(40000.0, flood, 10.0, 3.0) > 100.0 * RigLamps.lux(100000.0, spot, 10.0, 3.0),
			"the light bar's flood lights what the spotlight's pencil beam passes by (%.0f lux 3 m off the middle, 10 m ahead)" % RigLamps.lux(40000.0, flood, 10.0, 3.0))
	var grows := true
	for step in 200:
		grows = grows and RigLamps.lit(step * 5.0 + 5.0) > RigLamps.lit(step * 5.0) - 1e-12 and RigLamps.lit(step * 5.0 + 5.0) <= 1.0
	_check(RigLamps.lit(0.0) == 0.0 and absf(RigLamps.lit(RigLamps.HALF_LUX) - 0.5) < 1e-9 and grows and RigLamps.lit(1e6) == 1.0 and RigLamps.lit(1.0) > 0.03,
			"no lux leave a thing as the night has it, %d lux light it half way, more light it more, and the brightest beam no further than its own colours" % roundi(RigLamps.HALF_LUX))
	var far := 0.0   # how far ahead the spotlight still lifts the ground a twentieth of the way
	while RigLamps.lit(RigLamps.lux(100000.0, spot, far + 10.0, 0.0)) >= 0.05:
		far += 10.0
	_check(far >= 200.0 and far <= 400.0 and RigLamps.lit(RigLamps.lux(40000.0, flood, 5.0, 1.5)) > 0.95,
			"so the spotlight's beam shows out to %.0f m, and ground 5 m ahead of the light bar is plainly lit" % far)
	var noon := Color.WHITE
	var clock := DayClock.new()
	clock.hour = 0.0
	var night := clock.daylight(DayClock.NO_PLACE)
	_check(RigLamps.full(noon) == noon and RigLamps.full(night).get_luminance() > 3.0 * night.get_luminance() and RigLamps.full(night).r <= 1.0,
			"by day lamps change the look of nothing; by night full lamplight shows a thing in its own colours, a little warm")

	# the light itself, as the drive sends it to the land's shaders: the rig stands at 1000 m along, 50 m up, the eye 5 m behind it
	var two := buggy.copy()
	two.add_part("light_bar", Vector2(0.9, 1.61), false)
	two.add_part("spotlight", Vector2(2.05, 0.77), false)
	var light := LampLight.new()
	light.setup(RigCheck.new(two).held_copy(), ViewSpace.new())
	light.show_from(PackedFloat64Array([1000.0, 50.0, 0.0]), true, night, 995.0)
	var ahead := light.lit_at(Vector3(5.0 + 15.0, 50.0, 3.0))
	var behind := light.lit_at(Vector3(5.0 - 15.0, 50.0, 3.0))
	var tint_ahead := night.lerp(light.warm, ahead)
	_check(light.any() and light.on and ahead > 0.9 and behind == 0.0 and tint_ahead.get_luminance() > 3.0 * night.get_luminance() and tint_ahead.r <= 1.0 and tint_ahead.r > tint_ahead.b,
			"at night with the lamps on, land 15 m ahead of the rig and 3 m off the route is lit nearly as by day (%.2f of full lamplight) and land behind it not at all" % ahead)
	var up_the_beam := Vector3(5.0 + 2.0 + 30.0 * cos(0.5), 50.0 + 0.8 + 30.0 * sin(0.5), 0.0)   # 30 m off, half a radian up from the nose
	var on_the_road := Vector3(5.0 + 30.0, 50.5, 0.0)
	var level := [light.lit_at(up_the_beam), light.lit_at(on_the_road)]
	light.show_from(PackedFloat64Array([1000.0, 50.0, 0.5]), true, night, 995.0)
	var nose_up := [light.lit_at(up_the_beam), light.lit_at(on_the_road)]
	_check(nose_up[0] > 0.9 and level[0] < 0.7 and nose_up[1] < 0.7 and level[1] > 0.9,
			"a rig nosing up a bank throws its beams up with it: a thing 30 m up that way is lit %.2f (%.2f with the rig level), the road 30 m ahead %.2f (%.2f)" % [nose_up[0], level[0], nose_up[1], level[1]])
	var picture: Image = light._lights[0].texture.get_image()   # the light on the drive's own canvas: the spotlight's, near
	var glass := roundi(LampLight.BEHIND * LampLight.TEXELS)
	_check(light._lights.size() == 4 and picture.get_pixel(glass + roundi(5.0 / LampLight.FINE), LampLight.TEXELS / 2).a > 0.95 and picture.get_pixel(glass - 8, LampLight.TEXELS / 2).a == 0.0
			and picture.get_pixel(glass + roundi(5.0 / LampLight.FINE), 2).a < 0.05,
			"and the light on the drive itself is a picture of the beam: bright ahead of the glass, dark behind it and far to the side")
	light.show_from(PackedFloat64Array([1000.0, 50.0, 0.0]), false, night, 995.0)
	_check(not light.on and not light.visible and light.to_land == [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO] and light.lit_at(Vector3(20.0, 50.0, 3.0)) == 0.0, "switched off, they light nothing")
	light.setup(buggy, ViewSpace.new())
	light.show_from(PackedFloat64Array([1000.0, 50.0, 0.0]), true, night, 995.0)
	_check(not light.any() and not light.on and light.lit_at(Vector3(20.0, 50.0, 3.0)) == 0.0, "and a rig with no lamps has no light, switch or no switch")
	light.free()


# What breaks short of the frame (a tyre, a coilover, a shaft), what the rig says about it, and what a
# driver can mend by the road with what the rig carries.
func _breakdowns(buggy: RigModel) -> void:
	var breaking := _catalog.breaking()
	var spec := RigPhysics.spec(buggy)
	var tyre: Dictionary = spec["stations"][0]["tyre"]
	var coilover: Dictionary = spec["stations"][0]["coilover"]
	_check(absf(tyre["pinch_load"] - breaking["pinch_per_rated_load"] * _catalog.tyre(buggy.stations[0]["tyre"])["rated_load_n"]) < 1.0 and coilover["blow_force"] > 20000.0
			and spec["driveline"]["axles"][0]["shaft_strength"] == _catalog.axle(buggy.stations[0]["axle"])["shaft_strength_nm"],
			"the physics is told what each part can bear: a tyre is cut at %.1f kN on its rim, a coilover blown at %.0f kN on its stop, a shaft snapped at %.0f kN m"
			% [tyre["pinch_load"] / 1000.0, coilover["blow_force"] / 1000.0, spec["driveline"]["axles"][0]["shaft_strength"] / 1000.0])

	# a rig kitted for the road: a spare wheel, a toolbox and a crate of spares, each on a tube
	var kitted := buggy.copy()
	var spots := kitted.nodes.keys()
	var spare := kitted.add_part("spare_wheel", kitted.nodes[spots[0]], false)
	var toolbox := kitted.add_part("toolbox", kitted.nodes[spots[1]], false)
	var crate := kitted.add_part("crate", kitted.nodes[spots[2]], false)
	_check(RigCheck.new(kitted).problems().is_empty() and RigHarm.jobs(kitted).is_empty() and not kitted.is_damaged(), "a sound rig with a spare wheel, a toolbox and a crate of spares on it has nothing to mend")
	var rear := 0
	var front := kitted.stations.size() - 1
	var hurt := kitted.copy()
	hurt.stations[rear]["flats"] = 2
	hurt.stations[front]["blown"] = 1
	hurt.stations[front]["snapped"] = true
	var words := RigHarm.words(hurt)
	_check(words.size() == 3 and hurt.is_damaged() and hurt.has_faults(), "two rear tyres flat, a front coilover blown and the front shaft snapped, in plain words: %s" % ";  ".join(words))
	var back := _as_rig(JSON.parse_string(JSON.stringify(hurt.to_data())))
	_check(back == hurt.to_data() and back["damage"]["wheel_ends"].size() == hurt.stations.size(), "and kept in the rig's file")
	var hurt_spec := RigPhysics.spec(hurt)
	_check(hurt_spec["stations"][rear]["flats"] == 2 and hurt_spec["stations"][front]["blown"] == 1 and not hurt_spec["driveline"]["axles"][front]["connected"] and hurt_spec["driveline"]["axles"][rear]["connected"],
			"the physics is given the rig as it is: flats, the blown coilover, and no drive to the front")
	var sound_sim := _stand(kitted)
	var hurt_sim := _stand(hurt)
	var sag: float = sound_sim.rig_bodies()[3 + rear * 10 + 4] - hurt_sim.rig_bodies()[3 + rear * 10 + 4]
	_check(sag > 0.03 and hurt_sim.rig_readings()["stations"][rear]["flats"] == 2, "on two flat rear tyres it stands %.0f mm lower at the back" % (sag * 1000.0))

	# the jobs by the road, and what each needs
	var held := RigCheck.new(hurt).held_copy()
	var blows := Blows.new(hurt_sim, [held, hurt])
	_check(blows.tell().split(".  ").size() == 3, "a rig that sets off like that tells its driver all three")
	var jobs := RigHarm.jobs(held)
	var whats := PackedStringArray()
	var minutes := PackedFloat32Array()
	var all_can := true
	for job in jobs:
		whats.append(job["what"])
		minutes.append(job["minutes"])
		all_can = all_can and job["cannot"] == ""
	_check(whats == PackedStringArray(["wheel", "coilover", "shaft"]) and all_can and minutes == PackedFloat32Array([breaking["wheel_minutes"][0], breaking["coilover_minutes"], breaking["shaft_minutes"]]),
			"there are three jobs by the road, and it carries what each needs: %s" % ", ".join(Array(jobs).map(func(job: Dictionary) -> String: return "%s (%d min)" % [job["words"], job["minutes"]])))
	_check(blows.mend(jobs[0]) == "" and held.stations[rear]["flats"] == 1 and hurt.stations[rear]["flats"] == 1 and held.parts[spare]["used"] == 1 and hurt.parts[spare]["used"] == 1
			and hurt_sim.rig_readings()["stations"][rear]["flats"] == 1, "a wheel is changed for the spare: one flat left, on both copies of the rig and in the physics, and the spare is used")
	var second := RigHarm.jobs(held)[0]
	_check(second["what"] == "wheel" and second["cannot"] != "" and blows.mend(second) != "" and held.stations[rear]["flats"] == 1, "the other flat cannot be changed: %s" % second["cannot"])
	for what: String in ["coilover", "shaft"]:
		for job in RigHarm.jobs(held):
			if job["what"] == what:
				_check(blows.mend(job) == "", "by the road: %s" % job["words"])
	_check(held.stations[front]["blown"] == 0 and not held.stations[front]["snapped"] and held.parts[crate]["used"] == 2 and hurt.parts[crate]["used"] == 2 and hurt.to_data()["damage"]["used"].size() == 2
			and hurt_sim.rig_readings()["stations"][front]["blown"] == 0, "the coilover and the shaft came out of the crate: both its spares are gone")
	hurt_sim.set_four_wheel_drive(true)
	hurt_sim.set_drive(0.6, 0.0, false)
	var front_torque := 0.0
	for step in 240:
		blows.hold()
		hurt_sim.step_fixed(1)
		front_torque = maxf(front_torque, absf(hurt_sim.rig_readings()["stations"][front]["drive_torque"]))
	_check(front_torque > 100.0 and blows.tell() == "", "with its new shaft the front axle is driven again (%.0f N m)" % front_torque)
	held.stations[front]["blown"] = 1
	var again := RigHarm.jobs(held)
	_check(again.size() == 2 and again[1]["what"] == "coilover" and again[1]["cannot"].contains("spare"), "another coilover gone: %s" % again[1]["cannot"])
	back = _as_rig(JSON.parse_string(JSON.stringify(hurt.to_data())))
	_check(back == hurt.to_data(), "the part mended rig, its spares used, comes back from its file as it went in")
	_check(RigHarm.mending(hurt).contains("flat tyre") and RigHarm.mending(hurt).contains("spares") and hurt.put_right() and hurt.to_data() == kitted.to_data(), "and the workshop mends the rest and restocks the spares: the rig that was built")

	# without a toolbox a wheel takes longer, and nothing bigger can be done
	var bare := kitted.copy()
	bare.parts.remove_at(toolbox)
	bare.stations[rear]["flats"] = 1
	bare.stations[front]["snapped"] = true
	var slow := RigHarm.jobs(bare)
	_check(slow.size() == 2 and slow[0]["minutes"] == breaking["wheel_minutes"][1] and slow[0]["cannot"] == "" and slow[1]["cannot"].contains("toolbox") and not RigHarm.mend(bare, kitted, slow[1]) and bare.stations[front]["snapped"],
			"with no toolbox a wheel takes %d minutes, not %d, and a shaft cannot be fitted: %s" % [slow[0]["minutes"], breaking["wheel_minutes"][0], slow[1]["cannot"]])

	# an engine torn off its mounts is lashed back down, and lets go again if the frame gives as far once more
	var crumpled := kitted.copy()
	var belly := Vector2(-0.5, 0.0)   # the floor tube under the engine
	var up := Vector2(0.0, 1.0)
	var engine := _engine_index(crumpled)
	var blows_taken := 0
	while RigHarm.engine_runs(crumpled) and blows_taken < 8:
		var next := RigBend.blow(crumpled, belly, up, 400000.0, 6000.0)
		if next.is_empty():
			break
		RigBend.apply(crumpled, next)
		RigHarm.take_stock(crumpled, kitted)
		blows_taken += 1
	var lash: Dictionary = {}
	for job in RigHarm.jobs(crumpled):
		if job["what"] == "engine":
			lash = job
	_check(not RigHarm.engine_runs(crumpled) and not lash.is_empty() and lash["cannot"] == "" and lash["minutes"] == breaking["lash_minutes"], "an engine torn off its mounts (%d blows under it) can be lashed back down by the road in %d minutes" % [blows_taken, lash.get("minutes", 0)])
	_check(RigHarm.mend(crumpled, kitted, lash) and RigHarm.engine_runs(crumpled) and crumpled.parts[engine]["lashed"] > RigHarm.ENGINE_GIVES and not RigHarm.take_stock(crumpled, kitted) and RigHarm.engine_runs(crumpled),
			"lashed down it runs again, the frame as bent as it was (%.0f mm out of shape round the engine)" % (crumpled.parts[engine]["lashed"] * 1000.0))
	back = _as_rig(JSON.parse_string(JSON.stringify(crumpled.to_data())))
	_check(back == crumpled.to_data() and back["damage"]["lashed"].size() == 1, "and the lashing is kept in the rig's file")
	var more := 0
	while RigHarm.engine_runs(crumpled) and more < 12:
		var next := RigBend.blow(crumpled, belly, up, 400000.0, 6000.0)
		if next.is_empty():
			break
		RigBend.apply(crumpled, next)
		RigHarm.take_stock(crumpled, kitted)
		more += 1
	_check(not RigHarm.engine_runs(crumpled) and more >= 1, "hammered again (%d more blows) it tears loose again" % more)
	_check(crumpled.put_right() and crumpled.to_data() == kitted.to_data(), "and the workshop puts all of it right")


# The winch: what the parts list says of it, where its rope leaves a rig, what its anchor holds in each
# soil, and what a parted rope leaves the rig with.
func _winch(buggy: RigModel) -> void:
	var def := _catalog.part("winch")
	var nose := Vector2(-INF, 0.0)
	for key: Variant in buggy.nodes:
		if buggy.nodes[key].x > nose.x:
			nose = buggy.nodes[key]
	var fitted := buggy.copy()
	var on := fitted.add_part("winch", nose, false)
	var turned := buggy.copy()
	turned.add_part("winch", nose, true)
	var winch := RigWinch.of(fitted)
	var spec := RigPhysics.spec(fitted)
	_check(RigWinch.of(buggy).is_empty() and not RigPhysics.spec(buggy).has("winch") and RigCheck.new(fitted).problems().is_empty() and def.has("about"),
			"the buggy as shipped has no winch; one bolted to its nose is held on")
	_check(winch["part"] == on and (winch["at"] as Vector2).distance_to(nose + Vector2(0.16, -0.07)) < 0.001 and (RigWinch.of(turned)["at"] as Vector2).distance_to(nose + Vector2(-0.16, -0.07)) < 0.001,
			"its rope leaves through the rollers at its front, 16 cm ahead of its middle and 7 cm down (and behind, on one turned round)")
	_check(spec["winch"]["at"] == winch["at"] and is_equal_approx(spec["winch"]["pull"], def["winch"]["pull_kn"] * 1000.0) and is_equal_approx(spec["winch"]["rope"], def["winch"]["rope_m"])
			and is_equal_approx(spec["winch"]["speed"], def["winch"]["line_m_per_s"]) and is_equal_approx(spec["winch"]["strength"], def["winch"]["rope_breaks_kn"] * 1000.0)
			and spec["winch"]["strength"] > 2.0 * spec["winch"]["pull"],
			"the physics is told of it: %.0f kN of pull on %d m of rope that parts at %.0f kN, wound in at %.0f m a minute" % [
			spec["winch"]["pull"] / 1000.0, roundi(spec["winch"]["rope"]), spec["winch"]["strength"] / 1000.0, spec["winch"]["speed"] * 60.0])
	var holds := {}
	for id: String in ["rock", "red_dirt", "dry_sand", "mud"]:
		holds[id] = RigWinch.holds(winch, _soils, _soils.index_of(id))
	var weight: float = _stand(fitted).rig_readings()["mass"] * 9.81
	_check(holds["rock"] == 0.0 and holds["red_dirt"] > 3.0 * holds["dry_sand"] and holds["dry_sand"] > 1.5 * holds["mud"] and holds["mud"] > 2.0 * weight and holds["mud"] < winch["pull"]
			and holds["red_dirt"] > winch["pull"],
			"its anchor holds %.0f kN dug into red dirt, %.0f kN in dry sand and %.0f kN in mud, which is more than twice what the buggy weighs (%.0f kN) and a little less than the winch can pull; rock holds whatever the rope can pull" % [
			holds["red_dirt"] / 1000.0, holds["dry_sand"] / 1000.0, holds["mud"] / 1000.0, weight / 1000.0])
	_check(RigWinch.soil_at_depth([[3, 0.4], [1, 1.2], [0, 0.0]], 0.6) == 1 and RigWinch.soil_at_depth([[3, 0.8], [1, 1.2], [0, 0.0]], 0.6) == 3 and RigWinch.soil_at_depth([[0, 0.0]], 0.6) == 0,
			"the plate holds as the soil at its depth does (60 cm down here; the winch's own is dug %.0f cm down)" % (winch["depth"] * 100.0))
	var parted := fitted.copy()
	RigWinch.part_rope(parted)
	var back := RigModel.new(_catalog)
	back.read(JSON.parse_string(JSON.stringify(parted.to_data())))
	_check(RigWinch.parted(parted) and RigWinch.of(parted).is_empty() and not RigPhysics.spec(parted).has("winch") and parted.is_damaged() and RigHarm.words(parted).size() == 1
			and RigHarm.words(parted)[0].begins_with("Winch rope parted") and RigWinch.parted(back) and RigHarm.mending(parted).contains("new rope") and not RigHarm.mending(parted).contains("spares"),
			"a winch whose rope has parted is no winch: '%s', kept in the rig's file, and the workshop's to mend: '%s'" % [RigHarm.words(parted)[0], RigHarm.mending(parted)])
	_check(parted.put_right() and not RigWinch.of(parted).is_empty() and parted.to_data() == fitted.to_data(), "and the workshop fits a new rope")


func _upgraded(rig: RigModel, upgrades: Array) -> RigModel:
	var out := rig.copy()
	_engine_part(out)["upgrades"] = upgrades
	return out


# The rig's placed engine, as it is written in its parts.
func _engine_part(rig: RigModel) -> Dictionary:
	for part in rig.parts:
		if _catalog.part(part["part"]).has("engine"):
			return part
	return {}


# The rig's engine as built, upgrades and all.
func _engine_on(rig: RigModel) -> Dictionary:
	for piece in rig.fitted():
		if piece["def"].has("engine"):
			return piece["def"]
	return {}


# The buggy with one kind of thing swapped: "tyre" or "coilover" on every station, or its "engine".
func _with(buggy: RigModel, what: String, id: String) -> RigModel:
	var rig := buggy.copy()
	if what == "engine":
		for part in rig.parts:
			if _catalog.part(part["part"]).has("engine"):
				part["part"] = id
	else:
		for station in rig.stations:
			station[what] = id
	return rig


# The ready-made crawler: its track found from its parts, weighed, sprung, driven through the sprocket; the
# belt's choices and its breakdowns kept in the rig file and mended by the road.
func _crawler_tracks() -> void:
	var rig := RigModel.load_file("res://data/rigs/crawler.json", _catalog)
	var track := RigTrack.of(rig)
	_check(RigCheck.new(rig).problems().is_empty(), "everything on the crawler is held on: %s" % ", ".join(RigCheck.new(rig).problems()))
	_check(not track.is_empty() and track["stations"] == PackedInt32Array([0, 1, 2, 3, 4]) and track["rollers"].size() == 2 and track["links"] == "steel_400",
			"its track runs round the sprocket, the idler, two rollers and all five road wheels")
	var spec := RigPhysics.spec(rig)
	_check(spec.has("track") and is_equal_approx(spec["track"]["tension"], (20.0 - RigTrack.SNUG_KN) * 1000.0) and spec["track"]["stations"].size() == 5 and spec["stations"][0]["tyre"]["radius"] == 0.3,
			"the physics is given the track and the road wheels")
	# a rig tracked over its ordinary tyres: one press puts road wheels under the track, the track's bottom where it was
	var tyred := rig.copy()
	var big: float = _catalog.tyre("military_37")["radius"]
	var bottoms := PackedFloat64Array()
	for i in tyred.stations.size():
		bottoms.append(tyred.stations[i]["hub"].y - tyred.tyre_of(i)["radius"])
		tyred.stations[i]["tyre"] = "military_37"
		tyred.stations[i]["hub"] = Vector2(tyred.stations[i]["hub"].x, bottoms[i] + big)   # big tyres, their bottoms where the road wheels were
	TrackRows.fit_road_wheels(tyred, RigTrack.of(tyred)["stations"])
	var fitted := true
	for i in tyred.stations.size():
		fitted = fitted and tyred.tyre_of(i).get("road_wheel", false) and tyred.stations[i]["rim"] == TrackRows.ROAD_RIM \
				and absf(tyred.stations[i]["hub"].y - tyred.tyre_of(i)["radius"] - bottoms[i]) < 1e-6
	_check(fitted, "Fit road wheels puts road wheels under a track laid over ordinary tyres, the track's bottom where it was")
	# the idler hangs on an arm and swings back toward the sprocket as its recoil spring gives
	var arm := RigTrack.idler_arm(track)
	var back := RigTrack.idler_arm(track, 0.1)
	var toward: float = signf(track["sprocket"].x - track["idler"].x)
	_check(arm["hub"].distance_to(track["idler"]) < 0.01 and absf(back["hub"].distance_to(back["pivot"]) - arm["hub"].distance_to(arm["pivot"])) < 1e-6 \
			and (back["hub"].x - arm["hub"].x) * toward > 0.08 and arm["pivot"].y > track["idler"].y,
			"the idler hangs on an arm from a pivot above it, and swings back toward the sprocket (%.2f m for 0.1 m of recoil)" % absf(back["hub"].x - arm["hub"].x))
	# the idler's arm put where the player wants it, kept in the rig file; the idler swings square to it
	var placed := rig.copy()
	placed.track_arm_pivot = Vector2(-0.4, 0.3)
	placed.track_adjuster = Vector2(-0.9, 0.2)
	var reread := RigModel.new(_catalog)
	reread.read(placed.to_data())
	var moved_arm := RigTrack.idler_arm(RigTrack.of(reread))
	var way := RigTrack.idler_way(RigTrack.of(reread))
	_check(reread.track_arm_pivot.is_equal_approx(Vector2(-0.4, 0.3)) and moved_arm["pivot"].is_equal_approx(track["idler"] + Vector2(-0.4, 0.3)) \
			and moved_arm["bracket"].is_equal_approx(track["idler"] + Vector2(-0.9, 0.2)) and absf(way.dot(Vector2(-0.4, 0.3).normalized())) < 1e-6 \
			and RigPhysics.spec(reread)["track"]["idler_way"].is_equal_approx(way),
			"the idler's arm pivot and adjuster mount are put where they are dragged, kept with the rig, and the idler swings square to the arm")
	var on_tyres := rig.copy()
	for station in on_tyres.stations:
		station["tyre"] = "military_37"
	var tyred_words := RigTrack.why_off(on_tyres, true, 0.09)
	_check(tyred_words.contains("9 cm slack") and tyred_words.contains("ordinary tyres") and RigTrack.why_off(rig, false, 320000.0).contains("320 kN"),
			"a track that comes off is told why: %s" % tyred_words)
	# the top run hangs on its own weight: set slack it rides on return rollers set low under it, set tight it clears them
	var low := RigModel.load_file("res://data/rigs/crawler.json", _catalog)
	for k in low.parts.size():
		if low.parts[k]["part"] == "track_roller":
			low.parts[k]["at"] = Vector2(low.parts[k]["at"].x, -0.2)
	var gaps := PackedFloat64Array()
	for kn in [30.0, 9.0]:
		low.track_tension_kn = kn
		var gap := INF
		var low_track := RigTrack.of(low)
		for roller: Vector2 in low_track["rollers"]:
			for p in RigTrack.loop(low):
				if absf(p.x - roller.x) < 0.1 and p.y > roller.y:
					gap = minf(gap, p.y - roller.y - float(low_track["roller_radius"]) - float(low_track["link"]["thickness"]))
		gaps.append(gap)
	_check(gaps[0] > 0.03 and absf(gaps[1]) < 0.02, "the top run clears low rollers by %.3f m pulled tight and rides on them (%.3f m) let off" % [gaps[0], gaps[1]])
	var tuning := DamageTuning.new()
	var tuning_file := "user://_track_tuning_check.json"
	var old_file := FileAccess.open(tuning_file, FileAccess.WRITE)   # a settings file from before there were tracks
	old_file.store_string("{\"frame\": 2.0}")
	old_file.close()
	tuning.load_file(tuning_file)
	_check(tuning.strength["tracks"] == 1.0 and tuning.strength["frame"] == 2.0 and DamageTuning.PARTS.any(func(p: Dictionary) -> bool: return p["key"] == "tracks"),
			"the damage settings have Tracks, as built when a settings file from before had none")
	var links := RigTrack.links_mass(rig)
	_check(links > 800.0 and links < 2000.0 and RigTrack.link_count(rig) > 60, "%d links a side weigh %.0f kg in all" % [RigTrack.link_count(rig), links])
	_check(rig.axle_of(0)["name"] == _catalog.axle("road_arm")["name"] and rig.pinion(0) == track["sprocket"], "road wheels ride on road arms, and the shaft goes to the sprocket")
	_check(RigDriveline.new(rig).has_transfer_case(), "a driven track gets a transfer case, for its low range")
	# shafts run to every road wheel: the track still takes one, at its sprocket, and the road wheels run free
	var all_shafted := rig.copy()
	for station in all_shafted.stations:
		station["shaft"] = []
	var one := RigDriveline.new(all_shafted)
	var connected := 0
	for axle: Dictionary in RigPhysics.spec(all_shafted)["driveline"]["axles"]:
		connected += 1 if axle["connected"] else 0
	_check(one.shafts.size() == 1 and one.shafts[0]["path"][-1] == track["sprocket"] and one.on_track.size() == 4 and connected == 1,
			"a track is driven by its sprocket alone: shafts to all five road wheels make one shaft to the sprocket (%d), and %d driven" % [one.shafts.size(), connected])
	var sim := _stand(rig)
	var carried := 0.0   # over a second: the share each wheel takes rocks to and fro a little
	for k in 120:
		sim.step_fixed(1)
		carried += sim.rig_readings().get("track", {}).get("load", 0.0) / 120.0
	var readings := sim.rig_readings()
	_check(readings.has("track") and not readings["track"]["off"] and absf(carried - readings["mass"] * 9.81) < 0.05 * readings["mass"] * 9.81,
			"standing, the track carries the crawler: %.0f N of %.0f N" % [carried, readings["mass"] * 9.81])
	_check(sim.track_loop().size() > 40, "the belt's loop is there to draw")
	# flat out on firm dirt the steel shoes bite: the belt runs at the rig's speed, give or take, while it bears on
	# the ground (off it, over a whoop, it spins up)
	var from: float = sim.rig_bodies()[0]
	sim.set_drive(1.0, 0.0, false)
	var belt_run := 0.0
	var rig_run := 0.0
	for k in 120 * 6:
		sim.step_fixed(1)
		var now := sim.rig_readings()
		if now["track"]["load"] > 0.7 * now["mass"] * 9.81:
			belt_run += now["track"]["speed"] / 120.0
			rig_run += now["speed"] / 120.0
	var went: float = sim.rig_bodies()[0] - from
	readings = sim.rig_readings()
	_check(went > 15.0 and not readings["track"]["off"] and absf(belt_run - rig_run) < 0.08 * rig_run,
			"it drives on its track: %.0f m in 6 s; on the ground the belt ran %.1f m to the rig's %.1f m" % [went, belt_run, rig_run])
	# the choices and a thrown track are kept in the rig file
	rig.track_links = "rubber_450"
	rig.track_tension_kn = 32.0
	rig.track_off = "thrown"
	var again := RigModel.new(_catalog)
	again.read(rig.to_data())
	_check(again.track_links == "rubber_450" and again.track_tension_kn == 32.0 and again.track_off == "thrown" and RigPhysics.spec(again)["track"]["off"],
			"the belt chosen, its tension and a thrown track are kept in the rig file")
	_check(RigHarm.words(again).size() == 1 and RigHarm.needs(again)["track"] == 1, "a thrown track is told and billed: %s" % ", ".join(RigHarm.words(again)))
	var jobs := RigHarm.jobs(again)
	_check(jobs.size() == 1 and jobs[0]["what"] == "track" and jobs[0]["cannot"] == "" and RigHarm.mend(again, again.as_built(), jobs[0]) and again.track_off == "",
			"a thrown track is put back on by the road")
	again.track_off = "snapped"
	var crate := -1
	for i in again.parts.size():
		if again.parts[i]["part"] == "crate":
			crate = i
	jobs = RigHarm.jobs(again)
	_check(jobs[0]["cannot"] == "" and RigHarm.mend(again, again.as_built(), jobs[0]) and again.track_off == "" and again.parts[crate]["used"] == 1,
			"a broken track is joined with a spare link from the crate")
	again.track_off = "snapped"
	_check(RigHarm.workshop(again, "track") and again.track_off == "", "and the workshop refits one")
	# without an idler there is no track, and the wheels are wheels
	var half := rig.copy()
	for i in range(half.parts.size() - 1, -1, -1):
		if half.parts[i]["part"] == "track_idler":
			half.remove_part(i)
	_check(RigTrack.of(half).is_empty() and not RigPhysics.spec(half).has("track") and RigWeights.new(half, RigDriveline.new(half)).mass < RigWeights.new(rig, RigDriveline.new(rig)).mass - 500.0,
			"with no idler there is no track: no belt and none of its weight")


# Track pods on the buggy's hubs in place of its tyres.
func _track_pods(buggy: RigModel) -> void:
	var ids := TrackPods.ids(_catalog)
	_check(ids.size() == 3 and not ids.has("about"), "three sizes of track pods on the shelf: %s" % ", ".join(ids))
	var rig := buggy.copy()
	var bottoms := PackedFloat64Array()
	for i in rig.stations.size():
		bottoms.append(rig.stations[i]["hub"].y - rig.tyre_of(i)["radius"])
		TrackPods.fit(rig, i, "pod_truck")
	var pod := TrackPods.of(rig, 0)
	var kept := true
	for i in rig.stations.size():
		kept = kept and absf(rig.stations[i]["hub"].y - rig.tyre_of(i)["radius"] - bottoms[i]) < 1e-6
	_check(kept and rig.tyre_of(0).get("pod", false) and is_equal_approx(rig.tyre_of(0)["radius"], TrackPods.hub_height(pod)),
			"pods put on keep the bottom where the tyres stood, the hub %.2f m up" % TrackPods.hub_height(pod))
	var spec := RigPhysics.spec(rig)
	_check(spec["stations"][0].has("pod") and spec["stations"][0]["pod"]["wheels"].size() == pod["wheels"].size() and not spec.has("track"),
			"the physics is given the pods on the hubs, not a crawler track")
	var again := RigModel.new(_catalog)
	again.read(rig.to_data())
	_check(again.stations[1]["pod"] == "pod_truck" and again.stations[1]["tyre"] == buggy.stations[1]["tyre"], "the pods are kept in the rig file, and the tyres to go back to")
	var sim := _stand(rig)
	var carried := 0.0
	for k in 120:
		sim.step_fixed(1)
		for station: Dictionary in sim.rig_readings()["stations"]:
			carried += station["load"] / 120.0
	var readings := sim.rig_readings()
	_check(absf(carried - readings["mass"] * 9.81) < 0.06 * readings["mass"] * 9.81 and absf(readings["stations"][0]["pod"]["pitch"]) < 0.1,
			"standing, the pods carry the rig (%.0f N of %.0f N) and lie level" % [carried, readings["mass"] * 9.81])
	var went := _drive(sim)
	readings = sim.rig_readings()
	var tipped := 0.0
	for station: Dictionary in readings["stations"]:
		tipped = maxf(tipped, absf(station["pod"]["pitch"]))
	_check(went > 15.0 and tipped < deg_to_rad(_catalog.entry(TrackPods.SHELF, "pod_truck")["swing_deg"]) + 0.05,
			"it drives on its pods: %.0f m in 6 s, the pods tipped at most %.0f degrees" % [went, rad_to_deg(tipped)])
	for i in rig.stations.size():
		TrackPods.fit(rig, i, "")
	var back := true
	for i in rig.stations.size():
		back = back and rig.stations[i]["hub"].is_equal_approx(buggy.stations[i]["hub"])
	_check(back and not RigPhysics.spec(rig)["stations"][0].has("pod"), "taken off, the tyres go back as they were")


func _fits_and_drives(rig: RigModel, what: String) -> void:
	var problems := RigCheck.new(rig).problems()
	var sim := _stand(rig)
	var bodies := sim.rig_bodies()
	var off := 0.0
	for i in rig.stations.size():
		off = maxf(off, absf(sim.rig_readings()["stations"][i]["shock_length"] - rig.shock_length(i)))
	_check(problems.is_empty() and absf(rad_to_deg(bodies[2])) < 1.0 and off < 0.02 and _drive(sim) > 10.0,
			"%s: fits the buggy, stands as drawn (%.2f deg, coilovers within %.0f mm) and drives (%.0f m in 6 s)%s" % [
			what, rad_to_deg(bodies[2]), off * 1000.0, _drive_result, "" if problems.is_empty() else ": " + "; ".join(problems)])


# How far the rear tyres press into the sand with the rig standing still on it, in metres.
func _rut_on_sand(rig: RigModel) -> float:
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	GroundStream.new(sim, _track).load_all_around(116.0)
	sim.place_rig(RigPhysics.spec(rig), 116.0)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	var hub_x: float = sim.rig_bodies()[6]
	return _track.height(hub_x) - sim.ground_height(hub_x)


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


# Full throttle, then lift off and pull the handbrake for a second. Returns the slowest that station's wheels
# turn in that time (the driveline takes near half a second to stop, and a hard landing can turn locked
# wheels again for a moment, so no one instant tells).
func _handbrake(sim: RigSim, station: int) -> float:
	_drive(sim)
	_handbrake_from = sim.rig_readings()["speed"]
	sim.set_drive(0.0, 0.0, true)
	_handbrake_result = INF
	for step in 120:
		sim.step_fixed(1)
		_handbrake_result = minf(_handbrake_result, absf(sim.rig_readings()["stations"][station]["wheel_speed"]))
	return _handbrake_result


# Mods: a rig shared as a folder comes back as the rig that was built, and whatever is broken or was made to
# break the game is turned away with a reason.
# A rig carried on another is a part made from the rig's own file (CarriedRig).
# The workshop does what it is asked and no more: each single thing wrong with a rig is a job of its own
# (RigHarm.workshop_jobs, workshop), none waits for another, and all of them done one by one leave the rig
# that was built. A frame left bent can still have things put on it and taken off (RigModel.settle).
func _the_workshop_by_the_job(buggy: RigModel) -> void:
	var rig := buggy.copy()
	_check(RigHarm.workshop_jobs(rig).is_empty() and not RigHarm.workshop(rig, "tyre", 0), "a rig with nothing wrong has no job for the workshop")
	RigBend.apply(rig, RigBend.blow(buggy, Vector2(0.5, 1.476), Vector2(0.0, -1.0), 90000.0, 2500.0))
	var engine := -1
	for i in rig.parts.size():
		if _catalog.part(rig.parts[i]["part"]).has("engine"):
			engine = i
	rig.parts[engine]["broken"] = true
	rig.stations[0]["flats"] = 2
	rig.stations[0]["blown"] = 1
	rig.stations[0]["shaft_out"] = true
	rig.stations[1]["snapped"] = true
	var listed := PackedStringArray()
	for job in RigHarm.workshop_jobs(rig):
		listed.append("%s %d" % [job["what"], job["at"]])
	_check(listed == PackedStringArray(["frame -1", "engine %d" % engine, "shafts_in_line 0", "tyre 0", "coilover 0", "shaft 1", "scrapes -1"]),
			"a bent and broken rig has a job for each thing wrong with it (%s)" % ", ".join(listed))
	_check(RigHarm.workshop(rig, "tyre", 0) and rig.stations[0]["flats"] == 1 and rig.stations[0]["blown"] == 1 and rig.parts[engine]["broken"] and not rig.straight.is_empty() and rig.scars.size() == 1,
			"having a tyre mended mends that one tyre and nothing else")
	_check(RigHarm.workshop(rig, "tyre", 0) and not RigHarm.workshop(rig, "tyre", 0) and not RigHarm.workshop(rig, "tyre", 1) and rig.stations[0]["flats"] == 0, "the second flat is a job of its own, and a job done is not there to do again")
	_check(RigHarm.workshop(rig, "engine", engine) and RigHarm.engine_runs(rig) and not rig.straight.is_empty(), "the engine can go back on its mounts on the frame as it is")
	_check(RigHarm.workshop(rig, "shafts_in_line", 0) and not rig.stations[0]["shaft_out"] and not rig.straight.is_empty() and not RigHarm.take_stock(rig, rig.as_built()) and not rig.stations[0]["shaft_out"],
			"and a shaft can be lined up again on a frame left bent: it is made up to the length it now needs (%.0f mm), and stays in" % (rig.stations[0]["refit"] * 1000.0))
	var back := _as_rig(JSON.parse_string(JSON.stringify(rig.to_data())))
	_check(back == rig.to_data(), "the part mended rig, its frame still bent, comes back from its file as it went in")

	# things put on, moved and taken off while the frame is bent are where they belong once it is straightened
	var roof := rig.nearest_on_tubes(Vector2(0.5, 1.476))
	var roof_built := buggy.nearest_on_tubes(Vector2(0.5, 1.476))
	var parts_before := rig.parts.size()
	var lamp := rig.add_part("light_bar", roof["at"], false)
	_check(rig.straight["parts"].size() == rig.parts.size() and roof["at"].distance_to(roof_built["at"]) > 0.005 and JsonFile.vec(rig.straight["parts"][lamp]).distance_to(roof_built["at"]) < 0.02,
			"a part put on the bowed roof tube (%.0f mm out of line there) is noted on the tube as it was built" % (roof["at"].distance_to(roof_built["at"]) * 1000.0))
	_check(RigCheck.new(rig).parts[lamp] == "", "and is held on")
	var wheels := rig.add_station(Vector2(0.5, -0.2), rig.nearest_on_tubes(Vector2(0.2, 0.0))["at"], roof["at"])
	rig.stations[wheels]["shock_top"] = rig.nearest_on_tubes(Vector2(0.9, 1.4))["at"]
	rig.settle("stations", wheels, "shock_top")
	var noted: Dictionary = rig.straight["stations"][wheels]
	_check(rig.straight["stations"].size() == rig.stations.size() and JsonFile.vec(noted["shock_top"]).distance_to(buggy.nearest_on_tubes(JsonFile.vec(noted["shock_top"]))["at"]) < 0.002
			and JsonFile.vec(noted["hub"]).distance_to(Vector2(0.5, -0.2)) < 0.002,
			"wheels put on the bent frame have their coilover's top noted on the straight tube, and their hub where it is (nothing bent down there)")
	rig.remove_station(wheels)
	rig.remove_part(lamp)
	_check(rig.straight["parts"].size() == parts_before and rig.straight["stations"].size() == buggy.stations.size(), "taken off again, they are forgotten")
	var again := RigModel.new(_catalog)
	again.read(JSON.parse_string(JSON.stringify(rig.to_data())))
	_check(again.to_data() == rig.to_data() and not again.straight.is_empty(), "and the rig is still one that can be straightened when it comes back from its file")

	_check(RigHarm.workshop(rig, "frame") and rig.straight.is_empty() and rig.nodes.size() == buggy.nodes.size() and rig.scars.size() == 1
			and rig.stations[0]["blown"] == 1 and rig.stations[1]["snapped"] and rig.parts[engine]["lashed"] == 0.0 and rig.stations[0]["refit"] == 0.0,
			"straightening the frame leaves the scrape, the coilover and the snapped shaft as they were")
	var done := 0
	for job: Array in [["coilover", 0], ["shaft", 1]]:
		done += int(RigHarm.workshop(rig, job[0], job[1]))
	_check(done == 2 and rig.is_damaged() and RigHarm.workshop_jobs(rig).size() == 1 and RigHarm.workshop(rig, "scrapes") and not rig.is_damaged() and rig.to_data() == buggy.to_data(),
			"and with every job done one by one it is the rig that was built")
	var kitted := buggy.copy()
	var winch := kitted.add_part("winch", Vector2(1.9, 0.3), false)
	RigWinch.part_rope(kitted)
	var rope := RigHarm.workshop_jobs(kitted)
	_check(rope.size() == 1 and rope[0]["what"] == "rope" and rope[0]["at"] == winch and RigHarm.workshop(kitted, "rope", winch) and not kitted.is_damaged(), "a parted winch rope is a job of its own")


func _a_rig_carried(buggy: RigModel) -> void:
	var small := buggy.copy()
	small.name = "Little one"
	var id := CarriedRig.stock(_catalog, small.to_data())
	var def: Dictionary = _catalog.part(id) if id != "" else {}
	var alone := RigWeights.new(small, RigDriveline.new(small))
	var room := CarriedRig.outline(small)
	_check(id.begins_with(CarriedRig.PART) and CarriedRig.is_one(def) and is_equal_approx(def["mass"], alone.mass) and JsonFile.vec(def["size"]).is_equal_approx(room.size)
			and room.size.x > 2.0 and room.size.y > 1.0 and not _catalog.placeable().has(id) and CarriedRig.stock(_catalog, small.to_data()) == id,
			"a rig is made a part to be carried: it weighs what the rig weighs (%d kg) and takes the room the rig stands in (%.1f by %.1f m)" % [roundi(alone.mass), room.size.x, room.size.y])
	var carrier := buggy.copy()
	var before := RigWeights.new(carrier, RigDriveline.new(carrier))
	var on := carrier.add_part(id, Vector2(0.5, 3.0), false)
	var loaded := RigWeights.new(carrier, RigDriveline.new(carrier))
	var lump: Dictionary = {}
	for one in loaded.lumps:
		if is_equal_approx(one["mass"], alone.mass):
			lump = one
	_check(is_equal_approx(loaded.mass, before.mass + alone.mass) and not lump.is_empty()
			and lump["at"].is_equal_approx(Vector2(0.5, 3.0) + alone.centre - room.get_center()) and loaded.centre.y > before.centre.y + 0.5,
			"stood on a rig, its whole weight is carried there, centred where its own weight is: %d kg, the two together %d" % [roundi(alone.mass), roundi(loaded.mass)])
	var saved := carrier.to_data()
	var again := RigModel.new(_catalog)
	again.read(JSON.parse_string(JSON.stringify(saved)))
	_check(saved["parts"][on].get("rig") is Dictionary and saved["parts"][on]["rig"]["name"] == "Little one" and again.parts.size() == carrier.parts.size()
			and CarriedRig.is_one(_catalog.part(again.parts[on]["part"])) and is_equal_approx(RigWeights.new(again, RigDriveline.new(again)).mass, loaded.mass)
			and RigFile.faults(JSON.parse_string(JSON.stringify(saved)), _catalog).is_empty() and RigFile.left_off(saved, _catalog) == 0,
			"the carrying rig's file holds the carried rig whole, and it comes back from the file as it went in")
	var twice := CarriedRig.stock(_catalog, saved)   # a rig that carries one, carried
	var nested := _put(saved, "parts", saved["parts"].duplicate(true))
	nested["parts"][on]["rig"] = saved
	var broken := _put(saved, "parts", saved["parts"].duplicate(true))
	broken["parts"][on]["rig"] = { "format": 1, "nodes": "none" }
	_check(twice != "" and is_equal_approx(_catalog.part(twice)["mass"], before.mass) and not RigFile.faults(nested, _catalog).is_empty() and not RigFile.faults(broken, _catalog).is_empty()
			and CarriedRig.stock(_catalog, broken["parts"][on]["rig"]) == "",
			"a carried rig carries none itself, and a file whose carried rig is no rig is turned away")
	var pieces := carrier.pieces(id, Vector2.ZERO, true)
	var picture := PartArt.of(pieces[0]) if pieces.size() == 1 else null
	var straps := picture.find_children("*", "Line2D", true, false).size() if picture != null else 0
	_check(picture != null and picture.scale.x == -1.0 and straps >= small.stations.size(), "it is drawn as the rig it is, turned round when it is, with a strap over each of its wheels (%d)" % straps)
	if picture != null:
		picture.free()
	var held := RigCheck.new(carrier)
	carrier.parts[on]["at"] = Vector2(0.0, 1.0)
	var touching := RigCheck.new(carrier)
	_check(held.parts[on] != "" and touching.parts[on] == "", "it is held where it touches the frame and not hung in the air above it")
	var sim := _stand(touching.held_copy())
	for step in 600:
		sim.step_fixed(1)
	var stands: PackedFloat64Array = sim.rig_bodies()
	_check(absf(stands[2]) < 0.6 and stands[1] > 0.0, "and the rig that carries it stands on its wheels under the weight (leaning %.1f degrees)" % rad_to_deg(stands[2]))


func _mods(buggy: RigModel) -> void:
	var folder := "user://build_check_mods"
	_empty(folder)
	var none := Mods.read(PackedStringArray([folder]), _catalog)
	_check(none.found.is_empty() and none.refused.is_empty() and none.summary() == "none", "no mods folder yet is no fault")
	var mine := buggy.copy()
	mine.name = "Test: Unimog 6x6!"
	mine.add_scar(Vector2(0.5, 0.2), 0.3, 0.1)   # the marks of a drive
	mine.stations[0]["flats"] = 1
	var nameless := Mods.share_rig(mine, "  ", folder, null, "abc1234")
	var shared := Mods.share_rig(mine, "Jim D.", folder, Image.create(64, 48, false, Image.FORMAT_RGB8), "abc1234")
	_check(not nameless["ok"] and shared["ok"] and shared["id"] == "jim_d.test_unimog_6x6" and Mods.is_id(shared["id"]) and not Mods.is_id("Jim.rig") and not Mods.is_id("a.b.c") and not Mods.is_id("../x.y")
			and FileAccess.file_exists(folder.path_join(shared["id"]).path_join("mod.json")) and FileAccess.file_exists(folder.path_join(shared["id"]).path_join("preview.png")),
			"a rig is shared as a folder named for its maker and itself, with its picture, and not without a maker's name: %s" % shared.get("id", shared["said"]))
	var mods := Mods.read(PackedStringArray([folder]), _catalog)
	var rigs := mods.rigs()
	var back: Variant = Mods.take_rig(rigs[0]["file"], _catalog) if rigs.size() == 1 else null
	_check(mods.found.size() == 1 and mods.refused.is_empty() and rigs.size() == 1 and rigs[0]["name"] == mine.name and rigs[0]["by"] == "Jim D." and rigs[0]["left_off"] == 0
			and mods.found[0]["version"] == "1" and mods.found[0]["game"] == "abc1234" and back is Dictionary and _as_rig(back) == mine.as_built().to_data() and not back.has("damage"),
			"it is found there by its name and maker, and comes back as the rig that was built, without the marks of the drive")
	Mods.share_rig(mine, "Jim D.", folder, null, "abc1234")
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	_check(mods.found.size() == 1 and mods.found[0]["version"] == "2" and mods.rigs().size() == 1 and mods.summary() == "jim_d.test_unimog_6x6 2", "shared again it takes the old one's place as version 2")

	# what is turned away: each with a reason, none with a crash
	var good: Dictionary = mine.as_built().to_data(true)
	var bad := {
		"not_json": "{ this is not json",
		"a_list": "[1, 2, 3]",
		"old_format": JSON.stringify(_put(good, "format", 99)),
		"nodes_text": JSON.stringify(_put(good, "nodes", "none")),
		"node_far": JSON.stringify(_put(good, "nodes", { "a": [1.0e9, 0.0] })),
		"tube_numbers": JSON.stringify(_put(good, "tubes", [[1, 2]])),
		"part_no_place": JSON.stringify(_put(good, "parts", [{ "part": "bbv8_74" }])),
		"part_a_number": JSON.stringify(_put(good, "parts", [7])),
		"station_no_hub": JSON.stringify(_put(good, "stations", [{ "axle": "a", "tyre": "b", "coilover": "c" }])),
		"station_no_joint": JSON.stringify(_put(good, "stations", [_put(good["stations"][0], "arm_pivot", "no such joint")])),
		"panel_text": JSON.stringify(_put(good, "panels", ["x"])),
		"name_long": JSON.stringify(_put(good, "name", "x".repeat(500))),
		"tube_stock": JSON.stringify(_put(good, "tube_stock", "unobtainium")),
		"too_many": JSON.stringify(_put(good, "tubes", range(RigFile.TUBES_MOST + 1).map(func(_i: int) -> Array: return ["n1", "n2"]))),
	}
	var pack := folder.path_join("tester.bad_rigs")
	DirAccess.make_dir_recursive_absolute(pack.path_join("rigs"))
	_write(pack.path_join("mod.json"), JSON.stringify({ "format": 1, "id": "tester.bad_rigs", "name": "Bad rigs", "author": "Tester" }))
	for name: String in bad:
		_write(pack.path_join("rigs").path_join(name + ".json"), bad[name])
	var foreign := _put(good, "name", "From another game")   # parts this game has not got are left off, not a fault
	foreign["parts"] = good["parts"].duplicate(true)
	foreign["parts"].append({ "part": "tester.rocket", "at": [0.0, 0.0], "flip": false })
	_write(pack.path_join("rigs").path_join("zz_foreign.json"), JSON.stringify(foreign))
	_write(pack.path_join("rigs").path_join("run_me.gd"), "extends Node")   # nothing but rig files is looked at
	for broken: Array in [["no_id", { "format": 1, "name": "No id" }], ["Bad.Id", { "format": 1, "id": "Bad.Id", "name": "x" }], ["newer", { "format": 99, "id": "a.newer", "name": "x" }],
			["twin", { "format": 1, "id": "tester.bad_rigs", "name": "Twin" }], ["nameless", { "format": 1, "id": "a.nameless" }], ["text", "mod"]]:
		DirAccess.make_dir_recursive_absolute(folder.path_join(broken[0]))
		_write(folder.path_join(broken[0]).path_join("mod.json"), JSON.stringify(broken[1]))
	DirAccess.make_dir_recursive_absolute(folder.path_join("just_a_folder"))
	mods = Mods.read(PackedStringArray([folder, "user://no_such_mods_folder"]), _catalog)
	var whys := PackedStringArray()
	for row in mods.refused:
		whys.append("%s: %s" % [row["what"].get_file(), row["why"]])
	var from_pack: Array = mods.mod("tester.bad_rigs").get("rigs", [])
	_check(mods.found.size() == 2 and mods.refused.size() == bad.size() + 6 and from_pack.size() == 1 and from_pack[0]["name"] == "From another game" and from_pack[0]["left_off"] == 1,
			"%d broken rig files and 6 broken mods are each turned away with a reason, a folder that is no mod is passed by, and the good ones are still found (%d found, %d turned away)" % [bad.size(), mods.found.size(), mods.refused.size()])
	if mods.refused.size() != bad.size() + 6:
		print("      " + "\n      ".join(whys))
	var read_back := RigModel.new(_catalog)
	read_back.read(Mods.take_rig(from_pack[0]["file"], _catalog))
	_check(read_back.parts.size() == mine.parts.size() and RigCheck.new(read_back).problems().is_empty(), "a rig with a part this game has not got is read without that part")
	_check(Mods.take_rig(pack.path_join("rigs").path_join("node_far.json"), _catalog) == null and Mods.take_rig(pack.path_join("rigs").path_join("gone.json"), _catalog) == null, "and a file that does not pass, or has gone, is never read as a rig")
	_empty(folder)

	# obstacles and settings in mods
	var list := Obstacles.new()
	var mound := list.add("Test mound")
	mound["length"] = 12.0
	mound["soil"] = "mud"
	var out := Mods.share_obstacles([mound], "Test mound", "Jim D.", folder, "abc1234")
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	var held := mods.obstacles()
	_check(out["ok"] and out["id"] == "jim_d.obstacle_test_mound" and held.size() == 1 and held[0]["by"] == "Jim D." and not held[0]["kind"].has("id") and held[0]["kind"]["length"] == 12.0
			and held[0]["kind"]["soil"] == "mud" and Array(held[0]["kind"]["shape"]).map(func(high: float) -> float: return snappedf(high, 0.001)) == Array(mound["shape"]).map(func(high: float) -> float: return snappedf(high, 0.001)),
			"an obstacle shared as a mod is found there with its drawing and rules, and without the id it had in its maker's list")
	var again := list.take_in(held[0]["kind"])
	_check(list.kinds.size() == 2 and again["id"] != mound["id"] and again["name"] == "Test mound 2" and again["on"], "taken in, it is one of the list's own, in use, under a free name")
	var bad_kinds := [7, { "name": "" }, { "name": "x", "shape": "flat" }, { "name": "x", "shape": [0, 1, 0], "length": "long" }, { "name": "x", "shape": [0, 1, 0], "size": [1] },
			{ "name": "x", "shape": [0, 1, 0], "on": "yes" }, { "name": "x", "shape": [0, 1, 0], "not_on": [3] }, { "name": "x", "shape": [0, 1.0e30, 0], "tall": 1.0e9, "every_m": -5 }]
	_write(folder.path_join(out["id"]).path_join("obstacles.json"), JSON.stringify({ "kinds": bad_kinds }))
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	held = mods.obstacles()
	_check(mods.refused.size() == bad_kinds.size() - 1 and held.size() == 1 and held[0]["kind"]["tall"] == Obstacles.TALLS.y and held[0]["kind"]["every_m"] == Obstacles.EVERY.x and held[0]["kind"]["shape"][24] == 1.0,
			"%d obstacles that are not obstacles are each left out with a reason, and one with values far out of range is brought into range" % mods.refused.size())
	_empty(folder)

	var cleaned: Variant = SettingsFile.clean("soil_tuning.json", { "soils": { "sand": { "firmness": 99.0, "cohesion_kpa": 2.5, "run_this": "x" }, "mud": {} }, "extra": [1] })
	_check(cleaned is Dictionary and cleaned["soils"] == { "sand": { "firmness": 5.0, "cohesion_kpa": 2.5 } } and not cleaned.has("extra")
			and SettingsFile.clean("soil_tuning.json", { "soils": [1] }) == null and SettingsFile.clean("soil_tuning.json", "x") == null,
			"a soil settings file from someone else keeps only values the tuning panel has, each inside its slider's range")
	var scale: Variant = SettingsFile.clean("route_scale_north_america.json", { "game_m_per_real_km": 5.0, "height_scale": 1.0, "water": 7 })
	_check(scale is Dictionary and scale["game_m_per_real_km"] == 50.0 and scale["height_scale"] == 1.0 and scale["water"] == 1.0 and SettingsFile.clean("route_scale.json", { "water": "wet" }) == null
			and SettingsFile.is_name("route_scale_hawaii.json") and not SettingsFile.is_name("route_scale_../x.json") and not SettingsFile.is_name("obstacles.json") and not SettingsFile.is_name("rig.json")
			and SettingsFile.clean("land_tuning.json", { "starts_below_m": 500.0 })["starts_below_m"] == Backdrop.STARTS_BELOW_MOST and SettingsFile.clean("damage_tuning.json", { "on": false, "frame": 0.0, "shafts": [] }) == { "about": SettingsFile.clean("damage_tuning.json", {})["about"], "on": false, "frame": DamageTuning.LEAST },
			"and so with the scale, land and damage settings; only the game's own settings files are settings files")
	var mine_in := "user://build_check_settings"
	DirAccess.make_dir_recursive_absolute(mine_in)
	_write(mine_in.path_join("soil_tuning.json"), JSON.stringify({ "soils": { "sand": { "firmness": 2.0 } } }))
	var files := { "soil_tuning.json": mine_in.path_join("soil_tuning.json"), "damage_tuning.json": mine_in.path_join("damage_tuning.json") }
	var shared_settings := Mods.share_settings(files, "Firm sand", "Jim D.", folder, "abc1234")
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	var sets := mods.settings()
	_check(shared_settings["ok"] and shared_settings["id"] == "jim_d.settings_firm_sand" and sets.size() == 1 and sets[0]["files"].keys() == ["soil_tuning.json"] and sets[0]["files"]["soil_tuning.json"]["soils"]["sand"]["firmness"] == 2.0
			and Mods.holds(mods.found[0]) == "settings (soils)" and not Mods.share_settings({ "damage_tuning.json": mine_in.path_join("damage_tuning.json") }, "None", "Jim D.", folder, "")["ok"],
			"settings are shared as a mod holding the files the player has, and with none of their own there is nothing to share")
	_empty(mine_in)
	_empty(folder)

	# parts in mods: the game's own parts with some numbers changed, and no more
	var shelves := PartsCatalog.load_file("res://data/parts.json")   # its own, so the test's parts go nowhere else
	var maker := folder.path_join("tester.big_kit")
	DirAccess.make_dir_recursive_absolute(maker.path_join("rigs"))
	_write(maker.path_join("mod.json"), JSON.stringify({ "format": 1, "id": "tester.big_kit", "name": "Big kit", "author": "Tester" }))
	var torque: Array = shelves.part("i6_49")["engine"]["torque_nm_at_rpm"].map(func(point: Array) -> Array: return [point[0], point[1] * 1.5])
	torque[3][1] = 1.0e9
	_write(maker.path_join("parts.json"), JSON.stringify({
		"tyres": { "mud_40": { "like": "mud_37", "name": "40 in mud terrain", "radius": 0.508, "mass": 0.0, "look": { "lugs": 2 } } },
		"parts": {
			"i6_big": { "like": "i6_49", "name": "Hot six", "engine": { "torque_nm_at_rpm": torque, "redline_rpm": "fast" }, "sprite": { "file": "../../x.png" } },
			"winch_strong": { "like": "winch", "name": "Strong winch", "winch": { "pull_kn": 80, "made_up": 3 }, "group": "My kit" },
			"rocket": { "like": "no_such_part", "name": "Rocket" },
			"nameless": { "like": "winch" },
			"Bad Key": { "like": "winch", "name": "x" } },
		"rims": { "gold": { "like": "steel_8", "name": "Gold" } } }))
	var with_part: Dictionary = buggy.as_built().to_data(true)
	with_part["stations"] = with_part["stations"].map(func(saved: Dictionary) -> Dictionary: return _put(saved, "tyre", "tester.big_kit/mud_40"))
	with_part["name"] = "On big tyres"
	_write(maker.path_join("rigs").path_join("on_big_tyres.json"), JSON.stringify(with_part))
	mods = Mods.read(PackedStringArray([folder]), shelves)
	var kit := mods.mod("tester.big_kit")
	var tyre := shelves.tyre("tester.big_kit/mud_40") if shelves.has("tyres", "tester.big_kit/mud_40") else {}
	var engine := shelves.part("tester.big_kit/i6_big") if shelves.has("parts", "tester.big_kit/i6_big") else {}
	var winch := shelves.part("tester.big_kit/winch_strong") if shelves.has("parts", "tester.big_kit/winch_strong") else {}
	var own_torque: Array = shelves.part("i6_49")["engine"]["torque_nm_at_rpm"]
	_check(kit.get("parts", []).size() == 3 and tyre.get("radius") == 0.508 and tyre["mass"] == shelves.tyre("mud_37")["mass"] / ModParts.MOST and tyre["look"] == shelves.tyre("mud_37")["look"]
			and tyre["art_of"] == "mud_37" and tyre["name"] == "40 in mud terrain" and tyre["mod"] == "tester.big_kit"
			and engine.get("engine", {}).get("torque_nm_at_rpm", [[0, 0]])[0][1] == own_torque[0][1] * 1.5 and engine["engine"]["torque_nm_at_rpm"][3][1] == own_torque[3][1] * ModParts.MOST
			and engine["engine"]["redline_rpm"] == shelves.part("i6_49")["engine"]["redline_rpm"] and engine["sprite"] == shelves.part("i6_49")["sprite"]
			and winch.get("winch", {}).get("pull_kn") == 80.0 and not winch["winch"].has("made_up") and winch["group"] == "My kit" and shelves.placeable().has("tester.big_kit/winch_strong")
			and Mods.holds(kit) == "1 rig, 3 parts" and mods.parts().size() == 3,
			"a mod adds a tyre, an engine and a winch as the game's own with numbers changed, each kept within %d times the game's own, with the game's own picture" % int(ModParts.MOST))
	var notes := PackedStringArray(mods.refused.map(func(row: Dictionary) -> String: return row["why"]))
	_check(notes.size() == 10 and not shelves.has("parts", "tester.big_kit/rocket") and not shelves.has("rims", "tester.big_kit/gold") and not shelves.has("parts", "tester.big_kit/nameless"),
			"what a mod part may not do is said and left out: a look or picture, a word for a number, a line the part has not got, a part the game has not got, no name, a bad key, a rim (%d notes)" % notes.size())
	if notes.size() != 10:
		print("      " + "\n      ".join(notes))
	var big := RigModel.new(shelves)
	big.read(Mods.take_rig(kit["rigs"][0]["file"], shelves))
	var without := RigModel.new(_catalog)
	without.read(Mods.take_rig(kit["rigs"][0]["file"], shelves))
	_check(kit["rigs"][0]["left_off"] == 0 and big.stations.size() == buggy.stations.size() and big.stations[0]["tyre"] == "tester.big_kit/mud_40" and RigCheck.new(big).problems().is_empty()
			and without.stations.is_empty(),
			"a rig in the mod built on its tyres is read on them, and a game without that mod leaves those wheels off")

	# turned off
	var home := Mods.home
	Mods.home = { "off_file": "user://build_check_mods_off.json" }
	Mods.turn("tester.big_kit", false)
	var off := Mods.read(PackedStringArray([folder]), PartsCatalog.load_file("res://data/parts.json"))
	_check(off.found.is_empty() and off.off.size() == 1 and off.off[0]["name"] == "Big kit" and off.rigs().is_empty() and off.parts().is_empty() and off.refused.is_empty()
			and off.summary() == "none in use (1 off)" and not off.mod("tester.big_kit").is_empty(), "a mod turned off is listed as off and nothing in it is read or used")
	Mods.turn("tester.big_kit", true)
	var on := Mods.read(PackedStringArray([folder]), shelves)
	_check(on.found.size() == 1 and on.off.is_empty() and Mods.off_ids().is_empty(), "turned on again it is used again")
	DirAccess.remove_absolute("user://build_check_mods_off.json")
	Mods.home = home
	_empty(folder)

	# what is said of what is turned away names the file and what is wrong with it
	var words := folder.path_join("tester.words")
	DirAccess.make_dir_recursive_absolute(words.path_join("settings"))
	DirAccess.make_dir_recursive_absolute(words.path_join("rigs"))
	_write(words.path_join("mod.json"), JSON.stringify({ "format": 1, "id": "tester.words", "name": "Words", "author": "Tester" }))
	_write(words.path_join("run_me.gd"), "extends Node")
	_write(words.path_join("settings/route_scale.json"), JSON.stringify({ "water": "wet" }))
	_write(words.path_join("settings/soil_tuning.json"), "{ broken")
	_write(words.path_join("rigs/huge.json"), " ".repeat(RigFile.BYTES_MOST + 10))
	var said := {}
	for row in Mods.read(PackedStringArray([folder]), _catalog).refused:
		said[row["what"].get_file()] = row["why"]
	_check(said.get("run_me.gd", "").contains("ever run") and said.get("route_scale.json", "").contains("\"water\"") and said.get("soil_tuning.json", "").contains("JSON")
			and said.get("huge.json", "").contains("over the 2048 KB a file"), "a program in a mod is listed as left alone, and a bad settings or rig file is turned away saying what is wrong: %s" % said)
	_empty(folder)


# The mod manager (Muse's modding plan, phase A): load order with the higher mod winning, older formats read
# as this one, an outdated flag only from what really failed, turning all off after a big update, zips to
# hand a mod on, and rig codes.
func _mod_manager(buggy: RigModel) -> void:
	print("the mod manager")
	var folder := "user://build_check_manager"
	_empty(folder)
	var home := Mods.home
	Mods.home = { "off_file": "user://build_check_manager_off.json", "order_file": "user://build_check_manager_order.json", "seen_file": "user://build_check_manager_seen.json", "build": "now123" }
	for kept in ["off_file", "order_file", "seen_file"]:
		DirAccess.remove_absolute(Mods.home[kept])
	var good: Dictionary = buggy.as_built().to_data(true)
	for mod: Array in [["ann.kit", "Ann's kit", 1, "old999"], ["bob.kit", "Bob's kit", 2, "now123"]]:
		var at := folder.path_join(mod[0])
		DirAccess.make_dir_recursive_absolute(at.path_join("rigs"))
		var head := { "format": mod[2], "id": mod[0], "name": mod[1], "author": mod[1].left(3) }
		if mod[2] == 1:
			head["game"] = mod[3]
		else:
			head["made_for"] = { "build": mod[3], "formats": Mods.formats() }
		_write(at.path_join("mod.json"), JSON.stringify(head))
		_write(at.path_join("rigs/same.json"), JSON.stringify(_put(good, "name", "Same name")))
		_write(at.path_join("obstacles.json"), JSON.stringify({ "kinds": [{ "name": "Hump", "shape": [0, 1, 0], "tall": 1.0 + mod[2] }] }))
	var mods := Mods.read(PackedStringArray([folder]), _catalog)
	var ann := mods.mod("ann.kit")
	var bob := mods.mod("bob.kit")
	_check(mods.found.size() == 2 and mods.refused.is_empty() and ann["from_format"] == 1 and ann["game"] == "old999" and bob["from_format"] == 2 and bob["game"] == "now123"
			and Mods.migrate({ "format": 1, "game": "x" })["made_for"]["build"] == "x" and not Mods.migrate({ "format": 1, "game": "x" }).has("game") and Mods.migrate({ "format": 7 })["format"] == 7,
			"a mod written in the older format (1) is read as this one, keeping the build it was made with")
	_check(mods.listed.map(func(one: Dictionary) -> String: return one["id"]) == ["ann.kit", "bob.kit"] and ann["rigs"].size() == 1 and bob["rigs"].is_empty()
			and bob["obstacles"].is_empty() and bob["covered"].size() == 2 and mods.rigs().size() == 1 and mods.obstacles()[0]["kind"]["tall"] == 2.0,
			"with no load order yet they go by name, and the higher one wins a rig and an obstacle of the same name; the lower is told it is covered: %s" % [bob["covered"]])
	var order := Mods.move("bob.kit", -1, PackedStringArray(["ann.kit", "bob.kit"]))
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	_check(order == PackedStringArray(["bob.kit", "ann.kit"]) and Mods.order_ids() == order and mods.listed[0]["id"] == "bob.kit" and mods.mod("bob.kit")["rigs"].size() == 1
			and mods.mod("ann.kit")["rigs"].is_empty() and mods.obstacles()[0]["kind"]["tall"] == 3.0 and Mods.move("bob.kit", -1, order) == order,
			"moved up, the other one's rig and obstacle win; at the top it moves no higher")
	_check(Mods.status(mods.mod("bob.kit")) == "" and Mods.status(mods.mod("ann.kit")) == "", "two mods that work are not flagged, however old")
	var foreign := _put(good, "name", "Rocket rig")
	foreign["parts"] = good["parts"].duplicate(true)
	foreign["parts"].append({ "part": "ann.rocket", "at": [0.0, 0.0], "flip": false })
	_write(folder.path_join("ann.kit/rigs/rocket.json"), JSON.stringify(foreign))
	_write(folder.path_join("ann.kit/rigs/broken.json"), "{ not json")
	_write(folder.path_join("bob.kit/rigs/broken.json"), JSON.stringify(_put(good, "nodes", "none")))
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	var ann_says := Mods.status(mods.mod("ann.kit"))
	var bob_says := Mods.status(mods.mod("bob.kit"))
	_check(ann_says.begins_with("Outdated: ") and ann_says.contains("Rocket rig") and ann_says.contains("broken.json") and bob_says.begins_with("Problems: ") and bob_says.contains("broken.json"),
			"one made for an older game whose files fail is flagged outdated, saying why; one made for this build is said to have problems: %s | %s" % [ann_says, bob_says])
	Mods.turn_all(PackedStringArray(["ann.kit", "bob.kit"]), false)
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	var all_off := mods.found.is_empty() and mods.off.size() == 2 and mods.listed.size() == 2
	Mods.turn_all(PackedStringArray(["ann.kit", "bob.kit"]), true)
	_check(all_off and Mods.read(PackedStringArray([folder]), _catalog).found.size() == 2, "all turned off at once, they are listed and nothing in them is used; and all back on")
	_check(not Mods.formats_changed(), "the first start ever is no update")
	Mods.keep_formats_seen()
	var same := not Mods.formats_changed()
	_write(Mods.home["seen_file"], JSON.stringify({ "formats": { "mod": 1, "rig": RigModel.FORMAT } }))
	_check(same and Mods.formats_changed(), "a start after an update that changed the mod format is told so, and one without is not")
	_write(folder.path_join("ann.kit/mod.json"), JSON.stringify({ "format": 3, "id": "ann.kit", "name": "Ann's kit from the future" }))
	mods = Mods.read(PackedStringArray([folder]), _catalog)
	var newer := mods.refused.filter(func(row: Dictionary) -> bool: return String(row["why"]).contains("newer game"))
	_check(mods.found.size() == 1 and newer.size() == 1 and String(newer[0]["why"]).contains("Ann's kit from the future"),
			"a mod made for a newer game is turned away by name, saying the game needs updating: %s" % [newer])
	_write(folder.path_join("ann.kit/mod.json"), JSON.stringify({ "format": 1, "id": "ann.kit", "name": "Ann's kit", "version": "1" }))

	# zips: a mod zipped to send, and a zip dropped in the mods folder taken in
	var zipped := Mods.zip_mod(Mods.read(PackedStringArray([folder]), _catalog).mod("bob.kit"), folder)
	var other := "user://build_check_manager_other"
	_empty(other)
	DirAccess.make_dir_recursive_absolute(other)
	DirAccess.copy_absolute(zipped.get("file", ""), other.path_join("bob.zip"))
	var taken := Mods.take_in_zips(other)
	var there := Mods.read(PackedStringArray([other]), _catalog)
	_check(zipped["ok"] and taken["taken"] == ["bob.kit"] and taken["refused"].is_empty() and there.found.size() == 1 and there.found[0]["rigs"].size() == 1
			and FileAccess.file_exists(other.path_join("bob.kit/obstacles.json")) and Mods.take_in_zips(other)["taken"].is_empty(),
			"a mod zipped and dropped in someone else's mods folder is unpacked and read there, and not again")
	var evil := ZIPPacker.new()
	evil.open(other.path_join("evil.zip"))
	for entry: Array in [["evil/mod.json", JSON.stringify({ "format": 2, "id": "eve.evil", "name": "Evil", "version": "2" })], ["evil/../../escape.json", "{}"],
			["evil/run.gd", "extends Node"], ["evil/rigs/ok.json", JSON.stringify(_put(good, "name", "From a zip"))]]:
		evil.start_file(entry[0])
		evil.write_file(String(entry[1]).to_utf8_buffer())
		evil.close_file()
	evil.close()
	_write(other.path_join("broken.zip"), "not a zip")
	taken = Mods.take_in_zips(other)
	_check(taken["taken"] == ["eve.evil"] and taken["refused"].size() == 1 and FileAccess.file_exists(other.path_join("eve.evil/rigs/ok.json")) and not FileAccess.file_exists(other.path_join("eve.evil/run.gd"))
			and not FileAccess.file_exists("user://escape.json") and not FileAccess.file_exists(other.path_join("escape.json")) and not FileAccess.file_exists(other.get_base_dir().path_join("escape.json")),
			"from a zip only data and pictures come out, nothing is written outside its folder, and a file that is no zip is turned away")
	_empty(other)

	# rig codes
	var code := RigCode.make(good)
	var back := RigCode.read("Here is my rig: \"%s\" have fun" % code.insert(30, "\n"), _catalog)
	var read_back := RigModel.new(_catalog)
	if back["ok"]:
		read_back.read(back["data"])
	_check(code.begins_with(RigCode.PREFIX) and back["ok"] and read_back.parts.size() == buggy.parts.size() and read_back.stations.size() == buggy.stations.size() and RigCheck.new(read_back).problems().is_empty(),
			"a rig made into a code (%d letters) and pasted back, words and a line break round it, is the rig" % code.length())
	var bad_codes := ["no code here", RigCode.PREFIX, code.left(int(code.length() / 2.0)), code.left(40) + "AAAA" + code.substr(44), RigCode.make(_put(good, "nodes", "none"))]
	var refused := bad_codes.filter(func(one: String) -> bool: return not RigCode.read(one, _catalog)["ok"])
	_check(refused.size() == bad_codes.size(), "a code that is not one, is cut short, has letters changed or holds a rig that does not pass is turned away in words, never a crash: %s" % [bad_codes.map(func(one: String) -> String: return RigCode.read(one, _catalog)["said"])])

	for kept in ["off_file", "order_file", "seen_file"]:
		DirAccess.remove_absolute(Mods.home[kept])
	Mods.home = home
	_empty(folder)


func _put(data: Dictionary, key: String, value: Variant) -> Dictionary:
	var out := data.duplicate(true)
	out[key] = value
	return out


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


# Take a test's folder away, with all that is in it.
func _empty(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub in DirAccess.get_directories_at(folder):
		_empty(folder.path_join(sub))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)


# Jim's report through Muse (2026-12-09 2:15 PM): on Muse's mid-engine buggy the power came out the wrong end
# of the engine. Its file had a transfer case loose in the frame ahead of the engine, and the shafts bent round
# to it. A loose case is the rig's choice of case, bolted behind the gearbox; a bend past either end is let go.
func _power_out_of_the_gearbox() -> void:
	print("the power comes out of the gearbox")
	var data: Dictionary = JsonFile.read("res://tests/muse4_buggy.json")   # Muse's buggy as it was that day
	var rig := RigModel.new(_catalog)
	rig.read(data)
	var loose := false
	for placed in rig.parts:
		loose = loose or placed["part"] == "tcase_crawl"
	var line := RigDriveline.new(rig)
	_check(not loose and rig.transfer_case == "tcase_crawl" and line.transfer.get("id") == "tcase_crawl" and line.transfer["at"].x < line.gearbox["at"].x,
			"a transfer case written loose in the frame is the rig's case, bolted behind the gearbox")
	var rear := 0 if rig.stations[0]["hub"].x < 0.0 else 1
	var path: PackedVector2Array = line.shaft_to(rear)["path"]
	var forward := false
	for point in path:
		forward = forward or point.x > line.gearbox["at"].x
	_check(path.size() >= 2 and not forward, "the rear shaft runs back from the case to its axle, not forward round a bend left ahead of the engine (%s)" % path)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])


# What a rig file's contents make when read: a file holds every number as a float, a rig does not.
func _as_rig(data: Variant) -> Dictionary:
	var rig := RigModel.new(_catalog)
	rig.read(data)
	return rig.to_data()
