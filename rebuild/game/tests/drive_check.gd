extends SceneTree
## Test: the shipped buggy, on the shipped track, with the shipped soils.
## godot --headless --path rebuild/game -s tests/drive_check.gd      (exit code 0 = all passed)

var _failed := 0


func _init() -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	_check(soils.ids.size() == 5, "five soils load")
	_check(rig.stations.size() == 2 and rig.tubes.size() > 10, "the buggy loads")

	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	stream.load_all_around(track.start_x)
	sim.place_rig(rig.physics_spec(), track.start_x)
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
	var target := 25.0 / 3.6
	var stuck_for := 0.0
	var trouble := ""
	while sim.time() < 300.0 and trouble == "":
		bodies = sim.rig_bodies()
		var speed: float = sim.rig_readings()["speed"]
		if bodies[0] > 500.0:
			break
		if absf(rad_to_deg(bodies[2])) > 100.0:
			trouble = "rolled over in '%s' at %.0f m" % [track.section_name(bodies[0]), bodies[0]]
		stuck_for = stuck_for + 0.1 if absf(speed) < 0.15 else 0.0
		if stuck_for > 8.0:
			trouble = "stuck in '%s' at %.0f m" % [track.section_name(bodies[0]), bodies[0]]
		sim.set_drive(clampf((target - speed) * 0.6, 0.0, 0.7), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
		sim.step_fixed(12)
		stream.update(bodies[0])
	_check(trouble == "" and sim.rig_bodies()[0] > 500.0, "drives the whole track at 25 km/h" + ("" if trouble == "" else ": " + trouble))

	print("drive_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
