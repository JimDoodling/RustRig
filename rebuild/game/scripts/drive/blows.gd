class_name Blows
extends RefCounted
## What the ground does to a rig's frame as it is driven. Each physics step it takes the blows the physics
## reports: a hard enough one bends the frame (RigBend says how), a lighter one, or a slide along the
## ground, scrapes it. The bent shape is handed back to the physics, and the same damage is done to every
## copy of the rig it was given: the one on the drive and the one the player keeps.

const SCRAPE_FLOOR := 3000.0         # N: a touch lighter than this leaves no mark
const SCRAPE_PER_J := 1.0 / 3000.0   # m of bare steel for each joule a blow lands
const SCRAPE_PRESS := 40000.0        # N: pressed this hard, a metre's slide leaves a metre of bare steel
const SCRAPE_SHOWS := 0.03           # m of scrape before it shows
const SCRAPE_CELL := 0.1             # m: scrapes this near each other add up to one

var bends := 0     # how many times the frame has given since the drive began
var hardest := 0.0 # N, the hardest blow so far

var _sim: RigSim
var _rigs: Array[RigModel]
var _bends_at := 0.0   # N: no blow lighter than this bends anything on the rig
var _scraped := {}     # m of scrape gathering at each spot (by SCRAPE_CELL) that does not show yet


## rigs: the rig the physics is driving first, then any other copy of it that should take the same damage.
func _init(sim: RigSim, rigs: Array[RigModel]) -> void:
	_sim = sim
	_rigs = rigs
	_bends_at = RigBend.weakest(rigs[0])
	sim.set_hit_floor(SCRAPE_FLOOR)
	sim.take_hits()


## Call after every physics step. 0: nothing happened; 1: the rig was scraped; 2: its frame bent.
func take() -> int:
	var hits := _sim.take_hits()
	var done := 0
	for k in range(0, hits.size(), 8):
		var at := Vector2(hits[k + 1], hits[k + 2])
		var force := hits[k + 5]
		var work := hits[k + 6]
		hardest = maxf(hardest, force)
		var op := {}
		if force >= _bends_at:
			op = RigBend.blow(_rigs[0], at, Vector2(hits[k + 3], hits[k + 4]), force, work)
		if op.is_empty():
			var cell := Vector2i((at / SCRAPE_CELL).round())
			var gathered: float = _scraped.get(cell, 0.0) + work * SCRAPE_PER_J + hits[k + 7] * force / SCRAPE_PRESS
			if gathered < SCRAPE_SHOWS:
				_scraped[cell] = gathered
				continue
			_scraped.erase(cell)
			op = RigBend.scrape(_rigs[0], at, gathered)
			if op.is_empty():
				continue
			done = maxi(done, 1)
		else:
			done = 2
			bends += 1
		for rig in _rigs:
			RigBend.apply(rig, op)
	if done == 2:
		var shape := RigPhysics.shape(_rigs[0])
		_sim.reshape_rig(shape[0], shape[1])
	return done
