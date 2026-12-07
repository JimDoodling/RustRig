class_name Washouts
extends RefCounted
## The washouts along a stretch of ground: where running water has cut it (one term of a surface's detail:
## see TerrainDetail and data/route_ground.json). No two are alike. A washout has two banks, each curved
## from lip to toe and one usually the steeper (the cut bank), a bed that sags a little towards the cut
## bank, and sometimes a low shoulder of dirt outside a lip; some are wide shallow swales instead. They come
## in groups, each group in a long gentle hollow that the ground eases down into, with long clean ground
## between. Where the ground can say where water runs (a route knows the low points of its ground and the
## creek lines of its map) they lie there, with a stray one elsewhere now and then; where it cannot, the
## groups fall by chance: a washout to about every `every` metres on the whole.

const CELL := 2.0   # the ground is dealt with in cells this many `every` long: a washout lies whole in one
const GAP := 1.0    # metres of whole ground at least between two washouts, and between a washout and its cell's end
# What a washout is drawn from. Widths and depths are shares of the term's own (least, most):
const DITCH_WIDE := Vector2(0.7, 2.0)
const DITCH_DEEP := Vector2(0.5, 1.6)
const SWALE_CHANCE := 0.25             # one in four is a swale: wide and shallow, its banks nearly alike
const SWALE_WIDE := Vector2(2.5, 5.0)
const SWALE_DEEP := Vector2(0.4, 0.9)
const BED := Vector2(0.15, 0.4)        # the bed's share of a ditch's width (a swale's is a third of that)
const CUT_BANK := Vector2(0.27, 0.47)  # the steeper bank's share of what the bed leaves for the two banks
const STEEPEST := Vector2(0.6, 1.0)    # the steepest its banks may be, as a share of the term's steepest_deg: not every cut bank is as steep as dirt stands
const CURVE := Vector2(0.7, 1.6)       # how a bank bends: under 1 it breaks away at the lip and runs out long at the toe, over 1 the other way
const SAG := 0.3                       # the most a bed rises from its lowest point to its far edge, as a share of the depth
const SHOULDER := 0.2                  # the tallest shoulder outside a lip, as a share of the depth (half the lips have none),
const SHOULDER_RUN := 0.4              # and how far out it runs, as a share of the width
const HOLLOW_DEEP := Vector2(0.3, 1.0)     # the hollow a group lies in: how deep, as a share of the term's depth,
const HOLLOW_REACH := Vector2(4.0, 14.0)   # how far it reaches before the group and beyond it, as a share of the width,
const HOLLOW_STEEPEST := 0.04              # and the steepest its sides may be (rise over run): one cramped by its cell's end is shallow
const PAIR_CHANCE := 0.3               # where water runs: two washouts close together, not one
const STRAY_CHANCE := 0.2              # and one in a cell where no water was found to run
const NO_GROUP := 0.35                 # where the ground cannot say: the chance a cell has no group of washouts,
const TWO_GROUPS := 0.2                # or has two; a group is one washout to five, mostly one or two
const KEYS: Array[String] = ["from", "lip", "toe", "toe_to", "lip_to", "to", "at"]   # a washout's places, from side to side, and its lowest

## Where water runs across the ground between two x, if the ground knows: a function (from, to) that gives
## [x, size (0 to 1), x, size ...].
var water_runs := Callable()
var bed_soil := ""          # the soil washed onto the beds ("" if they are the ground's own)

var _depth := 0.5
var _width := 5.0
var _cell_m := 600.0
var _steepest := 0.5        # the steepest any bank may be, as rise over run
var _bed_m := 0.0           # how thick the bed's own soil lies
var _seed := 0
var _cells := {}            # the washouts of each cell asked about so far, in order along the ground,
var _hollows := {}          # and the hollows they lie in: each { from, floor, floor_to, to, depth }


## term: { depth, width, every, steepest_deg, bed: { soil, thickness } } (see data/route_ground.json).
func _init(term: Dictionary, seed: int, where_water_runs: Callable = Callable()) -> void:
	_depth = term["depth"]
	_width = term["width"]
	_cell_m = CELL * term["every"] / term.get("chance", 1.0)   # `chance` is of the old gullies: one to every so many metres, as often as not
	_steepest = tan(deg_to_rad(term.get("steepest_deg", 30.0)))
	_seed = seed
	water_runs = where_water_runs
	if term.has("bed"):
		bed_soil = term["bed"]["soil"]
		_bed_m = term["bed"]["thickness"]
	if _width * SWALE_WIDE.y * (1.0 + 2.0 * SHOULDER_RUN) > 0.25 * _cell_m:
		push_error("Washouts %.0f m wide are too wide to come every %.0f m" % [_width, _cell_m / CELL])


## How far below the smooth ground a washout puts x, in metres (a shoulder puts it a little above).
func depth(x: float) -> float:
	var washout := _at(x)   # (which works out the cell's hollows too)
	var deep := 0.0
	for hollow: Dictionary in _hollows[floori(x / _cell_m)]:
		if x > hollow["from"] and x < hollow["to"]:
			var out := 0.0   # how far out of the hollow's floor x is, 0 to 1
			if x < hollow["floor"]:
				out = (hollow["floor"] - x) / (hollow["floor"] - hollow["from"])
			elif x > hollow["floor_to"]:
				out = (x - hollow["floor_to"]) / (hollow["to"] - hollow["floor_to"])
			deep = maxf(deep, hollow["depth"] * (0.5 + 0.5 * cos(PI * out)))
	return deep if washout.is_empty() else deep + _depth_in(washout, x)


## How thick the washed soil lies at x: on a washout's bed, thinning out up its banks (a swale has none).
func bed(x: float) -> float:
	if _bed_m <= 0.0:
		return 0.0
	var washout := _at(x)
	if washout.is_empty() or washout["swale"]:   # water spreads over a swale and leaves it its own soil
		return 0.0
	return _bed_m * smoothstep(0.5, 0.9, _depth_in(washout, x) / washout["depth"])


## The washouts whose lowest point lies between two x, in order: each { at (its lowest point), from, to (where
## the ground is first and last touched), lip, lip_to (the tops of its banks), toe, toe_to (the ends of its
## bed), depth (its own, without the hollow it lies in), swale, runs (how much water runs there, 0 to 1: 0 for
## a stray one that lies where none does) }.
func between(from: float, to: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for cell in range(floori(from / _cell_m), floori(to / _cell_m) + 1):
		for washout in _cell(cell):
			if washout["at"] >= from and washout["at"] < to:
				found.append(washout)
	return found


## The deepest a term's washouts can be, hollow and all.
static func deepest(term: Dictionary) -> float:
	return float(term["depth"]) * (DITCH_DEEP.y + HOLLOW_DEEP.y)


func _at(x: float) -> Dictionary:
	for washout in _cell(floori(x / _cell_m)):
		if x < washout["from"]:
			break
		if x < washout["to"]:
			return washout
	return {}


func _cell(cell: int) -> Array[Dictionary]:
	if _cells.has(cell):
		return _cells[cell]
	var from := cell * _cell_m
	var to := from + _cell_m
	var key := cell * 64   # a cell's draws are its own: each group has eight keys, each washout one
	var made: Array[Dictionary] = []
	if water_runs.is_valid():
		var spots: PackedFloat64Array = water_runs.call(from, to)
		for spot in mini(spots.size() / 2, 6):
			var group := key + spot * 8
			_add_group(made, spots[2 * spot], spots[2 * spot + 1], group, 1 + int(_draw(group, 10) < PAIR_CHANCE), 1.5)
		if _draw(key + 48, 10) < STRAY_CHANCE:
			_add_group(made, lerpf(from, to, _draw(key + 48, 11)), 0.0, key + 48, 1, 0.0)
	else:
		for n in int(_draw(key, 10) >= NO_GROUP) + int(_draw(key, 10) >= 1.0 - TWO_GROUPS):
			var group := key + n * 8
			_add_group(made, lerpf(from, to, _draw(group, 11)), _draw(group, 12), group, 1 + floori(5.0 * _draw(group, 13) ** 2), 12.0)
	# each lies whole in the cell, and none on another
	for washout in made:
		_move(washout, maxf(from + GAP - washout["from"], 0.0))
		_move(washout, minf(to - GAP - washout["to"], 0.0))
	made.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])
	var kept: Array[Dictionary] = []
	for washout in made:
		if kept.is_empty() or washout["from"] >= kept.back()["to"] + GAP:
			kept.append(washout)
	_cells[cell] = kept
	# each group lies on the level floor of a hollow, which lies whole in the cell too
	var hollows: Array[Dictionary] = []
	for washout in kept:
		if not hollows.is_empty() and hollows.back()["group"] == washout["group"]:
			hollows.back()["floor_to"] = washout["to"]
		else:
			hollows.append({ "group": washout["group"], "floor": washout["from"], "floor_to": washout["to"] })
	for hollow in hollows:
		var group: int = hollow["group"]
		var before := minf(_width * lerpf(HOLLOW_REACH.x, HOLLOW_REACH.y, _draw(group, 17)), hollow["floor"] - from)
		var after := minf(_width * lerpf(HOLLOW_REACH.x, HOLLOW_REACH.y, _draw(group, 18)), to - hollow["floor_to"])
		hollow["from"] = hollow["floor"] - before
		hollow["to"] = hollow["floor_to"] + after
		hollow["depth"] = minf(_depth * lerpf(HOLLOW_DEEP.x, HOLLOW_DEEP.y, _draw(group, 19)), HOLLOW_STEEPEST * minf(before, after) / (0.5 * PI))
	_hollows[cell] = hollows
	return kept


# A group of `count` washouts, the first with its lowest point at `at`, each of the rest beyond the one
# before by up to `apart` widths (mostly much less). `size` (0 to 1) is how much water runs there.
func _add_group(made: Array[Dictionary], at: float, size: float, key: int, count: int, apart: float) -> void:
	for member in count:
		var washout := _one(at, size if member == 0 else 0.6 * size, key + member)
		washout["group"] = key
		if member > 0:
			_move(washout, made.back()["to"] + GAP + apart * _width * _draw(key + member, 9) ** 2 - washout["from"])
		made.append(washout)


# One washout with its lowest point at `at`, drawn from the chances of `key`.
func _one(at: float, size: float, key: int) -> Dictionary:
	var swale := _draw(key, 0) < SWALE_CHANCE
	var wide_range := SWALE_WIDE if swale else DITCH_WIDE
	var deep_range := SWALE_DEEP if swale else DITCH_DEEP
	# more water cuts a bigger washout, as often as not
	var wide := _width * lerpf(wide_range.x, wide_range.y, 0.5 * (_draw(key, 1) + size))
	var deep := _depth * lerpf(deep_range.x, deep_range.y, 0.5 * (_draw(key, 2) + size))
	var bed_wide := wide * lerpf(BED.x, BED.y, _draw(key, 3)) * (0.33 if swale else 1.0)
	var cut := 0.5 - 0.1 * _draw(key, 4) if swale else lerpf(CUT_BANK.x, CUT_BANK.y, _draw(key, 4))
	var first := (wide - bed_wide) * (cut if _draw(key, 5) < 0.5 else 1.0 - cut)   # the bank met first: the cut bank as often as not
	var second := wide - bed_wide - first
	var out := wide * SHOULDER_RUN
	var lip := at - first - bed_wide * (0.25 if first < second else 0.75)   # the bed is lowest a quarter of the way in from the cut bank
	var washout := {
		"at": at, "from": lip - out, "lip": lip, "toe": lip + first, "toe_to": lip + first + bed_wide, "lip_to": lip + wide, "to": lip + wide + out,
		"depth": deep, "swale": swale, "runs": size, "sag": SAG * _draw(key, 6),
		"curve": lerpf(CURVE.x, CURVE.y, _draw(key, 7)), "curve_to": lerpf(CURVE.x, CURVE.y, _draw(key, 8)),
		"shoulder": 0.0 if swale else deep * SHOULDER * maxf(2.0 * _draw(key, 14) - 1.0, 0.0),
		"shoulder_to": 0.0 if swale else deep * SHOULDER * maxf(2.0 * _draw(key, 15) - 1.0, 0.0),
	}
	# no bank steeper than the term allows: a washout too narrow for its depth is a shallower one
	var steepest := 0.0
	var step := (wide + 2.0 * out) / 300.0
	for n in 300:
		steepest = maxf(steepest, absf(_depth_in(washout, washout["from"] + (n + 1) * step) - _depth_in(washout, washout["from"] + n * step)) / step)
	var allowed := _steepest * lerpf(STEEPEST.x, STEEPEST.y, _draw(key, 16))
	if steepest > allowed:
		for part: String in ["depth", "shoulder", "shoulder_to"]:
			washout[part] *= allowed / steepest
	return washout


static func _move(washout: Dictionary, by: float) -> void:
	for key in KEYS:
		washout[key] += by


# The shape of one washout: its two banks and its sagging bed between the lips, a shoulder outside each.
static func _depth_in(washout: Dictionary, x: float) -> float:
	if x <= washout["lip"]:
		return -washout["shoulder"] * _shoulder((x - washout["from"]) / (washout["lip"] - washout["from"]))
	if x >= washout["lip_to"]:
		return -washout["shoulder_to"] * _shoulder((washout["to"] - x) / (washout["to"] - washout["lip_to"]))
	var off: float = (x - washout["at"]) / maxf(washout["at"] - washout["lip"], washout["lip_to"] - washout["at"])
	return (washout["depth"] * (1.0 - washout["sag"] * off * off)
			* _bank((x - washout["lip"]) / (washout["toe"] - washout["lip"]), washout["curve"])
			* _bank((washout["lip_to"] - x) / (washout["lip_to"] - washout["toe_to"]), washout["curve_to"]))


# How far down a bank the ground is: 0 at the lip (`across` 0) to 1 at the toe, level at both, never a straight slope.
static func _bank(across: float, curve: float) -> float:
	return smoothstep(0.0, 1.0, pow(clampf(across, 0.0, 1.0), curve))


# A shoulder from far out (0) to the lip (1): it rises gently and falls away into the bank.
static func _shoulder(out: float) -> float:
	return smoothstep(0.0, 0.65, out) * (1.0 - smoothstep(0.65, 1.0, out))


# Chance number `n` (0 to 31) of `key`, from 0 to 1.
func _draw(key: int, n: int) -> float:
	return TerrainDetail._hash(key * 32 + n + _seed)
