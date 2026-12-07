class_name TerrainDetail
extends RefCounted
## The small shapes of the ground that no map shows: bumps, rock ledges, washouts and dunes. Each is a term
## with its own size; the same x always gives the same ground. A shape shorter than BUMP_LIMIT is a bump (ripples,
## corrugations, stones); anything longer is a hump (rolls, dunes, ledges, washouts). The two can be made
## taller or flatter separately, and the bumps closer or further apart.

enum { ROLL, LEDGES, GULLIES, DUNES }
const KINDS := { "roll": ROLL, "ledges": LEDGES, "gullies": GULLIES, "dunes": DUNES }
const BUMP_LIMIT := 5.0  # metres

var _terms: Array[Dictionary] = []
var _seed := 0
var _from := -INF  # the stretch of ground the shapes lie on: a dune stands only where the whole of it fits,
var _to := INF     # because a dune cut off at the edge of its sand would end in a wall


## terms: rows like { "kind": "roll", "height": 0.25, "length": 18 } (see data/route_ground.json).
## from, to: where the ground these shapes lie on begins and ends, if it does.
func _init(terms: Array, seed: int, from: float = -INF, to: float = INF) -> void:
	_seed = seed
	_from = from
	_to = to
	for term: Dictionary in terms:
		if not KINDS.has(term["kind"]):
			push_error("Unknown kind of ground detail '%s'" % term["kind"])
			continue
		var row := term.duplicate()
		row["kind"] = KINDS[term["kind"]]
		if row["kind"] == GULLIES and row["width"] > 0.4 * row["every"]:
			push_error("A gully must be narrower than 0.4 of the distance between gullies")
		if row["kind"] == DUNES:
			row["rise"] = tan(deg_to_rad(row["windward_deg"]))
			row["fall"] = tan(deg_to_rad(row["slip_deg"]))
			if _dune_run(row, row["height"]) > row["spacing"]:
				push_error("The tallest dune is %.0f m long: longer than the %.0f m from one dune to the next" % [_dune_run(row, row["height"]), row["spacing"]])
		_terms.append(row)


## Metres above or below the smooth ground at x. bumps and humps multiply the heights of the small and the
## large shapes; bump_spacing multiplies the length of the small ones.
func height(x: float, bumps: float = 1.0, bump_spacing: float = 1.0, humps: float = 1.0) -> float:
	var y := 0.0
	for i in _terms.size():
		var term := _terms[i]
		var seed := _seed + i * 7919
		match term["kind"]:
			ROLL:
				if term["length"] < BUMP_LIMIT:
					y += bumps * term["height"] * (noise(x / (term["length"] * bump_spacing), seed) - 0.5)
				else:
					y += humps * term["height"] * (noise(x / term["length"], seed) - 0.5)
			LEDGES:
				# a smooth rise cut into flat treads with short steep risers between them
				var steps: float = term["steps"]
				var level := noise(x / term["length"], seed) * steps
				var tread := floorf(level)
				var riser: float = term["riser"]
				y += humps * term["height"] * ((tread + smoothstep(0.5 - riser, 0.5 + riser, level - tread)) / steps - 0.5)
			GULLIES:
				var every: float = term["every"]
				var cell := floori(x / every)
				if _hash(cell * 2 + seed) < term["chance"]:
					var centre: float = (cell + 0.2 + 0.6 * _hash(cell * 2 + 1 + seed)) * every
					var across: float = absf(x - centre) / (0.5 * term["width"])
					if across < 1.0:
						y -= humps * term["depth"] * (0.5 + 0.5 * cos(across * PI))
			DUNES:
				y += humps * _dune(term, x, seed)
	return y


## The furthest above or below the smooth ground a set of terms can reach, with the same multipliers.
static func tallest(terms: Array, bumps: float, humps: float) -> float:
	var most := 0.0
	for term: Dictionary in terms:
		match String(term["kind"]):
			"roll":
				most += 0.5 * float(term["height"]) * (bumps if term["length"] < BUMP_LIMIT else humps)
			"ledges":
				most += 0.5 * float(term["height"]) * humps
			"gullies":
				most += float(term["depth"]) * humps
			"dunes":
				most += float(term["height"]) * humps
	return most


# A train of dunes, all blown the same way: the wind comes from behind, so each is climbed up its long
# windward side and left down its slip face. The ground is cut into cells `spacing` long. A cell has a
# dune or, by chance, is left flat; a dune is somewhere between `least` and `height` tall and lies anywhere
# in its cell that the whole of it fits, so crests come at uneven distances. The windward side is an S:
# level at the foot and at the crest, as steep as windward_deg half way up. The slip face is a straight
# slope at slip_deg, rounded into the crest over `crest` metres of height and into the flat over `foot`.
# No part of a dune is steeper than its slip face.
func _dune(term: Dictionary, x: float, seed: int) -> float:
	var spacing: float = term["spacing"]
	var cell := floori(x / spacing)
	if _hash(cell * 3 + seed) >= term["chance"]:
		return 0.0
	var high := lerpf(term["least"], term["height"], _hash(cell * 3 + 1 + seed))
	var run := _dune_run(term, high)
	var start := cell * spacing + (spacing - run) * _hash(cell * 3 + 2 + seed)
	if start < _from or start + run > _to:
		return 0.0
	var climb: float = 0.5 * PI * high / term["rise"]
	var up := high * (0.5 - 0.5 * cos(PI * clampf((x - start) / climb, 0.0, 1.0)))
	var slip: float = high + term["crest"] - (x - start - climb) * term["fall"]
	return _lower(up, -_lower(-slip, 0.0, term["foot"]), term["crest"])


# How much ground a dune `high` tall takes up, from the foot of its windward side to the foot of its slip face.
static func _dune_run(term: Dictionary, high: float) -> float:
	return 0.5 * PI * high / term["rise"] + (high + term["crest"] + term["foot"]) / term["fall"]


# The lower of a and b, the corner where they cross rounded off over `round` of height. Its slope is
# never outside the two's own slopes.
static func _lower(a: float, b: float, round: float) -> float:
	var share := clampf(0.5 + 0.5 * (b - a) / round, 0.0, 1.0)
	return lerpf(b, a, share) - round * share * (1.0 - share)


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
