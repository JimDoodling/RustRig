class_name Obstacles
extends RefCounted
## The player's own obstacles: shapes of ground drawn in the game (ObstaclePanel) and laid along whatever is
## driven, each by its own rules: how often, how big, on which surfaces and in which continents. They are
## kept in one file beside the game, the player's to keep and hand on. A kind of obstacle:
##   { id, name, on, length (m), tall (m), shape (SAMPLES + 1 heights from -1 to 1, shares of `tall`, evenly
##     spaced from end to end; the first and the last are 0), every_m, size [least, most], flips,
##     not_on [the surfaces it keeps off, by id; TRACK is the proving ground], not_in [the continents it
##     keeps out of], soil (what it is made of; "" the ground's own), soil_m (how deep that lies),
##     holds_water (its hollow fills with water up to the lower of its lips, as a creek does: a wading trough) }
## One put down by hand: { kind (an id), place (GroundSource.place_of its middle), size, flipped }.
## The game comes with some to start from (SHIPPED, ids under 0). A player's list takes in each of those
## once: the ones the game gains later are added to it, and one the player has deleted stays deleted.

const FILE := "obstacles.json"
const SHIPPED := "res://data/obstacles.json"   # the ones to start from, none in use (tools/make_obstacles.py)
const SAMPLES := 48
const TRACK := "track"
const LENGTHS := Vector2(1.0, 60.0)    # metres from end to end, at size 1
const TALLS := Vector2(0.1, 4.0)       # metres the top and bottom of the drawing stand above and below the ground
const EVERY := Vector2(20.0, 20000.0)  # one to about every so many metres
const STARTERS_AT := 2                 # the starters' spacing has been changed once (six times as far apart): a list from before takes the new spacing for each starter it had not changed
const SIZES := Vector2(0.25, 3.0)
const SOIL_DEEPEST := 2.0
const OFTEN := Vector2(0.25, 4.0)    # all of them as a whole: times as often,
const SEVERE := Vector2(0.0, 3.0)    # times as tall and deep,
const STRETCH := Vector2(0.4, 3.0)   # and times as long
const CLEAR := 1.0         # metres of whole ground an obstacle keeps at each end of its cell, and from another obstacle
const TRIES := 4          # places tried in each stretch of "one about every" before it goes without
const SOIL_EASES := 0.15   # an obstacle's own soil thins out over this share of its length at each end
const SURFACES: Array = [["dirt", "Red dirt"], ["sand", "Sand"], ["mud", "Mud"], ["rock", "Rock"], ["ice", "Snow and ice"], ["dunes", "Dunes"]]

var kinds: Array[Dictionary] = []
var placed: Array[Dictionary] = []
var offered: Array[int] = []             # the ids of the starters this list has taken in, whether or not it still has them
var surfaces: Array = SURFACES           # the surfaces there are to keep off: [id, name] each (the game sets its own)
var packs := PackedStringArray()         # and the continents
## All of them as a whole, over what each is set to: how many times as often they come, how many times as
## tall and deep they stand, and how many times as long they lie (under 1 squeezes them up, and steeper).
var often := 1.0
var severe := 1.0
var stretch := 1.0
var revision := 0                        # goes up whenever anything here changes: whatever has laid obstacles lays them again
var path := ""                           # the file they are kept in ("" keeps nothing)
## Collections: the obstacles of a mod, used on the road as they are, mixed with the player's own and with
## each other. `mine_on`: the player's own are used (each that is in use); `collections_on`: the ids of the
## mods whose obstacles are used; `from_mods`: those obstacles, made ready (`use_collections`).
var mine_on := true
var collections_on := PackedStringArray()
var from_mods: Array[Dictionary] = []
const MOD_IDS := 1000000   # an obstacle from a collection has an id from here up, the same each time (from its mod and name)

static var _shared: Obstacles


## The one list the game lays its ground from.
static func shared() -> Obstacles:
	if _shared == null:
		_shared = Obstacles.new()
	return _shared


## Lay ground from another list from now on (ground already laid keeps the list it was laid from).
static func use(list: Obstacles) -> void:
	_shared = list


## Read the player's file, if they have one yet, with the starters it has not taken in before (all of them,
## the first time), and keep in `from` from now on.
func load_file(from: String) -> void:
	path = from
	kinds.clear()
	placed.clear()
	offered.clear()
	often = 1.0
	severe = 1.0
	stretch = 1.0
	mine_on = true
	collections_on.clear()
	var data: Variant = JsonFile.read(from) if from != "" and FileAccess.file_exists(from) else null
	if data is Dictionary:
		var whole: Variant = data.get("all")
		if whole is Dictionary:
			often = clampf(whole.get("often", 1.0), OFTEN.x, OFTEN.y)
			severe = clampf(whole.get("severe", 1.0), SEVERE.x, SEVERE.y)
			stretch = clampf(whole.get("stretch", 1.0), STRETCH.x, STRETCH.y)
		if data.get("rubble") is Dictionary:   # the rocks and logs every country lays on its own (Rubble), as the player has set them
			Rubble.shared().set_knobs(data["rubble"])
		for row: Variant in data.get("kinds", []):
			if row is Dictionary:
				kinds.append(_whole(row))
		for row: Variant in data.get("placed", []):
			if row is Dictionary and row.get("place") is Dictionary:
				placed.append({ "kind": int(row.get("kind", 0)), "place": row["place"], "size": clampf(row.get("size", 1.0), SIZES.x, SIZES.y), "flipped": bool(row.get("flipped", false)) })
		for id: Variant in data.get("starters", []):
			offered.append(int(id))
		mine_on = bool(data.get("mine_on", true))
		for id: Variant in data.get("collections_on", []):
			if id is String and Mods.is_id(id):
				collections_on.append(id)
	var shipped: Variant = JsonFile.read(SHIPPED)
	if shipped is Dictionary:
		var old: bool = data is Dictionary and int(data.get("starters_at", 1)) < STARTERS_AT
		for row: Variant in shipped.get("kinds", []):
			if not (row is Dictionary):
				continue
			if old and row.has("every_was"):   # a starter still at the spacing it came with takes the game's new one
				var mine := kind_of(int(row.get("id", 0)))
				if not mine.is_empty() and is_equal_approx(mine["every_m"], float(row["every_was"])):
					mine["every_m"] = clampf(row.get("every_m", 400.0), EVERY.x, EVERY.y)
			if int(row.get("id", 0)) in offered:
				continue
			offered.append(int(row["id"]))
			# (a file from before the starters had ids of their own has some of them already, under their names)
			if not kinds.any(func(kind: Dictionary) -> bool: return kind["name"] == row.get("name", "")):
				var starter := _whole(row)
				starter["on"] = false
				kinds.append(starter)
	revision += 1


## Something has changed: lay the obstacles again, and keep the file.
func touch() -> void:
	revision += 1
	save()


func save() -> bool:
	if path == "":
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	var rows := []
	for kind in kinds:
		var row := kind.duplicate()
		row["shape"] = Array(kind["shape"]).map(func(high: float) -> float: return snappedf(high, 0.001))
		rows.append(row)
	file.store_string(JSON.stringify({
		"about": "Obstacles drawn in the game (F3 on a drive). shape: heights from -1 to 1, shares of `tall`, evenly spaced along `length`. starters: the ones the game came with that this list has taken in. all: every obstacle as a whole, times as often, as tall and deep, and as long as each is set to. rubble: the rocks and logs each country lays by its own recipe, times as many rocks, as many logs, as big, and as far out of the ground as stock.",
		"all": { "often": often, "severe": severe, "stretch": stretch },
		"rubble": Rubble.shared().knobs(),
		"kinds": rows, "placed": placed, "starters": offered, "starters_at": STARTERS_AT,
		"mine_on": mine_on, "collections_on": Array(collections_on) }, "\t"))
	return true


## A new kind: a low mound to draw over.
func add(name: String) -> Dictionary:
	var shape := []
	for n in SAMPLES + 1:
		shape.append(0.5 * sin(PI * n / SAMPLES) ** 2)
	var kind := _whole({ "name": name, "shape": shape, "id": _next_id() })
	kinds.append(kind)
	return kind


func copy_of(kind: Dictionary, name: String) -> Dictionary:
	var copy := kind.duplicate(true)
	copy["id"] = _next_id()
	copy["name"] = name
	kinds.append(copy)
	return copy


## Take a kind off the list, and every one of it that was put down by hand.
func remove(kind: Dictionary) -> void:
	kinds.erase(kind)
	placed = placed.filter(func(one: Dictionary) -> bool: return one["kind"] != kind["id"])


## What is wrong with a kind that someone else wrote, before `_whole` is let near it ("" if nothing): every
## value must be of its own sort. Values out of range are no fault: they are brought into range.
static func fault(row: Variant) -> String:
	if not (row is Dictionary):
		return "it is not an obstacle"
	if not (row.get("name") is String and row["name"].strip_edges() != "" and row["name"].length() <= 60):
		return "it has no name, or one over 60 letters"
	for key: String in ["length", "tall", "every_m", "soil_m"]:
		if row.has(key) and not _is_number(row[key]):
			return "its %s is not a number" % key
	for key: String in ["on", "flips", "holds_water", "scatter"]:
		if row.has(key) and not (row[key] is bool):
			return "its %s is not yes or no" % key
	if not (row.get("soil", "") is String and row.get("soil", "").length() <= 40):
		return "its soil is not a name"
	var shape: Variant = row.get("shape")
	if not (shape is Array and shape.size() >= 2 and shape.size() <= 1000 and shape.all(_is_number)):
		return "its shape is not a line of heights"
	var size: Variant = row.get("size", [0.7, 1.3])
	if not (size is Array and size.size() == 2 and size.all(_is_number)):
		return "its sizes are not a least and a most"
	for key: String in ["not_on", "not_in"]:
		var list: Variant = row.get(key, [])
		if not (list is Array and list.size() <= 100 and list.all(func(name: Variant) -> bool: return name is String and name.length() <= 40)):
			return "its list of where it keeps off is not a list of names"
	return ""


## A kind someone else wrote (one with no `fault`) as a kind to hand to `take_in`: whole, in range, no id.
static func as_shared(row: Dictionary) -> Dictionary:
	var whole := Obstacles.new()._whole(row.merged({ "id": 0 }, true))
	whole.erase("id")
	return whole


## Take a kind from a mod into this list as one of the player's own, in use, under a name not yet taken.
func take_in(shared: Dictionary) -> Dictionary:
	var kind := shared.duplicate(true)
	kind["id"] = _next_id()
	kind["on"] = true
	var wanted: String = kind["name"]
	var n := 2
	while kinds.any(func(one: Dictionary) -> bool: return one["name"] == kind["name"]):
		kind["name"] = "%s %d" % [wanted, n]
		n += 1
	kinds.append(kind)
	return kind


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


func kind_of(id: int) -> Dictionary:
	for kind in kinds:
		if kind["id"] == id:
			return kind
	for kind in from_mods:
		if kind["id"] == id:
			return kind
	return {}


## Every kind that may be laid on the road: the player's own (if they are used) and those of the collections
## in use. Each still lays only if it is "on".
func in_use() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if mine_on:
		out.append_array(kinds)
	out.append_array(from_mods)
	return out


## Make ready the obstacles of the collections in use, from the mods as they are now (a mod turned off, or
## gone, lays nothing). Each is whole and in use, with an id from its mod and name.
func use_collections(mods: Mods) -> void:
	from_mods.clear()
	if mods != null:
		for one in mods.found:
			if not collections_on.has(one["id"]):
				continue
			for row: Dictionary in one["obstacles"]:
				var kind := _whole(row)
				kind["id"] = MOD_IDS + (hash([one["id"], kind["name"]]) & 0x3fffffff)
				kind["on"] = true
				kind["from"] = one["id"]
				kind["by"] = one["author"]
				from_mods.append(kind)
	revision += 1


## Use a mod's obstacles on the road, or stop. Kept in the file.
func use_collection(id: String, on: bool, mods: Mods) -> void:
	if on and not collections_on.has(id):
		collections_on.append(id)
	elif not on:
		while collections_on.has(id):
			collections_on.remove_at(collections_on.find(id))
	use_collections(mods)
	save()


## Put one of a kind down by hand, its middle at `place` (GroundSource.place_of).
func put(kind: Dictionary, place: Dictionary, size: float, flipped: bool = false) -> void:
	placed.append({ "kind": kind["id"], "place": place, "size": size, "flipped": flipped })


## How high a kind stands above the ground (below it, under 0) a share of the way along, at size 1: a smooth
## curve through its drawn heights.
static func high(kind: Dictionary, share: float) -> float:
	var shape: PackedFloat32Array = kind["shape"]
	var along := clampf(share, 0.0, 1.0) * SAMPLES
	var n := mini(int(along), SAMPLES - 1)
	var t := along - n
	var a := shape[maxi(n - 1, 0)]
	var b := shape[n]
	var c := shape[n + 1]
	var d := shape[mini(n + 2, SAMPLES)]
	return kind["tall"] * (b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a))))


## The steepest a kind's ground is at size 1 (a bigger or smaller one keeps its slopes), in degrees.
static func steepest_deg(kind: Dictionary) -> float:
	var most := 0.0
	var steps := SAMPLES * 4
	var before := 0.0
	for n in range(1, steps + 1):
		var here := high(kind, float(n) / steps)
		most = maxf(most, absf(here - before) / (float(kind["length"]) / steps))
		before = here
	return rad_to_deg(atan(most))


## The furthest any obstacle in use can put the ground above or below where it lay.
func tallest() -> float:
	var most := 0.0
	for kind in kinds + from_mods:
		var biggest: float = kind["size"][1] if kind["on"] and (mine_on or kind.has("from")) else 0.0
		for one in placed:
			if one["kind"] == kind["id"]:
				biggest = maxf(biggest, one["size"])
		if biggest > 0.0:
			var reach := 0.0
			for step in SAMPLES * 2 + 1:
				reach = maxf(reach, absf(high(kind, float(step) / (SAMPLES * 2))))
			most = maxf(most, reach * biggest)
	return most * severe


func _next_id() -> int:
	var most := 0
	for kind in kinds:
		most = maxi(most, kind["id"])
	return most + 1


# A kind with nothing missing and nothing out of range, whatever the file had.
func _whole(row: Dictionary) -> Dictionary:
	# (a kind made whole once already has its shape as packed heights: a mod's kind is made whole as it is read,
	# then again as its collection is used, and read as no shape at all that came out flat and held no water)
	var drawn: Array = Array(row["shape"]) if row.get("shape") is Array or row.get("shape") is PackedFloat32Array or row.get("shape") is PackedFloat64Array else []
	var shape := PackedFloat32Array()
	shape.resize(SAMPLES + 1)
	for n in range(1, SAMPLES):
		if drawn.size() == SAMPLES + 1:
			shape[n] = clampf(drawn[n], -1.0, 1.0)
		elif drawn.size() >= 2:   # drawn with another count of heights: read across
			var along := float(n) / SAMPLES * (drawn.size() - 1)
			var before := mini(int(along), drawn.size() - 2)
			shape[n] = clampf(lerpf(drawn[before], drawn[before + 1], along - before), -1.0, 1.0)
	var sizes: Array = row.get("size", [0.7, 1.3]) if row.get("size") is Array and row["size"].size() == 2 else [0.7, 1.3]
	var least := clampf(sizes[0], SIZES.x, SIZES.y)
	return {
		"id": int(row.get("id", _next_id())), "name": String(row.get("name", "Obstacle")), "on": bool(row.get("on", false)),
		"length": clampf(row.get("length", 8.0), LENGTHS.x, LENGTHS.y), "tall": clampf(row.get("tall", 1.0), TALLS.x, TALLS.y),
		"shape": shape, "every_m": clampf(row.get("every_m", 400.0), EVERY.x, EVERY.y),
		"size": [least, clampf(sizes[1], least, SIZES.y)], "flips": bool(row.get("flips", true)),
		"not_on": _names(row.get("not_on", [TRACK])), "not_in": _names(row.get("not_in", [])),
		"soil": String(row.get("soil", "")), "soil_m": clampf(row.get("soil_m", 0.2), 0.0, SOIL_DEEPEST),
		"holds_water": bool(row.get("holds_water", false)),
		# false: never laid by chance, only where put, even while "on" (a collection in use turns every one of its
		# kinds on). every_m 0 says the same (Muse, 2026-12-12, for a test course of measured stations).
		"scatter": bool(row.get("scatter", true)) and not ((row.get("every_m") is float or row.get("every_m") is int) and float(row["every_m"]) <= 0.0),
	}


static func _names(list: Variant) -> Array:
	var names := []
	if list is Array:
		for name: Variant in list:
			names.append(String(name))
	return names


## The obstacles along one ground. Each kind in use deals with the ground in cells `every_m` long: a cell has
## one, of a size and at a place drawn by chance, where the whole of it fits on a surface it may lie on and
## clear of the others; the same ground always has the same ones. Those put down by hand lie where they
## were put, on whatever ground reaches there.
class Run extends RefCounted:
	var _all: Obstacles
	var _seed := 0
	var _pack := ""
	var _fits: Callable    # (from, to): the id of the surface an obstacle there would lie wholly on, "" if it cannot lie there
	var _where: Callable   # (place): the x of a place on this ground, NAN if it is not on it
	var _revision := -1
	var _active: Array[Dictionary] = []   # the kinds in use here,
	var _cells: Array[Dictionary] = []    # and for each the cells looked at so far: its obstacle, or {} if it has none
	var _every := PackedFloat64Array()    # and the metres of ground to one of each
	var _put: Array[Dictionary] = []      # those put down by hand that lie on this ground

	func _init(all: Obstacles, seed: int, pack: String, fits: Callable, where: Callable) -> void:
		_all = all
		_seed = seed
		_pack = pack
		_fits = fits
		_where = where

	## Metres above the ground as it lay (below, under 0) that an obstacle puts x. Without the small ones,
	## only those long enough to carry on into the land beside are counted (TerrainDetail.BUMP_LIMIT).
	func height(x: float, with_small: bool = true) -> float:
		var one := at(x)
		if one.is_empty() or (not with_small and one["to"] - one["from"] < TerrainDetail.BUMP_LIMIT):
			return 0.0
		return _all.severe * one["size"] * Obstacles.high(one["kind"], _share(one, x))

	## What the obstacle over x is made of, how thick that lies there in all, and how much of that is let into
	## the ground as it lay (the rest stands above it): [soil id, metres, metres]. Empty where the ground is its own.
	func soil_over(x: float) -> Array:
		var one := at(x)
		if one.is_empty() or one["kind"]["soil"] == "":
			return []
		var share := _share(one, x)
		var let_in: float = one["kind"]["soil_m"] * smoothstep(0.0, SOIL_EASES, minf(share, 1.0 - share))
		return [one["kind"]["soil"], let_in + maxf(_all.severe * one["size"] * Obstacles.high(one["kind"], share), 0.0), let_in]

	## The obstacle over x: { kind, from, to, size, flipped, placed }, or nothing.
	func at(x: float) -> Dictionary:
		if _revision != _all.revision:
			_sync()
		for one in _put:
			if x >= one["from"] and x <= one["to"]:
				return one
		for k in _active.size():
			var one := _in_cell(k, floori(x / _every[k]))
			if not one.is_empty() and x >= one["from"] and x <= one["to"]:
				return one
		return {}

	## The obstacles that reach between two x, in order.
	func between(from: float, to: float) -> Array[Dictionary]:
		if _revision != _all.revision:
			_sync()
		var found: Array[Dictionary] = []
		for one in _put:
			if one["to"] >= from and one["from"] <= to:
				found.append(one)
		for k in _active.size():
			var every := _every[k]
			for cell in range(floori(from / every), floori(to / every) + 1):
				var one := _in_cell(k, cell)
				if not one.is_empty() and one["to"] >= from and one["from"] <= to:
					found.append(one)
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])
		return found

	static func _share(one: Dictionary, x: float) -> float:
		var share: float = (x - one["from"]) / (one["to"] - one["from"])
		return 1.0 - share if one["flipped"] else share

	func _sync() -> void:
		_revision = _all.revision
		_active.clear()
		_cells.clear()
		_every.clear()
		_put.clear()
		for kind in _all.in_use():
			if kind["on"] and kind.get("scatter", true) and _pack not in kind["not_in"]:
				_active.append(kind)
				_cells.append({})
				# (more often, but never so often that the biggest of them no longer fits between two)
				var apart: float = kind["every_m"]
				_every.append(apart if is_equal_approx(_all.often, 1.0)
						else maxf(apart / _all.often, minf(apart, kind["length"] * kind["size"][1] * _all.stretch + 2.0 * CLEAR + 1.0)))
		for one in _all.placed:
			var kind := _all.kind_of(one["kind"])
			if kind.is_empty():
				continue
			var x: float = _where.call(one["place"])
			if is_nan(x):
				continue
			var half: float = 0.5 * kind["length"] * one["size"] * _all.stretch
			if _fits.call(x - half, x + half) != "":
				_put.append({ "kind": kind, "from": x - half, "to": x + half, "size": one["size"], "flipped": one["flipped"], "placed": true, "of": one })

	func _in_cell(k: int, cell: int) -> Dictionary:
		var cells := _cells[k]
		if cells.has(cell):
			return cells[cell]
		var kind := _active[k]
		var made := {}
		var every := _every[k]
		var key := (hash([_seed, kind["id"], cell]) & 0x3ffffff) * 4
		var size := lerpf(kind["size"][0], kind["size"][1], TerrainDetail._hash(key))
		var long: float = kind["length"] * size * _all.stretch
		if long + 2.0 * CLEAR <= every:
			# (a few tries at a place for it, so that broken ground with room for one still gets its one)
			for attempt in TRIES:
				var from := cell * every + CLEAR + (every - long - 2.0 * CLEAR) * TerrainDetail._hash(key + 1 + 4 * attempt)
				var on: String = _fits.call(from, from + long)
				if on != "" and on not in kind["not_on"] and _clear_of(k, from, from + long):
					made = { "kind": kind, "from": from, "to": from + long, "size": size, "flipped": kind["flips"] and TerrainDetail._hash(key + 2) < 0.5, "placed": false }
					break
		cells[cell] = made
		return made

	# Whether the ground from..to is clear of what was put down by hand and of the kinds before kind k in the list.
	func _clear_of(k: int, from: float, to: float) -> bool:
		for one in _put:
			if one["from"] < to + CLEAR and one["to"] > from - CLEAR:
				return false
		for other in k:
			var every := _every[other]
			for cell in range(floori((from - CLEAR) / every), floori((to + CLEAR) / every) + 1):
				var one := _in_cell(other, cell)
				if not one.is_empty() and one["from"] < to + CLEAR and one["to"] > from - CLEAR:
					return false
		return true
