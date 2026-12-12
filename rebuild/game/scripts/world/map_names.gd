class_name MapNames
extends RefCounted
## The names a map can show (its GPS layer): towns, mountains and landmarks, rivers and lakes, deserts and
## other country, capes, islands and seas, and the lines of the rivers. Built by rebuild/mapmaker/names.py
## into the names file beside the map. The wild places (data/wild_places.json: iconic wild country and famous
## drives, each with a line on why it is known) are added to them as names of their own kind. A name has a level: how far the map must be zoomed in before it
## shows, where 1 is the whole map on a 1080p screen (WHOLE_MAP screen pixels to a map pixel).

const GROUPS: Array[String] = ["Towns", "Mountains", "Rivers and lakes", "Country", "Coast and sea", "Wild places"]
const GROUP_OF := { "capital": 0, "city": 0, "town": 0, "peak": 1, "range": 1, "landmark": 1, "river": 2, "lake": 2,
		"desert": 3, "country": 3, "cape": 4, "island": 4, "sea": 4, "wild": 5 }
const WRIT_LARGE: Array[String] = ["desert", "country", "sea"]   # kinds whose names are spelt in capitals, as on a printed map
const FIRST := { "capital": 0, "city": 1 }   # which names win a place when two that show together would overlap
const WHOLE_MAP := 0.163
const SQUARE := 256.0     # map pixels across one square of the grids the names and rivers are looked up by
const MOST_SQUARES := 400 # with more of the map than this in view, going through every name in turn is as quick
const WILD_PLACES := "res://data/wild_places.json"

# One entry for each name, the first to show first:
var words := PackedStringArray()    # as written on the map
var kind := PackedStringArray()
var group := PackedByteArray()      # which of GROUPS it is in
var at := PackedVector2Array()      # where, in map pixels
var level := PackedFloat32Array()
var why := PackedStringArray()      # a wild place's line on why it is known; empty for every other name
# and for each reach of a river:
var rivers: Array[PackedVector2Array] = []   # its line, in map pixels
var river_level := PackedFloat32Array()
var river_box: Array[Rect2] = []
var credit := ""
# A continent has tens of thousands of names and a map zoomed in shows a handful, so both are also kept
# by where they are: square of the map -> the ones in it (a river, in every square its box touches), in the lists' order.
var _names_by_square: Dictionary[Vector2i, PackedInt32Array] = {}
var _rivers_by_square: Dictionary[Vector2i, PackedInt32Array] = {}
static var _wild_places: Array = []   # all of data/wild_places.json's places, read when first wanted


## The names in a map's own folder (its names.json). Empty if there are none.
static func load_beside(map: MapData) -> MapNames:
	var found := MapNames.new()
	if not FileAccess.file_exists(map.beside("names.json")):
		return found
	var listing: Variant = JsonFile.read(map.beside("names.json"))
	if listing == null:
		return found
	if int(listing.get("format", 0)) != 1:
		push_error("%s: this build reads names format 1" % map.beside("names.json"))
		return found
	found.credit = listing["credit"]
	var kinds: Array = listing["kinds"]
	var rows: Array = listing["names"]
	# the wild places in this pack, as names of their own kind that show with the whole map in view
	kinds.append("wild")
	var why_of := {}   # place in the rows as read -> its line on why it is known
	for place in wild_places(map.pack):
		why_of[rows.size()] = place["why"]
		rows.append([place["name"], kinds.size() - 1, place["lon"], place["lat"], 1.0, 0, 0])
	# first to show first; of names that show together the capitals win a place, then cities, then the rest
	for n in rows.size():
		var its_kind: String = kinds[int(rows[n][1])]
		rows[n].append(FIRST.get(its_kind, FIRST.size()))
		rows[n].append(n)
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if a[4] != b[4]:
			return a[4] < b[4]
		if a[7] != b[7]:
			return a[7] < b[7]
		return a[8] < b[8])
	for row: Array in rows:
		var its_kind: String = kinds[int(row[1])]
		var name: String = row[0]
		if int(row[5]) > 0:
			name += "  %d m" % int(row[5])
		found.words.append(name.to_upper() if its_kind in WRIT_LARGE else name)
		found.kind.append(its_kind)
		found.group.append(GROUP_OF[its_kind])
		found.at.append(map.pixel_of(row[2], row[3]))
		found.level.append(row[4])
		found.why.append(why_of.get(int(row[8]), ""))
	for reach: Array in listing["rivers"]:
		var line := PackedVector2Array()
		var numbers: Array = reach[1]
		for n in range(0, numbers.size(), 2):
			line.append(map.pixel_of(numbers[n], numbers[n + 1]))
		var box := Rect2(line[0], Vector2.ZERO)
		for point in line:
			box = box.expand(point)
		found.rivers.append(line)
		found.river_level.append(reach[0])
		found.river_box.append(box.grow(1.0))
	for n in found.at.size():
		_add(found._names_by_square, Vector2i((found.at[n] / SQUARE).floor()), n)
	for n in found.river_box.size():
		var from := Vector2i((found.river_box[n].position / SQUARE).floor())
		var to := Vector2i((found.river_box[n].end / SQUARE).floor())
		for y in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				_add(found._rivers_by_square, Vector2i(x, y), n)
	return found


## The wild places (data/wild_places.json) that lie in a pack: { id, name, lon, lat, radius_km, packs, why, from }.
static func wild_places(pack: String) -> Array[Dictionary]:
	if _wild_places.is_empty() and FileAccess.file_exists(WILD_PLACES):
		var listing: Variant = JsonFile.read(WILD_PLACES)
		if listing is Dictionary:
			_wild_places = listing["places"]
	var found: Array[Dictionary] = []
	for place: Dictionary in _wild_places:
		if pack in place["packs"]:
			found.append(place)
	return found


static func _add(squares: Dictionary[Vector2i, PackedInt32Array], square: Vector2i, n: int) -> void:
	if not squares.has(square):
		squares[square] = PackedInt32Array()
	squares[square].append(n)


## The names that show at `closeness` (see level) and may lie within `view`, a rectangle in map pixels:
## their places in the lists, the first to show first. Some just outside the view may be among them.
func names_in(view: Rect2, closeness: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var from := Vector2i((view.position / SQUARE).floor())
	var to := Vector2i((view.end / SQUARE).floor())
	if (to.x - from.x + 1) * (to.y - from.y + 1) > MOST_SQUARES:
		for n in level.size():
			if level[n] > closeness:
				break
			found.append(n)
		return found
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for n in _names_by_square.get(Vector2i(x, y), PackedInt32Array()):
				if level[n] > closeness:
					break   # the rest of the square shows later still
				found.append(n)
	found.sort()
	return found


## The names that match `typed` (any case, the start of a word first, then anywhere in a name), the best first:
## their places in the lists, at most `most`, one for each name as written.
func find(typed: String, most: int = 8) -> PackedInt32Array:
	var want := typed.strip_edges().to_lower()
	if want.is_empty():
		return PackedInt32Array()
	var scored: Array[Vector2] = []   # (score, n): lower is better
	var seen := {}
	for n in words.size():
		var name := words[n].to_lower()
		var place := name.find(want)
		if place < 0 or seen.has(name):
			continue
		seen[name] = true
		var score := 0.0 if name == want else 1.0 if place == 0 else 2.0 if name[place - 1] in " -'(" else 3.0
		scored.append(Vector2(score * 1000.0 + minf(level[n], 999.0) + name.length() * 0.001, n))
	scored.sort()
	var found := PackedInt32Array()
	for k in mini(most, scored.size()):
		found.append(int(scored[k].y))
	return found


## The reaches of rivers that show at `closeness` and cross `view`, a rectangle in map pixels.
func rivers_in(view: Rect2, closeness: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var from := Vector2i((view.position / SQUARE).floor())
	var to := Vector2i((view.end / SQUARE).floor())
	if (to.x - from.x + 1) * (to.y - from.y + 1) > MOST_SQUARES:
		for n in rivers.size():
			if river_level[n] <= closeness and view.intersects(river_box[n]):
				found.append(n)
		return found
	var seen := {}
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			for n in _rivers_by_square.get(Vector2i(x, y), PackedInt32Array()):
				if not seen.has(n) and river_level[n] <= closeness and view.intersects(river_box[n]):
					seen[n] = true
					found.append(n)
	found.sort()
	return found
