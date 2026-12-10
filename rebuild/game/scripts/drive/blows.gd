class_name Blows
extends RefCounted
## What the ground does to a rig's frame as it is driven. Each physics step it takes the blows the physics
## reports: a hard enough one bends the frame (RigBend says how), a lighter one, or a slide along the
## ground, scrapes it. The bent shape is handed back to the physics, and the same damage is done to every
## copy of the rig it was given: the one on the drive and the one the player keeps. A bend can break what
## the frame carries (RigHarm says what): that is told to the driver, and held broken in the physics.
## It also takes what the physics says has broken with no help from the frame (a tyre cut on its rim, a
## coilover that has lost its oil, a shaft twisted in two, a winch rope parted), marks that on the rigs
## too, and does the mending a driver on foot can do by the road.

const SCRAPE_FLOOR := 3000.0         # N: a touch lighter than this leaves no mark
const SCRAPE_PER_J := 1.0 / 3000.0   # m of bare steel for each joule a blow lands
const SCRAPE_PRESS := 40000.0        # N: pressed this hard, a metre's slide leaves a metre of bare steel
const SCRAPE_SHOWS := 0.03           # m of scrape before it shows
const SCRAPE_CELL := 0.1             # m: scrapes this near each other add up to one
const BLOW_CELL := 0.25              # m: hard hits this near each other, a step or two apart, are one blow still landing
const BLOW_LASTS := 3                # physics steps

var bends := 0     # how many times the frame has given since the drive began
var breaks := 0    # how many tyres, coilovers and shafts have gone since the drive began
var hardest := 0.0 # N, the hardest blow so far
var news := PackedStringArray()   # what is broken that the driver has not been told yet, a plain line each (see tell)
var tuning := DamageTuning.new()  # how easily the rig is hurt: set it with retune

var _sim: RigSim
var _rigs: Array[RigModel]
var _built: Array[RigModel] = []   # each rig as it was built, to measure its bends from
var _bends_at := 0.0   # N: no blow lighter than this bends anything on the rig
var _scraped := {}     # m of scrape gathering at each spot (by SCRAPE_CELL) that does not show yet
var _told := {}        # the lines the driver has been given
var _landing := {}     # blows still landing, by BLOW_CELL: [the step last felt, J brought and not yet spent, whether the steel has given]
var _step := 0
var _landed := 0       # what land() has done that take() has not yet told of


## rigs: the rig the physics is driving first, then any other copy of it that should take the same damage.
func _init(sim: RigSim, rigs: Array[RigModel]) -> void:
	_sim = sim
	_rigs = rigs
	for rig in rigs:
		_built.append(rig.as_built())
	# a frame that has already folded somewhere gives to less than one fresh from the workshop
	_bends_at = RigBend.weakest(_built[0]) * RigBend.FLATTENED
	sim.set_hit_floor(SCRAPE_FLOOR)
	sim.take_hits()
	_note_broken()   # a rig that sets off with something broken says so


## Take the player's damage settings, and hand the physics its share of them (tyres, coilovers, shafts).
func retune(to: DamageTuning) -> void:
	tuning = to
	var live := 1.0 if to.on else 0.0   # the physics breaks nothing whose strength is 0
	_sim.set_break_strength(live * to.holds("tyres"), live * to.holds("coilovers"), live * to.holds("shafts"), live * to.holds("tracks"))


## Call after every physics step. 0: nothing happened; 1: the rig was scraped; 2: its frame bent.
func take() -> int:
	var hits := _sim.take_hits()
	_step += 1
	if _landing.size() > 32:
		_landing.clear()
	var done := _landed
	_landed = 0
	for k in range(0, hits.size(), 8):
		done = maxi(done, _land(Vector2(hits[k + 1], hits[k + 2]), Vector2(hits[k + 3], hits[k + 4]), hits[k + 5], hits[k + 6], hits[k + 7]))
	if done == 2:
		_bent()
	var breaks := _sim.take_breaks()
	for k in range(0, breaks.size(), 3):
		_broke(int(breaks[k]), int(breaks[k + 1]), breaks[k + 2])
		done = maxi(done, 1)
	return done


# The physics says something at a wheel station has broken: mark it on every copy of the rig.
func _broke(station: int, kind: int, how_much := 0.0) -> void:
	if kind == RigSim.BREAK_ANCHOR:   # nothing on the rig is the worse for it
		news.append("The winch anchor pulled out of the ground")
		return
	if kind == RigSim.BREAK_HITCH:   # the trailer has gone; the hitch is as good as ever
		news.append("The trailer tore off the hitch")
		return
	breaks += 1
	if kind == RigSim.BREAK_TRACK_THROWN or kind == RigSim.BREAK_TRACK_SNAPPED:
		for rig in _rigs:
			rig.track_off = "thrown" if kind == RigSim.BREAK_TRACK_THROWN else "snapped"
		_note_broken()
		news.append(RigTrack.why_off(_rigs[0], kind == RigSim.BREAK_TRACK_THROWN, how_much))
		return
	if kind == RigSim.BREAK_ROPE:
		for rig in _rigs:
			RigWinch.part_rope(rig)
		_note_broken()
		return
	for rig in _rigs:
		if station >= rig.stations.size():
			continue
		var at := rig.stations[station]
		match kind:
			RigSim.BREAK_TYRE:
				at["flats"] = mini(at["flats"] + 1, RigWeights.WHEELS_PER_AXLE)
			RigSim.BREAK_COILOVER:
				at["blown"] = mini(at["blown"] + 1, SpringFit.COILOVERS_PER_AXLE)
			RigSim.BREAK_SHAFT:
				at["snapped"] = true
	_note_broken()


## Do a job by the road (one of RigHarm.jobs for the rig being driven) on every copy of the rig and in the
## physics. "" if it is done, else why it cannot be.
func mend(job: Dictionary) -> String:
	if job["cannot"] != "":
		return job["cannot"]
	if not RigHarm.mend(_rigs[0], _built[0], job):
		return "it cannot be done"
	for i in range(1, _rigs.size()):
		RigHarm.mend(_rigs[i], _built[i], job)
	var station: int = job["station"]
	match job["what"]:
		"wheel":
			_sim.set_fault(station, RigSim.BREAK_TYRE, _rigs[0].stations[station]["flats"])
		"coilover":
			_sim.set_fault(station, RigSim.BREAK_COILOVER, _rigs[0].stations[station]["blown"])
		"shaft":
			_sim.set_axle_driven(station, not _rigs[0].stations[station]["shaft_out"])
		"track":
			_sim.set_track_off(_rigs[0].track_off != "")
	_told.clear()   # what is still broken is still known
	for line in RigHarm.words(_rigs[0]):
		_told[line] = true
	return ""


## Land one blow on the frame, as the physics would report it: where (rig metres), the way it pushes (unit
## length), N at its hardest, J of work, m of slide. Returns what take() would, and the next take() tells
## of it as well.
func land(at: Vector2, push: Vector2, force: float, work: float, slide := 0.0) -> int:
	_step += 1
	var done := _land(at, push, force, work, slide)
	if done == 2:
		_bent()
	_landed = maxi(_landed, done)
	return done


func _land(at: Vector2, push: Vector2, force: float, work: float, slide: float) -> int:
	hardest = maxf(hardest, force)
	if not tuning.on:
		return 0
	var op := {}
	# a frame set twice as strong feels a blow as half the blow: its steel gives at twice the force and
	# soaks up twice the work for the same bend
	var holds := tuning.holds("frame")
	var felt := 1.0 / holds if holds > 0.0 else 0.0   # one that never gives feels nothing
	if felt > 0.0 and force * felt >= _bends_at:
		# a blow takes a few steps to land: what its earlier steps brought and did not spend is still behind it
		var spot := Vector2i((at / BLOW_CELL).round())
		var landing: Array = _landing.get(spot, [0, 0.0, false])
		if _step - landing[0] > BLOW_LASTS:
			landing = [0, 0.0, false]
		op = RigBend.blow(_rigs[0], at, push, force * felt, (work + landing[1]) * felt, landing[2])
		_landing[spot] = [_step, work + landing[1], false] if op.is_empty() else [_step, 0.0, true]
	if op.is_empty():
		var cell := Vector2i((at / SCRAPE_CELL).round())
		var gathered: float = _scraped.get(cell, 0.0) + work * SCRAPE_PER_J + slide * force / SCRAPE_PRESS
		if gathered < SCRAPE_SHOWS:
			_scraped[cell] = gathered
			return 0
		_scraped.erase(cell)
		op = RigBend.scrape(_rigs[0], at, gathered)
		if op.is_empty():
			return 0
	for rig in _rigs:
		RigBend.apply(rig, op)
	if op["what"] != "bend":
		return 1
	bends += 1
	return 2


# The frame has bent: see what that has broken, and give the physics the new shape.
func _bent() -> void:
	var broke := false
	for i in _rigs.size():
		broke = RigHarm.take_stock(_rigs[i], _built[i]) or broke
	if broke:
		_note_broken()
	var shape := RigPhysics.shape(_rigs[0])
	_sim.reshape_rig(shape[0], shape[1])


## Call before every physics step: what is broken stays broken, whatever the driver asks of it. A dead
## engine gets no spark, and a shaft that is out of line turns no axle.
func hold() -> void:
	if _told.is_empty():
		return
	if not RigHarm.engine_runs(_rigs[0]):
		_sim.set_ignition(false)
	for i in _rigs[0].stations.size():
		if _rigs[0].stations[i]["shaft_out"] or _rigs[0].stations[i]["snapped"]:
			_sim.set_axle_driven(i, false)


## What has broken since this was last asked, in plain words for the driver ("" if nothing has).
func tell() -> String:
	var said := ".  ".join(news)
	news.clear()
	return said


## Say again what is stopping the rig, if anything is.
func remind() -> void:
	if not _told.is_empty() and not RigHarm.engine_runs(_rigs[0]):
		_told.clear()
		_note_broken()


func _note_broken() -> void:
	for line in RigHarm.words(_rigs[0]):
		if not _told.has(line):
			_told[line] = true
			news.append(line)
