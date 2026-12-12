extends SceneTree
## Test: the shipped buggy, on the shipped track, with the shipped soils.
## godot --headless --path rebuild/game -s tests/drive_check.gd      (exit code 0 = all passed)

const WEAK_ANCHOR := 3000.0   # N: what a plate a tenth the size of the winch's would hold in mud

var _failed := 0


func _init() -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	# As shipped every soil varies from place to place. What is measured below is the buggy and the track, so
	# the soils are held the same everywhere; _soft_and_hard_patches measures the variation itself.
	soils.stop_varying()
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	_check(soils.ids.size() == 13 and soils.is_rock(soils.index_of("ice")) and not soils.is_rock(soils.index_of("snow")) and not soils.is_rock(soils.index_of("loose_snow")) and soils.is_rock(soils.index_of("pahoehoe")) and soils.is_rock(soils.index_of("aa")),
			"thirteen soils load: Australia's five, loam, fresh and packed snow and ice, a barge's deck, Hawaii's two lavas, and the timber of fallen logs")
	_check(soils.is_rock(soils.index_of("timber")) and not soils.is_tuned(soils.index_of("timber")), "fallen timber is solid and no panel tunes it")
	_check(soils.is_rock(soils.index_of("deck")) and not soils.is_tuned(soils.index_of("deck")) and soils.is_tuned(soils.index_of("rock")), "the deck is solid and no panel tunes it")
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
	# (with tyres, coilovers and shafts that nothing breaks, to see what the frame alone does)
	var driven := rig.copy()
	var owned := rig.copy()
	var wild := RigSim.new()
	wild.set_soils(soils.physics_rows())
	var road := GroundStream.new(wild, track)
	road.load_all_around(190.0)
	wild.place_rig(_unbreakable(RigPhysics.spec(driven)), 190.0)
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
	var bend_broke := not RigHarm.engine_runs(driven)
	for station in driven.stations:
		bend_broke = bend_broke or station["shaft_out"]
	_check(sharpest > 0.0 and sharpest < metal["flat"] * 0.5 and not bend_broke,
			"it is a slight bend: a tube bowed %.1f degrees, nothing kinked, and the engine and shafts still in line" % rad_to_deg(sharpest))
	# what else that pounding broke, a tyre or a coilover or a shaft, is on both rigs and told to the driver
	var said := blows.tell()
	_check(blows.breaks == 0 and said == "" and not driven.has_faults() or blows.breaks > 0 and driven.has_faults() and said != "" and RigHarm.words(driven).size() >= 1,
			"and of its tyres, coilovers and shafts: %s" % ("none gave" if said == "" else said))
	var kept := RigModel.new(rig.catalog)
	kept.read(JSON.parse_string(JSON.stringify(driven.to_data())))
	_check(kept.to_data() == driven.to_data(), "the bent rig comes back from its file exactly as it went in")
	var bent_only := driven.copy()   # the same bent rig with its wheel ends mended, to see what the bend alone costs
	for station in bent_only.stations:
		station["flats"] = 0
		station["blown"] = 0
		station["snapped"] = false
	_check(_away(soils, track, bent_only) > 0.95 * _away(soils, track, rig), "and stood on its wheels again, the bend alone costs it nothing: it drives away as it did when straight (%.0f m in six seconds)" % _went)
	_check(owned.put_right() and owned.to_data() == rig.to_data(), "and put right it is the rig that set off")

	_soft_and_hard_patches(rig)
	_rough_and_fast(soils, track, rig)
	_damage_settings(soils, track, rig)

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
		if not landing.news.is_empty():
			var news := landing.tell()
			if broke_at == 0.0 and news.contains("Engine"):
				broke_at = speed
			told += ("" if told == "" else ".  ") + news
	var kinks := 0
	for key: String in fallen.nodes:
		kinks += 1 if fallen.is_bend(key) and RigBend.is_kink(fallen, key, metal) else 0
	_check(landing.bends >= 1 and kinks >= 1 and fallen.to_data() == own.to_data(),
			"off the ledge at %.0f km/h the frame crumples where it lands (%d bends, %d kinks, hardest blow %.0f kN), and the player's own rig is crumpled the same" % [fastest * 3.6, landing.bends, kinks, landing.hardest / 1000.0])
	_check(told.contains("Engine") and not RigHarm.engine_runs(fallen) and not RigHarm.engine_runs(own), "which breaks it, and the driver is told: '%s'" % told)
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

	_winching(soils, track, rig)
	_studs_and_chains(rig)
	print("wet rock")
	_wet_rock(rig)
	print("drive_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


var _went := 0.0


# Stand a rig on the track's start pad and hold the throttle flat for six seconds, with what is broken on
# it held broken as it is on a drive. Returns how far it got.
# A rig's description for the physics with tyres, coilovers and shafts that nothing breaks.
func _unbreakable(spec: Dictionary) -> Dictionary:
	for i in spec["stations"].size():
		spec["stations"][i]["tyre"]["pinch_load"] = 0.0
		spec["stations"][i]["coilover"]["blow_force"] = 0.0
		spec["driveline"]["axles"][i]["shaft_strength"] = 0.0
	return spec


# Through the rock garden at a held speed: [what broke, in the driver's words; how far it got], the rig
# given marked with it.
func _through_the_rocks(soils: SoilTable, track: Track, rigs: Array[RigModel], kmh: float, tuning: DamageTuning = null) -> Array:
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var road := GroundStream.new(sim, track)
	var from := track.section_start("Rock garden") - 25.0
	road.load_all_around(from)
	sim.place_rig(RigPhysics.spec(rigs[0]), from)
	var blows := Blows.new(sim, rigs)
	if tuning != null:
		blows.retune(tuning)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_four_wheel_drive(true)
	var said := PackedStringArray()
	var until := track.section_start("Rock garden") + 45.0
	while sim.time() < 60.0 and sim.rig_bodies()[0] < until:
		var speed: float = sim.rig_readings()["speed"]
		sim.set_drive(clampf((kmh / 3.6 - speed) * 0.6, 0.0, 1.0), clampf((speed - kmh / 3.6 - 1.0) * 0.3, 0.0, 1.0), false)
		for k in 12:
			blows.hold()
			sim.step_fixed(1)
			blows.take()
		if not blows.news.is_empty():
			said.append(blows.tell())
		road.update(sim.rig_bodies()[0], 1, sim.rig_bodies()[0])
	_breaks = blows.breaks
	_bends = blows.bends
	return [".  ".join(said), sim.rig_bodies()[0] - from]


var _breaks := 0
var _bends := 0


# The player's damage settings: off is no damage at all, strong parts outlast what breaks them as built,
# weak ones give to what they shrug off as built, and the settings come back from their file.
func _damage_settings(soils: SoilTable, track: Track, rig: RigModel) -> void:
	var off := DamageTuning.new()
	off.on = false
	var spared := rig.copy()
	var run := _through_the_rocks(soils, track, [spared], 60.0, off)
	_check(_breaks == 0 and _bends == 0 and spared.to_data() == rig.to_data(), "with damage off, the rock garden at 60 km/h leaves the rig without a mark (%.0f m)" % run[1])
	var strong := DamageTuning.new()
	var weak := DamageTuning.new()
	for part: String in strong.strength:
		strong.set_strength(part, DamageTuning.MOST)
		weak.set_strength(part, DamageTuning.LEAST)
	var tough := rig.copy()
	_through_the_rocks(soils, track, [tough], 60.0, strong)
	var strong_breaks := _breaks
	var strong_bends := _bends
	var tyres := DamageTuning.new()
	tyres.set_strength("tyres", DamageTuning.MOST)
	var shod := rig.copy()
	var shod_told := _through_the_rocks(soils, track, [shod], 60.0, tyres)
	var flats := 0
	for station in shod.stations:
		flats += station["flats"]
	_check(strong_breaks == 0 and strong_bends == 0 and flats == 0 and _breaks >= 1, "at 60 km/h a rig with every strength at the top breaks and bends nothing; with only the tyres there it keeps its tyres and breaks the rest (%s)" % shod_told[0])
	var frail := rig.copy()
	var told := _through_the_rocks(soils, track, [frail], 20.0, weak)
	_check(_breaks + _bends >= 1 and frail.to_data() != rig.to_data(), "and one set %sx as strong is hurt at the 20 km/h that costs the rig as built nothing (%d things broken, %d bends): %s" % [DamageTuning.LEAST, _breaks, _bends, told[0]])
	var path := "user://damage_tuning_check.json"
	weak.on = false
	weak.set_strength("frame", 1.75)
	var back := DamageTuning.new()
	_check(weak.save(path), "the settings are written to their file")
	back.load_file(path)
	DirAccess.remove_absolute(path)
	_check(not back.on and back.strength == weak.strength, "and read back as they were set")


# Speed over rough ground costs tyres and coilovers; care costs nothing.
func _rough_and_fast(soils: SoilTable, track: Track, rig: RigModel) -> void:
	var kitted := rig.copy()
	var spots := kitted.nodes.keys()
	kitted.add_part("spare_wheel", kitted.nodes[spots[0]], false)
	kitted.add_part("toolbox", kitted.nodes[spots[1]], false)
	var slow := kitted.copy()
	var crawl := _through_the_rocks(soils, track, [slow], 20.0)
	_check(crawl[0] == "" and _breaks == 0 and not slow.has_faults() and crawl[1] > 60.0, "through the rock garden at 20 km/h nothing breaks (%.0f m)" % crawl[1])
	var driven := kitted.copy()
	var owned := kitted.copy()
	var fast := _through_the_rocks(soils, track, [driven, owned], 40.0)
	_check(_breaks >= 1 and driven.has_faults() and driven.to_data() == owned.to_data() and RigHarm.words(driven).size() >= 1,
			"at 40 km/h it does (%d things), on the drive and on the player's own rig alike: %s" % [_breaks, fast[0]])
	var kept := RigModel.new(rig.catalog)
	kept.read(JSON.parse_string(JSON.stringify(driven.to_data())))
	_check(kept.to_data() == driven.to_data() and kept.has_faults(), "what broke is in the rig's file")
	var flats := 0
	for station in driven.stations:
		flats += station["flats"]
	var jobs := RigHarm.jobs(driven)
	_check(flats >= 1 and jobs.size() >= 1, "and there is work to do by the road: %s" % ", ".join(Array(jobs).map(func(job: Dictionary) -> String: return job["words"] + ("" if job["cannot"] == "" else " (cannot: %s)" % job["cannot"]))))
	var sound := _away(soils, track, kitted)
	var lame := _away(soils, track, driven)
	_check(lame < sound, "as it is, it drives away slower than it did sound (%.0f m in six seconds against %.0f m)" % [lame, sound])
	_check(owned.put_right() and owned.to_data() == kitted.to_data(), "and the workshop makes it the rig that set off")


# The buggy with a winch on its nose, standing at x on the track out of gear: [the sim, the ground it
# streams, what marks the rigs given].
func _winched(soils: SoilTable, track: Track, rigs: Array[RigModel], x: float) -> Array:
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var road := GroundStream.new(sim, track)
	road.load_all_around(x)
	sim.place_rig(_unbreakable(RigPhysics.spec(rigs[0])), x)
	var blows := Blows.new(sim, rigs)
	sim.set_selector(RigSim.SELECT_NEUTRAL)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)
	return [sim, road, blows]


# Make the rope fast to the ground `ahead` metres along from the rig, as the game does. True if it reaches.
func _hook_ahead(sim: RigSim, track: Track, soils: SoilTable, rig: RigModel, ahead: float) -> bool:
	var winch := RigWinch.of(rig)
	var x: float = sim.rig_bodies()[0] + ahead
	var y := track.height(x)
	return sim.winch_hook(x, y, RigWinch.holds(winch, soils, RigWinch.soil_at_depth(track.stack(x, y), winch["depth"])))


# The winch pulls the buggy up the hill out of gear and holds it there; its anchor comes out of the bog's
# mud but holds in the firm ground past it; a rope the rig is driven off against parts.
func _winching(soils: SoilTable, track: Track, rig: RigModel) -> void:
	var fitted := rig.copy()
	var nose := Vector2(-INF, 0.0)
	for key: Variant in fitted.nodes:
		if fitted.nodes[key].x > nose.x:
			nose = fitted.nodes[key]
	fitted.add_part("winch", nose, false)
	var weight := 0.0

	# up the hill
	var hill := track.section_start("Hill climb") + 14.0
	var loose := _winched(soils, track, [fitted.copy()], hill)
	var sim: RigSim = loose[0]
	weight = sim.rig_readings()["mass"] * 9.81
	sim.set_drive(0.0, 0.0, false)
	sim.step_fixed(120 * 3)
	var rolled: float = hill - sim.rig_bodies()[0]
	var on_rope := _winched(soils, track, [fitted.copy()], hill)
	sim = on_rope[0]
	var reached := _hook_ahead(sim, track, soils, fitted, 12.0)
	var too_far := not sim.winch_hook(hill + 40.0, track.height(hill + 40.0), 0.0)
	sim.set_drive(0.0, 0.0, false)
	sim.set_winch(1)
	var pull := 0.0
	for second in 20:
		sim.step_fixed(120)
		(on_rope[1] as GroundStream).update(sim.rig_bodies()[0], 4)
		pull = maxf(pull, sim.rig_readings()["winch"]["tension"])
	var climbed: float = sim.rig_bodies()[0] - hill
	var slope: float = sim.rig_bodies()[2]
	sim.set_winch(0)
	sim.step_fixed(120 * 3)
	var slipped: float = hill + climbed - sim.rig_bodies()[0]
	_check(rolled > 1.0 and reached and too_far and climbed > 2.0 and pull > 0.7 * weight * sin(slope) and pull < 2.0 * weight * sin(slope) and absf(slipped) < 0.05 and sim.rig_readings()["winch"]["hooked"],
			"out of gear on the hill the buggy rolls back %.1f m in three seconds; on its winch it is pulled %.1f m up in twenty at %.1f kN (its weight down the %d degree slope is %.1f kN) and held there; 40 m off is out of the rope's reach" % [
			rolled, climbed, pull / 1000.0, roundi(rad_to_deg(slope)), weight * sin(slope) / 1000.0])

	# in the bog: an anchor that holds too little comes out of the mud; the winch's own holds there, and in the firm ground past it
	var bog_ends := track.section_start("Hill climb")
	var in_mud := fitted.copy()
	var mud := _winched(soils, track, [in_mud], bog_ends - 30.0)
	sim = mud[0]
	var blows: Blows = mud[2]
	var weak_at: float = sim.rig_bodies()[0] + 15.0
	sim.winch_hook(weak_at, track.height(weak_at), WEAK_ANCHOR)
	sim.set_drive(0.0, 0.0, false)
	sim.set_winch(1)
	for k in 120 * 20:
		sim.step_fixed(1)
		blows.take()
		if not sim.rig_readings()["winch"]["hooked"]:
			break
	var said := blows.tell()
	var own := _winched(soils, track, [fitted.copy()], bog_ends - 30.0)
	sim = own[0]
	var bogged_at: float = sim.rig_bodies()[0]
	var held := _hook_ahead(sim, track, soils, fitted, 15.0)
	sim.set_drive(0.0, 0.0, false)
	sim.set_winch(1)
	for second in 20:
		sim.step_fixed(120)
		(own[1] as GroundStream).update(sim.rig_bodies()[0], 4)
	held = held and sim_hooked(sim)
	var through: float = sim.rig_bodies()[0] - bogged_at
	var firm := _winched(soils, track, [fitted.copy()], bog_ends - 26.0)
	sim = firm[0]
	var from: float = sim.rig_bodies()[0]
	var made_fast := _hook_ahead(sim, track, soils, fitted, 27.0)
	sim.set_drive(0.0, 0.0, false)
	sim.set_winch(1)
	for second in 20:
		sim.step_fixed(120)
		(firm[1] as GroundStream).update(sim.rig_bodies()[0], 4)
	_check(said.contains("anchor pulled out") and not sim_hooked(mud[0]) and not in_mud.is_damaged() and blows.breaks == 0,
			"sunk in the bog, an anchor that holds only %.0f kN comes out of the mud before the buggy moves far ('%s') and nothing is the worse for it" % [WEAK_ANCHOR / 1000.0, said])
	_check(held and through > 2.0 and made_fast and sim_hooked(sim) and sim.rig_bodies()[0] - from > 2.0,
			"the winch's own anchor holds in the mud and the rope pulls the buggy %.1f m through in twenty seconds; made fast to the firm ground past the bog, %.1f m" % [through, sim.rig_bodies()[0] - from])

	# driven off against the rope
	var driven := fitted.copy()
	var owned := fitted.copy()
	var rocks := _winched(soils, track, [driven, owned], track.section_start("Rock garden") + 12.0)
	sim = rocks[0]
	blows = rocks[2]
	_hook_ahead(sim, track, soils, driven, 8.0)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(1.0, 0.0, false)
	var fastest := 0.0
	for k in 120 * 12:
		blows.hold()
		sim.step_fixed(1)
		blows.take()
		fastest = maxf(fastest, sim.rig_readings()["speed"])
		if not sim_hooked(sim):
			break
	said = blows.tell()
	_check(said.contains("Winch rope parted") and blows.breaks == 1 and RigWinch.parted(driven) and RigWinch.parted(owned) and RigWinch.of(driven).is_empty() and driven.to_data() == owned.to_data(),
			"made fast to rock and driven flat out past it, the rope comes tight at %d km/h and parts, on the drive and on the player's own rig alike: '%s'" % [roundi(fastest * 3.6), said])


## Level ground of one soil, as deep as it goes.
class Level extends GroundSource:
	var soil := 0

	func stack(_x: float, _top: float) -> Array:
		return [[soil, 0.0]]


# Every soil varies along a drive as shipped: the setting reaches the physics, lays the same patches every
# time, is saved with the rest of the tuning, and a soft patch really is softer and slicker than a hard one.
func _soft_and_hard_patches(rig: RigModel) -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var modest := true
	for soil in soils.ids.size():
		if not soils.is_tuned(soil):
			continue   # a barge's steel deck is the same from end to end
		var by := soils.book_value(soil, SoilTable.STRENGTH_VARIES)
		var rough := soils.book_value(soil, SoilTable.BUMPS_VARY)
		var over := soils.book_value(soil, SoilTable.PATCH_LENGTH)
		modest = modest and by >= 5.0 and by <= 40.0 and rough >= 5.0 and rough <= 40.0 and over >= 20.0 and over <= 100.0
	var rock := soils.index_of("rock")
	var mud := soils.index_of("mud")
	_check(modest and soils.book_value(mud, SoilTable.STRENGTH_VARIES) > soils.book_value(rock, SoilTable.STRENGTH_VARIES),
			"as shipped every soil varies along the drive, modestly, and mud more than rock (%d%% and %d%%)" % [roundi(soils.book_value(mud, SoilTable.STRENGTH_VARIES)), roundi(soils.book_value(rock, SoilTable.STRENGTH_VARIES))])

	# the setting reaches the physics
	var level := Level.new()
	level.place_seed = 20261207
	level.soil = mud
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	GroundStream.new(sim, level)
	var by := soils.value(mud, SoilTable.STRENGTH_VARIES) / 100.0
	var shipped := _patches(sim, mud)
	_check(shipped["softest"] >= 1.0 / (1.0 + by) - 1e-9 and shipped["hardest"] <= 1.0 + by + 1e-9 and shipped["softest"] < 1.0 - 0.5 * by and shipped["hardest"] > 1.0 + 0.7 * by,
			"the physics has mud's patches as the soil table sets them: over 3 km its firmness runs from %.2fx to %.2fx at %d%%" % [shipped["softest"], shipped["hardest"], roundi(by * 100.0)])
	var again := RigSim.new()
	again.set_soils(soils.physics_rows())
	GroundStream.new(again, level)
	var elsewhere := RigSim.new()
	elsewhere.set_soils(soils.physics_rows())
	level.place_seed += 1
	GroundStream.new(elsewhere, level)
	level.place_seed -= 1
	_check(_patches(again, mud)["firm"] == shipped["firm"] and _patches(elsewhere, mud)["firm"] != shipped["firm"] and _patches(sim, soils.index_of("dry_sand"))["firm"] != shipped["firm"],
			"the same ground has the same patches every time it is laid; other ground has others, and so has another soil on the same ground")
	soils.set_value(mud, SoilTable.STRENGTH_VARIES, 80.0)
	sim.set_soils(soils.physics_rows())
	var wide := _patches(sim, mud)
	soils.set_value(mud, SoilTable.PATCH_LENGTH, 300.0)
	sim.set_soils(soils.physics_rows())
	var long := _patches(sim, mud)
	soils.set_value(mud, SoilTable.STRENGTH_VARIES, 0.0)
	sim.set_soils(soils.physics_rows())
	var none := _patches(sim, mud)
	_check(wide["softest"] < 0.62 and wide["hardest"] > 1.6 and long["patches"] * 4 < wide["patches"] and none["softest"] == 1.0 and none["hardest"] == 1.0,
			"set to vary 80%% it runs from %.2fx to %.2fx; set to vary over 300 m in place of 30 m it has %d soft patches in 3 km in place of %d; set to 0 it is the same everywhere" % [
			wide["softest"], wide["hardest"], long["patches"], wide["patches"]])

	# saved with the rest of the tuning, and put back by the reset
	var path := "user://drive_check_soil_tuning.json"
	soils.set_value(mud, SoilTable.STRENGTH_VARIES, 55.0)
	soils.set_value(mud, SoilTable.BUMPS_VARY, 70.0)
	soils.set_value(mud, SoilTable.PATCH_LENGTH, 125.0)
	var saved := soils.save_tuning(path)
	var read := SoilTable.load_file("res://data/soils.json")
	read.load_tuning(path)
	var row: Dictionary = read.physics_rows()[mud]
	_check(saved and read.value(mud, SoilTable.STRENGTH_VARIES) == 55.0 and read.value(mud, SoilTable.BUMPS_VARY) == 70.0 and read.value(mud, SoilTable.PATCH_LENGTH) == 125.0
			and read.value(rock, SoilTable.STRENGTH_VARIES) == read.book_value(rock, SoilTable.STRENGTH_VARIES) and absf(row["varies_by"] - 0.55) < 1e-9 and row["varies_over"] == 125.0,
			"how far a soil varies and over what length is saved with its tuning and read back")
	read.reset(mud)
	_check(read.value(mud, SoilTable.STRENGTH_VARIES) == read.book_value(mud, SoilTable.STRENGTH_VARIES) and read.value(mud, SoilTable.PATCH_LENGTH) == read.book_value(mud, SoilTable.PATCH_LENGTH)
			and read.value(mud, SoilTable.BUMPS_VARY) == read.book_value(mud, SoilTable.BUMPS_VARY), "and 'back to measured values' puts them back as shipped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	read.stop_varying()
	var steady := true
	for soil in read.ids.size():
		steady = steady and read.physics_rows()[soil]["varies_by"] == 0.0 and read.roughness(soil, 123.0, 5) == 1.0
	_check(steady, "a soil table told to stop varying hands the physics soils that are the same everywhere")

	# the buggy stood on the softest and the hardest patch of mud and of sand within 3 km, then driven off flat out
	soils = SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	for id: String in ["mud", "dry_sand"]:
		level.soil = soils.index_of(id)
		sim.set_soils(soils.physics_rows())
		var found := _patches(sim, level.soil)
		var soft := _stood_and_driven(soils, level, rig, found["soft_x"])
		var hard := _stood_and_driven(soils, level, rig, found["hard_x"])
		_check(soft["stands"] > 1.15 * hard["stands"] and soft["pull"] < 0.9 * hard["pull"] and soft["went"] < 0.9 * hard["went"],
				"on %s's softest patch (%.2fx as firm) the buggy stands %.1f cm deep, pulls %.2f g at best and gets %.2f m in a second flat out; on its hardest (%.2fx) %.1f cm, %.2f g and %.2f m" % [
				soils.names[level.soil].to_lower(), found["softest"], soft["stands"] * 100.0, soft["pull"], soft["went"], found["hardest"], hard["stands"] * 100.0, hard["pull"], hard["went"]])
		_check(soft["says"] < found["softest"] + 0.05 and hard["says"] > found["hardest"] - 0.05, "and the wheels' readings say which patch they are on (%.2fx and %.2fx)" % [soft["says"], hard["says"]])


# A soil's patches over the first 3 km of a sim's ground: { firm: how firm at every half metre, softest,
# hardest, soft_x, hard_x: where those two are, patches: how many soft patches there are }.
func _patches(sim: RigSim, soil: int) -> Dictionary:
	var firm := PackedFloat64Array()
	var out := { "softest": 1.0, "hardest": 1.0, "soft_x": 50.0, "hard_x": 50.0, "patches": 0 }
	for step in 5900:
		var x := 50.0 + step * 0.5
		var here: float = sim.soil_patch(soil, x)["firm"]
		if here < 1.0 and (firm.is_empty() or firm[firm.size() - 1] >= 1.0):
			out["patches"] += 1
		firm.append(here)
		if here < out["softest"]:
			out["softest"] = here
			out["soft_x"] = x
		if here > out["hardest"]:
			out["hardest"] = here
			out["hard_x"] = x
	out["firm"] = firm
	return out


# The buggy stood on level ground at x with the brake on, then driven off flat out in first and four wheel
# drive for a second: { stands: how deep under the rear hub (m), pull: the tyres' best push as a share of
# its weight, went: metres in that second, says: how firm the rear wheels' reading says the patch is }.
func _stood_and_driven(soils: SoilTable, level: Level, rig: RigModel, x: float) -> Dictionary:
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	GroundStream.new(sim, level).load_all_around(x)
	sim.place_rig(RigPhysics.spec(rig), x)
	sim.set_selector(RigSim.SELECT_FIRST)
	sim.set_four_wheel_drive(true)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(120 * 4)
	var out := { "stands": -sim.ground_height(sim.rig_bodies()[6]), "says": sim.rig_readings()["stations"][0]["patch_firm"], "pull": 0.0 }
	var weight: float = sim.rig_readings()["mass"] * 9.81
	var from: float = sim.rig_bodies()[0]
	sim.set_drive(1.0, 0.0, false)
	for k in 120:
		sim.step_fixed(1)
		var pull := 0.0
		for station: Dictionary in sim.rig_readings()["stations"]:
			pull += station["thrust"]
		out["pull"] = maxf(out["pull"], pull / weight)
	out["went"] = sim.rig_bodies()[0] - from
	return out


# Jim's F2 of 2026-12-11 8:41 PM on a frozen lake: "we need chains and studs". On level ice the buggy pulls harder
# with studs and harder still with chains; the rig file keeps them; chains weigh.
func _studs_and_chains(rig: RigModel) -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	var ice := Level.new()
	ice.soil = soils.index_of("ice")
	var pulls := []
	for grip: String in ["", "studs", "chains"]:
		var shod := rig.copy()
		for station in shod.stations:
			station["grip"] = grip
		pulls.append(_stood_and_driven(soils, ice, shod, 50.0)["pull"])
	_check(pulls[1] > 1.4 * pulls[0] and pulls[2] > 1.25 * pulls[1],
			"on ice the buggy pulls %.2f of its weight on bare rubber, %.2f with studs, %.2f with chains" % pulls)
	var chained := rig.copy()
	chained.stations[0]["grip"] = "chains"
	var again := chained.copy()   # (copy goes through the rig file's data)
	_check(again.stations[0]["grip"] == "chains" and again.wheel_mass(0) > rig.wheel_mass(0) + 10.0,
			"chains are kept in the rig file and weigh (%.0f kg a wheel, was %.0f)" % [again.wheel_mass(0), rig.wheel_mass(0)])


func _wet_rock(rig: RigModel) -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	var rock := Level.new()
	rock.soil = soils.index_of("rock")
	var dry: float = _stood_and_driven(soils, rock, rig, 50.0)["pull"]
	soils.wet = 1.0
	var soaked: float = _stood_and_driven(soils, rock, rig, 50.0)["pull"]
	_check(soaked < 0.8 * dry, "on rock soaked by rain the buggy pulls %.2f of its weight, %.2f dry" % [soaked, dry])


func sim_hooked(sim: RigSim) -> bool:
	return sim.rig_readings()["winch"]["hooked"]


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
