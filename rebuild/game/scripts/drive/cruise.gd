class_name Cruise
extends RefCounted
## The game at the wheel, for a helper program that cannot keep pedals fresh for hours (RemoteCommands
## "cruise"). It holds a speed along the drive, comes down to a careful one at obstacles, pulls up on a
## barge's deck to be taken over, and sends for fuel when the tank is dry. Where it gets nowhere it does what
## a driver would, a step at a time: mend what can be mended, all wheels driven and low range, the lowest
## range in first, back up and take a run, stand the rig up again. Past that it gives the place up: the place
## is noted, and the rig is set down a little further on, or the cruise ends, as it was asked.
## It only says what it wants (pedals, switches, `asks`): RemoteDrive hands the pedals on, the drive does the rest.

const STILL_FOR := 5.0            # seconds without a metre made before the next thing is tried
const MADE := 1.0                 # that metre
const BACK_UP_FOR := 3.5          # seconds backing up before a run at it
const RUN_FOR := 5.0              # seconds of that run, at RUN_KMH whatever is in the way
const CLEAN_RUN := 40.0           # metres made without trouble before the tries start again from the first, and high range is taken back
const CARRY_PAST := 30.0          # metres on from a place given up that the rig is set down
const SAME_PLACE := 150.0         # metres: places given up nearer each other than this are one trouble
const OBSTACLE_SLOW_FROM := 6.0   # metres before an obstacle's start that the front wheels are down to the careful speed
const SLOWING := 2.5              # m/s2 it slows at for one: the faster it cruises, the sooner it begins
const LOOKS_AHEAD := 150.0        # metres ahead of the front wheels it is told of an obstacle
const EASY_TALL := 0.5            # metres: an obstacle taller or deeper than this is taken slower than the careful speed, by as much as it is taller,
const DEEP_LEAST := 0.35          # down to this share of the careful speed
const RUN_KMH := 18.0             # the speed of a run at a place it is stuck at (the cruising speed, if that is lower)
const DECK_SLOW_FROM := 25.0      # metres before a barge's deck it is down to DECK_SPEED
const DECK_SPEED := 2.2           # m/s
const DECK_NEAR := 0.3            # metres from the middle of the deck is on it
const FOOT_DOWN := 0.7            # the most the throttle is pressed further in a second: a foot squeezes, it does not stamp
const SLIP_ALLOWED := 0.5         # m/s the tyres may slip before the foot comes back, and
const SLIP_WITH_SPEED := 0.35     # as much again for each m/s the rig is making
const ENDING_MOST := 6.0          # seconds it brakes to pull up before it ends anyway (on a slope it may never stand still)
const FOOT_BACK := 1.6            # how fast it comes back while they slip more, in a second,
const FOOT_LEAST := 0.12          # and the least it comes back to
const NEWS_KEPT := 8

var on := false
var kmh := 30.0
var careful_kmh := 8.0
var until_x := INF                # game metres along the drive where it pulls up
var carry_on := true              # a place given up is passed, and the cruise goes on
var reports := true               # and a report is asked for there
var only_drives := false          # in the player's own game: nothing is mended, bought, reported or carried past by it; it drives, and ends where it cannot
var _ending_for := 0.0             # seconds it has been pulling up to end
var ended := ""                   # why the last cruise ended: "arrived", "stopped", "player", "stuck", "broken down"
var stuck: Array[Dictionary] = [] # the places given up on this drive: { at_m, where }
var news := PackedStringArray()   # what has happened, in words, not yet taken (take_news)
var last := PackedStringArray()   # and the last few of them, for the state
var go := 0.0
var back := 0.0
var brake := 0.0
var handbrake := false
var wants := {}                   # switches, as RemoteDrive.wants
var reset_asked := false
var asks: Array[Array] = []       # what it asks of the drive: ["fuel"], ["mend"], ["report", words], ["carry", to x]
var _ending := ""
var _mark_x := 0.0
var _still := 0.0
var _tries := 0
var _clean := 0.0                 # metres made since the last trouble
var _backing := 0.0
var _running := 0.0
var _shift_up := false            # high range is to be taken back at the next near standstill
var _rode := false                # a barge has just carried the rig: its deck is driven off, not pulled up on
var _trim := 0.0
var _foot := 0.0                  # the throttle as it is held
var _grip := 1.0                  # the most throttle the ground is taking without the wheels spinning
var _at := 0.0
var _fuel_asked := 0.0
var _hurt := false                # something on the rig is broken, and it has stopped for it


## Begin: hold `speed_kmh` to `to_x` (game metres; INF for as far as the drive goes).
func begin(speed_kmh: float, slow_kmh: float, to_x: float, x: float) -> void:
	on = true
	kmh = clampf(speed_kmh, 3.0, 120.0)
	careful_kmh = clampf(slow_kmh, 2.0, kmh)
	until_x = to_x
	ended = ""
	_ending = ""
	_ending_for = 0.0
	_mark_x = x
	_still = 0.0
	_tries = 0
	_clean = 0.0
	_backing = 0.0
	_running = 0.0
	_shift_up = false
	_rode = false
	_trim = 0.0
	_foot = 0.0
	_grip = 1.0
	_at = x
	_hurt = false
	wants = {}
	_say("Auto drive: %d km/h, %d at obstacles" % [roundi(kmh), roundi(careful_kmh)])


## (ended can also be "out of fuel", in the player's own game, where it sends for none.)
## Pull up and end, saying why ("stopped" when a helper asks). "player" ends at once: the player has the pedals.
func end(why: String) -> void:
	if not on:
		return
	if why == "player":
		_over(why)
	elif _ending == "":
		_ending = why
		_ending_for = 0.0


## One tick of the physics' clock. `now`: x, speed (m/s), slip (m/s the fastest slipping tyre slips), span (the rear and front wheels' x), carried (a barge
## has the rig), dry, broken (something on the rig is), obstacles (each ahead or under the rig as a Vector2: metres from the front wheels to it, 0 while a wheel is on it,
## and how tall or deep it stands), where (words for the place), and deck (the from and to of the barge's deck by the rig) if there is one.
func step(delta: float, now: Dictionary) -> void:
	if not on:
		return
	go = 0.0
	back = 0.0
	brake = 0.0
	handbrake = false
	var x: float = now["x"]
	var speed: float = now["speed"]
	_at = x
	if _ending != "":   # pulling up to end: braked, and over once still (or after a while, still or not)
		brake = 1.0
		_ending_for += delta
		if absf(speed) < 0.2 or _ending_for > ENDING_MOST or now["carried"]:
			_over(_ending)
		return
	if now["carried"]:
		_rode = true
		_mark_x = x
		_still = 0.0
		handbrake = true
		return
	if now["dry"] and only_drives:
		_ending = "out of fuel"
		return
	if now["dry"]:
		_fuel_asked -= delta
		if _fuel_asked <= 0.0:
			_fuel_asked = 4.0
			asks.append(["fuel"])
			_say("Out of fuel at %d m: fuel sent for" % roundi(x))
		handbrake = true
		_still = 0.0
		return
	if x >= until_x:
		_ending = "arrived"
		return
	# something has just broken: it pulls up and mends what the rig's spares and tools can, as a driver would
	# sooner than drive on a flat. What cannot be mended is driven on with, at the careful speed.
	if not now["broken"]:
		_hurt = false
	elif not _hurt:
		brake = 0.8
		_mark_x = x
		_still = 0.0
		if absf(speed) < 0.3:
			_hurt = true
			if only_drives:
				_say("Something broke at %d m (%s): driving on with care" % [roundi(x), now["where"]])
			else:
				asks.append(["mend"])
				_say("Something broke at %d m (%s): stopped to mend what can be mended" % [roundi(x), now["where"]])
		return
	var target := kmh / 3.6
	if _hurt:
		target = minf(target, careful_kmh / 3.6)
	if _running > 0.0:
		_running -= delta
		target = minf(target, RUN_KMH / 3.6)   # a run at it, not a ram: the frame is to live through it
	else:
		# down to the careful speed by the time the front wheels are there, slowing as a driver who saw it coming
		for one: Vector2 in now["obstacles"]:
			var careful := careful_kmh / 3.6 * (clampf(EASY_TALL / one.y, DEEP_LEAST, 1.0) if one.y > EASY_TALL else 1.0)
			var room := maxf(one.x - OBSTACLE_SLOW_FROM, 0.0)
			target = minf(target, sqrt(careful * careful + 2.0 * SLOWING * room))
	if now.has("deck"):
		var deck: Vector2 = now["deck"]
		var span: Vector2 = now["span"]
		var middle := 0.5 * (span.x + span.y)
		var off := 0.5 * (deck.x + deck.y) - middle   # metres still to go to the middle of the deck
		if _rode:
			_rode = span.x <= deck.y + 0.5   # until the last wheel is off its far end
		elif middle > deck.x - DECK_SLOW_FROM and middle < deck.y:
			_still = 0.0
			_mark_x = x
			if absf(off) <= DECK_NEAR:   # on it: parked, the barge casts off
				brake = 1.0
				handbrake = absf(speed) < 0.3
				return
			if off < 0.0:   # gone past the middle: back a little
				back = 0.35
				return
			target = minf(target, clampf(1.2 * off, 0.5, DECK_SPEED))
	if _shift_up:
		target = 0.0
		if absf(speed) < 1.0:
			_shift_up = false
			wants["range"] = "high"
			wants.erase("selector")
	if _backing > 0.0:
		_backing -= delta
		back = 0.7
		_mark_x = x
		if _backing <= 0.0:
			_running = RUN_FOR
		return
	var short := target - speed
	if short >= -1.0:
		# spinning wheels dig a rig in: the foot comes back until they bite, and goes down again as they hold
		var slipping: bool = float(now["slip"]) > SLIP_ALLOWED + SLIP_WITH_SPEED * absf(speed)
		_grip = clampf(_grip - FOOT_BACK * delta if slipping else _grip + 0.4 * delta, FOOT_LEAST, 1.0)
		_trim = clampf(_trim + 0.12 * short * delta, 0.0, 0.8) if not slipping else _trim
		_foot = minf(move_toward(_foot, clampf(0.3 * short + _trim, 0.0, 1.0), FOOT_DOWN * delta), _grip)
		go = _foot
	else:
		_trim = maxf(_trim - 0.3 * delta, 0.0)
		_foot = 0.0
		brake = clampf(0.25 * (-short - 1.0) + 0.1, 0.0, 0.9)
	if target <= 0.0:
		return
	if x - _mark_x >= MADE:
		_clean += x - _mark_x
		_mark_x = x
		_still = 0.0
		if _clean >= CLEAN_RUN and _tries > 0:
			_tries = 0
			_shift_up = wants.get("range", "high") != "high"
	else:
		_mark_x = minf(_mark_x, x)   # slid back: the metre is to be made from here
		_still += delta
		if _still >= STILL_FOR:
			_still = 0.0
			_clean = 0.0
			_try_next(now)


## What the state tells of it.
func told() -> Dictionary:
	return { "on": on, "kmh": kmh, "careful_kmh": careful_kmh, "to_m": until_x if until_x < INF else -1.0, "ended": ended, "tries": _tries,
			"given_up": stuck.size(), "last": Array(last) }


## What has happened since this was last asked, in words.
func take_news() -> PackedStringArray:
	var out := news
	news = PackedStringArray()
	return out


func _try_next(now: Dictionary) -> void:
	var x: float = now["x"]
	_tries += 1
	match _tries:
		1:
			wants["four_wheel"] = true
			wants["range"] = "low"
			var mends: bool = now["broken"] and not only_drives
			if mends:
				asks.append(["mend"])
			_say("Getting nowhere at %d m (%s): %sall wheels driven, low range" % [roundi(x), now["where"], "mending what can be mended, " if mends else ""])
		2:
			wants["range"] = "crawl"   # low again in a transfer case with no deeper one
			wants["selector"] = "first"
			_say("Still at %d m: the lowest range, held in first" % roundi(x))
		3:
			_backing = BACK_UP_FOR
			_say("Still at %d m: backing up for a run at it" % roundi(x))
		4:
			reset_asked = true
			_running = RUN_FOR
			_say("Still at %d m: the rig stood up again where it is" % roundi(x))
		_:
			_give_up(now)


func _give_up(now: Dictionary) -> void:
	var x: float = now["x"]
	var near := 0
	for place in stuck:
		if absf(place["at_m"] - x) <= SAME_PLACE:
			near += 1
	stuck.append({ "at_m": snappedf(x, 0.1), "where": now["where"] })
	var words := "Auto drive could not get past %d m (%s)%s" % [roundi(x), now["where"], ", with things broken on the rig" if now["broken"] else ""]
	if reports and not only_drives:
		asks.append(["report", words])
	if only_drives:
		_say(words + ": stuck")
		_ending = "stuck"
	elif now["broken"] and near >= 1:
		_say(words + ": broken down")
		_ending = "broken down"
	elif not carry_on or near >= 2:
		_say(words + ": stuck")
		_ending = "stuck"
	else:
		_tries = 0
		_shift_up = false
		wants["range"] = "high"   # set down afresh, it sets off as it first did
		wants.erase("selector")
		asks.append(["carry", x + CARRY_PAST])
		_say(words + ": set down %d m further on" % roundi(CARRY_PAST))


func _over(why: String) -> void:
	on = false
	ended = why
	_ending = ""
	_ending_for = 0.0
	go = 0.0
	back = 0.0
	brake = 0.0
	handbrake = false
	wants = {}
	_say("Auto drive ended at %d m: %s" % [roundi(_at), why])


## Something done for it that belongs with its news (what a mend it asked for did).
func note(words: String) -> void:
	_say(words)


func _say(words: String) -> void:
	news.append(words)
	last.append(words)
	if last.size() > NEWS_KEPT:
		last = last.slice(last.size() - NEWS_KEPT)
