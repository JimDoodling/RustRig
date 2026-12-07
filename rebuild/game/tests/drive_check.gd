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
	_check(owned.put_right() and owned.to_data() == rig.to_data(), "and put right it is the rig that set off")

	print("drive_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
