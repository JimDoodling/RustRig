extends SceneTree
## Test: trailers. Hitches on the towing rig, the ready-made trailers, the towed rig kept whole in the
## towing rig's file, and the pair on the proving ground: standing, towing, let off the hitch and put back on.
## Then two trailers in a row, the second on a hitch on the back of the first (Jim's 7:06 PM F2 report).
## godot --headless --path rebuild/game -s tests/tow_check.gd      (exit code 0 = all passed)

const TRAILERS := ["box_trailer", "offroad_camper", "tandem_flatdeck"]
const BALL_AT := Vector2(-2.2, 0.35)   # where the buggy's rear bar is put: on its tail tubes

var _failed := 0
var _soils: SoilTable
var _track: Track
var _catalog: PartsCatalog


func _init() -> void:
	_soils = SoilTable.load_file("res://data/soils.json")
	_soils.load_tuning("res://data/soil_tuning.json")
	_soils.stop_varying()
	_track = Track.load_file("res://data/tracks/proving_ground.json", _soils)
	_catalog = PartsCatalog.load_file("res://data/parts.json")
	var buggy := RigModel.load_file("res://data/rigs/long_travel_buggy.json", _catalog)

	print("the ready-made trailers")
	for id: String in TRAILERS:
		_a_trailer_as_built(id)
	print("hitches")
	var towing := _with_hitch(buggy, "rear_bar")
	var hitch := RigHitch.of(towing)
	_check(not hitch.is_empty() and hitch["at"].distance_to(BALL_AT + Vector2(-0.23, -0.06)) < 0.03 and hitch["tow_kg"] == 2500.0 and is_equal_approx(hitch["swing"], deg_to_rad(20.0)),
			"a rear bar is a tow ball: at %s on the rig, 2.5 tonnes, 20 degrees either way" % [hitch.get("at")])
	_check(RigHitch.of(buggy).is_empty(), "a rig with no hitch has none")
	var swivel := RigHitch.of(_with_hitch(buggy, "hitch_swivel"))
	var pintle := RigHitch.of(_with_hitch(buggy, "pintle_hook"))
	_check(swivel["swing"] > hitch["swing"] * 2.0 and pintle["tow_kg"] > swivel["tow_kg"] and pintle["strength"] > swivel["strength"] and swivel["strength"] > hitch["strength"],
			"a swivel hitch swings furthest, a pintle hook tows most and holds hardest")
	print("the towed rig in the towing rig's file")
	_in_the_file(towing)
	print("towing on the proving ground")
	_towing(towing)
	print("trailers in a row")
	_in_a_row(towing)
	print("vehicles towed on a towbar")
	_on_a_towbar(towing, "long_travel_buggy", "towbar")
	_on_a_towbar(towing, "crawler", "towbar_heavy")
	print("in the garage")
	_in_the_garage(towing)
	print("the jockey wheel")
	_jockey_swings_up()
	print("\n%s" % ("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


func _trailer(id: String) -> RigModel:
	return RigModel.load_file("res://data/rigs/trailers/%s.json" % id, _catalog)


func _with_hitch(rig: RigModel, part: String) -> RigModel:
	var out := rig.copy()
	out.add_part(part, BALL_AT, false)
	return out


func _towing_this(rig: RigModel, trailer_id: String) -> RigModel:
	var out := rig.copy()
	out.trailer = RigHitch.readable(_trailer(trailer_id).to_data(true), _catalog)
	return out


func _a_trailer_as_built(id: String) -> void:
	var trailer := _trailer(id)
	if trailer == null:
		_check(false, "%s reads" % id)
		return
	var check := RigCheck.new(trailer)
	var loose := 0
	for why in check.parts + check.stations:
		loose += 1 if why != "" else 0
	var lengths := PackedStringArray()
	var fits := true
	for i in trailer.stations.size():
		var length := trailer.shock_length(i)
		var coilover := trailer.coilover_of(i)
		lengths.append("%.2f" % length)
		fits = fits and length > coilover["compressed"] + 0.1 and length < coilover["extended"] - 0.05
	var kg := RigHitch.weight(trailer)
	var hung := RigHitch.coupling(trailer)
	_check(loose == 0 and fits and RigFile.faults(trailer.to_data(), _catalog).is_empty() and RigDriveline.new(trailer).engine.is_empty() and kg > 300.0 and kg < 2500.0
			and hung.x > 1.0 and RigHitch.carries(trailer, "jockey"),
			"%s: all of it held, coilovers at %s m with room both ways, %d kg, hung by its coupling at %s, on a jockey wheel" % [trailer.name, ", ".join(lengths), roundi(kg), hung])


func _in_the_file(towing: RigModel) -> void:
	var rig := _towing_this(towing, "offroad_camper")
	var saved := rig.to_data(true)
	var again := RigModel.new(_catalog)
	again.read(JSON.parse_string(JSON.stringify(saved)))
	var towed := RigHitch.towed(again)
	_check(saved.get("trailer") is Dictionary and towed != null and towed.name == "Off-road camper" and towed.parts.size() == _trailer("offroad_camper").parts.size()
			and RigFile.faults(JSON.parse_string(JSON.stringify(saved)), _catalog).is_empty(),
			"the towing rig's file holds the trailer whole, and it comes back as it went in")
	var nested := saved.duplicate(true)
	nested["trailer"]["trailer"] = saved["trailer"].duplicate(true)   # two in a row
	var too_many := saved.duplicate(true)
	var at: Dictionary = too_many
	for k in RigHitch.MOST_TOWED + 1:
		at["trailer"] = saved["trailer"].duplicate(true)
		at = at["trailer"]
	var broken := saved.duplicate(true)
	broken["trailer"] = { "format": 1, "nodes": "none" }
	var kept := RigModel.new(_catalog)
	kept.read(broken)
	var row := RigModel.new(_catalog)
	row.read(nested)
	_check(RigFile.faults(nested, _catalog).is_empty() and RigHitch.files(row).size() == 2 and not RigFile.faults(too_many, _catalog).is_empty()
			and not RigFile.faults(broken, _catalog).is_empty() and kept.trailer.is_empty() and not CarriedRig.alone(saved).has("trailer"),
			"a trailer may tow a trailer in its turn (as far as %d in a row, no more), a file whose trailer is no rig is turned away, and a carried rig tows nothing" % RigHitch.MOST_TOWED)
	var copied := rig.copy()
	_check(copied.trailer == rig.trailer and RigCheck.new(rig).held_copy().trailer == rig.trailer, "a copy of the rig, and the rig as it drives, tow the same trailer")


func _stand(towing: RigModel, trailer_id: String) -> Array:
	var rig := _towing_this(towing, trailer_id)
	var trailer := RigHitch.towed(rig)
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	GroundStream.new(sim, _track).load_all_around(_track.start_x)
	sim.place_rig(RigPhysics.spec(RigCheck.new(rig).held_copy()), _track.start_x)
	sim.set_trailer(RigHitch.trailer_spec(trailer), RigHitch.hitch_spec(RigHitch.of(rig), trailer))
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	return [sim, trailer]


func _towing(towing: RigModel) -> void:
	for id: String in TRAILERS:
		var stood := _stand(towing, id)
		var sim: RigSim = stood[0]
		var read := sim.trailer_readings()
		var weight: float = read["mass"] * 9.81
		var on_wheels := 0.0
		for station: Dictionary in read["stations"]:
			on_wheels += station["load"]
		var bodies := sim.trailer_bodies()
		_check(sim.has_trailer() and read["hitched"] and read["gap"] < 0.02 and read["down"] > 0.0 and read["down"] < 0.25 * weight
				and absf(on_wheels + read["down"] - weight) < 0.03 * weight and absf(bodies[2]) < 0.3,
				"%s stands on its wheels behind the buggy: %d kg, %d of it on the ball, pitched %.1f degrees" % [id, roundi(read["mass"]), roundi(read["down"] / 9.81), rad_to_deg(bodies[2])])
	var stood := _stand(towing, "box_trailer")
	var sim: RigSim = stood[0]
	var behind: float = sim.rig_bodies()[0] - sim.trailer_bodies()[0]
	var pulled := 0.0
	sim.set_drive(1.0, 0.0, false)
	for step in 120 * 5:
		sim.step_fixed(1)
		pulled = maxf(pulled, sim.trailer_readings()["pull"])
	var went: float = sim.trailer_bodies()[0] - (_track.start_x - behind)
	_check(went > 20.0 and absf(sim.rig_bodies()[0] - sim.trailer_bodies()[0] - behind) < 0.2 and pulled > 1000.0,
			"towed off flat out it follows the rig %.1f m in 5 s, the hitch pulling up to %.1f kN" % [went, pulled / 1000.0])
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	sim.unhitch()
	var left_at: float = sim.trailer_bodies()[0]
	sim.set_drive(0.5, 0.0, false)
	sim.step_fixed(120 * 3)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 2)
	var read := sim.trailer_readings()
	_check(not read["hitched"] and not read["torn"] and absf(sim.trailer_bodies()[0] - left_at) < 0.05 and read["gap"] > 2.0 and not sim.rehitch(0.3),
			"let off the hitch it stays where it was left (moved %.3f m) while the rig drives %.1f m off, and cannot be hitched from there" % [sim.trailer_bodies()[0] - left_at, read["gap"]])
	sim.place_rig(RigPhysics.spec(RigCheck.new(_towing_this(towing, "box_trailer")).held_copy()), sim.rig_bodies()[0])
	_check(sim.hitched() and sim.coupling_gap() < 0.02, "and a rig set down again (unstuck) has its trailer on its hitch behind it")
	var breaks := PackedFloat64Array()
	var hard := _stand(towing, "tandem_flatdeck")[0] as RigSim
	var trailer: RigModel = _stand(towing, "tandem_flatdeck")[1]
	var weak := RigHitch.hitch_spec(RigHitch.of(towing), trailer)
	weak["strength"] = 3000.0
	hard.set_trailer(RigHitch.trailer_spec(trailer), weak)
	hard.set_drive(1.0, 0.0, false)
	for step in 120 * 4:
		hard.step_fixed(1)
		breaks.append_array(hard.take_breaks())
	_check(breaks.size() == 3 and int(breaks[0]) == -1 and int(breaks[1]) == RigSim.BREAK_HITCH and not hard.hitched() and hard.trailer_readings()["torn"],
			"a hitch pulled past what it bears tears off, and the physics says so")


# The box trailer with a tow hitch on its tail, towing the flat-deck in its turn, behind the buggy.
func _in_a_row(towing: RigModel) -> void:
	var box := _trailer("box_trailer")
	var rear := Vector2(INF, 0.0)
	for key in box.nodes:
		rear = box.nodes[key] if box.nodes[key].x < rear.x else rear
	box.add_part("hitch_swivel", Vector2(rear.x - 0.1, rear.y), false)
	box.trailer = RigHitch.readable(_trailer("tandem_flatdeck").to_data(true), _catalog)
	var rig := towing.copy()
	rig.trailer = RigHitch.readable(box.to_data(true), _catalog)
	var row := RigHitch.train(rig)
	_check(row.size() == 2 and not RigHitch.of(row[0]["rig"]).is_empty() and (row[1]["rig"] as RigModel).name == "Tandem flat-deck"
			and RigHitch.train_long(rig) > rig.long() + box.long() + 3.0,
			"a hitch on the back of a trailer tows the next: the buggy pulls the box trailer and the flat-deck behind it (%.1f m end to end)" % RigHitch.train_long(rig))
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	GroundStream.new(sim, _track).load_all_around(_track.start_x)
	sim.place_rig(RigPhysics.spec(RigCheck.new(rig).held_copy()), _track.start_x)
	for k in row.size():
		var spec := RigHitch.trailer_spec(row[k]["rig"])
		var hung := RigHitch.hitch_spec(row[k]["hitch"], row[k]["rig"])
		if k == 0:
			sim.set_trailer(spec, hung)
		else:
			sim.add_trailer(spec, hung)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	var second := sim.trailer_readings(1)
	_check(sim.trailer_count() == 2 and sim.towing(1) and second["gap"] < 0.03 and second["down"] > 0.0 and absf(sim.trailer_bodies(1)[2]) < 0.3,
			"standing, the flat-deck is on the box trailer's hitch (%.3f m off) with %d kg on it" % [second["gap"], roundi(second["down"] / 9.81)])
	var x0: float = sim.trailer_bodies(1)[0]
	sim.set_drive(1.0, 0.0, false)
	sim.step_fixed(120 * 5)
	var went: float = sim.trailer_bodies(1)[0] - x0
	_check(went > 15.0 and sim.towing(1) and sim.trailer_readings(1)["gap"] < 0.05,
			"towed off flat out the last of the row follows %.1f m in 5 s" % went)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	sim.unhitch(1)
	var left_at: float = sim.trailer_bodies(1)[0]
	sim.set_drive(0.5, 0.0, false)
	sim.step_fixed(120 * 3)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 2)
	_check(sim.towing(0) and not sim.towing(1) and absf(sim.trailer_bodies(1)[0] - left_at) < 0.05 and sim.trailer_readings(1)["gap"] > 2.0,
			"the flat-deck let off stays where it was left while the rig drives off with the box trailer")
	var poses := RigHitch.train_poses(rig, -0.52)
	var box_pose := poses[0]
	var ball: Vector2 = Vector2(box_pose[0], box_pose[1]) + (row[1]["hitch"]["at"] as Vector2).rotated(box_pose[2])
	var deck: RigModel = row[1]["rig"]
	var hung_at := Vector2(poses[1][0], poses[1][1]) + RigHitch.coupling(deck).rotated(poses[1][2])
	_check(poses.size() == 2 and hung_at.distance_to(ball) < 0.001 and poses[1][0] < box_pose[0],
			"in the garage the flat-deck stands behind the box trailer, its coupling on the box trailer's ball")


# Jim's 10:37 PM report: a vehicle hung straight on the ball lifted it by 1348 kg. On a towbar pinned at both
# ends it stands on its own wheels (or tracks) and the ball bears next to nothing.
func _on_a_towbar(towing: RigModel, id: String, bar_id: String) -> void:
	var vehicle := RigModel.load_file("res://data/rigs/%s.json" % id, _catalog)
	_check(RigHitch.needs_towbar(vehicle), "%s, a vehicle with nothing to couple it by, wants a towbar" % vehicle.name)
	var nose := Vector2(-INF, 0.0)
	for key in vehicle.nodes:
		nose = vehicle.nodes[key] if vehicle.nodes[key].x > nose.x else nose
	vehicle.add_part(bar_id, nose + Vector2(0.03, 0.0), false)
	var bar := RigHitch.towbar(vehicle)
	_check(not bar.is_empty() and not RigHitch.needs_towbar(vehicle) and RigHitch.on_ball(vehicle) < 30.0,
			"pinned to its nose, the %s couples it: %.0f kg on the ball" % [_catalog.part(bar_id)["name"].to_lower(), RigHitch.on_ball(vehicle)])
	var rig := towing.copy()
	rig.trailer = RigHitch.readable(vehicle.to_data(true), _catalog)
	var row := RigHitch.train(rig)
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	var stream := GroundStream.new(sim, _track)
	stream.load_all_around(_track.start_x)
	sim.place_rig(RigPhysics.spec(RigCheck.new(rig).held_copy()), _track.start_x)
	sim.set_trailer(RigHitch.trailer_spec(row[0]["rig"]), RigHitch.hitch_spec(row[0]["hitch"], row[0]["rig"]))
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	var read := sim.trailer_readings()
	var weight: float = read["mass"] * 9.81
	_check(read["hitched"] and read["gap"] < 0.02 and absf(read["down"]) < 0.03 * weight,
			"standing, %s is on its own %s: the ball bears %.0f kg of its %d kg (straight on the ball it was lifted by 1348 kg)" % [vehicle.name, "tracks" if id == "crawler" else "wheels", read["down"] / 9.81, roundi(read["mass"])])
	var x0: float = sim.trailer_bodies()[0]
	sim.set_drive(0.6, 0.0, false)
	for step in 5:
		sim.step_fixed(120)
		stream.load_all_around(sim.rig_bodies()[0])
	var went: float = sim.trailer_bodies()[0] - x0
	_check(went > 8.0 and sim.hitched() and absf(sim.rig_bodies()[2]) < 0.3, "towed off, it follows %.1f m in 5 s, the bar holding" % went)
	var pose := RigHitch.pose(row[0]["hitch"], row[0]["rig"], RigHitch.floor_of(rig))
	var pin: Vector2 = Vector2(pose[0], pose[1]) + bar["pin"]
	var lowest := INF
	for i in vehicle.stations.size():
		lowest = minf(lowest, pose[3 + i * 10 + 4] - vehicle.tyre_of(i)["radius"])
	_check(absf(pin.distance_to(row[0]["hitch"]["at"]) - bar["long"]) < 0.001 and pin.x < row[0]["hitch"]["at"].x and pose[2] == 0.0,
			"in the garage it stands level, the bar's length behind the ball")


func _in_the_garage(towing: RigModel) -> void:
	var rig := _towing_this(towing, "tandem_flatdeck")
	var trailer := RigHitch.towed(rig)
	var hitch := RigHitch.of(rig)
	var floor := -0.52
	var pose := RigHitch.pose(hitch, trailer, floor)
	var hung := RigHitch.coupling(trailer)
	var at := Vector2(pose[0], pose[1]) + hung.rotated(pose[2])
	var lowest := INF
	for i in trailer.stations.size():
		lowest = minf(lowest, pose[3 + i * 10 + 4] - trailer.tyre_of(i)["radius"])
	_check(at.distance_to(hitch["at"]) < 0.001 and absf(lowest - floor) < 0.01 and absf(pose[2]) <= hitch["swing"] + 0.001,
			"shown in the garage, its coupling is on the ball and its wheels on the floor (%.3f m off), pitched %.1f degrees" % [lowest - floor, rad_to_deg(pose[2])])


# Jim's 10:37 report: on the hitch the jockey wheel is swung up to lie along the drawbar, wheel back from the
# coupling; let off the hitch it is down to stand on.
func _jockey_swings_up() -> void:
	var view := RigView.new()
	view.setup(_trailer("box_trailer"), ViewSpace.new())
	var art: Node2D = null
	for jockey: Dictionary in view._jockeys:
		art = jockey["art"]
	if art == null:
		_check(false, "the box trailer's jockey wheel is drawn")
		view.free()
		return
	var down_at := art.position
	var down_turn := art.rotation
	view.stow_jockey(true)
	var up_turn := art.rotation - down_turn
	# the wheel (the picture's foot, +y on the canvas) now points back along the drawbar, away from the coupling
	var foot := Vector2(0.0, 1.0).rotated(art.rotation)
	view.stow_jockey(false)
	_check(is_equal_approx(absf(up_turn), PI / 2.0) and foot.x < -0.99 and art.position.distance_to(down_at) < 0.01 and is_equal_approx(art.rotation, down_turn),
			"hitched, the jockey wheel lies along the drawbar, wheel back (turned %.0f degrees); let off, it is down again" % rad_to_deg(up_turn))
	view.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
