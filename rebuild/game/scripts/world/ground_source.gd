class_name GroundSource
extends RefCounted
## Somewhere to drive, seen from the side. A ground source knows the height of the untouched ground and what
## it is made of at any distance along it; the physics is filled from it chunk by chunk. A hand-laid track
## and a route across the map are both ground sources.

var start_x := 0.0
var end_x := INF  # where the drive finishes, if it does
const SPREAD_STEP := 0.2     # metres between the places a spreading pool looks for its bank,
const SPREAD_REACH := 30.0   # how far past its edge it looks,
const SPREAD_UNDER := 0.02   # and how far under its water the ground must stand for the water to lie over it
const RUN_CELL := 0.5       # metres between the places the water's surface is looked at, for drawing (water_surface)
const RUN_EASE := 6.0       # metres over which the surface eases from one pool's level to the next where they meet
const RUN_WET := 0.01       # metres of water over the ground below which the ground is dry
const RUN_BEYOND := 200.0   # metres past what is asked for that a run of water is followed, so its ends are its own
const TROUGH_CELL := 256.0   # metres: the player's hollows that hold water are looked for this much of the ground at a time
const TROUGH_BELOW_LIP := 0.06   # such a hollow fills to this far under the lower of its lips
const TROUGH_SOUNDED := 0.5  # metres between the places its bed is sounded for its deepest
const TROUGH_LEAST := 0.1    # metres: a hollow that holds less water than this is left dry

var water: Array[Dictionary] = []  # { from, to, level }: the pools known from the start, in order along the ground
var rivers: Array[RiverCrossing] = []  # the rivers a barge crosses, in order along the drive
## Which stretch of country this is. Each soil's soft and hard patches, and its smooth and rough stretches,
## are laid from it: the same number lays the same ground every time.
var place_seed := 0
var _trough_cells := {}   # cell -> the hollows of the player's that hold water, with their middle in it


## Height of the untouched ground at x.
func height(_x: float) -> float:
	return 0.0


## The soils under x, top first, as [soil number, thickness] pairs. The last one goes down for ever.
func stack(_x: float, _top: float) -> Array:
	return []


## The colour the map has for the land at x, which the top of the driven ground takes (GroundView). Its
## alpha is 0 where there is none to take: on a track, which is on no map, and on water.
func land_colour(_x: float) -> Color:
	return Color(0.0, 0.0, 0.0, 0.0)


## From where to where there is ground at all, in metres along it.
func near_x() -> float:
	return -INF


func far_x() -> float:
	return INF


## The pools of water that reach between two x, in order. A source may find more of them as the drive goes
## than `water` holds (a route's creeks), so whatever draws or wades in water asks here, by place.
func pools_between(from: float, to: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for pool in water:
		if pool["to"] >= from and pool["from"] <= to:
			found.append(pool)
	var added := false
	for cell in range(floori(from / TROUGH_CELL), floori(to / TROUGH_CELL) + 1):
		if not _trough_cells.has(cell):
			var held: Array[Dictionary] = []
			for pool in water:
				if pool["to"] >= cell * TROUGH_CELL - 100.0 and pool["from"] <= (cell + 1) * TROUGH_CELL + 100.0:
					held.append(pool)
			_find_troughs(cell * TROUGH_CELL, (cell + 1) * TROUGH_CELL, held)
			_trough_cells[cell] = held.filter(func(pool: Dictionary) -> bool: return pool.get("trough", false))
		for pool: Dictionary in _trough_cells[cell]:
			if pool["to"] >= from and pool["from"] <= to:
				found.append(pool)
				added = true
	if added:
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])
	return found


## Water finds its own level. Where the ground at a pool's edge now stands under its water (wheels have dug
## it, the player has, an obstacle of the player's lies there), the pool spreads over it, as far as ground
## that stands clear. `now` gives the height of the ground at x as it is now (NAN where none is laid). A
## creek ({ creek: true }) or a ford ({ ford: true }) that finds no bank within SPREAD_REACH has been let out: it falls to the top of
## the highest ground in its way, and its bank is there. Other water that finds none stays as it was (a
## river does not empty). True if any pool with water between `from` and `to` changed: whoever keeps pools
## by where they begin (the physics, the sheets drawn) must look again.
func tend_pools(from: float, to: float, now: Callable) -> bool:
	var changed := false
	var pools := pools_between(from - SPREAD_REACH - 1.0, to + SPREAD_REACH + 1.0)
	for n in pools.size():
		var pool := pools[n]
		if pool["to"] < from or pool["from"] > to or pool.get("flood", false) or frozen(pool):
			continue   # (ice does not spread)   # (a flood's pools are laid end to end down the land: each ends where the next begins)
		var least: float = pools[n - 1]["to"] + SPREAD_STEP if n > 0 else -INF
		var most: float = pools[n + 1]["from"] - SPREAD_STEP if n < pools.size() - 1 else INF
		if fit_pool(pool, now, least, most):
			changed = true
	return changed


## Fit one pool to the ground as `now` has it (see tend_pools); it reaches no further than `least` and `most`.
## True if it changed.
static func fit_pool(pool: Dictionary, now: Callable, least: float = -INF, most: float = INF, reach: float = SPREAD_REACH) -> bool:
	var changed := false
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var edge: float = pool["from"] if side == 0 else pool["to"]
		var limit := least if side == 0 else most
		var level: float = pool["level"]
		var high: float = now.call(edge + way * SPREAD_STEP)
		if is_nan(high) or high >= level - SPREAD_UNDER or (edge + way * SPREAD_STEP - limit) * way >= 0.0:
			continue   # its bank stands
		var at := edge + way * SPREAD_STEP
		var top := high     # the highest ground met on the way out,
		var top_at := at    # and where
		var bank := NAN
		while absf(at - edge) < reach:
			at += way * SPREAD_STEP
			if (at - limit) * way >= 0.0:
				bank = limit   # other water: the two meet there
				break
			high = now.call(at)
			if is_nan(high):
				bank = at - way * SPREAD_STEP   # no ground laid to look at yet: so far for now
				break
			if high >= level - SPREAD_UNDER:
				bank = at
				break
			if high > top:
				top = high
				top_at = at
		if is_nan(bank):
			if not (pool.get("creek", false) or pool.get("ford", false)):
				continue
			pool["level"] = top - SPREAD_UNDER   # nothing holds it that way: it runs out down to what does
			bank = top_at
		pool["from" if side == 0 else "to"] = bank + way * 0.1
		changed = true
	return changed


## The pool of water over x: { from, to, level }, or nothing where the ground is dry. A frozen pool is ice,
## part of the ground (fill_chunk): no water.
func pool_at(x: float) -> Dictionary:
	for pool in pools_between(x, x):
		if not frozen(pool):
			return pool
	return {}


## The water between two x as it is drawn: one surface, wherever it stands over the ground, whichever pools
## it comes from. Each run of it is unbroken water from bank to bank: { from, to, level (its highest),
## still (the surface by RUN_CELL from `from`, metres under `level`), flood, look (the pool most of it is) }.
## Where pools meet, the surface eases from one's level to the other's over RUN_EASE; where the ground stands
## out of the water, a run ends, whatever the pools say. A frozen pool is ground (ice), not water. `now`
## gives the ground water lies on at x as it is now, dug or rutted (NAN where none is laid); without it, the
## ground as laid (water_floor).
func water_surface(from: float, to: float, now: Callable = Callable()) -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	var pools: Array[Dictionary] = []
	for pool in pools_between(from - RUN_BEYOND, to + RUN_BEYOND):
		if not frozen(pool):
			pools.append(pool)
	if pools.is_empty():
		return runs
	var lo := maxf(pools[0]["from"], from - RUN_BEYOND)
	var hi := -INF
	for pool in pools:
		hi = maxf(hi, pool["to"])
	hi = minf(hi, to + RUN_BEYOND)
	var count := maxi(1, ceili((hi - lo) / RUN_CELL) + 1)
	var levels := PackedFloat32Array()
	var floors := PackedFloat32Array()
	var sources: Array[Dictionary] = []
	levels.resize(count)
	floors.resize(count)
	sources.resize(count)
	var first := 0
	for k in count:
		var x := lo + k * RUN_CELL
		while first < pools.size() and pools[first]["to"] < x:
			first += 1
		var level := -INF
		var source := {}
		for n in range(first, pools.size()):
			var pool := pools[n]
			if pool["from"] > x:
				if pool["from"] > x + SPREAD_REACH:
					break
				continue
			if x <= pool["to"] and pool["level"] > level:
				level = pool["level"]
				source = pool
		levels[k] = level
		var under := NAN
		if level > -INF and now.is_valid():
			under = now.call(x)
		floors[k] = INF if level == -INF else under if not is_nan(under) else water_floor(x)
		sources[k] = source
	# where one pool's water meets another's at another level, the surface eases between them
	var half := maxi(1, roundi(0.5 * RUN_EASE / RUN_CELL))
	var eased := levels.duplicate()
	for k in count:
		if levels[k] == -INF or k == 0 or levels[k - 1] == -INF or is_equal_approx(levels[k], levels[k - 1]):
			continue
		for j in range(maxi(k - half, 0), mini(k + half, count)):
			if levels[j] == -INF:
				continue
			var sum := 0.0
			var many := 0
			for i in range(maxi(j - half, 0), mini(j + half + 1, count)):
				if levels[i] > -INF:
					sum += levels[i]
					many += 1
			eased[j] = sum / many
	var k := 0
	while k < count:
		if eased[k] == -INF or eased[k] - floors[k] < RUN_WET:
			k += 1
			continue
		var start := k
		while k < count and eased[k] > -INF and eased[k] - floors[k] >= RUN_WET:
			k += 1
		var x0 := lo + start * RUN_CELL
		var x1 := lo + (k - 1) * RUN_CELL
		# its banks, between the last place under water and the first out of it
		if start > 0 and floors[start - 1] < INF:
			var over := floors[start - 1] - eased[start]
			x0 -= RUN_CELL * clampf((eased[start] - floors[start]) / maxf(over + eased[start] - floors[start], 1e-4), 0.0, 1.0)
		if k < count and floors[k] < INF:
			var over := floors[k] - eased[k - 1]
			x1 += RUN_CELL * clampf((eased[k - 1] - floors[k - 1]) / maxf(over + eased[k - 1] - floors[k - 1], 1e-4), 0.0, 1.0)
		if x1 - x0 < 2.0 * RUN_CELL:
			continue
		var top := -INF
		for i in range(start, k):
			top = maxf(top, eased[i])
		var still := PackedFloat32Array()
		var tally := {}
		for i in range(start, k):
			still.append(eased[i] - top)
			tally[sources[i]] = tally.get(sources[i], 0) + 1
		var most: Dictionary = sources[start]
		for source: Dictionary in tally:
			if tally[source] > tally[most]:
				most = source
		runs.append({ "from": x0, "to": x1, "level": top, "still": still, "still_from": lo + start * RUN_CELL - x0,
				"flood": most.get("flood", false), "look": most })
	return runs


## The still surface of a run of water (water_surface) at x.
static func run_level(run: Dictionary, x: float) -> float:
	var still: PackedFloat32Array = run["still"]
	var at := clampf((x - run["from"] - run["still_from"]) / RUN_CELL, 0.0, still.size() - 1.0)
	var k := mini(floori(at), still.size() - 2) if still.size() > 1 else 0
	if still.size() < 2:
		return run["level"] + still[0]
	return run["level"] + lerpf(still[k], still[k + 1], at - k)


## The height of the ground at x that water lies on: as height(), but for what stands loose in the water
## without holding it back (a route's rocks and logs: the water runs round them).
func water_floor(x: float) -> float:
	return height(x)


## Whether a pool lies frozen over, as the season has it: ice to drive on, laid into the ground from its bed
## to its surface (fill_chunk), with no water to wade or float in.
func frozen(_pool: Dictionary) -> bool:
	return false


## The soil ice is, by its id; -1 where none is (no pool freezes).
func ice_soil() -> int:
	return -1


## The kind of floor the country has about x (a name in Flora.FLOORS; "" where it is not known): water is
## drawn clear or silty by it.
func floor_about(_x: float) -> String:
	return ""


## The ground's shape has been retuned: whatever was worked out from its heights is forgotten.
func retuned() -> void:
	_trough_cells.clear()   # (a hollow put down or taken away, or retuned, holds other water)


## The player's obstacles that hold water (Obstacles: holds_water) and have their middle between two x: each
## hollow fills to just under the lower of its lips, as a creek's washout does, and is a creek of its own (a
## wading trough), whatever the country. Added to `found` in order; none where other water already lies.
func _find_troughs(from: float, to: float, found: Array[Dictionary]) -> void:
	var added := false
	for one in obstacles_between(from, to):
		if not one["kind"].get("holds_water", false):
			continue
		var middle: float = 0.5 * (one["from"] + one["to"])
		if middle < from or middle >= to:
			continue   # (it is looked for with the cell its middle lies in)
		if found.any(func(pool: Dictionary) -> bool: return pool["to"] >= one["from"] and pool["from"] <= one["to"]):
			continue
		var lowest := INF
		var lowest_at := middle
		var steps := maxi(2, ceili((one["to"] - one["from"]) / TROUGH_SOUNDED))
		for i in steps + 1:
			var x := lerpf(one["from"], one["to"], float(i) / steps)
			if water_floor(x) < lowest:
				lowest = water_floor(x)
				lowest_at = x
		var level := minf(water_floor(one["from"]), water_floor(one["to"])) - TROUGH_BELOW_LIP
		if not _holds_trough(middle, level):
			continue
		var pool := {}
		for again in 3:
			pool = { "from": lowest_at, "to": lowest_at, "level": level, "creek": true, "trough": true }
			fit_pool(pool, water_floor, -INF, INF, one["to"] - one["from"] + SPREAD_REACH)
			if is_equal_approx(pool["level"], level):
				break
			level = pool["level"]
		if pool["level"] - lowest < TROUGH_LEAST or pool["to"] - pool["from"] < 2.0 * SPREAD_STEP:
			continue
		found.append(pool)
		added = true
	if added:
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])


## Whether water may stand in a hollow of the player's at x, at that level: not where the ground has water of
## its own there.
func _holds_trough(_x: float, _level: float) -> bool:
	return true


## The surface an obstacle of the player's (Obstacles) from `from` to `to` would lie wholly on, by its id;
## "" if it cannot lie there (water, the meeting of two surfaces, ground that takes none).
## The continent this ground lies on, by its pack's name; "" for ground on no map.
func pack() -> String:
	return ""


func obstacle_fits(_from: float, _to: float) -> String:
	return ""


## The player's obstacles that reach between two x, in order (Obstacles.Run.between).
func obstacles_between(_from: float, _to: float) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none


## The rocks and logs lying on the ground that reach between two x (Rubble.Run.between).
func rubble_between(_from: float, _to: float) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none


## Somewhere a rig can be set down at or near x: x itself, but for open river, where it is the nearer bank.
func set_down_at(x: float) -> float:
	for river in rivers:
		if river.wet(x):
			return river.ashore(x)
	return x


## A few words on where x is, for the driver.
func place_name(_x: float) -> String:
	return ""


## One line on how the drive is going at x.
func progress(x: float) -> String:
	return place_name(x)


## Where x is on the map and the way the drive runs there: [longitude, latitude, east, north]. Empty where
## the ground is nowhere on a map.
func on_map(_x: float) -> PackedFloat64Array:
	return PackedFloat64Array()


## Where x is in the world, in a form that can be saved and found again on another drive: on a map,
## { lon, lat }. Empty for ground that is nowhere that lasts.
func place_of(_x: float) -> Dictionary:
	return {}


## The x at which a saved place lies on this ground. NAN if it is not on it.
func x_of(_place: Dictionary) -> float:
	return NAN


## The land to the left of the drive, for the backdrop; null where there is none to show.
func beside() -> LandBeside:
	return null


## One physics chunk of untouched ground, in the arrays RigSim.set_ground_chunk() takes.
func chunk_columns(chunk: int) -> Dictionary:
	var work := begin_chunk(chunk)
	fill_chunk(work, RigSim.chunk_columns())
	return work


## The same chunk a piece at a time, so that no frame waits for a whole one: begin_chunk(), then fill_chunk()
## with how many more columns to work out, until it says the chunk is whole.
func begin_chunk(chunk: int) -> Dictionary:
	var columns := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	var tops := PackedFloat64Array()
	var materials := PackedByteArray()
	var thicknesses := PackedFloat32Array()
	tops.resize(columns)
	materials.resize(columns * layers)
	materials.fill(255)
	thicknesses.resize(columns * layers)
	return { "chunk": chunk, "made": 0, "tops": tops, "materials": materials, "thicknesses": thicknesses }


func fill_chunk(work: Dictionary, more: int) -> bool:
	var columns := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	var column_width := RigSim.column_width()
	var chunk: int = work["chunk"]
	var from: int = work["made"]
	var to := mini(from + more, columns)
	var tops: PackedFloat64Array = work["tops"]   # packed arrays are handed out as copies: they are put back below
	var materials: PackedByteArray = work["materials"]
	var thicknesses: PackedFloat32Array = work["thicknesses"]
	var ice := ice_soil()
	var iced: Array[Dictionary] = []   # the pools frozen over in this piece of the chunk
	if ice >= 0:
		for pool in pools_between((float(chunk) * columns + from) * column_width, (float(chunk) * columns + to) * column_width):
			if frozen(pool):
				iced.append(pool)
	for k in range(from, to):
		var x := (float(chunk) * columns + k) * column_width
		var top := height(x)
		var soils := stack(x, top)
		for pool in iced:   # the ice from the bed to the water's surface
			if x >= pool["from"] and x <= pool["to"] and pool["level"] > top:
				soils.push_front([ice, pool["level"] - top])
				top = pool["level"]
				break
		tops[k] = top
		for slot in mini(soils.size(), layers):
			materials[k * layers + slot] = soils[slot][0]
			thicknesses[k * layers + slot] = soils[slot][1] if slot < soils.size() - 1 else 0.0
	work["tops"] = tops
	work["materials"] = materials
	work["thicknesses"] = thicknesses
	work["made"] = to
	return to >= columns
