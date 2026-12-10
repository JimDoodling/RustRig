class_name BargeRide
extends RefCounted
## The barges on a drive (one to a river, see RiverCrossing). A barge lies at the bank the rig is on. Once
## the rig is parked on its deck it goes over by itself: the ramp comes up, it crosses, and the ramp at the
## far end goes down onto the other bank. While it has the rig the physics stands still and the rig is
## carried as it stands (RigSim.carry_rig), so nothing on it stirs.

signal told(line: String)
signal cast_off(river: int)   # a barge has taken the rig and is setting off over that river

const STILL := 0.2         # m/s: slower than this the rig is parked
const PARKED_FOR := 0.8    # seconds parked before the barge casts off
const WHEEL_CLEAR := 0.3   # metres every wheel's centre must be in from the end of the deck it came aboard by
const RAMP_TAKES := 1.6    # seconds for a ramp to come up or go down
const RIDE_TAKES := 14.0   # seconds a crossing takes, as long as that is neither slower than SLOWEST
const SLOWEST := 6.0       # m/s
const FASTEST := 25.0      # nor faster than this: a kilometre of lake is not a week
const GATHERS := 3.0       # seconds to get to that speed, and to lose it
const LONG := 40.0         # seconds: a crossing longer than this at the barge's fastest (a strait, a wide lake) is not sat through:
const SEEN_OFF := 150.0    # the barge is watched this far out from the one bank,
const SEEN_IN := 250.0     # and this far in to the other; the water between is passed in one go (leapt)
const OPEN_WATER_SPEED := 5.0   # m/s the barge makes over that water, for the hours the crossing takes

enum { WAITING, CASTING_OFF, CROSSING, LANDING }

var rivers: Array[RiverCrossing] = []
var speed := 0.0            # m/s the barge is making along the drive, signed
var _at_far: Array[bool] = []   # for each river, the bank its barge lies at
var _state := WAITING
var _river := 0            # the river whose barge has the rig
var _way := 1.0
var _gone := 0.0           # metres of that crossing made
var _for := 0.0            # seconds in this state
var _parked := 0.0
var _by := 0               # the river the last question was nearest
var _said_trailer := false   # the driver has been told why the barge will not go with the trailer as it is
var _boarded := false      # the rig has been off the deck since the barge last landed: it does not leave again with a rig it has just brought
var leapt := 0.0           # metres of open water the barge has just passed in one go, signed: the caller lays the ground
                           # where the rig now is, passes the time it took (minutes_leapt), and sets this back to nothing


## Each barge begins at the bank the rig at x is nearer.
func setup(over: Array[RiverCrossing], x: float) -> void:
	rivers = over
	_by = 0
	wait_by(x)


## The rig has been set down at x (the drive begins, or it was put back on its wheels or hauled out of a
## river): each barge lies at the bank on the rig's side of its river, with no rig aboard.
func wait_by(x: float) -> void:
	_at_far.resize(rivers.size())
	for n in rivers.size():
		_at_far[n] = x > 0.5 * (rivers[n].near + rivers[n].far)
	_state = WAITING
	_boarded = false
	_parked = 0.0
	speed = 0.0


## Whether a barge has the rig: the physics stands still and nobody gets out.
func holding() -> bool:
	return _state != WAITING


## The river nearest x, or -1 if the drive has none. Rivers come in order along the drive and questions come
## in runs, so the last answer is looked at first.
func river_by(x: float) -> int:
	if rivers.is_empty():
		return -1
	while _by < rivers.size() - 1 and x > 0.5 * (rivers[_by].far + rivers[_by + 1].near):
		_by += 1
	while _by > 0 and x < 0.5 * (rivers[_by - 1].far + rivers[_by].near):
		_by -= 1
	return _by


## Where a river's barge has the start of its deck.
func deck_from(river: int) -> float:
	if river == _river and (_state == CROSSING or _state == LANDING):
		return rivers[river].deck_from(_way < 0.0) + _way * _gone
	return rivers[river].deck_from(_at_far[river])


## How far up a river's barge has its ramps (0 down on the bank, 1 raised): the one at its near-bank end, the one at its far-bank end.
func ramps(river: int) -> Vector2:
	var both := Vector2(1.0, 0.0) if _at_far[river] else Vector2(0.0, 1.0)
	if river != _river or _state == WAITING:
		return both
	var share := smoothstep(0.0, 1.0, _for / RAMP_TAKES)
	if _state == CROSSING:
		return Vector2.ONE
	var bank_end := 0 if (_way > 0.0) == (_state == CASTING_OFF) else 1   # casting off, the end it came aboard by; landing, the other
	both = Vector2.ONE
	both[bank_end] = share if _state == CASTING_OFF else 1.0 - share
	return both


## One step of the physics' clock. True while a barge has the rig: the caller leaves the physics unstepped.
func step(sim: RigSim, delta: float) -> bool:
	if rivers.is_empty():
		return false
	if _state == WAITING:
		_wait(sim, delta)
		return _state != WAITING
	_for += delta
	var river := rivers[_river]
	if _state == CASTING_OFF:
		if _for >= RAMP_TAKES:
			_state = CROSSING
	elif _state == CROSSING:
		var whole := river.ride()
		var cruise := clampf(whole / RIDE_TAKES, SLOWEST, FASTEST)
		var gather := cruise / GATHERS
		if whole > LONG * FASTEST and _gone >= SEEN_OFF and whole - _gone > SEEN_IN + 1.0:
			var over := whole - _gone - SEEN_IN
			sim.carry_rig(_way * over, 0.0, false)
			_gone += over
			leapt = _way * over
		var wanted := minf(cruise, sqrt(2.0 * gather * maxf(whole - _gone, 0.0)) + 0.2)
		var pace := move_toward(absf(speed), wanted, gather * delta)
		var step := minf(pace * delta, whole - _gone)
		sim.carry_rig(_way * step, 0.0, false)
		_gone += step
		speed = _way * pace
		if _gone >= whole:
			speed = 0.0
			_at_far[_river] = _way > 0.0
			_state = LANDING
			_for = 0.0
	elif _for >= RAMP_TAKES:
		_state = WAITING
		_boarded = false
		_parked = 0.0
		told.emit("Across.  Drive off when you are ready")
	return true


# For `all`: whether every wheel of these bodies (RigSim.rig_bodies' layout) is on the deck, clear of the
# ramp it came up, which is about to lift (the gate at the other end stops it there). Otherwise: whether
# any of them is on the deck or its ramp at all.
func _on_deck(bodies: PackedFloat64Array, deck: float, at_far: bool, all: bool) -> bool:
	var any := false
	var every := bodies.size() >= 13
	for wheel in range(6, bodies.size(), 10):
		var in_from_ramp: float = deck - bodies[wheel] if at_far else bodies[wheel] - deck
		every = every and in_from_ramp >= WHEEL_CLEAR and in_from_ramp <= RiverCrossing.deck_long
		any = any or (in_from_ramp >= -RiverCrossing.RAMP and in_from_ramp <= RiverCrossing.deck_long)
	return every if all else any


## The minutes a leap of open water took the barge.
func minutes_leapt() -> float:
	return absf(leapt) / OPEN_WATER_SPEED / 60.0


func _wait(sim: RigSim, delta: float) -> void:
	var bodies := sim.rig_bodies()
	if bodies.size() < 13:
		return   # no rig, or one with no wheels
	var at := river_by(bodies[0])
	var deck := deck_from(at)
	if _at_far[at]:
		deck += RiverCrossing.deck_long   # at the far bank the barge lies the other way about: its ramp is at this end
	var aboard := _on_deck(bodies, deck, _at_far[at], true)
	if aboard and sim.has_trailer():
		# a trailer on the hitch goes over with the rig (RigSim.carry_rig): all its wheels on the deck too. One
		# let off the hitch stays on the bank: it may not be left standing on the deck as the barge goes
		for i in sim.trailer_count():
			var pulled := sim.towing(i)
			var on_deck := _on_deck(sim.trailer_bodies(i), deck, _at_far[at], pulled)
			if pulled == on_deck:
				continue
			if pulled and _boarded and absf(sim.rig_readings()["speed"]) <= STILL and not _said_trailer:
				_said_trailer = true
				told.emit("The trailer is not all on the barge yet: pull further on" if sim.trailer_count() == 1 else "The trailers are not all on the barge yet: pull further on")
			elif not pulled and not _said_trailer:
				_said_trailer = true
				told.emit("A trailer is off the hitch on the barge: hitch it (C) or leave it on the bank")
			aboard = false
			break
	if not aboard:
		_boarded = true
		_parked = 0.0
		return
	_said_trailer = false
	if not _boarded or absf(sim.rig_readings()["speed"]) > STILL:
		_parked = 0.0
		return
	_parked += delta
	if _parked >= PARKED_FOR:
		_state = CASTING_OFF
		_river = at
		_way = -1.0 if _at_far[at] else 1.0
		_gone = 0.0
		_for = 0.0
		speed = 0.0
		told.emit("The barge is taking you over")
		cast_off.emit(at)
