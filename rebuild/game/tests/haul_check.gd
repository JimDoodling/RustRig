extends SceneTree
## Test: haulage. The rules (a settlement's board, pay, what comes of a delivery), the driver's book, a load
## put on the buggy and how it fares, what a drive costs (fuel, a barge, the workshop), and then the game
## itself: a job taken off the board at Alice Springs, driven with, handed over, and the bills paid.
## godot --headless --path rebuild/game -s tests/haul_check.gd      (exit code 0 = all passed)

const SAVE := "user://haul_check_trip.json"
const BOOK := "user://haul_check_trip_haulage.json"   # where the game keeps the book beside that trip
const RIG_SAVE := "user://haul_check_rig.json"
const PANELS := "user://haul_check_panels.json"
const DUG := "user://haul_check_diggings.json"
const LAYERS := "user://haul_check_map_layers.json"
const OBSTACLES := "user://haul_check_obstacles.json"
const TICK := 1.0 / 120.0
const SCALE := 150.0   # game metres a real km is driven as, in the rules tried here

var _failed := 0
var _main: Node
var _frames := 0
var _rules: Haulage
var _catalog: PartsCatalog
var _job := {}
var _empty_kg := 0.0
var _handed_over_at := -1
var _drop := {}
var _stage := 0          # the last part, a drive that runs dry: which step it is at, and since which frame
var _stage_from := 0
var _money_was := 0
var _can_at := Vector2.ZERO
var _clock_was := 0.0


func _initialize() -> void:
	Seasons.left_out = true  # this check is not about the seasons: the same on any real day
	_catalog = PartsCatalog.load_file("res://data/parts.json")
	_rules = Haulage.load_file("res://data/haulage.json")
	_rules.stock(_catalog)
	_the_board()
	_the_reckoning()
	_the_book()
	_a_load_back()
	_a_load_on_the_buggy()
	_a_load_put_by_hand()
	_how_a_load_fares()
	_what_a_drive_costs()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LAYERS))
	MapLayers.save_path = LAYERS
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _others() -> Array:
	var others := []
	for n in 40:
		others.append({ "name": "Town %d" % n, "lon": 134.0 + 0.3 * n, "lat": -23.0, "km": 30.0 + 31.0 * n })
	return others


func _board_for(points: float, turn: int, fewer: int = 0) -> Array[Dictionary]:
	var here := { "name": "Alice Springs", "lon": 133.88, "lat": -23.7 }
	return _rules.board(here, _others().slice(0, int(_rules.standings[_rules.standing(points)]["reach"])), points, turn, "australia", fewer, SCALE, 40.0,
			func(_lon: float, lat: float) -> bool: return lat > -23.7)   # the land is to the north; south is sea


func _the_board() -> void:
	print("A settlement's board")
	var first := _board_for(0.0, 0)
	_check(first.size() == 3, "a driver nobody knows is offered three jobs (%d)" % first.size())
	var all_local := true
	var all_north := true
	var plain := true
	for job in first:
		all_local = all_local and job["local"] and job["to"]["town"] == "Alice Springs"
		all_north = all_north and job["to"]["lat"] > -23.7
		var game_km: float = job["km"] * SCALE / 1000.0
		all_local = all_local and game_km >= 2.0 - 1e-6 and game_km <= 6.0 + 1e-6
		plain = plain and int(_rules.cargo_of(job["cargo"])["from"]) == 0
	_check(all_local, "all of them local: two to six km of driving out of town")
	_check(all_north, "and none of them out to sea")
	_check(plain, "with the cargoes anyone is trusted with")
	_check(JSON.stringify(first) == JSON.stringify(_board_for(0.0, 0)), "the same board is offered while nothing changes")
	_check(JSON.stringify(first) != JSON.stringify(_board_for(0.0, 1)), "and another one after a job is done")
	_check(_board_for(0.0, 0, 1).size() == 2, "word of a load given up takes a job off the board")
	_check(_rules.standing(-2.0) == 0 and _rules.standing(1.9) == 0 and _rules.standing(2.0) == 1 and _rules.standing(6.0) == 2 and _rules.standing(40.0) == 3,
			"two good deliveries make a driver known, six trusted, twelve the one they call")
	var known := _board_for(2.0, 0)
	var to_towns := 0
	for job in known:
		to_towns += int(not job["local"])
	_check(known.size() == 4 and to_towns == 2, "a known driver is offered four jobs, two of them to other towns (%d, %d)" % [known.size(), to_towns])
	var asked := 0
	var furthest := 0.0
	var trusted := _board_for(6.0, 3)
	for job in trusted:
		asked += int(job["asked_for"])
		furthest = maxf(furthest, job["km"])
	_check(trusted.size() == 5 and asked == 1 and trusted[4]["asked_for"], "a trusted one five, the last kept for them and not on the board")
	var kind := _rules.cargo_of(trusted[4]["cargo"])
	_check(trusted[4]["pay"] > _rules.base_pay(kind, trusted[4]["count"], trusted[4]["km"]), "which pays more than the same load off the board")
	_check(furthest > known.map(func(job: Dictionary) -> float: return job["km"]).max(), "and their loads go further afield (%d km)" % roundi(furthest))
	var diesel := _rules.cargo_of("diesel")
	_check(_rules.base_pay(diesel, 2, 100.0) > _rules.base_pay(diesel, 2, 50.0) and _rules.base_pay(diesel, 4, 100.0) > _rules.base_pay(diesel, 2, 100.0),
			"further pays more, and so does heavier ($%d, $%d, $%d)" % [_rules.base_pay(diesel, 2, 50.0), _rules.base_pay(diesel, 2, 100.0), _rules.base_pay(diesel, 4, 100.0)])
	_check(_rules.base_pay(_rules.cargo_of("clinic"), 2, 100.0) > _rules.base_pay(_rules.cargo_of("mail"), 2, 100.0), "and fragile freight more than plain for less weight")
	_check(_rules.hours_allowed(40.0, SCALE, 40.0) > 2.0 * _rules.hours_allowed(20.0, SCALE, 40.0) * 0.8 and absf(_rules.hours_allowed(20.0, SCALE, 40.0) - 7.8) < 0.01,
			"the time given is the drive at an easy pace (%.1f h for 3 km of driving)" % _rules.hours_allowed(20.0, SCALE, 40.0))
	var clinic := _rules.cargo_of("clinic")
	_check(absf(_rules.standard_for(clinic, 20.0, SCALE) - 0.882) < 0.001 and _rules.standard_for(clinic, 2000.0, SCALE) == 0.5 and _rules.standard_for(diesel, 2000.0, SCALE) == 0.5,
			"a long road asks a little less of a fragile load, never less than half")


func _a_job(cargo: String, count: int) -> Dictionary:
	var kind := _rules.cargo_of(cargo)
	return { "cargo": cargo, "count": count, "kg": float(kind["piece"]["mass"]) * count, "km": 60.0, "pay": 400, "asked_for": false, "local": false, "pack": "australia",
			"hours": 10.0, "standard": float(kind["standard"]), "from": { "name": "Alice Springs", "lon": 133.88, "lat": -23.7 },
			"to": { "name": "Hermannsburg", "lon": 132.78, "lat": -23.94, "town": "Hermannsburg", "whom": "the clinic at Hermannsburg" } }


func _the_reckoning() -> void:
	print("What a delivery comes to")
	var job := _a_job("clinic", 2)
	var good := _rules.settle(job, 0.95, 8.0)
	_check(good["pay"] == 400 + 100 + 40 and good["on_time"] and good["to_standard"] and good["points"] == 1.0, "whole and on time: the carriage, the bonus for it and the bonus for time ($%d)" % good["pay"])
	var late := _rules.settle(job, 0.95, 14.0)
	_check(late["pay"] == 400 + 100 - 48 and not late["on_time"] and late["points"] < 0.0, "four hours late: no time bonus, 3%% an hour off, and the town thinks the less of it ($%d)" % late["pay"])
	var knocked := _rules.settle(job, 0.45, 8.0)
	_check(knocked["pay"] == 200 + 40 and not knocked["to_standard"] and knocked["points"] < 0.0, "half as whole as asked: half the carriage ($%d)" % knocked["pay"])
	var wrecked := _rules.settle(job, 0.0, 400.0)
	_check(wrecked["pay"] == 100, "a wreck a fortnight late still pays a quarter: failing is not a wall ($%d)" % wrecked["pay"])
	var plain := _rules.settle(_a_job("diesel", 2), 0.6, 8.0)
	_check(plain["pay"] == 440 and plain["to_standard"], "plain freight a bit knocked about is still to standard ($%d)" % plain["pay"])
	_check(Haulage.hours_words(0.5) == "30 minutes" and Haulage.hours_words(1.2) == "1 hour" and Haulage.hours_words(7.6) == "8 hours" and Haulage.hours_words(-50.0) == "2 days", "times are said plainly")
	_check(_rules.words(_a_job("diesel", 1)) == "A drum of diesel" and _rules.words(_a_job("diesel", 3)) == "3 drums of diesel", "and so are loads")


func _the_book() -> void:
	print("The driver's book")
	var book := HaulageBook.new()
	book.take(_a_job("clinic", 2), 100.0)
	_check(book.has_job() and book.hours_left(104.0) == 6.0 and book.hours_left(112.0) == -2.0, "a job taken is in hand, with its hours running")
	book.job["condition"] = 0.97
	var done := book.deliver(_rules, 105.0)
	_check(not book.has_job() and book.money == 540 and book.delivered == 1 and book.turn == 1, "delivered, it is paid and the job is out of the book")
	_check(book.points_at("australia", "Alice Springs") == 1.0 and book.points_at("australia", "Hermannsburg") == 1.0 and book.points_at("north_america", "Hermannsburg") == 0.0,
			"both ends know the driver the better for it, on that continent")
	_check(not done.has("standing") and book.last.size() >= 3 and book.last[0].contains("Hermannsburg"), "and the reckoning is kept to be read")
	book.take(_a_job("mail", 1), 110.0)
	book.job["condition"] = 1.0
	done = book.deliver(_rules, 111.0)
	_check(done.get("standing", "") == "Known" and done.get("town", "") == "Hermannsburg", "a second good delivery, and Hermannsburg knows the driver")
	book.take(_a_job("mail", 1), 120.0)
	book.give_up(_rules)
	_check(not book.has_job() and book.money == 540 + 440 and book.heard == 1 and book.points_at("australia", "Hermannsburg") == 0.5 and book.turn == 3,
			"a load given up pays nothing, costs standing at both ends and is talked of")
	book.take(_a_job("mail", 1), 130.0)
	book.job["condition"] = 0.2
	book.deliver(_rules, 131.0)
	_check(book.heard == 1, "a poor delivery does not end the talk")
	book.take(_a_job("mail", 1), 140.0)
	book.deliver(_rules, 141.0)
	_check(book.heard == 0, "a good one does")
	var local := _a_job("mail", 1)
	local["to"]["town"] = "Alice Springs"
	var before := book.points_at("australia", "Alice Springs")
	book.take(local, 150.0)
	book.deliver(_rules, 151.0)
	_check(book.points_at("australia", "Alice Springs") == before + 1.0, "a local job counts once with its town")
	var out := _a_job("mail", 1)
	out["local"] = true
	out["to"] = { "name": "the homestead 21 km N of Alice Springs", "lon": 133.88, "lat": -23.51, "town": "Alice Springs", "whom": "the homestead 21 km N of Alice Springs" }
	book.take(out, 152.0)
	book.deliver(_rules, 153.0)
	_check(book.drop.get("name", "") == out["to"]["name"] and book.drop["town"]["name"] == "Alice Springs" and book.drop["turn"] == book.turn - 1 and book.drop["pack"] == "australia",
			"a local load handed over leaves word of where, for a load to take back")
	var back: Array[Dictionary] = []
	for turn in 50:
		book.drop["turn"] = turn
		back = _rules.backload(book.drop, SCALE, 40.0)
		if not back.is_empty():
			break
	var kept := book.drop.duplicate(true)
	before = book.points_at("australia", "Alice Springs")
	book.take(back[0], 154.0)
	_check(book.drop.is_empty(), "any load taken, and there is no more word of it")
	book.deliver(_rules, 155.0)
	_check(book.points_at("australia", "Alice Springs") == before + 1.0 and book.drop.is_empty(), "a load brought back counts once with its town, and leaves nothing to take back in town")
	book.take(_a_job("mail", 1), 156.0)
	book.deliver(_rules, 157.0)
	_check(book.drop.is_empty(), "nor does a load carried from town to town")
	book.take(_a_job("core", 3), 160.0)
	book.drop = kept
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	_check(book.save(BOOK), "the book is saved")
	var again := HaulageBook.load_saved(BOOK)
	_check(again.money == book.money and again.turn == book.turn and again.job["cargo"] == "core" and int(again.job["count"]) == 3 and again.hours_left(165.0) == 5.0
			and again.points_at("australia", "Hermannsburg") == book.points_at("australia", "Hermannsburg") and again.last == book.last, "and read back as it was, job in hand and all")
	_check(again.drop.get("name", "") == kept["name"] and int(again.drop["turn"]) == int(kept["turn"]) and again.drop["town"]["name"] == "Alice Springs"
			and _rules.backload(again.drop, SCALE, 40.0).size() == 1, "the word of a load to take back with it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))


func _a_load_back() -> void:
	print("A load to take back")
	var town := { "name": "Alice Springs", "lon": 133.88, "lat": -23.7 }
	var loads := 0
	var fit := true
	var paid := true
	var cargoes := {}
	for turn in 200:
		var drop := { "name": "the homestead 21 km N of Alice Springs", "lon": 133.88, "lat": -23.51, "pack": "australia", "turn": turn, "town": town }
		var back := _rules.backload(drop, SCALE, 40.0)
		if back.is_empty():
			continue
		loads += 1
		var job := back[0]
		var kind := _rules.cargo_of(job["cargo"])
		cargoes[job["cargo"]] = true
		fit = (fit and float(kind.get("back", 0)) > 0.0 and job["to"]["town"] == "Alice Springs" and job["to"]["whom"].ends_with("at Alice Springs") and job["back"] and not job["local"]
				and job["from"]["town"] == "Alice Springs" and absf(job["km"] - 21.1) < 0.3 and job["hours"] > 0.0)
		paid = paid and job["pay"] == roundi(_rules.base_pay(kind, job["count"], job["km"]) * 0.7 / Haulage.ROUND_TO) * Haulage.ROUND_TO
		var again := _rules.backload(drop, SCALE, 40.0)
		fit = fit and again.size() == 1 and again[0] == job
	_check(loads > 120 and loads < 160, "seven times in ten there is a load to take back from where a local one was handed over (%d of 200)" % loads)
	_check(fit, "it is bound for the town the first load came from, and the same place and day always have the same one")
	_check(paid, "it pays seven tenths of the usual: the rig is going that way anyway")
	_check(cargoes.has("empties") and cargoes.has("wool") and not cargoes.has("core"), "a homestead sends back empty drums, mail, wool, a seized pump: not drill core (%s)" % ", ".join(cargoes.keys()))
	cargoes.clear()
	for turn in 200:
		for job in _rules.backload({ "name": "the drill site 3.2 km W of Alice Springs", "lon": 133.85, "lat": -23.7, "pack": "australia", "turn": turn, "town": town }, SCALE, 40.0):
			cargoes[job["cargo"]] = true
	_check(cargoes.has("core") and not cargoes.has("wool") and not cargoes.has("pump_back"), "and a drill site sends back core samples, not wool (%s)" % ", ".join(cargoes.keys()))
	var on_board := true
	for points: float in [0.0, 2.0, 6.0, 12.0]:
		for turn in 30:
			for job in _board_for(points, turn):
				on_board = on_board and not job["cargo"] in ["empties", "mail_out", "wool", "pump_back"]
	_check(on_board, "loads that only ever come back are never on a town's board")


func _a_load_on_the_buggy() -> void:
	print("A load on the buggy")
	var buggy := RigModel.load_file("res://data/rigs/long_travel_buggy.json", _catalog)
	var empty := RigWeights.new(buggy, RigDriveline.new(buggy))
	var loaded := buggy.copy()
	var job := _a_job("diesel", 3)
	Loading.put_on(loaded, _rules.pieces(job))
	var weighed := RigWeights.new(loaded, RigDriveline.new(loaded))
	_check(loaded.parts.size() == buggy.parts.size() + 3 and absf(weighed.mass - empty.mass - 555.0) < 0.01 and weighed.freight == 555.0, "three drums of diesel are 555 kg more on the rig")
	var seat := loaded.seat()
	var boxes: Array[Rect2] = []
	var rests := true
	var clear := true
	for piece in loaded.fitted():
		if not piece["def"].get("freight", false):
			continue
		var box := RigModel.rect_of(piece)
		clear = clear and box.end.x <= seat.x - Loading.CLEAR_OF_SEAT + 1e-6
		for other in boxes:
			clear = clear and not box.grow(-0.001).intersects(other)
		boxes.append(box)
		var under := false   # something of the rig, or a piece loaded before it, is right under it
		for other in loaded.fitted():
			if other != piece:
				var its := RigModel.rect_of(other)
				under = under or (absf(its.end.y - box.position.y) < 0.002 and its.end.x > box.position.x and its.position.x < box.end.x)
		for i in loaded.tubes.size():
			var ends := loaded.tube_ends(i)
			for step in 101:
				var point := ends[0].lerp(ends[1], step / 100.0)
				under = under or (absf(point.y + loaded.tube_radius() - box.position.y) < 0.03 and point.x >= box.position.x - 0.05 and point.x <= box.end.x + 0.05)
		rests = rests and under
	_check(boxes.size() == 3 and clear, "each behind the seat and none through another")
	_check(rests, "and each resting on the frame, a part or a drum under it")
	var carried := Loading.carried(loaded)
	_check(carried["kg"] == 555.0 and carried["at"].x < seat.x and carried["at"].y > 0.9, "the load's weight is centred behind the seat, up on the deck (%.2f, %.2f)" % [carried["at"].x, carried["at"].y])
	_check(RigCheck.new(loaded).held_copy().parts.size() == loaded.parts.size(), "everything loaded is held on")
	var spec := RigPhysics.spec(loaded)
	var bare := RigPhysics.spec(buggy)
	var same_springs := true
	for n in spec["stations"].size():
		for key: String in ["spring_rate", "tender_rate", "free_length"]:
			same_springs = same_springs and absf(spec["stations"][n]["coilover"][key] - bare["stations"][n]["coilover"][key]) < 1e-6
	_check(same_springs and spec["masses"].size() == bare["masses"].size() + 3, "the springs are the ones the rig left the garage with: the load is weight on them")
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var heights := PackedFloat64Array()
	var pitches := PackedFloat64Array()
	for rig: RigModel in [buggy, loaded]:
		var sim := RigSim.new()
		sim.set_soils(soils.physics_rows())
		var stream := GroundStream.new(sim, track)
		stream.load_all_around(track.start_x)
		sim.place_rig(RigPhysics.spec(rig), track.start_x)
		sim.set_selector(RigSim.SELECT_NEUTRAL)
		sim.set_drive(0.0, 1.0, true)
		sim.step_fixed(120 * 4)
		heights.append(sim.rig_bodies()[1] - sim.ground_height(sim.rig_bodies()[0]))
		pitches.append(rad_to_deg(sim.rig_bodies()[2]))
		if rig == loaded:
			_check(absf(sim.rig_readings()["mass"] - weighed.mass) < 1.0, "the physics weighs the rig with its load (%.0f kg)" % sim.rig_readings()["mass"])
	_check(heights[1] < heights[0] - 0.03 and pitches[1] > pitches[0] + 1.0, "and it squats under it, tail down (%.0f mm lower, nose %.1f degrees up)" % [(heights[0] - heights[1]) * 1000.0, pitches[1] - pitches[0]])
	_check(Loading.take_off(loaded) and loaded.parts.size() == buggy.parts.size() and Loading.carried(loaded)["kg"] == 0.0 and not Loading.take_off(loaded), "unloaded, the rig is as it was")
	var crates := buggy.copy()
	Loading.put_on(crates, _rules.pieces(_a_job("mail", 3)))
	_check(not RigHarm._carries_tools(crates) and RigHarm._spare(crates, "parts") < 0, "a crate of freight is nobody's crate of spares")
	_check(not ("freight_mail" in _catalog.placeable()) and "crate" in _catalog.placeable(), "and freight is not on the garage's shelf")


func _a_load_put_by_hand() -> void:
	print("A load put where the driver wants it")
	var buggy := RigModel.load_file("res://data/rigs/long_travel_buggy.json", _catalog)
	var job := _a_job("mail", 2)
	var pieces := _rules.pieces(job)
	var by_loaders := buggy.copy()
	Loading.put_on(by_loaders, pieces)
	var theirs := Loading.places(by_loaders)
	_check(theirs.size() == 2 and theirs[0].size() == 3 and theirs[1].size() == 3 and Loading.pieces_on(by_loaders) == pieces, "the loaders' places for two crates can be read off the rig")
	var by_hand := buggy.copy()
	Loading.put_on(by_hand, pieces, [[theirs[0][0] + 0.05, theirs[0][1], true], []])
	var mine := Loading.places(by_hand)
	_check(absf(mine[0][0] - theirs[0][0] - 0.05) < 1e-6 and mine[0][1] == theirs[0][1] and mine[0][2] == true and mine[1].size() == 3 and mine[1][2] == false,
			"a piece rides where the driver put it, turned round as they turned it; one they left alone goes where the loaders would put it")
	var held := RigCheck.new(by_hand).parts
	_check(Loading.places(by_hand, held)[0].size() == 3, "moved a hand's width it is still held on")
	by_hand.parts[by_hand.parts.size() - 1]["at"] = Vector2(0.0, 9.0)
	_check(Loading.places(by_hand, RigCheck.new(by_hand).parts)[1].is_empty(), "a piece left in the air is held by nothing: it has no place of its own")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RIG_SAVE))
	by_hand.save_file(RIG_SAVE)
	var read_back := RigModel.load_file(RIG_SAVE, _catalog)
	_check(Loading.pieces_on(read_back).is_empty() and read_back.parts.size() == buggy.parts.size(), "a load is no part of the rig: the rig's file is saved without it")
	_check(Loading.pieces_on(by_hand.copy()) == pieces, "but a copy of the rig for a drive, or for undoing a change, keeps it on")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RIG_SAVE))
	job["places"] = [[0.4, 1.1, true], []]
	_check(_rules.freight(job)["places"] == job["places"] and _rules.freight(_a_job("mail", 2))["places"].is_empty(), "a job remembers where its load was put, for the drive")


func _how_a_load_fares() -> void:
	print("How a load fares")
	var clinic := _rules.cargo_of("clinic")
	var diesel := _rules.cargo_of("diesel")
	var fragile := LoadCare.new()
	var plain := LoadCare.new()
	fragile.setup(Vector2(-1.4, 1.2), clinic["takes_g"], clinic["loss"], _rules.care["spill"], 1.0)
	plain.setup(Vector2(-1.4, 1.2), diesel["takes_g"], diesel["loss"], _rules.care["spill"], 1.0)
	var bodies := PackedFloat64Array([100.0, 2.0, 0.0])
	var along := 0.0
	for n in 720:   # standing, then pulling away gently to 10 m/s, then rolling steadily along
		along = clampf((n - 120) * 2.5 * TICK, 0.0, 10.0)
		bodies[0] += along * TICK
		fragile.feel(bodies, TICK)
		plain.feel(bodies, TICK)
	_check(absf(fragile.felt - 1.0) < 0.01 and fragile.condition == 1.0 and fragile.worst < 1.05, "standing, pulling away or rolling steadily, a load feels the 1 g that holds it up (%.2f g at the most)" % fragile.worst)
	var speed := 0.0
	for n in 60:   # dropped half a metre and more, and stopped in 4 cm: some 15 g
		speed = speed - 9.81 * TICK if n < 40 else maxf(0.0, speed + 150.0 * TICK) if speed < 0.0 else 0.0
		bodies[0] += 10.0 * TICK
		bodies[1] += speed * TICK
		fragile.feel(bodies, TICK)
		plain.feel(bodies, TICK)
	_check(fragile.worst > 8.0 and fragile.condition < 0.99 and plain.condition < 1.0 and 1.0 - fragile.condition > 1.3 * (1.0 - plain.condition),
			"a hard landing harms both, the fragile one more (felt %.0f g: %.1f%% and %.1f%% lost)" % [fragile.worst, (1.0 - fragile.condition) * 100.0, (1.0 - plain.condition) * 100.0])
	var was := fragile.condition
	var up := bodies[1]
	for n in 240:   # a slow roll over a hump: under 2 g
		bodies[0] += 10.0 * TICK
		bodies[1] = up + 0.1 * (1.0 - cos(n / 240.0 * TAU))
		fragile.feel(bodies, TICK)
	_check(fragile.condition == was, "taken slowly, a hump does it no harm")
	bodies[0] += 5000.0   # carried off by a barge, say
	fragile.feel(bodies, TICK)
	for n in 20:
		fragile.feel(bodies, TICK)
	bodies[1] += 1.5   # or stood back up by hand
	fragile.forget()
	for n in 20:
		fragile.feel(bodies, TICK)
	_check(fragile.condition == was, "nor does being set down somewhere else")
	var told := 0
	for n in 960:   # over onto its roof in two seconds, and further; back on its wheels; and over again
		var turned := smoothstep(0.0, 240.0, n) - smoothstep(360.0, 600.0, n) + smoothstep(720.0, 960.0, n)
		bodies[2] = 2.6 * turned
		told += int(fragile.feel(bodies, TICK))
		if n == 300:
			_check(told == 1 and absf(fragile.condition - (was - 0.3)) < 1e-6, "a rig that goes over spills near a third of the load (%d%% whole)" % roundi(fragile.condition * 100.0))
	_check(told == 2 and absf(fragile.condition - (was - 0.6)) < 1e-6, "once for each time it goes over")


func _what_a_drive_costs() -> void:
	print("What a drive costs")
	var petrol := FuelUse.new()
	var diesel := FuelUse.new()
	petrol.setup(_catalog.part("bbv8_74")["engine"], _rules.fuel)
	diesel.setup(_catalog.part("i6_d_42")["engine"], _rules.fuel)
	_check(petrol.kind == "petrol" and diesel.kind == "diesel", "an engine burns the fuel it was built for")
	var idling := { "engine_speed": 750.0 * TAU / 60.0, "engine_torque": 0.0, "speed": 0.0 }
	var working := { "engine_speed": 3000.0 * TAU / 60.0, "engine_torque": 300.0, "speed": 15.0 }
	var coasting := { "engine_speed": 3000.0 * TAU / 60.0, "engine_torque": -80.0, "speed": 15.0 }   # throttle shut: its own friction (78 N m) and more holds it back
	for n in 3600 * 2:
		petrol.burn(idling, 0.5)
	var at_idle := petrol.take()
	_check(at_idle[0] > 0.5 and at_idle[0] < 3.0 and at_idle[1] == 0.0, "idling, the big V8 burns about a litre an hour, going nowhere (%.1f)" % at_idle[0])
	for n in 3600 * 2:
		petrol.burn(working, 0.5)
		diesel.burn(working, 0.5)
	var at_work := petrol.take()
	var on_diesel := diesel.take()
	_check(at_work[0] > 25.0 and at_work[0] < 50.0 and absf(at_work[1] - 54000.0) < 1.0, "putting out 94 kW it burns some 37 litres an hour (%.0f), over 54 km" % at_work[0])
	_check(on_diesel[0] < 0.8 * at_work[0], "a diesel doing the same work burns less (%.0f)" % on_diesel[0])
	petrol.burn(coasting, 60.0)
	_check(petrol.take()[0] == 0.0, "and on a shut throttle it burns nothing")
	var buggy := RigModel.load_file("res://data/rigs/long_travel_buggy.json", _catalog)
	var tank := _rules.tank_of(buggy)
	_check(tank["holds"] == 60.0 and tank["cans"] == 0 and tank["has_tank"], "the buggy's tank is its 60 litre fuel cell")
	var bare := buggy.copy()
	for n in range(bare.parts.size() - 1, -1, -1):
		if bare.parts[n]["part"] == "fuel_cell_60":
			bare.parts.remove_at(n)
	bare.parts.append({ "part": "jerry_can", "at": Vector2(-0.8, -0.5), "flip": false, "upgrades": [], "paint": "", "wear": 0.0, "broken": false, "lashed": 0.0, "used": 0 })
	var no_tank := _rules.tank_of(bare)
	_check(no_tank["holds"] == 20.0 and not no_tank["has_tank"] and no_tank["cans"] == 1 and no_tank["can_litres"] == 20.0 and Haulage.tanks_on(bare)["can_at"] == Vector2(-0.8, -0.5),
			"a rig with no tank is not left standing: it runs from one small can, and its jerry cans are counted")
	var book := HaulageBook.new()
	book.money = 100
	_check(not book.dry() and book.fill_up(_rules, "Alice Springs") == 0, "a book that has not met a rig has no tank to run dry or fill")
	book.fit_tank(tank, _rules)
	_check(book.in_tank == 60.0 and book.tank_holds == 60.0 and book.room() == 0.0 and not book.dry() and book.range_km(_rules) == 240.0, "the first time, the tank is full: 240 km as rigs usually burn")
	book.burn(0.4, 2.0, "petrol")
	_check(book.fill_up(_rules, "Alice Springs") == 0 and absf(book.in_tank - 59.6) < 1e-9 and book.litres_per_100_km(_rules) == 0.0, "under a litre is not worth a stop, and 2 km is no record")
	book.burn(9.6, 48.0, "petrol")
	_check(book.litres_per_100_km(_rules) == 20.0 and absf(book.range_km(_rules) - 250.0) < 1e-6, "10 litres over 50 km is 20 to the 100 on the rig's record, and 50 litres is 250 km")
	_check(book.fill_up(_rules, "Alice Springs") == 26 and book.money == 74 and book.in_tank == 60.0 and book.last[book.last.size() - 1] == "Filled up at Alice Springs: 10 litres of petrol, $26",
			"filled up in a town, what goes into the tank is paid for")
	book.burn(50.0, 200.0, "diesel")
	_check(book.fill_up(_rules, "Ti Tree") == 140 and book.money == -66 and book.last.size() == 1 and book.last[0].contains("Ti Tree"), "a driver with too little goes into the red: failing is not a wall")
	book.burn(70.0, 300.0, "petrol")
	_check(book.dry() and book.in_tank == 0.0 and book.range_km(_rules) == 0.0, "a tank burned empty is dry")
	var brought := _rules.fuel_brought_out(85.0, book.litres_per_100_km(_rules), 60.0, "petrol")
	_check(brought["litres"] > 26.0 and brought["litres"] < 26.3 and brought["dollars"] == roundi(150.0 + 4.0 * 85.0 + brought["litres"] * 2.6) and absf(brought["hours"] - 2.2) < 1e-6,
			"fuel brought out 85 km: enough to get to town and some over (%.0f litres), the call-out, the km and the fuel ($%d), in %s" % [brought["litres"], brought["dollars"], Haulage.hours_words(brought["hours"])])
	_check(_rules.fuel_brought_out(5.0, 0.0, 60.0, "petrol")["litres"] == 20.0 and _rules.fuel_brought_out(5.0, 0.0, 60.0, "petrol")["dollars"] == 222 and _rules.fuel_brought_out(400.0, 30.0, 60.0, "petrol")["litres"] == 60.0,
			"never less than a can's worth, never more than the tank holds")
	book.bring_fuel(brought, "Ti Tree")
	_check(not book.dry() and book.in_tank == brought["litres"] and book.money == -66 - brought["dollars"] and book.last[book.last.size() - 1].begins_with("Fuel brought out from Ti Tree: 26 litres, $"),
			"brought out, it is in the tank and on the bill")
	var canned := HaulageBook.new()
	canned.fit_tank({ "holds": 60.0, "cans": 2, "can_litres": 20.0, "has_tank": true }, _rules)
	canned.burn(60.0, 240.0, "petrol")
	_check(canned.dry() and canned.in_cans == 40.0, "a rig with two jerry cans sets out with 40 litres in them")
	_check(canned.pour_can() == 20.0 and canned.in_tank == 20.0 and canned.in_cans == 20.0 and not canned.dry(), "a can poured in is 20 litres in the tank, and the engine has fuel again")
	canned.fit_tank({ "holds": 30.0, "cans": 2, "can_litres": 20.0, "has_tank": true }, _rules)
	_check(canned.pour_can() == 10.0 and canned.in_cans == 10.0 and canned.in_tank == 30.0 and canned.pour_can() == 0.0, "only what the tank has room for is poured: the rest stays in the can")
	canned.fit_tank({ "holds": 60.0, "cans": 2, "can_litres": 20.0, "has_tank": true }, _rules)
	_check(canned.in_tank == 30.0 and canned.room() == 60.0 and canned.fill_up(_rules, "Alice Springs") == 156 and canned.in_tank == 60.0 and canned.in_cans == 40.0, "a bigger tank fitted starts as full as the old one was; a town fills tank and cans")
	canned.fit_tank({ "holds": 20.0, "cans": 0, "can_litres": 20.0, "has_tank": false }, _rules)
	_check(canned.in_tank == 20.0 and canned.in_cans == 0.0, "and a smaller one holds no more than it can")
	var old := HaulageBook.new()   # a book from before rigs had tanks, with fuel still owed for
	old.fuel_owed = 30.0
	old.fit_tank(tank, _rules)
	_check(old.in_tank == 60.0 and old.money == -78 and old.fuel_owed == 0.0 and old.last[0].contains("burned before the rig had a tank: $78"), "an older book's unpaid fuel is settled, and its rig starts with a full tank")
	canned.fit_tank({ "holds": 60.0, "cans": 1, "can_litres": 20.0, "has_tank": true }, _rules)
	canned.burn(7.5, 30.0, "petrol")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	canned.save(BOOK)
	var read_back := HaulageBook.load_saved(BOOK)
	_check(read_back.in_tank == 12.5 and read_back.in_cans == 0.0, "what is in the tank is saved with the book")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BOOK))
	_check(_rules.barge_fare(0.3) == 36 and _rules.barge_fare(40.0) == 115, "a barge's fare is a river ferry's, and more by the water crossed ($%d a river, $%d for 40 km of sea)" % [_rules.barge_fare(0.3), _rules.barge_fare(40.0)])
	_check(_rules.workshop_bill(RigHarm.needs(buggy))[0] == 0, "a sound rig owes the workshop nothing")
	buggy.stations[0]["flats"] = 2
	buggy.stations[1]["blown"] = 1
	buggy.stations[1]["snapped"] = true
	buggy.keep_straight()
	var bill := _rules.workshop_bill(RigHarm.needs(buggy))
	_check(bill[0] == 450 + 2 * 45 + 190 + 160 and bill[1].contains("tyres $90") and bill[1].contains("straightening the frame $450"), "a bent one with two flats, a blown coilover and a snapped shaft owes $%d (%s)" % [bill[0], bill[1]])


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = SAVE   # the player's own trip, rig and book are left alone
		_main.garage.save_path = RIG_SAVE
		for path: String in [PANELS, DUG, OBSTACLES, SAVE, BOOK]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		_main.panels = PanelPlaces.load_saved(PANELS)
		_main.dug = DigSites.load_saved(DUG)
		Obstacles.shared().load_file(OBSTACLES)
		_main.rig.read(JsonFile.read(_main.STARTING_RIG))
		_main.book = HaulageBook.new()
		_main.book.fit_tank(_rules.tank_of(_main.rig), _rules)
		_main.planner._book = _main.book
		_main.change_pack("australia")
		_main.trip.route.clear()
		_main.trip.at_km = 0.0
		_main.rules.game_m_per_real_km = SCALE
		print("The game: a job off the board at Alice Springs")
		var planner: RoutePlanner = _main.planner
		var board: JobBoard = planner._board
		planner.show_trip()
		_check(board._card.text.contains("Click the map at a town") and planner._offers.is_empty(), "before a trip is begun the work panel says where to start")
		planner._add(131.0, -27.0)
		_check(board._card.text.contains("No board out here") and board._card.text.contains("The nearest board is at") and board._card.text.contains("of the rig"), "out in the desert it says where the nearest board is (%s)" % board._card.text.get_slice("\n", 0))
		planner._clear()
		planner._add(133.88, -23.70)
		_check(board._heading.text == "Work at Alice Springs" and planner._offers.size() == 3 and board._rows.get_child_count() == 3 and board._under.text.contains("Unknown"),
				"at Alice Springs its board comes up: three jobs for a driver nobody knows")
		_check(not board._take.visible and not board._give_up.visible, "with nothing to take until one is picked")
		planner._pick(1)
		_job = planner._offers[1].duplicate(true)
		_check(board._take.visible and board._card.text.contains(_job["to"]["name"]) and board._card.text.contains("km to drive") and board._card.text.contains("Pays $%d" % int(_job["pay"]))
				and board._card.text.contains("on a rig of 1,5"), "a job picked shows its card: the load, the road, the pay and the time (%s)" % board._card.text.get_slice("\n", 0))
		_check(planner._view._instead != null and planner._view._instead.waypoints() == 2 and not planner._view._flag.is_empty() and planner._profile._km.size() > 2,
				"with the straight road to it on the map and its heights on the strip")
		planner._pick(1)
		_check(not board._take.visible and planner._view._instead == null, "picked again it is put back")
		planner._pick(1)
		planner._take_job()
		var book: HaulageBook = _main.book
		var route: Route = _main.trip.route
		_check(book.has_job() and book.job["cargo"] == _job["cargo"] and route.waypoints() == 2 and absf(route.lons[1] - float(_job["to"]["lon"])) < 1e-9 and not planner._drive.disabled,
				"taken, it is in the book and the trip is the road to where it is bound")
		_check(board._heading.text == "On the rig" and board._give_up.visible and board._rows.get_child_count() == 0 and board._card.text.contains("100% whole"), "the panel shows the job in hand")
		_check(FileAccess.file_exists(BOOK) and HaulageBook.load_saved(BOOK).has_job(), "and the book is saved")
		planner._take_back()
		planner._take_back()
		_check(route.waypoints() == 1 and planner._notice.text.contains("The load is on the rig"), "the rig cannot be taken off the map with a load on")
		planner._clear()
		_check(route.waypoints() == 1 and absf(route.lons[0] - 133.88) < 1e-9, "nor cleared off it")
		var to: Dictionary = _job["to"]
		var off := Route.off_from(to["lon"], to["lat"], 3.0, 2.0)
		planner._add(off[0], off[1])
		_check(route.waypoints() == 2 and absf(route.lons[1] - float(to["lon"])) < 1e-9 and absf(route.lats[1] - float(to["lat"])) < 1e-9, "a click by the green ring ends the route at it")
		board._give_up.pressed.emit()
		_check(book.has_job() and board._give_up.text == JobBoard.SURE, "giving a load up is asked for twice")
		print("The game: the load put where the driver wants it")
		_check(board._card.text.contains("open the garage and drag each piece"), "the job in hand says how the load can be placed")
		_main.open_garage()
		var garage: Garage = _main.garage
		var parts_tool := garage.in_hand as PartTool
		var rig: RigModel = _main.rig
		var first := rig.parts.size() - 2
		_check(garage.load == _rules.pieces(book.job) and garage.load.size() == 2 and Loading.pieces_on(rig) == garage.load and parts_tool != null and garage._notice.text.contains("Your load is on the rig (80 kg)"),
				"in the garage the load is on the rig, with the parts tool in hand to move it (%s)" % garage._notice.text)
		_check(garage._numbers.text.contains("with its load of 80 kg on"), "and weighed with it (%s)" % garage._numbers.text.get_slice("\n", 0))
		var was: Vector2 = rig.parts[first]["at"]
		parts_tool.press(was)
		_check(parts_tool.selected == first, "a click on a piece of it picks it up")
		parts_tool.drag(was + Vector2(0.06, 0.0))
		parts_tool.release(was + Vector2(0.06, 0.0))
		_check((rig.parts[first]["at"] as Vector2).distance_to(was + Vector2(0.06, 0.0)) < 1e-6 and garage.check.parts[first] == "", "dragged a little, it rides there and is still held")
		parts_tool.delete()
		_check(Loading.pieces_on(rig).size() == 2 and garage._notice.text.contains("part of your load"), "it cannot be taken off the rig here")
		rig.parts[first + 1]["at"] = Vector2(0.0, 9.0)   # the other is left hanging in the air
		garage.changed()
		garage.take_rig("no such rig")
		garage._clear()
		_check(Loading.pieces_on(rig).size() == 2, "an empty floor still has the load on it")
		garage.undo()
		_check(Loading.pieces_on(rig).size() == 2 and (rig.parts[first]["at"] as Vector2).distance_to(was + Vector2(0.06, 0.0)) < 1e-3, "and undoing that brings the rig back with the load where it was put")
		garage.save()
		_main.close_garage()
		_check(Loading.pieces_on(rig).is_empty() and garage.load.is_empty() and Loading.pieces_on(RigModel.load_file(RIG_SAVE, _catalog)).is_empty(), "leaving the garage, the load is no longer on the garage's rig, nor in its file")
		var places: Array = book.job.get("places", [])
		_check(places.size() == 2 and places[0].size() == 3 and absf(places[0][0] - was.x - 0.06) < 1e-3 and places[1].is_empty() and HaulageBook.load_saved(BOOK).job["places"].size() == 2,
				"where the pieces were put is in the book with the job")
		_check(planner._notice.text.contains("One piece of the load touched nothing that would hold it") and board._card.text.contains("It rides where you put it in the garage."),
				"and the piece left in the air went back to the loaders (%s)" % planner._notice.text)
		_empty_kg = _main._rig_kg()
		_main.drive_route()
		var rode := Loading.places(_main.driving.rig)
		_check(rode.size() == 2 and absf(rode[0][0] - was.x - 0.06) < 1e-3 and absf(rode[0][1] - was.y) < 1e-3 and rode[1][1] < 5.0, "on the drive the load rides where it was put, the loose piece where the loaders put it (%s)" % str(rode))
		var driving: Driving = _main.driving
		_check(driving != null and driving.load_care != null and absf(Loading.carried(driving.rig)["kg"] - float(_job["kg"])) < 0.01 and Loading.carried(_main.rig)["kg"] == 0.0,
				"on the drive the load is on the rig (%d kg), and not on the rig in the garage" % roundi(_job["kg"]))
		_check(absf(driving.sim.rig_readings()["mass"] - _empty_kg - float(_job["kg"])) < 1.0, "and the physics carries it")
	elif _frames == 40:
		var driving: Driving = _main.driving
		_check(driving.progress.text.contains("Load 100% whole, due in"), "the line at the top tells of the load (%s)" % driving.progress.text)
		_check(_main.book.has_job(), "setting off is not arriving")
		_check("\n".join(driving.report_lines()).contains("Load: %d kg" % roundi(_job["kg"])), "a report tells of it too")
		_check(driving.mini_map._flag.size() == 2 and absf(driving.mini_map._flag[0] - float(_job["to"]["lon"])) < 1e-9, "and the mini map flags where it is bound")
		driving.load_care.condition = 0.93   # as if it had been knocked about on the way,
		_check(driving.fuel != null and driving.fuel.kind == "petrol" and driving.fuel.litres > 0.0, "the engine's fuel is counted on the drive")
		_check(driving.fuel_book == _main.book and driving.dash._fuel[1] == 60.0 and driving.dash._fuel[0] == 60 and not driving.dash._fuel[2] and not driving.dry, "and the dash has a gauge for the 60 litre tank, full")
		driving.fuel.litres = 0.9      # 600 m had been driven on 0.9 litres,
		driving.fuel.metres = 600.0
		driving.barge_taken.emit(300.0)   # and a barge had carried the rig over 300 m of river
		_check(driving.dash._notice.contains("The fare is $39") and _main.book.money == -39, "a barge's fare comes out of the book (%s)" % driving.dash._notice)
		driving.place_rig_at(driving.ground.end_x - 60.0)
	elif _frames > 40 and _handed_over_at < 0:
		if not _main.book.has_job():
			_handed_over_at = _frames
		elif _frames > 400:
			_check(false, "the load is handed over when the rig pulls up where it is bound")
			quit(1)
			return true
	elif _handed_over_at > 0 and _frames == _handed_over_at + 20:
		var driving: Driving = _main.driving
		var book: HaulageBook = _main.book
		var fair: int = _rules.settle(_job, 0.93, 0.0)["pay"]
		_check(true, "the load is handed over when the rig pulls up where it is bound")
		_check(book.money == fair - 39 and book.delivered == 1 and book.points_at("australia", "Alice Springs") == (1.0 if 0.93 >= float(_job["standard"]) else -0.5),
				"paid as the reckoning has it for a load 93%% whole and on time ($%d), and Alice Springs has heard" % book.money)
		_check(driving.load_care == null and Loading.carried(driving.rig)["kg"] == 0.0 and absf(driving.sim.rig_readings()["mass"] - _empty_kg) < 1.0, "the rig is unloaded and the lighter for it")
		_check(driving.dash._notice.contains("Delivered: $%d" % fair), "the dash tells the reckoning (%s)" % driving.dash._notice)
		_check(not driving.progress.text.contains("Load"), "and the line at the top no longer tells of a load")
		_check(driving.mini_map._flag.is_empty(), "nor the mini map of where it was bound")
		_drop = book.drop.duplicate(true)
		var back := _rules.backload(_drop, SCALE, _main.trip.clock.day_minutes)
		_check(_drop.get("name", "") == _job["to"]["name"] and _drop["town"]["name"] == "Alice Springs", "the book has word of where it was handed over")
		_check(driving.dash._notice.contains("There is a load here to take back to Alice Springs") == (not back.is_empty()), "the dash says so if there is a load to take back (%s)" % ("there is" if not back.is_empty() else "there is none"))
		_check(not HaulageBook.load_saved(BOOK).has_job() and HaulageBook.load_saved(BOOK).money == fair - 39, "the book is saved with it")
		_check(book.in_tank < 54.0 and book.in_tank > 53.5 and absf(book.km_driven - 4.0) < 0.1 and driving.dash._fuel[0] == 54,
				"what the engine burned is gone from the tank as the real road's worth: %.1f litres over %.1f km, and the gauge says so" % [60.0 - book.in_tank, book.km_driven])
		_main.back_to_map()
		var board: JobBoard = _main.planner._board
		_check(board._last.visible and board._last.text.contains("delivered to") and board._last.text.contains("Carriage"), "back at the map the reckoning can be read (%s)" % board._last.text.get_slice("\n", 0))
		_check(board._heading.text.begins_with("At the ") and not board._heading.text.contains(" km") and _job["to"]["name"].begins_with(board._heading.text.trim_prefix("At ")),
				"where the load was handed over the panel is headed with the place (%s)" % board._heading.text)
		if back.is_empty():
			_check(board._rows.get_child_count() == 0 and board._card.text.contains("Nothing to take back today") and board._card.text.contains("The board is at Alice Springs"),
					"there is nothing to take back today, and it says where the board is")
		else:
			_check(board._rows.get_child_count() == 1 and board._rows.get_child(0).text.contains("back to Alice Springs") and board._card.text.contains("A load back saves an empty run"),
					"there is a load to take back (%s)" % board._rows.get_child(0).text)
		_check(board._under.text.contains("Tank 54 of 60 litres, about 21"), "and word of what is in the tank and how far it goes (%s)" % board._under.text)
		var planner: RoutePlanner = _main.planner
		var owed := roundi((60.0 - book.in_tank) * 2.6)
		book.rig_at = { "pack": _main.map.pack, "lon": 133.88, "lat": -23.70 }   # the rig has been driven back to town: it is where it is driven
		planner._clear()
		_check(book.money == fair - 39 - owed and book.in_tank == 60.0 and board._last.text.contains("Filled up at Alice Springs: 6 litres of petrol, $%d" % owed),
				"back in Alice Springs the rig is filled up and the fuel paid for (%s)" % board._last.text.get_slice("\n", board._last.text.get_slice_count("\n") - 1))
		planner._pick(0)
		_check(board._card.text.contains("Fuel is paid for when you fill up at a town: $2.60 a litre"), "a job's card says what fuel costs")
		book.burn(0.0, 46.0, "petrol")   # as if the rig had a record: 50 km on 10 litres
		book.litres_burned = 10.0
		planner._pick(0)
		planner._pick(0)
		_check(board._card.text.contains("On its record your rig burns 20 litres to 100 km: about") and board._card.text.contains("and as much to come back empty"),
				"and, once the rig has a record, what the road is likely to burn (%s)" % board._card.text.get_slice("\n", 3))
		var before := book.money
		_main.rig.stations[0]["flats"] = 1
		_main.rig.stations[0]["blown"] = 1
		_main.open_garage()
		var garage: Garage = _main.garage
		var asked := PackedStringArray()
		for button: Button in garage._tool_panel.find_children("*", "Button", true, false):
			asked.append(button.text)
		_check(book.money == before and _main.rig.stations[0]["flats"] == 1 and garage.in_hand is RepairTool and garage._tool_buttons[Garage.REPAIRS].text == "Repairs (2)"
				and asked.size() == 3 and asked[0] == "Repair all: $235" and asked[1].begins_with("Mend the flat ") and asked[1].ends_with(" tyre: $45") and asked[2].begins_with("Fit a new ") and asked[2].ends_with(" coilover: $190"),
				"a damaged rig comes into the garage unmended, with the workshop's prices up: %s" % ", ".join(asked))
		garage.repair("tyre", 0)
		_check(book.money == before - 45 and garage._notice.text.contains("The bill: $45 (tyres $45)") and _main.rig.stations[0]["flats"] == 0 and _main.rig.stations[0]["blown"] == 1,
				"the workshop mends what it is asked to and charges for that (%s)" % garage._notice.text)
		garage.out_for_a_drive()
		_main.rig.stations[0]["flats"] = 1
		garage.back_from_a_drive()
		_check(book.money == before - 45 and _main.rig.stations[0]["flats"] == 0 and _main.rig.stations[0]["blown"] == 1,
				"what a test drive on the proving ground did is put right free, and what the rig went out with is still to do (%s)" % garage._notice.text)
		garage.repair("")
		_check(book.money == before - 235 and not _main.rig.is_damaged() and garage._notice.text.contains("The bill: $190 (coilovers $190)") and garage._tool_buttons[Garage.REPAIRS].text == "Repairs",
				"'Repair all' does the rest and charges for the rest (%s)" % garage._notice.text)
		_main.close_garage()
		print("The game: a load to take back")
		book.drop = {}
		book.rig_at = { "pack": _main.map.pack, "lon": _drop["lon"], "lat": _drop["lat"] }   # the rig is driven out there again
		planner._clear()
		_check(board._card.text.contains("No board out here") and board._card.text.contains("The nearest board is at") and board._card.text.contains("of the rig"),
				"a place out of town where nothing was handed over has no board, but word of where the nearest is (%s)" % board._card.text.get_slice("\n", 0))
		book.drop = _drop.duplicate(true)
		for turn in 50:   # a day on which there is a load there
			book.drop["turn"] = turn
			if not _rules.backload(book.drop, SCALE, _main.trip.clock.day_minutes).is_empty():
				break
		planner.show_trip()
		_check(board._heading.text.begins_with("At the ") and board._rows.get_child_count() == 1 and board._rows.get_child(0).text.contains("back to Alice Springs") and not board._take.visible,
				"on a day with a load to take back it is offered (%s)" % (board._rows.get_child(0).text if board._rows.get_child_count() == 1 else board._card.text))
		planner._pick(0)
		_check(board._take.visible and board._card.text.contains("at Alice Springs.") and board._card.text.contains("The rig is going that way anyway") and not board._card.text.contains("come back empty"),
				"picked, its card shows the road back to town (%s)" % board._card.text.get_slice("\n", 0))
		planner._take_job()
		var route: Route = _main.trip.route
		_check(book.has_job() and book.job.get("back", false) and book.drop.is_empty() and route.waypoints() == 2 and absf(route.lons[1] - float(_drop["town"]["lon"])) < 1e-9
				and board._heading.text == "On the rig", "taken, it is in the book and the trip is the road to town")
		print("The game: running dry")
		for placed in _main.rig.parts:   # the can goes where the frame will hold it: by the fuel cell
			if placed["part"] == "fuel_cell_60":
				_can_at = placed["at"]
		_main.rig.parts.append({ "part": "jerry_can", "at": _can_at, "flip": false, "upgrades": [], "paint": "", "wear": 0.0, "broken": false, "lashed": 0.0, "used": 0 })
		_main.drive_route()
		_check(book.cans == 1 and book.in_cans == 0.0 and book.in_tank == 60.0, "a jerry can fitted since the last town is empty until it is filled at one")
		book.in_cans = 20.0
		book.in_tank = 0.5            # as if the tank were all but empty,
		_main.driving.fuel.litres = 1.0   # and the engine had just burned more than is left
		_next_stage()
	elif _stage == 1 and (_main.driving.dry or _late(300)):
		var driving: Driving = _main.driving
		var book: HaulageBook = _main.book
		_check(driving.dry and book.dry() and driving.dash._fuel[0] == 0.0, "the tank burned empty, the engine stops")
		_check(driving.dash._notice.begins_with("Out of fuel.") and driving.dash._notice.contains("pour a jerry can in") and driving.dash._notice.contains("G: have 20 litres brought out from ") and driving.dash._notice.contains(" km: $"),
				"and the driver is told the ways out (%s)" % driving.dash._notice)
		_next_stage()
	elif _stage == 2 and (_main.driving.step_out() or _late(300)):
		var driving: Driving = _main.driving
		var book: HaulageBook = _main.book
		_check(driving.on_foot.out, "the driver gets out")
		var bodies := driving.sim.rig_bodies()
		driving.on_foot.walker.x = (Vector2(bodies[0], bodies[1]) + _can_at.rotated(bodies[2])).x
		var job := driving.job_in_reach()
		_check(job.get("what", "") == "can" and job["cannot"] == "" and job["minutes"] == 5.0, "beside the jerry can there is a job to do: %s" % job.get("words", "none"))
		var clock_was: float = _main.trip.clock.elapsed
		_check(driving.mend_in_reach() and book.in_tank == 20.0 and book.in_cans == 0.0 and not driving.dry and driving._said.contains("20 litres poured in")
				and absf(_main.trip.clock.elapsed - clock_was - 5.0 / 60.0) < 1e-6 and driving.dash._fuel[0] == 20, "poured in, there are 20 litres in the tank and five minutes gone (%s)" % driving._said)
		_check(driving.job_in_reach().is_empty(), "and no can left to pour")
		driving.on_foot.walker.x = driving.seat_place().x
		_check(driving.get_in(), "the driver gets back in")
		book.in_tank = 0.5
		driving.fuel.litres = 1.0
		_next_stage()
	elif _stage == 3 and (_main.driving.dry or _late(300)):
		var driving: Driving = _main.driving
		var book: HaulageBook = _main.book
		_check(driving.dry and not driving.dash._notice.contains("jerry can") and driving.dash._notice.contains("G: have"), "dry again with the can empty, there is only fuel brought out (%s)" % driving.dash._notice)
		_money_was = book.money
		_clock_was = _main.trip.clock.elapsed
		driving.fuel_wanted.emit()
		_check(not driving.dry and not book.dry() and book.in_tank == 20.0 and book.money < _money_was - 150 - 52 and _main.trip.clock.elapsed > _clock_was + 0.5
				and book.last[book.last.size() - 1].begins_with("Fuel brought out from ") and driving.dash._notice.begins_with("Fuel brought out from ") and driving.dash._notice.contains(": 20 litres, $"),
				"asked for, it comes at its price and in its time (%s)" % driving.dash._notice)
		driving.fuel_wanted.emit()
		_check(book.in_tank == 20.0, "and is not brought twice")
		driving.place_rig_at(driving.ground.end_x - 60.0)   # the rig pulls up in Alice Springs
		_next_stage()
	elif _stage == 4 and (not _main.book.has_job() or _late(400)):
		_check(not _main.book.has_job() and _main._pump_waits > 0.0 and _main.book.room() > 3.0, "in town the load brought back is handed over, and the pump waits while the reckoning is read")
		_main._pump_waits = 0.0
		_next_stage()
	elif _stage == 5 and (_main.book.room() < 1.0 or _late(200)):
		var driving: Driving = _main.driving
		var book: HaulageBook = _main.book
		_check(book.in_tank == 60.0 and book.in_cans == 20.0 and driving.dash._notice.begins_with("Filled up at Alice Springs: 60 litres of petrol, $156") and book.last[book.last.size() - 1].begins_with("Filled up at Alice Springs")
				and driving.dash._fuel[0] == 60, "then the rig is filled up where it stands, tank and can (%s)" % driving.dash._notice)
		print("haul_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
		return true
	return false


func _next_stage() -> void:
	_stage += 1
	_stage_from = _frames


func _late(frames: int) -> bool:
	return _frames > _stage_from + frames


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
