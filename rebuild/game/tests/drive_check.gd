extends SceneTree
## Test: the shipped buggy, on the shipped track, with the shipped soils.
## godot --headless --path rebuild/game -s tests/drive_check.gd      (exit code 0 = all passed)

var _failed := 0


func _init() -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	_check(soils.ids.size() == 5, "five soils load")
	_check(rig.stations.size() == 2 and rig.tubes.size() > 10, "the buggy loads")

	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	stream.load_all_around(track.start_x)
	sim.place_rig(RigPhysics.spec(rig), track.start_x)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)

	# standing still
	var bodies := sim.rig_bodies()
	var readings := sim.rig_readings()
	var carried := 0.0
	for station: Dictionary in readings["stations"]:
		carried += station["load"]
		_check(station["shock_length"] > 0.78 and station["shock_length"] < 0.90, "a coilover rides near the middle of its travel (%.3f m)" % station["shock_length"])
	_check(absf(rad_to_deg(bodies[2])) < 1.5, "the buggy sits level (%.2f deg)" % rad_to_deg(bodies[2]))
	_check(absf(carried / (readings["mass"] * 9.81) - 1.0) < 0.03, "the tyres carry the buggy's weight (%.0f N of %.0f N)" % [carried, readings["mass"] * 9.81])
	_check(absf(bodies[0] - track.start_x) < 0.05, "it stays put with the brake on (moved %.3f m)" % (bodies[0] - track.start_x))

	# the whole track at a steady 25 km/h, four wheel drive, high range
	var careful := rig.copy()
	var knocks := Blows.new(sim, [careful])
	var target := 25.0 / 3.6
	var stuck_for := 0.0
	var trouble := ""
	while sim.time() < 300.0 and trouble == "":
		bodies = sim.rig_bodies()
		var speed: float = sim.rig_readings()["speed"]
		if bodies[0] > 500.0:
			break
		if absf(rad_to_deg(bodies[2])) > 100.0:
			trouble = "rolled over in '%s' at %.0f m" % [track.place_name(bodies[0]), bodies[0]]
		stuck_for = stuck_for + 0.1 if absf(speed) < 0.15 else 0.0
		if stuck_for > 8.0:
			trouble = "stuck in '%s' at %.0f m" % [track.place_name(bodies[0]), bodies[0]]
		sim.set_drive(clampf((target - speed) * 0.6, 0.0, 0.7), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
		sim.step_fixed(12)
		knocks.take()
		stream.update(bodies[0])
	_check(trouble == "" and sim.rig_bodies()[0] > 500.0, "drives the whole track at 25 km/h" + ("" if trouble == "" else ": " + trouble))
	_check(knocks.bends == 0 and careful.straight.is_empty(), "and driven with that care its frame comes through straight (hardest knock %.0f kN, %d scrapes)" % [knocks.hardest / 1000.0, careful.scars.size()])

	# flat out off the red dirt into the bog: the mud may bog the buggy down, but nothing stops it dead
	var bog := track.section_start("Bog")
	for foot: float in [1.0, 0.85, 0.7]:
		var run := RigSim.new()
		run.set_soils(soils.physics_rows())
		GroundStream.new(run, track).load_all_around(bog + 20.0)
		run.place_rig(RigPhysics.spec(rig), bog - 12.0)
		run.set_selector(RigSim.SELECT_DRIVE)
		run.step_fixed(120)
		run.set_drive(foot, 0.0, false)
		var hardest := 0.0
		var where := 0.0
		for k in 20 * 12:
			var before: float = run.rig_readings()["speed"]
			run.step_fixed(6)
			var lost: float = (absf(before) - absf(run.rig_readings()["speed"])) / 0.05 / 9.81
			if lost > hardest:
				hardest = lost
				where = run.rig_bodies()[0]
		_check(hardest < 5.0, "into the bog at %d%% throttle: hardest stop %.1f g, %.0f m into it" % [roundi(foot * 100.0), hardest, where - bog])

	# flat out from the rock garden on: the frame gives somewhere, on the drive and on the player's copy alike
	var driven := rig.copy()
	var owned := rig.copy()
	var wild := RigSim.new()
	wild.set_soils(soils.physics_rows())
	var road := GroundStream.new(wild, track)
	road.load_all_around(190.0)
	wild.place_rig(RigPhysics.spec(driven), 190.0)
	var blows := Blows.new(wild, [driven, owned])
	wild.set_selector(RigSim.SELECT_DRIVE)
	wild.set_drive(1.0, 0.0, false)
	var whole := true
	for k in 12 * 120:
		wild.step_fixed(1)
		var at := wild.rig_bodies()
		road.update(at[0], 1, at[0])
		blows.take()
		whole = whole and is_finite(at[0]) and is_finite(at[1]) and absf(at[1] - track.height(at[0])) < 15.0
	_check(blows.bends >= 1 and driven.is_damaged() and driven.to_data() == owned.to_data() and driven.nodes != rig.nodes,
			"flat out over the rough the frame bends (%d times, hardest blow %.0f kN), and the player's own rig is bent the same" % [blows.bends, blows.hardest / 1000.0])
	_check(whole and RigCheck.new(driven).problems().is_empty(), "the bent rig stays in one piece on the ground, with everything still held on")
	var metal := RigBend.steel(rig)
	var sharpest := 0.0
	for key: String in driven.nodes:
		if driven.is_bend(key):
			sharpest = maxf(sharpest, RigBend.turn_at(driven, key))
	_check(sharpest > 0.0 and sharpest < metal["flat"] * 0.5 and RigHarm.words(driven).is_empty() and blows.tell() == "",
			"it is a slight bend: a tube bowed %.1f degrees, nothing kinked and nothing broken" % rad_to_deg(sharpest))
	var kept := RigModel.new(rig.catalog)
	kept.read(JSON.parse_string(JSON.stringify(driven.to_data())))
	_check(kept.to_data() == driven.to_data(), "the bent rig comes back from its file exactly as it went in")
	_check(_away(soils, track, driven) > 0.95 * _away(soils, track, rig), "and stood on its wheels again it drives away as it did when straight (%.0f m in six seconds)" % _went)
	_check(owned.put_right() and owned.to_data() == rig.to_data(), "and put right it is the rig that set off")

	# flat out off a ledge with an eight metre fall to rock: the frame crumples under the engine
	var drop := Track.load_file("res://tests/the_drop.json", soils)
	var fallen := rig.copy()
	var own := rig.copy()
	var fall := RigSim.new()
	fall.set_soils(soils.physics_rows())
	var below := GroundStream.new(fall, drop)
	below.load_all_around(drop.start_x)
	fall.place_rig(RigPhysics.spec(fallen), drop.start_x)
	var landing := Blows.new(fall, [fallen, own])
	fall.set_selector(RigSim.SELECT_DRIVE)
	fall.set_drive(1.0, 0.0, false)
	var told := ""
	var fastest := 0.0
	var broke_at := 0.0   # m/s when the driver was told
	for k in 14 * 120:
		landing.hold()
		fall.step_fixed(1)
		var at := fall.rig_bodies()
		below.update(at[0], 1, at[0])
		landing.take()
		var speed: float = fall.rig_readings()["speed"]
		fastest = maxf(fastest, speed)
		if told == "" and not landing.news.is_empty():
			told = landing.tell()
			broke_at = speed
	var kinks := 0
	for key: String in fallen.nodes:
		kinks += 1 if fallen.is_bend(key) and RigBend.is_kink(fallen, key, metal) else 0
	_check(landing.bends >= 1 and kinks >= 1 and fallen.to_data() == own.to_data(),
			"off the ledge at %.0f km/h the frame crumples where it lands (%d bends, %d kinks, hardest blow %.0f kN), and the player's own rig is crumpled the same" % [fastest * 3.6, landing.bends, kinks, landing.hardest / 1000.0])
	_check(told.begins_with("Engine") and not RigHarm.engine_runs(fallen) and not RigHarm.engine_runs(own), "which breaks it, and the driver is told: '%s'" % told)
	var rolling: float = fall.rig_readings()["speed"]
	_check(rolling < broke_at - 2.0, "foot still flat down, it only rolls on and slows (%.0f km/h when it broke, %.0f km/h ten seconds on)" % [broke_at * 3.6, rolling * 3.6])
	fall.set_drive(0.0, 1.0, false)
	for k in 6 * 120:
		landing.hold()
		fall.step_fixed(1)
	var stopped_at: float = fall.rig_bodies()[0]
	fall.set_drive(1.0, 0.0, false)
	for k in 5 * 120:
		landing.hold()
		fall.step_fixed(1)
	_check(absf(fall.rig_bodies()[0] - stopped_at) < 0.2 and fall.rig_readings()["engine_speed"] < 1.0,
			"braked to a stop, it will not drive again: %.2f m in five seconds with the foot flat down, the engine not turning" % (fall.rig_bodies()[0] - stopped_at))
	kept.read(JSON.parse_string(JSON.stringify(own.to_data())))
	_check(kept.to_data() == own.to_data() and not RigHarm.engine_runs(kept), "the crumpled rig comes back from its file crumpled and broken")
	_check(_away(soils, track, kept) < 0.2, "and set off again as it is, still goes nowhere (%.2f m)" % _went)
	_check(own.put_right() and own.to_data() == rig.to_data() and _away(soils, track, own) > 50.0, "until the workshop has put it right: then it is the rig that set off, and drives (%.0f m in six seconds)" % _went)

	print("drive_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


var _went := 0.0


# Stand a rig on the track's start pad and hold the throttle flat for six seconds, with what is broken on
# it held broken as it is on a drive. Returns how far it got.
func _away(soils: SoilTable, track: Track, rig: RigModel) -> float:
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	GroundStream.new(sim, track).load_all_around(track.start_x)
	sim.place_rig(RigPhysics.spec(rig), track.start_x)
	var blows := Blows.new(sim, [rig.copy()])
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	for k in 120 * 3:
		blows.hold()
		sim.step_fixed(1)
	var from: float = sim.rig_bodies()[0]
	sim.set_drive(1.0, 0.0, false)
	for k in 120 * 6:
		blows.hold()
		sim.step_fixed(1)
	_went = sim.rig_bodies()[0] - from
	return _went


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
