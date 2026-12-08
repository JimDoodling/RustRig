class_name TerrainDetail
extends RefCounted
## The small shapes of the ground that no map shows: bumps, rock ledges, washouts (see Washouts), dunes and mounds. Each
## is a term with its own size; the same x always gives the same ground. A shape shorter than BUMP_LIMIT is a bump (ripples,
## corrugations, stones); anything longer is a hump (rolls, dunes, ledges, washouts). The two can be made
## taller or flatter separately, and the bumps closer or further apart.

enum { ROLL, LEDGES, WASHOUTS, DUNES, MOUNDS }
const KINDS := { "roll": ROLL, "ledges": LEDGES, "washouts": WASHOUTS, "gullies": WASHOUTS, "dunes": DUNES, "mounds": MOUNDS }   # gullies: the washouts' old name
const BUMP_LIMIT := 5.0  # metres
const KNOT_SHIFT := 0.25 # how far a roll's knots stand off their even places, as a share of the roll's length

var _terms: Array[Dictionary] = []
var _seed := 0
const DUNE_FIELD := 5.0       # dunes to a field of big ones or of small ones, on the whole
const DUNE_FIELD_LOW := 0.35  # in the lowest field no dune is taller than this share of the way from the lowest to the tallest

var _from := -INF  # the stretch of ground the shapes lie on: a dune stands only where the whole of it fits,
var _to := INF     # because a dune cut off at the edge of its sand would end in a wall


## terms: rows like { "kind": "roll", "height": 0.25, "length": 18 } (see data/route_ground.json).
## from, to: where the ground these shapes lie on begins and ends, if it does.
## water_runs: where water runs across the ground, if the ground knows (see Washouts).
func _init(terms: Array, seed: int, from: float = -INF, to: float = INF, water_runs: Callable = Callable()) -> void:
	_seed = seed
	_from = from
	_to = to
	for term: Dictionary in terms:
		if not KINDS.has(term["kind"]):
			push_error("Unknown kind of ground detail '%s'" % term["kind"])
			continue
		var row := term.duplicate()
		row["kind"] = KINDS[term["kind"]]
		if row["kind"] == WASHOUTS:
			row["washouts"] = Washouts.new(term, seed + _terms.size() * 7919, water_runs)
		if row["kind"] == DUNES:
			if _dune_run(row, row["height"]) > row["spacing"]:
				push_error("The tallest dune is %.0f m long: longer than the %.0f m from one dune to the next" % [_dune_run(row, row["height"]), row["spacing"]])
		_terms.append(row)


## Metres above or below the smooth ground at x. bumps and humps multiply the heights of the small and the
## large shapes; bump_spacing multiplies the length of the small ones. A dune goes by `dunes` and not by
## humps: humps may change from place to place along the ground, and a dune that grew along its own length
## would be bent out of shape, its slip face steeper than sand stands.
func height(x: float, bumps: float = 1.0, bump_spacing: float = 1.0, humps: float = 1.0, dunes: float = humps) -> float:
	var y := 0.0
	for i in _terms.size():
		var term := _terms[i]
		var seed := _seed + i * 7919
		match term["kind"]:
			ROLL:
				if term["length"] < BUMP_LIMIT:
					y += bumps * term["height"] * (_roll(term, x / (term["length"] * bump_spacing), seed) - 0.5)
				else:
					y += humps * term["height"] * (_roll(term, x / term["length"], seed) - 0.5)
			LEDGES:
				# a smooth rise cut into flat treads with short steep risers between them
				var steps: float = term["steps"]
				var level := noise(x / term["length"], seed) * steps
				var tread := floorf(level)
				var riser: float = term["riser"]
				y += humps * term["height"] * ((tread + smoothstep(0.5 - riser, 0.5 + riser, level - tread)) / steps - 0.5)
			WASHOUTS:
				y -= humps * term["washouts"].depth(x)
			DUNES:
				y += _dune(term, x, seed, dunes)
			MOUNDS:
				y += humps * _mound(term, x, seed)
	return y


## How thick the soil washed onto a washout's bed lies at x, in metres (nothing off the beds), and which soil
## it is ("" if the washouts' beds are the ground's own soil).
func bed(x: float) -> float:
	var thick := 0.0
	for term in _terms:
		if term["kind"] == WASHOUTS:
			thick += term["washouts"].bed(x)
	return thick


func bed_soil() -> String:
	for term in _terms:
		if term["kind"] == WASHOUTS and term["washouts"].bed_soil != "":
			return term["washouts"].bed_soil
	return ""


## The washouts whose lowest point lies between two x, in order (see Washouts.between).
func washouts(from: float, to: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for term in _terms:
		if term["kind"] == WASHOUTS:
			found.append_array(term["washouts"].between(from, to))
	return found


## The furthest above or below the smooth ground a set of terms can reach, with the same multipliers.
static func tallest(terms: Array, bumps: float, humps: float, dunes: float = humps) -> float:
	var most := 0.0
	for term: Dictionary in terms:
		match String(term["kind"]):
			"roll":
				most += 0.5 * float(term["height"]) * (bumps if term["length"] < BUMP_LIMIT else humps)
			"ledges":
				most += 0.5 * float(term["height"]) * humps
			"washouts", "gullies":
				most += Washouts.deepest(term) * humps
			"dunes":
				most += minf(float(term["height"]) * dunes, _dune_fitting(term))
			"mounds":
				most += float(term["height"]) * humps
	return most


# A train of dunes, all blown the same way: the wind comes from behind, so each is climbed up its long
# windward side and left down its slip face. The ground is cut into cells `spacing` long. A cell has a
# dune or, by chance, is left flat; a dune is somewhere between `least` and `height` tall and lies anywhere
# in its cell that the whole of it fits, so crests come at uneven distances. The windward side is an S:
# level at the foot and at the crest, as steep as windward_deg half way up. The slip face is a straight
# slope at slip_deg, rounded into the crest over `crest` metres of height and into the flat over `foot`.
# With `lowest`, the low ones go down to that; under `least` a dune's corners are rounded less, in proportion.
# No part of a dune is steeper than its slip face. `humps` makes a dune taller or lower and longer or
# shorter with it, so its two sides keep their angles; no dune grows longer than its cell.
func _dune(term: Dictionary, x: float, seed: int, humps: float) -> float:
	var spacing: float = term["spacing"]
	var cell := floori(x / spacing)
	if _hash(cell * 3 + seed) >= term["chance"]:
		return 0.0
	# How tall: by chance, and by where it stands, for dunes come in fields of big ones and of small ones
	# (`fields` cells to a field on the whole). With humps over 1 they all grow together as far as the
	# tallest still fits its cell: cut off one by one at that height they would all stand the same.
	var field := float(cell) / DUNE_FIELD + 0.37 * (seed % 97)
	var among := lerpf(_hash(floori(field) * 7 + 3 + seed), _hash(floori(field) * 7 + 10 + seed), smoothstep(0.0, 1.0, field - floorf(field)))
	var share := clampf(_hash(cell * 3 + 1 + seed) * (DUNE_FIELD_LOW + (2.0 - 2.0 * DUNE_FIELD_LOW) * among), 0.0, 1.0)
	var high: float = lerpf(term.get("lowest", term["least"]), term["height"], share) * minf(humps, _dune_fitting(term) / term["height"])
	if high <= 0.0:
		return 0.0
	var run := _dune_run(term, high)
	var start := cell * spacing + (spacing - run) * _hash(cell * 3 + 2 + seed)
	if start < _from or start + run > _to:
		return 0.0
	var rounding := minf(high / term["least"], 1.0)   # a dune lower than the least has its corners rounded less, in proportion
	var climb: float = 0.5 * PI * high / tan(deg_to_rad(term["windward_deg"]))
	var up := high * (0.5 - 0.5 * cos(PI * clampf((x - start) / climb, 0.0, 1.0)))
	var slip: float = high + term["crest"] * rounding - (x - start - climb) * tan(deg_to_rad(term["slip_deg"]))
	return _lower(up, -_lower(-slip, 0.0, term["foot"] * rounding), term["crest"] * rounding)


# A rounded hump here and there: one to every `spacing` metres with the given chance, between `least` and
# `height` tall, the tallest `length` long and a lower one shorter, level where it meets the ground at each
# end. With `crack`, a cleft that wide and half as deep lies across its top, a little off its middle (the
# pressure ridge of a lava flow, split along its crest). It stands only where the whole of it fits.
func _mound(term: Dictionary, x: float, seed: int) -> float:
	var spacing: float = term["spacing"]
	var cell := floori(x / spacing)
	if _hash(cell * 3 + seed) >= term["chance"]:
		return 0.0
	var high := lerpf(term["least"], term["height"], _hash(cell * 3 + 1 + seed))
	var long: float = term["length"] * (0.6 + 0.4 * high / term["height"])
	var start := cell * spacing + (spacing - long) * _hash(cell * 3 + 2 + seed)
	if x <= start or x >= start + long or start < _from or start + long > _to:
		return 0.0
	var y := high * pow(sin(PI * (x - start) / long), 2.0)
	if term.has("crack"):
		var wide: float = term["crack"]
		var off := absf(x - start - long * (0.4 + 0.2 * _hash(cell * 3 + seed + 500009)))
		y -= 0.5 * wide * (1.0 - smoothstep(0.25 * wide, 0.5 * wide, off))
	return y


# How much ground a dune `high` tall takes up, from the foot of its windward side to the foot of its slip face.
static func _dune_run(term: Dictionary, high: float) -> float:
	var corners: float = (term["crest"] + term["foot"]) * minf(high / term["least"], 1.0)
	return 0.5 * PI * high / tan(deg_to_rad(term["windward_deg"])) + (high + corners) / tan(deg_to_rad(term["slip_deg"]))


# The tallest dune that fits in the `spacing` from one dune to the next.
static func _dune_fitting(term: Dictionary) -> float:
	var slip := tan(deg_to_rad(term["slip_deg"]))
	return (term["spacing"] - (term["crest"] + term["foot"]) / slip) / (0.5 * PI / tan(deg_to_rad(term["windward_deg"])) + 1.0 / slip)


# The lower of a and b, the corner where they cross rounded off over `round` of height. Its slope is
# never outside the two's own slopes.
static func _lower(a: float, b: float, round: float) -> float:
	var share := clampf(0.5 + 0.5 * (b - a) / round, 0.0, 1.0)
	return lerpf(b, a, share) - round * share * (1.0 - share)


# A roll's ground in 0..1: at uneven distances as the land lies, with `even` as a made track's is, or with
# `sharp` as a field of rubble is.
static func _roll(term: Dictionary, x: float, seed: int) -> float:
	if term.has("sharp"):   # broken rock: points and notches, straight from one to the next
		var cell := floori(x)
		return lerpf(_hash(cell + seed), _hash(cell + 1 + seed), x - cell)
	return noise(x, seed) if term.has("even") else rolling(x, seed)


## Rolling ground in 0..1 with a crest or a hollow to about every unit of x, at uneven distances: a smooth
## curve through chance heights at knots that stand up to KNOT_SHIFT off their even places. It is level only
## at its crests and hollows, and never goes above or below its knots. (noise() below is level at every one of
## its evenly spaced knots, which as ground reads as a row of even steps.)
static func rolling(x: float, seed: int) -> float:
	var cell := floori(x)
	var before := cell if x >= _knot(cell, seed) else cell - 1   # one knot stands in every unit of x: this one is the last before x
	var x0 := _knot(before - 1, seed)
	var x1 := _knot(before, seed)
	var x2 := _knot(before + 1, seed)
	var x3 := _knot(before + 2, seed)
	var y1 := _hash(before + seed)
	var y2 := _hash(before + 1 + seed)
	var run := x2 - x1
	var slope := (y2 - y1) / run
	var slope1 := _slope_through((y1 - _hash(before - 1 + seed)) / (x1 - x0), slope, x1 - x0, run)
	var slope2 := _slope_through(slope, (_hash(before + 2 + seed) - y2) / (x3 - x2), run, x3 - x2)
	var t := (x - x1) / run
	return y1 + t * (run * slope1 + t * (3.0 * (y2 - y1) - run * (2.0 * slope1 + slope2) + t * (2.0 * (y1 - y2) + run * (slope1 + slope2))))


# Where knot `n` of a roll stands.
static func _knot(n: int, seed: int) -> float:
	return n + 0.5 + KNOT_SHIFT * (2.0 * _hash(n + seed + 1000003) - 1.0)


# The slope of a smooth curve at a knot, from the slopes of the straight lines to the knots before and after
# it and how long those are: level at a crest or a hollow, and never so steep that the curve overshoots.
static func _slope_through(before: float, after: float, run_before: float, run_after: float) -> float:
	if before * after <= 0.0:
		return 0.0
	var weight := 2.0 * run_after + run_before
	var other := run_after + 2.0 * run_before
	return (weight + other) / (weight / before + other / after)


## Smooth noise in 0..1 with one bump per unit of x.
static func noise(x: float, seed: int) -> float:
	var cell := floorf(x)
	var t := x - cell
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(_hash(int(cell) + seed), _hash(int(cell) + 1 + seed), t)


static func _hash(n: int) -> float:
	n = (n ^ 61) ^ (n >> 16)
	n = (n * 9) & 0xffffffff
	n = n ^ (n >> 4)
	n = (n * 0x27d4eb2d) & 0xffffffff
	n = n ^ (n >> 15)
	return float(n & 0xffff) / 65535.0
