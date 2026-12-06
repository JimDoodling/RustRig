class_name TerrainDetail
extends RefCounted
## The small shapes of the ground that no map shows: bumps, rock ledges and washouts. Each is a term with
## its own size; the same x always gives the same ground. A shape shorter than BUMP_LIMIT is a bump (ripples,
## corrugations, stones); anything longer is a hump (rolls, dunes, ledges, washouts). The two can be made
## taller or flatter separately, and the bumps closer or further apart.

enum { ROLL, LEDGES, GULLIES }
const KINDS := { "roll": ROLL, "ledges": LEDGES, "gullies": GULLIES }
const BUMP_LIMIT := 5.0  # metres

var _terms: Array[Dictionary] = []
var _seed := 0


## terms: rows like { "kind": "roll", "height": 0.25, "length": 18 } (see data/route_ground.json).
func _init(terms: Array, seed: int) -> void:
	_seed = seed
	for term: Dictionary in terms:
		if not KINDS.has(term["kind"]):
			push_error("Unknown kind of ground detail '%s'" % term["kind"])
			continue
		var row := term.duplicate()
		row["kind"] = KINDS[term["kind"]]
		if row["kind"] == GULLIES and row["width"] > 0.4 * row["every"]:
			push_error("A gully must be narrower than 0.4 of the distance between gullies")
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
	return most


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
