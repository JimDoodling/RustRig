extends SceneTree
## Test: trailers. Hitches on the towing rig, the ready-made trailers, the towed rig kept whole in the
## towing rig's file, and the pair on the proving ground: standing, towing, let off the hitch and put back on.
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
	nested["trailer"]["trailer"] = saved["trailer"].duplicate(true)
	var broken := saved.duplicate(true)
	broken["trailer"] = { "format": 1, "nodes": "none" }
	var kept := RigModel.new(_catalog)
	kept.read(broken)
	_check(not RigFile.faults(nested, _catalog).is_empty() and not RigFile.faults(broken, _catalog).is_empty() and kept.trailer.is_empty()
			and RigHitch.readable(nested["trailer"], _catalog).get("trailer") == null and not CarriedRig.alone(saved).has("trailer"),
			"a trailer tows no trailer itself, a file whose trailer is no rig is turned away, and a carried rig tows nothing")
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
