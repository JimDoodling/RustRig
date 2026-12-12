class_name Rubble
extends RefCounted
## Rocks and logs lying on the driven ground, each made afresh: no outline is drawn twice. What lies where is
## the country's own recipe (data/rubble.json): the rocks and the fallen timber each plant stand's things
## name, in the shares it gives them, and logs and roots where its trees and floor say a forest drops them.
## A family's rules make each one: its form (rounded corestone, bedded block, broken angular rock, slab,
## low dome of bare rock, jagged clinker, a log seen end on, a root), its size (most small, a few big), how
## much of it is under the ground, how many lie together and how far apart, and for ledges how many steps
## rise one behind another. The same route always has the same ones (each is made from its own place's seed).
##
## A piece: its outline about its middle as RADII radii (shares of `reach`, the first pointing along the
## ground and going round upward), and from those, for every COLUMN across it, how high its top and its
## bottom stand above its foot. Its foot sits on the ground as it lay at its middle; the ground about it
## does not move it, so on a slope it is buried deeper on the uphill side.

const FILE := "res://data/rubble.json"
const RADII := 48
const COLUMN := 0.05      # metres between the heights kept across a piece
const FORMS := ["round", "blocky", "angular", "slab", "dome", "spiky", "log", "root"]   # as shaders/ground.gdshader numbers them

static var _table: Dictionary = {}
static var _family_names := PackedStringArray()

var amount := 1.0   # times as many rocks as each country's recipe says (0: none)
var logs := 1.0     # times as many fallen logs and roots
var size := 1.0     # times as big
var tall := 1.0     # times as far as each kind may stand out of the ground (1: what a stock rig can crawl over)
const KNOBS := { "amount": Vector2(0.0, 4.0), "logs": Vector2(0.0, 4.0), "size": Vector2(0.4, 2.5), "tall": Vector2(0.5, 3.0) }


## The families and kinds, read once.
static func table() -> Dictionary:
	if _table.is_empty():
		var data: Variant = JsonFile.read(FILE)
		if not (data is Dictionary):
			push_error("Could not read %s" % FILE)
			return {}
		_table = data
		_family_names = PackedStringArray(_table["families"].keys())
	return _table


static func family_names() -> PackedStringArray:
	table()
	return _family_names


static func family(index: int) -> Dictionary:
	return table()["families"][_family_names[index]]


## A recipe from a plant stand: [family index, groups to every 100 m] for each family it has. things:
## { kind name: share } of its `thing` layer and how many of them to a hectare; trees to a hectare; its floor.
static func recipe_of(things: Dictionary, things_per_ha: float, trees_per_ha: float, floor: String) -> Array:
	var all := table()
	var by_family := {}
	var total := 0.0
	for kind: String in things:
		total += things[kind]
	var timber := false
	var intensity := clampf(things_per_ha / float(all["things_full"]), 0.0, 3.0)
	for kind: String in things:
		var name: String = all["kinds"].get(kind, "")
		if name == "" or total <= 0.0:
			continue
		var f: Dictionary = all["families"][name]
		timber = timber or f["what"] == "log"
		by_family[name] = by_family.get(name, 0.0) + float(f["per_100m"]) * things[kind] / total * sqrt(intensity) * minf(intensity * 4.0, 1.0)
	var trees: Dictionary = all["from_trees"]
	var forest := clampf(trees_per_ha / float(trees["trees_full"]), 0.0, 1.0)
	if not timber and forest > 0.0:
		var logs: String = trees["logs"].get(floor, trees["logs"][""])
		by_family[logs] = by_family.get(logs, 0.0) + float(all["families"][logs]["per_100m"]) * forest * float(trees["log_share"])
	if trees["roots"].has(floor) and forest > 0.0:
		by_family["roots"] = by_family.get("roots", 0.0) + float(all["families"]["roots"]["per_100m"]) * forest * float(trees["roots"][floor])
	var recipe := []
	for name: String in by_family:
		if by_family[name] > 0.001:
			recipe.append([family_names().find(name), by_family[name]])
	return recipe


## A recipe for a surface, where no stand says.
static func recipe_of_surface(surface: String) -> Array:
	var recipe := []
	var rows: Dictionary = table()["by_surface"].get(surface, {})
	for name: String in rows:
		recipe.append([family_names().find(name), float(table()["families"][name]["per_100m"]) * float(rows[name])])
	return recipe


## Make one piece of a family: its outline and its heights. rng: the piece's own.
static func make(f: Dictionary, rng: RandomNumberGenerator, scale: float = 1.0, tall_x: float = 1.0) -> Dictionary:
	var form: String = f["form"]
	# most are small and a few big (rock fragments and fallen wood alike)
	var wide := lerpf(f["wide"][0], f["wide"][1], pow(rng.randf(), 2.2)) * scale
	var aspect := rng.randf_range(f["tall"][0], f["tall"][1])
	var r := PackedFloat32Array()
	r.resize(RADII)
	var power := 2.0
	match form:
		"round": power = rng.randf_range(2.0, 2.8)
		"blocky": power = rng.randf_range(3.5, 6.0)
		"angular": power = rng.randf_range(1.6, 2.4)
		"slab": power = rng.randf_range(4.0, 7.0)
		"dome": power = rng.randf_range(1.8, 2.4)
		"spiky": power = rng.randf_range(1.8, 2.6)
		"log": power = 2.0
		"root": power = 2.0
	var bumpy: float = f.get("bumpy", 0.05)
	var waves := []   # (harmonic, size, phase): the outline wanders, each piece its own way
	for k in range(2, 7):
		waves.append([k, bumpy * rng.randf_range(0.3, 1.0) / (k - 1.0) * 1.6, rng.randf() * TAU])
	if form == "spiky":
		for k in range(7, 14):
			waves.append([k, bumpy * rng.randf_range(0.4, 1.0), rng.randf() * TAU])
	if form == "log" or form == "root":   # bark: a fine rough edge
		waves.append([rng.randi_range(14, 22), 0.012, rng.randf() * TAU])
	for i in RADII:
		var a := TAU * i / RADII
		var c := absf(cos(a))
		var s := absf(sin(a)) / aspect
		var base := pow(pow(c, power) + pow(s, power), -1.0 / power)
		var wander := 1.0
		for w: Array in waves:
			var amp: float = w[1]
			if form == "spiky" and w[0] >= 7:
				amp *= maxf(sin(a), 0.0)   # jagged on top, not underneath
			wander += amp * sin(w[0] * a + w[2])
		r[i] = base * maxf(wander, 0.3)
	# broken faces: flat cuts across it
	var cuts := rng.randi_range(int(f["cuts"][0]), int(f["cuts"][1]))
	for n in cuts:
		var way := rng.randf() * TAU
		if form == "blocky" or form == "slab":
			way = [PI * 0.5, 0.0, PI, PI * 0.5 + rng.randf_range(-0.15, 0.15)][n % 4] + rng.randf_range(-0.12, 0.12)
		var at := int(round(way / TAU * RADII)) % RADII
		var far := r[at] * rng.randf_range(0.72, 0.94)
		for i in RADII:
			var facing := cos(TAU * i / RADII - way)
			if facing > 0.05:
				r[i] = minf(r[i], far / facing)
	# a block, a slab or a broken stone may lie tilted
	var tilt := 0.0
	if form == "slab" or form == "blocky" or form == "angular" or form == "spiky":
		tilt = rng.randf_range(-0.14, 0.14)
	var raw := PackedVector2Array()
	for i in RADII:
		raw.append(Vector2(r[i] * cos(TAU * i / RADII), r[i] * sin(TAU * i / RADII)).rotated(tilt))
	# points, in metres, then scaled so it is `wide` across
	var least_x := INF
	var most_x := -INF
	for p in raw:
		least_x = minf(least_x, p.x)
		most_x = maxf(most_x, p.x)
	var reach := wide / (most_x - least_x)
	var points := PackedVector2Array()
	var low := INF
	var high := -INF
	var middle := 0.5 * (least_x + most_x)   # the outline is kept about its own middle across
	var furthest := 0.0
	for raw_p in raw:
		var p := Vector2(raw_p.x - middle, raw_p.y) * reach
		points.append(p)
		low = minf(low, p.y)
		high = maxf(high, p.y)
		furthest = maxf(furthest, p.length())
	var bury := rng.randf_range(f["bury"][0], f["bury"][1])
	var foot := -low - bury * (high - low)   # how far its middle stands above the ground at its foot
	var most_up: float = f.get("most_up_m", table().get("most_up_m", 0.38)) * tall_x
	if high + foot > most_up:   # no rock stands out further than a rig can climb: a big one is let further in
		foot = most_up - high
	# the radii again, about the middle across (as the shader reads them)
	var radii := PackedFloat32Array()
	radii.resize(RADII)
	for i in RADII:
		radii[i] = _radius_at(points, TAU * i / RADII) / furthest
	var half := 0.5 * wide
	var count := int(ceil(wide / COLUMN)) + 1
	var tops := PackedFloat32Array()
	var bottoms := PackedFloat32Array()
	tops.resize(count)
	bottoms.resize(count)
	for k in count:
		var x := -half + k * COLUMN
		var span := _across(points, x)
		tops[k] = span.y + foot
		bottoms[k] = span.x + foot
	return { "half": half, "reach": furthest, "radii": radii, "foot": foot, "tops": tops, "bottoms": bottoms, "seed": rng.randf(),
			"tall": high - low, "above": high + foot }


# How far out from the middle the outline lies at an angle.
static func _radius_at(points: PackedVector2Array, a: float) -> float:
	var way := Vector2(cos(a), sin(a))
	var best := 0.0
	for i in points.size():
		var p := points[i]
		var q := points[(i + 1) % points.size()]
		var e := q - p
		var d := way.x * e.y - way.y * e.x
		if absf(d) < 1e-9:
			continue
		var t := (p.x * e.y - p.y * e.x) / d
		var u := (p.x * way.y - p.y * way.x) / d
		if t > 0.0 and u >= -1e-6 and u <= 1.0 + 1e-6:
			best = maxf(best, t)
	return best


# The lowest and the highest the outline is at x: (low, high).
static func _across(points: PackedVector2Array, x: float) -> Vector2:
	var low := INF
	var high := -INF
	for i in points.size():
		var p := points[i]
		var q := points[(i + 1) % points.size()]
		if (p.x - x) * (q.x - x) <= 0.0 and p.x != q.x:
			var y := lerpf(p.y, q.y, (x - p.x) / (q.x - p.x))
			low = minf(low, y)
			high = maxf(high, y)
	if low == INF:
		return Vector2(0.0, 0.0)
	return Vector2(low, high)


## The rocks and logs along one ground. The ground is dealt with in cells `cell_m` long; each cell's recipe
## is the country's at its middle, and each family in it lays as many groups as chance gives (on the whole,
## its groups to every 100 m), each where the whole of it fits on one dry surface it may lie on, clear of the
## player's obstacles and of the other groups.
class Run extends RefCounted:
	var _seed := 0
	var _recipe_at: Callable   # (x): the recipe there (Rubble.recipe_of)
	var _fits: Callable        # (from, to): the surface a group there would lie wholly on, "" if none
	var _ground_at: Callable   # (x): the ground's height there, without rocks and logs
	var _free: Callable        # (from, to): true if nothing else (the player's obstacles) lies there
	var _cells := {}
	var _lock := Mutex.new()
	var _cell_m := 30.0
	var _clear := 1.5
	var _keep_off := []
	var rubble: Rubble

	func _init(seed: int, recipe_at: Callable, fits: Callable, ground_at: Callable, free: Callable, knobs: Rubble = null) -> void:
		_seed = seed
		_recipe_at = recipe_at
		_fits = fits
		_ground_at = ground_at
		_free = free
		rubble = knobs if knobs != null else Rubble.shared()
		var all := Rubble.table()
		_cell_m = all.get("cell_m", 30.0)
		_clear = all.get("clear_m", 1.5)
		_keep_off = all.get("keep_off", [])

	## Forget what was made (the amount or the size has changed).
	func clear() -> void:
		_lock.lock()
		_cells.clear()
		_lock.unlock()

	## The highest any piece reaches at x, in metres above the sea (-INF where none lies).
	func top(x: float) -> float:
		var best := -INF
		for piece: Dictionary in _pieces_in(floori(x / _cell_m)):
			if x > piece["x"] - piece["half"] and x < piece["x"] + piece["half"]:
				best = maxf(best, _base(piece) + _sample(piece["tops"], piece, x))
		return best

	## What lies at x, for the soils: [soil id, top, bottom] of the piece whose top is highest there, in
	## metres above the sea; empty where none lies.
	func at(x: float) -> Array:
		var best := []
		for piece: Dictionary in _pieces_in(floori(x / _cell_m)):
			if x > piece["x"] - piece["half"] and x < piece["x"] + piece["half"]:
				var high := _base(piece) + _sample(piece["tops"], piece, x)
				if best.is_empty() or high > best[1]:
					best = [piece["soil"], high, _base(piece) + _sample(piece["bottoms"], piece, x)]
		return best

	## Every piece that reaches between two x, with its foot's height ("base", metres above the sea).
	func between(from: float, to: float) -> Array[Dictionary]:
		var found: Array[Dictionary] = []
		for cell in range(floori(from / _cell_m), floori(to / _cell_m) + 1):
			for piece: Dictionary in _pieces_in(cell):
				if piece["x"] + piece["half"] >= from and piece["x"] - piece["half"] <= to:
					_base(piece)
					found.append(piece)
		return found

	# Its foot's height: always from the ground as it is now (a slider retunes the ground's shapes, and the
	# stone goes with it), and kept in "base" for whatever draws it.
	func _base(piece: Dictionary) -> float:
		piece["base"] = _ground_at.call(piece["x"]) + piece["rise"]
		return piece["base"]

	static func _sample(heights: PackedFloat32Array, piece: Dictionary, x: float) -> float:
		var along: float = (x - piece["x"] + piece["half"]) / Rubble.COLUMN
		var k := clampi(int(along), 0, heights.size() - 2)
		return lerpf(heights[k], heights[k + 1], clampf(along - k, 0.0, 1.0))

	func _pieces_in(cell: int) -> Array:
		_lock.lock()   # (the ground is read from more than one thread)
		if not _cells.has(cell):
			_cells[cell] = _make_cell(cell)
		var pieces: Array = _cells[cell]
		_lock.unlock()
		return pieces

	func _make_cell(cell: int) -> Array:
		var pieces := []
		if rubble.amount <= 0.0 and rubble.logs <= 0.0:
			return pieces
		var from := cell * _cell_m
		var recipe: Array = _recipe_at.call(from + 0.5 * _cell_m)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([_seed, cell, 7177])
		var taken := []   # [from, to] of each group laid in this cell
		for row: Array in recipe:
			if row[0] < 0:
				continue
			var f := Rubble.family(row[0])
			var times: float = rubble.amount if f["what"] == "rock" else rubble.logs
			var groups := _poisson(rng, row[1] * _cell_m / 100.0 * times)
			for g in groups:
				var group := _group(f, row[0], rng)
				var long: float = group["long"]
				if long + 2.0 * _clear >= _cell_m:
					continue
				for attempt in 4:
					var start := from + _clear + rng.randf() * (_cell_m - long - 2.0 * _clear)
					var on: String = _fits.call(start, start + long)
					if on == "" or on in _keep_off or not _free.call(start, start + long):
						continue
					if taken.any(func(t: Array) -> bool: return t[0] < start + long + _clear and t[1] > start - _clear):
						continue
					taken.append([start, start + long])
					for piece: Dictionary in group["pieces"]:
						piece["x"] += start
						pieces.append(piece)
					if group["pieces"][0].has("step"):
						_fit_ledge(group["pieces"], start, start + long, rng)
					else:
						for piece: Dictionary in group["pieces"]:
							_let_in(piece, f)
					break
		return pieces

	# A group of one family: its pieces, placed from 0 along, and how long it is.
	func _group(f: Dictionary, family: int, rng: RandomNumberGenerator) -> Dictionary:
		var pieces := []
		var steps: Array = f.get("steps", [0, 0])
		var long := 0.0
		if steps[1] > 0:
			# a ledge: slabs rising one behind another, each step a little up from the last
			var count := rng.randi_range(int(steps[0]), int(steps[1]))
			var rise := 0.0
			var x := 0.0
			for n in count:
				var piece := Rubble.make(f, rng, rubble.size, rubble.tall)
				var step: float = rng.randf_range(f["step_m"][0], f["step_m"][1]) * rubble.size
				rise += step if n > 0 else 0.0
				piece["rise"] = rise
				piece["step"] = [n, count, step]
				piece["x"] = x + piece["half"]
				x += 2.0 * piece["half"] * rng.randf_range(0.75, 0.95)   # treads side by side, each just overlapping the last
				long = maxf(long, piece["x"] + piece["half"])
				_finish(piece, f, family)
				pieces.append(piece)
			return { "pieces": pieces, "long": long }
		var count := rng.randi_range(int(f["group"][0]), int(f["group"][1]))
		var spread: float = f.get("spread_m", 0.0) * rubble.size
		var x := 0.0
		for n in count:
			var piece := Rubble.make(f, rng, rubble.size, rubble.tall)
			piece["rise"] = 0.0
			# the next lies close (touching, often) or a gap off, never past the group's spread
			var least := 0.05 if f["what"] == "log" else -0.25   # stones may lean on one another; logs lie apart
			x += piece["half"] + (rng.randf_range(least, 1.0) * spread / maxf(count, 1) if n > 0 else 0.0)
			x = maxf(x, piece["half"])
			piece["x"] = x
			x += piece["half"]
			long = maxf(long, x)
			_finish(piece, f, family)
			pieces.append(piece)
		return { "pieces": pieces, "long": long }

	# A ledge follows the lie of the ground: each tread flat, level with the ground at its upper end and a
	# lip proud of it, so that where the ground falls its risers stand as tall as the fall over a tread. On
	# level ground the steps go up and come down again.
	func _fit_ledge(steps: Array, from: float, to: float, rng: RandomNumberGenerator) -> void:
		var all := Rubble.table()
		var lip: Array = all.get("lip_m", [0.06, 0.22])
		var fall: float = (_ground_at.call(to) - _ground_at.call(from)) / maxf(to - from, 0.1)
		var count := steps.size()
		for n in count:
			var piece: Dictionary = steps[n]
			var x: float = piece["x"]
			var half: float = piece["half"]
			var ground: float = _ground_at.call(x)
			var top: float
			if absf(fall) > 0.08:
				var upper: float = x - half if fall < 0.0 else x + half
				top = maxf(_ground_at.call(upper), ground) + rng.randf_range(lip[0], lip[1]) * rubble.size
			else:
				var climbed := 0.0
				for k in mini(n, count - 1 - n) + 1:
					climbed += steps[k]["step"][2] if k > 0 else rng.randf_range(lip[0], lip[1]) * rubble.size
				top = ground + climbed
			piece["rise"] = top - ground - piece["above"]
			piece["base"] = ground + piece["rise"]

	# On a slope a stone shows more of itself on the downhill side: it is let further into the ground until
	# no side of it stands out further than its kind may.
	func _let_in(piece: Dictionary, f: Dictionary) -> void:
		var most_up: float = f.get("most_up_m", Rubble.table().get("most_up_m", 0.38)) * rubble.tall
		var x: float = piece["x"]
		var half: float = piece["half"]
		var ground: float = _ground_at.call(x)
		var lowest := minf(ground, minf(_ground_at.call(x - half), _ground_at.call(x + half)))
		var over: float = ground + piece["rise"] + piece["above"] - lowest - most_up
		if over > 0.0:
			piece["rise"] -= over
		piece["base"] = ground + piece["rise"]

	func _finish(piece: Dictionary, f: Dictionary, family: int) -> void:
		piece["family"] = family
		piece["soil"] = f["soil"]
		piece["form"] = Rubble.FORMS.find(f["form"])

	static func _poisson(rng: RandomNumberGenerator, mean: float) -> int:
		var limit := exp(-mean)
		var n := 0
		var p := rng.randf()
		while p > limit and n < 20:
			n += 1
			p *= rng.randf()
		return n


static var _shared: Rubble

## The player's amount and size of rocks and logs, as a whole.
static func shared() -> Rubble:
	if _shared == null:
		_shared = Rubble.new()
		_shared.amount = table().get("amount", 1.0)
		_shared.size = table().get("size", 1.0)
		_shared.logs = _shared.amount
	return _shared


## The knobs as the player's obstacles file keeps them.
func knobs() -> Dictionary:
	return { "amount": amount, "logs": logs, "size": size, "tall": tall }


## Set from the player's file: each knob held in its range; one the file does not have is left as it is.
func set_knobs(from: Dictionary) -> void:
	for key: String in KNOBS:
		if from.get(key) is float or from.get(key) is int:
			set(key, clampf(float(from[key]), KNOBS[key].x, KNOBS[key].y))
