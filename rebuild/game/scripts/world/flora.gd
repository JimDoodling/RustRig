class_name Flora
extends RefCounted
## What grows where in Australia. Given a place, it tells from the maps what kind of ground it is (a
## creek line, a salt pan, range country, a paddock ...) in which ecoregion, and so which stand of plants
## is found there and how thickly each of its layers stands. The stands and the rules are data:
## data/flora/country.json. Nothing here is changed once it is loaded, so many threads may ask at once.

const COUNTRY := "res://data/flora/country.json"
const LAYERS: Array[String] = ["tree", "shrub", "ground", "thing"]
const GROUNDS: Array[String] = ["plain", "sand", "rock", "creek", "swamp", "salt", "coast", "mangrove", "farm"]
enum { PLAIN, SAND, ROCK, CREEK, SWAMP, SALT, COAST, MANGROVE, FARM }
const HIGH_APPLIES: Array[int] = [PLAIN, SAND, ROCK, CREEK, SWAMP]   # the kinds of ground that height changes
const LOOK_ROOM := 4 + FloraMap.READINGS   # numbers `look` needs room for
const NOISE := 256            # the wave table is this many readings each way,
const LUMP := 4               # and a lump in it is this many readings across
const WANDER_KM := 4.0        # how far apart the swings of a wandering border are
const KM_PER_DEGREE := 111.195
const FLOORS: Array[String] = ["", "sand", "clay", "salt", "litter", "grit", "grass", "crop", "mud", "rock"]   # as backdrop.gdshader numbers them
const HA := 10000.0           # square metres

var art: FloraArt
var stand_names := PackedStringArray()
# For each stand's layer (at stand * 4 + layer):
var per_m2 := PackedFloat32Array()            # plants to a square metre where the layer is whole
var least := PackedFloat32Array()             # the least share of that it thins to
var kinds: Array[PackedInt32Array] = []       # the kinds in it,
var upto: Array[PackedFloat32Array] = []      # and the running total of their shares, ending at 1
var area := PackedFloat32Array()              # the picture area of one of its plants (square m), by share
var tallest := PackedFloat32Array()           # its tallest kind (m)
# For each stand, the loose stones that lie on its ground (painted into the land, not stood on it):
var stone_cover := PackedFloat32Array()       # the share of the ground under them where it is stoniest; 0 none
var stone_colour := PackedColorArray()
# and the floor it has: the fine things the country leaves on its ground (FLOORS; 0 none), how strongly, their colour
var floor_kind := PackedInt32Array()
var floor_much := PackedFloat32Array()
var floor_colour := PackedColorArray()
# For each kind of thing:
var limited := PackedByteArray()              # 1 if it only grows in part of the country
var patch_across := 45.0
var patch_thin := 0.35
var patch_thick := 1.6
var kind_across := 70.0
var waves := PackedFloat32Array()             # NOISE x NOISE readings of smooth lumps, each 0..1, for anything that comes and goes

var _map: MapData
var _country: FloraMap
var _follows := PackedFloat32Array()          # layer * 6 + what the map measures: how much the layer follows it
var _layer_least := PackedFloat32Array()
var _limits := PackedFloat32Array()           # kind * 5: lat over, lat under, lon over, lon under, or lat under
var _region_of := PackedInt32Array()          # the map's region value -> a place in the lists below, -1 none
var _grounds: Array[PackedInt32Array] = []    # region -> the stand for each kind of ground, -1 not named
var _open_under := PackedFloat32Array()       # region -> the tree share under which the plain is its open stand,
var _open_stand := PackedInt32Array()         # which is this (-1 none)
var _dense_over := PackedFloat32Array()       # region -> the tree share at and over which the plain is its dense stand,
var _dense_stand := PackedInt32Array()        # which is this (-1 none)
var _high: Array[PackedFloat32Array] = []     # region -> threes: real metres, the stand at and above it, the least tree share it needs
var _split := PackedFloat32Array()            # region -> the latitude it is cut at (NAN if whole),
var _split_to := PackedInt32Array()           # region * 2 -> the part north of it, the part south
var _tell := {}
var _coast_reach := 12.0                      # km inland the map's nearness to the sea runs out
var _wander := Vector2.ZERO                   # degrees a border can wander by, east and north
var _paddock := Vector2.ZERO                  # degrees across a paddock

static var _only: Flora


## The country's plants for a map, read once and kept. Null if anything could not be read.
static func shared(map: MapData, info_path: String) -> Flora:
	if _only == null or _only._map != map:
		var flora := Flora.new()
		_only = flora if flora._read(map, info_path) else null
	return _only


## What stands at a place: the stand's number (-1 where nothing grows: water, or off the land), and in
## into[0..3] how many of each layer's plants there are to a square metre. `into` needs LOOK_ROOM numbers.
func look(lon: float, lat: float, into: PackedFloat32Array) -> int:
	if _map.surface_at(lon, lat) <= 1:   # sea, or a lake
		return -1
	# borders wander: the region is read a little to one side, by a smooth swing
	var wave_at := Vector2(lon, lat) * (KM_PER_DEGREE / WANDER_KM)
	var east := (wave(wave_at.x, wave_at.y) - 0.5) * 2.0 * _wander.x
	var north := (wave(wave_at.x + 91.7, wave_at.y + 37.1) - 0.5) * 2.0 * _wander.y
	var value := _country.region_at(lon + east, lat + north)
	if value == 0:
		value = _country.region_at(lon, lat)
	var region := _region_of[value] if value < _region_of.size() else -1
	if region < 0:
		return -1
	if not is_nan(_split[region]):
		region = _split_to[region * 2 + (0 if lat + north >= _split[region] else 1)]
	var shares := PackedFloat32Array()
	shares.resize(FloraMap.READINGS)
	_country.read(lon, lat, shares)
	var grounds := _grounds[region]
	var ground := _ground_at(lon, lat, shares, grounds)
	var stand := grounds[ground]
	var trees := shares[FloraMap.TREE]
	if ground == PLAIN:
		if _open_stand[region] >= 0 and trees < _open_under[region]:
			stand = _open_stand[region]
		elif _dense_stand[region] >= 0 and trees >= _dense_over[region]:
			stand = _dense_stand[region]
	if ground in HIGH_APPLIES:
		var high := _high[region]
		if not high.is_empty():
			var metres := _map.height_at(lon, lat)
			for n in range(0, high.size(), 3):
				if metres >= high[n] and trees >= high[n + 2]:
					stand = int(high[n + 1])
	if stand < 0:
		return -1
	for layer in LAYERS.size():
		var whole := 0.0
		for part in 6:
			whole += _follows[layer * 6 + part] * shares[part]
		var at := stand * 4 + layer
		into[layer] = per_m2[at] * maxf(least[at], minf(whole, 1.0))
	return stand


## True if a kind grows at a place at all: some things keep to one part of the country.
func grows(kind: int, lon: float, lat: float) -> bool:
	if limited[kind] == 0:
		return true
	var at := kind * 5
	if lat < _limits[at + 4]:
		return true
	return lat > _limits[at] and lat < _limits[at + 1] and lon > _limits[at + 2] and lon < _limits[at + 3]


## Smooth lumps one across, each 0..1; they come round again after NOISE / LUMP.
func wave(x: float, y: float) -> float:
	x *= LUMP
	y *= LUMP
	var i := floori(x)
	var j := floori(y)
	var tx := x - i
	var ty := y - j
	var i0 := i & (NOISE - 1)
	var i1 := (i + 1) & (NOISE - 1)
	var j0 := (j & (NOISE - 1)) * NOISE
	var j1 := ((j + 1) & (NOISE - 1)) * NOISE
	return lerpf(lerpf(waves[j0 + i0], waves[j0 + i1], tx), lerpf(waves[j1 + i0], waves[j1 + i1], tx), ty)


## The stand a name stands for, or -1.
func stand_of(name: String) -> int:
	return stand_names.find(name)


# Which kind of ground a place is, among those the region names.
func _ground_at(lon: float, lat: float, shares: PackedFloat32Array, grounds: PackedInt32Array) -> int:
	var sea_km := (1.0 - shares[FloraMap.COAST]) * _coast_reach
	if grounds[MANGROVE] != grounds[PLAIN] and shares[FloraMap.SWAMP] >= _tell["mangrove"] and sea_km <= _tell["mangrove_sea_km"]:
		return MANGROVE
	var surface := _map.surface_names[_map.surface_at(lon, lat)]
	if grounds[SALT] != grounds[PLAIN] and surface == "mud" and shares[FloraMap.BARE] >= _tell["salt"]:
		return SALT
	if grounds[SWAMP] != grounds[PLAIN] and shares[FloraMap.SWAMP] >= _tell["swamp"]:
		return SWAMP
	if grounds[CREEK] != grounds[PLAIN] and shares[FloraMap.CREEK] >= _tell["creek"]:
		return CREEK
	if grounds[COAST] != grounds[PLAIN] and sea_km <= _tell["coast_km"]:
		return COAST
	if grounds[FARM] != grounds[PLAIN] and shares[FloraMap.CROP] > 0.02:
		# one paddock is all crop or none: the share of crop says how many paddocks are
		var paddock := Vector2i(floori(lon / _paddock.x), floori(lat / _paddock.y))
		if _chance(paddock.x, paddock.y) < shares[FloraMap.CROP]:
			return FARM
	if surface == "rock" and grounds[ROCK] != grounds[PLAIN]:
		return ROCK
	if surface == "sand" and grounds[SAND] != grounds[PLAIN]:
		return SAND
	return PLAIN


# A number from 0 up to 1 that is always the same for the same two whole numbers.
static func _chance(a: int, b: int) -> float:
	var s := (a * 0x9E3779B1 + b * 0x85EBCA6B) & 0xFFFFFFFF
	s = ((s ^ (s >> 16)) * 0x7FEB352D) & 0xFFFFFFFF
	s = ((s ^ (s >> 15)) * 0x846CA68B) & 0xFFFFFFFF
	return float((s ^ (s >> 16)) & 0xFFFFFF) / 16777216.0


func _read(map: MapData, info_path: String) -> bool:
	_map = map
	art = FloraArt.shared()
	_country = FloraMap.load_file(info_path)
	var data: Variant = JsonFile.read(COUNTRY)
	if art == null or data == null or not _country.is_ready():
		return false
	if int(data.get("format", 0)) != 1:
		push_error("%s: this build reads plant list format 1" % COUNTRY)
		return false
	_tell = data["telling"]
	var info: Dictionary = JsonFile.read(info_path)
	_coast_reach = info["country"]["coast_km"]
	var patchiness: Dictionary = data["patchiness"]
	patch_across = patchiness["across_m"]
	patch_thin = patchiness["thin"]
	patch_thick = patchiness["thick"]
	kind_across = patchiness["kind_across_m"]
	var middle := deg_to_rad((map.north + map.south) * 0.5)
	_wander = Vector2(_tell["border_km"] / (KM_PER_DEGREE * cos(middle)), _tell["border_km"] / KM_PER_DEGREE)
	_paddock = Vector2(_tell["paddock_km"] / (KM_PER_DEGREE * cos(middle)), _tell["paddock_km"] / KM_PER_DEGREE)
	_make_waves()
	var sound := _read_layers(data["layers"]) and _read_limits(data["limits"]) and _read_stands(data["stands"], data.get("scarce", {}))
	return sound and _read_regions(data["ecoregions"])


func _read_layers(layers: Dictionary) -> bool:
	var measured: Array[String] = ["tree", "shrub", "grass", "crop", "swamp", "bare"]
	_follows.resize(LAYERS.size() * 6)
	for layer in LAYERS.size():
		var rule: Dictionary = layers[LAYERS[layer]]
		_layer_least.append(rule["least"])
		for part in 6:
			_follows[layer * 6 + part] = rule["follows"].get(measured[part], 0.0)
	return true


func _read_limits(limits: Dictionary) -> bool:
	var count := art.kinds.size()
	limited.resize(count)
	_limits.resize(count * 5)
	for kind in count:
		_limits[kind * 5] = -INF
		_limits[kind * 5 + 1] = INF
		_limits[kind * 5 + 2] = -INF
		_limits[kind * 5 + 3] = INF
		_limits[kind * 5 + 4] = -INF
	var sound := true
	for name: String in limits:
		var kind := art.kind_of(name)
		if kind < 0:
			push_error("%s: limits name %s, which has no pictures" % [COUNTRY, name])
			sound = false
			continue
		var limit: Dictionary = limits[name]
		limited[kind] = 1
		_limits[kind * 5] = limit.get("north_of", -INF)
		_limits[kind * 5 + 1] = limit.get("south_of", INF)
		_limits[kind * 5 + 2] = limit.get("east_of", -INF)
		_limits[kind * 5 + 3] = limit.get("west_of", INF)
		_limits[kind * 5 + 4] = limit.get("or_south_of", -INF)
	return sound


# scarce: kinds that stand only a share as often as the stands' own numbers say, wherever they are named.
# The other kinds of a stand keep their numbers.
func _read_stands(stands: Dictionary, scarce: Dictionary) -> bool:
	var sound := true
	for name: String in stands:
		stand_names.append(name)
		var stones: Array = stands[name].get("stones", [0.0, "000000"])
		stone_cover.append(clampf(stones[0], 0.0, 1.0))
		stone_colour.append(Color(String(stones[1])))
		var lies: Array = stands[name].get("floor", ["", 0.0, "000000"])
		if FLOORS.find(String(lies[0])) < 0:
			push_error("%s: stand %s has a floor of %s, which is not a kind of floor" % [COUNTRY, name, lies[0]])
			sound = false
		floor_kind.append(maxi(FLOORS.find(String(lies[0])), 0))
		floor_much.append(clampf(lies[1], 0.0, 1.0))
		floor_colour.append(Color(String(lies[2])))
		for layer in LAYERS.size():
			var row: Array = stands[name].get(LAYERS[layer], [0.0, {}])
			var shares: Dictionary = row[1].duplicate()
			var written := 0.0
			var total := 0.0
			for kind_name: String in shares:
				written += shares[kind_name]
				shares[kind_name] *= float(scarce.get(kind_name, 1.0))
				total += shares[kind_name]
			var these := PackedInt32Array()
			var running := PackedFloat32Array()
			var sum := 0.0
			var footprint := 0.0
			var top := 0.0
			for kind_name: String in shares:
				var kind := art.kind_of(kind_name)
				if kind < 0:
					push_error("%s: stand %s has %s, which has no pictures" % [COUNTRY, name, kind_name])
					sound = false
					continue
				sum += shares[kind_name] / total
				these.append(kind)
				running.append(sum)
				footprint += shares[kind_name] / total * art.tall[kind] * art.wide[kind]
				top = maxf(top, art.tall[kind])
			if not running.is_empty():
				running[running.size() - 1] = 1.0
			kinds.append(these)
			upto.append(running)
			per_m2.append(0.0 if these.is_empty() or written <= 0.0 else row[0] / HA * total / written)
			least.append(row[2] if row.size() > 2 else _layer_least[layer])
			area.append(maxf(footprint, 0.01))
			tallest.append(top)
	return sound


func _read_regions(regions: Dictionary) -> bool:
	var names := PackedStringArray(regions.keys())
	var sound := true
	for name in names:
		var region: Dictionary = regions[name]
		var grounds := PackedInt32Array()
		grounds.resize(GROUNDS.size())
		var high := PackedFloat32Array()
		_split.append(NAN)
		_split_to.append_array(PackedInt32Array([-1, -1]))
		_open_under.append(0.0)
		_open_stand.append(-1)
		_dense_over.append(0.0)
		_dense_stand.append(-1)
		if region.has("split"):
			var cut: Dictionary = region["split"]
			_split[_split.size() - 1] = cut["lat"]
			_split_to[_split_to.size() - 2] = names.find(cut["north"])
			_split_to[_split_to.size() - 1] = names.find(cut["south"])
			if names.find(cut["north"]) < 0 or names.find(cut["south"]) < 0:
				push_error("%s: %s is split into parts that are not listed" % [COUNTRY, name])
				sound = false
		else:
			var plain := _stand_named(region.get("plain", ""), name)
			sound = sound and plain >= 0
			for ground in GROUNDS.size():
				# a kind of ground the region does not name is its plain
				grounds[ground] = _stand_named(region[GROUNDS[ground]], name) if region.has(GROUNDS[ground]) else plain
				sound = sound and grounds[ground] >= 0
			if region.has("open"):
				_open_under[_open_under.size() - 1] = region["open"][0]
				_open_stand[_open_stand.size() - 1] = _stand_named(region["open"][1], name)
			if region.has("dense"):
				_dense_over[_dense_over.size() - 1] = region["dense"][0]
				_dense_stand[_dense_stand.size() - 1] = _stand_named(region["dense"][1], name)
			for step: Array in region.get("high", []):
				high.append(step[0])
				high.append(_stand_named(step[1], name))
				high.append(step[2] if step.size() > 2 else 0.0)
				sound = sound and high[high.size() - 2] >= 0.0
		_grounds.append(grounds)
		_high.append(high)
	_region_of.resize(_country.regions.size())
	for value in _country.regions.size():
		_region_of[value] = names.find(_country.regions[value])
		if value > 0 and _region_of[value] < 0:
			push_error("%s: nothing is listed for the ecoregion %s" % [COUNTRY, _country.regions[value]])
			sound = false
	return sound


func _stand_named(name: String, region: String) -> int:
	var stand := stand_names.find(name)
	if stand < 0:
		push_error("%s: %s names the stand \"%s\", which is not listed" % [COUNTRY, region, name])
	return stand


# The wave table, the same every run.
func _make_waves() -> void:
	var coarse := NOISE / LUMP
	waves.resize(NOISE * NOISE)
	for j in NOISE:
		for i in NOISE:
			var x := float(i) / LUMP
			var y := float(j) / LUMP
			var i0 := floori(x)
			var j0 := floori(y)
			var tx := x - i0
			var ty := y - j0
			tx = tx * tx * (3.0 - 2.0 * tx)
			ty = ty * ty * (3.0 - 2.0 * ty)
			var i1 := (i0 + 1) % coarse
			var j1 := (j0 + 1) % coarse
			waves[j * NOISE + i] = lerpf(lerpf(_chance(i0, j0), _chance(i1, j0), tx), lerpf(_chance(i0, j1), _chance(i1, j1), tx), ty)
