class_name RiverCrossing
extends RefCounted
## A river across a drive, and the barge that carries a rig over it. The water stands level from bank to
## bank and is far too deep to ford. Each bank is cut down to a landing, and a flat steel barge lies nosed
## up to the landing the rig is on: a ramp let down onto the bank, its deck, and the ramp at its river end
## raised as a gate. The landing on each bank is solid to the physics all the time (a column of the soil
## "deck", which the ground's picture leaves out); the game draws the one barge where it is and carries
## the rig from the one landing to the other (BargeRide).
##
## Sizes are a small work barge's, by eye from pictures of cable ferries and pontoon barges, not measured.

const RAMP := 2.5        # metres of ramp let down from the deck to the bank
const DECK := 10.0       # of deck to stand on, at the least: see room_for
const DECK_SPARE := 1.2  # metres of deck more than the rig is long
const GATE := 0.3        # of raised ramp at the river end,
const GATE_UP := 1.0     # which stands this high above the deck: nothing rolls off into the river
const DECK_UP := 0.6     # the deck above the water
const BANK_UP := 0.3     # the water below the lower of its two banks
const DEPTH := 3.2       # the bed below the water, in midstream
const BOWL := 10.0       # run of each bank from its landing down to the bed
const GRADE := 0.3       # the steepest a bank's cutting down to its landing gets
const SHORTEST_RUN := 6.0
const CLEAR := 8.0       # open water there must be between the two landings for the river to be one

var from := 0.0      # the stretch of the drive the river has: its two banks as the land stood
var to := 0.0
var high_from := 0.0 # and how high the land stands at each
var high_to := 0.0
var level := 0.0     # the water's surface
var deck := 0.0      # the height of the barge's deck
var near := 0.0      # where the near bank's cutting reaches the height of the deck: the barge's ramp lands here
var far := 0.0       # and the far bank's


## The river between `from` and `to`, where the land stands `high_from` and `high_to`. It is full: the
## water stands just under its lower bank, whatever the map has for the ground between (a height map's
## pixels are too coarse to know a river's surface, and a river low in a wide bed of its own cuttings
## reads as a drain). Water that has a level of its own whatever its banks (the sea) is given as `stands`:
## it is no higher than that; and a flood stands where it stands, over its banks if it is higher: no lower
## than `flood`. Null if the two cuttings and landings leave no room for a river: a ford then.
static func fit(from: float, to: float, high_from: float, high_to: float, stands: float = INF, flood: float = -INF) -> RiverCrossing:
	var river := RiverCrossing.new()
	river.from = from
	river.to = to
	river.high_from = high_from
	river.high_to = high_to
	river.level = maxf(minf(minf(high_from, high_to) - BANK_UP, stands), flood)
	river.deck = river.level + DECK_UP
	river.near = from + maxf(SHORTEST_RUN, 1.5 * absf(high_from - river.deck) / GRADE)
	river.far = to - maxf(SHORTEST_RUN, 1.5 * absf(high_to - river.deck) / GRADE)
	return river if river.far - river.near >= 2.0 * berth() + CLEAR else null


## Metres of deck the barges of this drive have: enough for the rig they are to carry.
static var deck_long := DECK


## Have the barges long enough for a rig that is this long from end to end. Call before a drive's ground is
## made: the landings are part of it.
static func room_for(rig_long: float) -> void:
	deck_long = maxf(DECK, ceilf(2.0 * (rig_long + DECK_SPARE)) / 2.0)


## The length of a landing: ramp, deck and gate.
static func berth() -> float:
	return RAMP + deck_long + GATE


## The ground as it is driven: the banks' cuttings, the two landings, and the bed between.
func height(x: float) -> float:
	var inside := minf(x - near, far - x)
	if inside <= 0.0 or inside >= berth():
		return bank(x)
	return deck + (GATE_UP if inside >= RAMP + deck_long else 0.0)


## The top of the soil: under a landing, the bank going down into the water.
func bank(x: float) -> float:
	if x <= near:
		return lerpf(high_from, deck, smoothstep(from, near, x))
	if x >= far:
		return lerpf(high_to, deck, smoothstep(to, far, x))
	var inside := minf(x - near, far - x)
	var down := smoothstep(0.0, BOWL, inside)
	return deck - (DEPTH + DECK_UP) * down + down * (0.25 * sin(x * 0.13) + 0.1 * sin(x * 0.47 + 1.0))


## How thick the barge's deck stands on the soil at x: nothing but at the two landings.
func deck_over(x: float) -> float:
	return height(x) - bank(x)


## What the land shows of the river from the side: its banks and its water.
func surface(x: float) -> float:
	return maxf(bank(x), level)


## Whether x is out on the river: past the bank end of one landing and short of the other's.
func holds(x: float) -> bool:
	return x > near and x < far


## Whether x is in open water: on neither bank and neither landing.
func wet(x: float) -> bool:
	return x >= near + berth() and x <= far - berth()


## Where the barge's deck begins when it lies at the near bank, or at the far one.
func deck_from(at_far: bool) -> float:
	return far - RAMP - deck_long if at_far else near + RAMP


## How far the barge goes from the one bank to the other.
func ride() -> float:
	return deck_from(true) - deck_from(false)


## Dry land to set a rig down on: the bank nearer x, a little back from its landing.
func ashore(x: float) -> float:
	return near - 5.0 if x - near < far - x else far + 5.0
