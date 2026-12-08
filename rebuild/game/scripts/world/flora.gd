class_name Flora
extends RefCounted
## What grows where on a continent. Given a place, it tells from the maps what kind of ground it is (a
## creek line, a salt pan, range country, a paddock, an ice field ...) in which ecoregion, and so which
## stand of plants is found there and how thickly each of its layers stands. The stands and the rules are
## data: country.json in the map's own folder, with the list of its plant pictures, sprites.json. A map
## that has not got both yet has no plants. Nothing here is changed once it is loaded, so many threads
## may ask at once.

const COUNTRY := "country.json"   # in the map's folder
const LAYERS: Array[String] = ["tree", "shrub", "ground", "thing"]
const GROUNDS: Array[String] = ["plain", "sand", "rock", "creek", "swamp", "salt", "coast", "mangrove", "farm", "ice", "rubble"]
enum { PLAIN, SAND, ROCK, CREEK, SWAMP, SALT, COAST, MANGROVE, FARM, ICE, RUBBLE }
const MEASURED := 9           # shares of the ground the map measures: FloraMap.MEASURED
const HIGH_APPLIES: Array[int] = [PLAIN, SAND, ROCK, CREEK, SWAMP]   # the kinds of ground that height changes (those a map's `high_not` names only from the step at its high_not_under_m up)
const LOOK_ROOM := 4 + FloraMap.READINGS   # numbers `look` needs room for
const NOISE := 256            # the wave table is this many readings each way,
const LUMP := 4               # and a lump in it is this many readings across
const WANDER_KM := 4.0        # how far apart the swings of a wandering border are
const KM_PER_DEGREE := 111.195
## How readily a stand's washouts hold water to ford (its `creeks`): how much water must run to one (Washouts'
## `runs`, 0 to 1). Wet country: every washout that water runs to; some: where a creek line of some size
## crosses; dry: only the biggest. By feel, not measured.
const CREEKS := { "wet": 0.01, "some": 0.45, "dry": 0.8 }
const FLOORS: Array[String] = ["", "sand", "clay", "salt", "litter", "grit", "grass", "crop", "mud", "rock", "snow", "moss", "lava", "clinker"]   # as backdrop.gdshader numbers them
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
var creek_runs := PackedFloat32Array()        # how much water must run to a washout there (0 to 1) for it to hold a creek: see CREEKS
# For each kind of thing:
var limited := PackedByteArray()              # 1 if it only grows in part of the country
var patch_across := 45.0
var patch_thin := 0.35
var patch_thick := 1.6
var kind_across := 70.0
var waves := PackedFloat32Array()             # NOISE x NOISE readings of smooth lumps, each 0..1, for anything that comes and goes

var _map: MapData
var _country: FloraMap
var _follows := PackedFloat32Array()          # layer * MEASURED + what the map measures: how much the layer follows it
var _layer_least := PackedFloat32Array()
var _limits := PackedFloat32Array()           # kind * 5: lat over, lat under, lon over, lon under, or lat under
var _region_of := PackedInt32Array()          # the map's region value -> a place in the lists below, -1 none
var _grounds: Array[PackedInt32Array] = []    # region -> the stand for each kind of ground, -1 not named
var _open_under := PackedFloat32Array()       # region -> the tree share under which the plain is its open stand,
var _open_stand := PackedInt32Array()         # which is this (-1 none)
var _dense_over := PackedFloat32Array()       # region -> the tree share at and over which the plain is its dense stand,
var _dense_stand := PackedInt32Array()        # which is this (-1 none)
var _high: Array[PackedFloat32Array] = []     # region -> threes: real metres, the stand at and above it, the least tree share it needs
var _split := PackedFloat32Array()            # region -> the latitude or longitude it is cut at (NAN if whole),
var _split_by_lon := PackedByteArray()        # 1 if that is a longitude,
var _split_to := PackedInt32Array()           # region * 2 -> the part north (or west) of it, the part south (or east)
var _list := ""                               # the file all this was read from
var _tell := {}
var _ice_snow := 0.5                          # the share of the ground under lasting snow at which it is ice country
var _rubble := {}                             # how this map's rock is told from its rubble (the `darker` of the rock in its ground.json: RouteRules.darker_here); empty: it has none
var _sharp_rock := false                      # whether what grows beside bare rock stands as thick as away from it (the map's `sharp_rock`)
var _high_not := PackedInt32Array()           # the kinds of ground that height does not change on this map,
var _high_not_under := INF                    # short of a step this high (m)
var _coast_reach := 12.0                      # km inland the map's nearness to the sea runs out
var _coast_not_on := PackedStringArray()      # surfaces that keep their own ground by the sea (a beach is sand, not coast)
var _wander := Vector2.ZERO                   # degrees a border can wander by, east and north
var _paddock := Vector2.ZERO                  # degrees across a paddock

static var trial := PackedStringArray()   # a plant list and a picture list to use in place of the map's own, for trying them out
static var _only: Flora
static var _only_of: MapData   # the map `_only` was read for, or was found to have no plants


## The plants of a map's country, read once and kept. Null if the map has no plant lists yet, or if
## anything could not be read.
static func shared(map: MapData) -> Flora:
	if _only_of != map:
		_only_of = map
		_only = null
		if trial.size() == 2:
			_only = from_files(map, trial[0], trial[1])
		elif FileAccess.file_exists(map.beside(COUNTRY)) and FileAccess.file_exists(map.beside(FloraArt.LIST)):
			_only = from_files(map, map.beside(COUNTRY), map.beside(FloraArt.LIST))
	return _only


## Let go of the plants kept (and of the map they were read for, and their pictures): call when the game
## turns to another map.
static func forget() -> void:
	_only = null
	_only_of = null
	FloraArt.forget()


## The plants of a map as two files say (a plant list and a list of plant pictures), read afresh and not
## kept: for trying a list out. Null if they could not be read.
static func from_files(map: MapData, country_path: String, pictures_path: String) -> Flora:
	var flora := Flora.new()
	return flora if flora._read(map, country_path, pictures_path) else null


## What stands at a place: the stand's number (-1 where nothing grows: water, or off the land), and in
## into[0..3] how many of each layer's plants there are to a square metre. `into` needs LOOK_ROOM numbers.
func look(lon: float, lat: float, into: PackedFloat32Array) -> int:
	if _map.wet_at(lon, lat, true) >= MapData.SHORE:   # sea, a lake or a river as the map has them (a flood stands over what grows): inside the rounded edge the land behind is drawn with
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
		if _split_by_lon[region] == 1:
			region = _split_to[region * 2 + (0 if lon + east < _split[region] else 1)]
		else:
			region = _split_to[region * 2 + (0 if lat + north >= _split[region] else 1)]
	var shares := PackedFloat32Array()
	shares.resize(FloraMap.READINGS)
	_country.read(lon, lat, shares)
	var grounds := _grounds[region]
	var ground := _ground_at(lon, lat, shares, grounds)
	var stand := grounds[ground]
	# Beside bare rock the map's shares are part bare, and by them the growth would thin out toward the rock.
	# On a map that says its rock's edge is sharp (a lava flow stops against whole forest), what is not rock
	# is as thickly grown as if none of it were bare.
	var grown := 1.0
	if _sharp_rock and ground != ROCK and ground != RUBBLE and shares[FloraMap.BARE] > 0.0:
		grown = 1.0 / maxf(1.0 - shares[FloraMap.BARE], 0.25)
	var trees := minf(shares[FloraMap.TREE] * grown, 1.0)
	if ground == PLAIN:
		if _open_stand[region] >= 0 and trees < _open_under[region]:
			stand = _open_stand[region]
		elif _dense_stand[region] >= 0 and trees >= _dense_over[region]:
			stand = _dense_stand[region]
	if ground in HIGH_APPLIES:
		var high := _high[region]
		if not high.is_empty():
			var metres := _map.height_at(lon, lat)
			var from := _high_not_under if ground in _high_not else -INF   # (a lava flow is bare lava at any height, short of the summits)
			for n in range(0, high.size(), 3):
				if metres >= high[n] and trees >= high[n + 2] and high[n] >= from:
					stand = int(high[n + 1])
	if stand < 0:
		return -1
	for layer in LAYERS.size():
		var whole := 0.0
		for part in MEASURED:
			whole += _follows[layer * MEASURED + part] * shares[part] * (1.0 if grown == 1.0 or layer == 3 else (0.0 if part == FloraMap.BARE else grown))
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
	var surface := _map.surface_names[_map.surface_at(lon, lat)]
	if grounds[ICE] != grounds[PLAIN] and (surface == "ice" or shares[FloraMap.SNOW] >= _ice_snow):
		return ICE
	if grounds[MANGROVE] != grounds[PLAIN] and shares[FloraMap.SWAMP] >= _tell["mangrove"] and sea_km <= _tell["mangrove_sea_km"]:
		return MANGROVE
	if grounds[SALT] != grounds[PLAIN] and surface == "mud" and shares[FloraMap.BARE] >= _tell["salt"]:
		return SALT
	if grounds[SWAMP] != grounds[PLAIN] and shares[FloraMap.SWAMP] >= _tell["swamp"]:
		return SWAMP
	if grounds[CREEK] != grounds[PLAIN] and shares[FloraMap.CREEK] >= _tell["creek"]:
		return CREEK
	if grounds[COAST] != grounds[PLAIN] and sea_km <= _tell["coast_km"] and surface not in _coast_not_on:
		return COAST
	if grounds[FARM] != grounds[PLAIN] and shares[FloraMap.CROP] > 0.02:
		# one paddock is all crop or none: the share of crop says how many paddocks are
		var paddock := Vector2i(floori(lon / _paddock.x), floori(lat / _paddock.y))
		if _chance(paddock.x, paddock.y) < shares[FloraMap.CROP]:
			return FARM
	# (rock that is its map's other, darker kind of rock is rubble: Hawaii's two lavas, told as its ground.json tells them)
	if surface == "rock" and grounds[RUBBLE] != grounds[PLAIN] and not _rubble.is_empty() and RouteRules.darker_here(_map, lon, lat, _rubble):
		return RUBBLE
	if surface == "rock" and grounds[ROCK] != grounds[PLAIN]:
		return ROCK
	if (surface == "sand" or surface == "dunes") and grounds[SAND] != grounds[PLAIN]:
		return SAND
	return PLAIN


# A number from 0 up to 1 that is always the same for the same two whole numbers.
static func _chance(a: int, b: int) -> float:
	var s := (a * 0x9E3779B1 + b * 0x85EBCA6B) & 0xFFFFFFFF
	s = ((s ^ (s >> 16)) * 0x7FEB352D) & 0xFFFFFFFF
	s = ((s ^ (s >> 15)) * 0x846CA68B) & 0xFFFFFFFF
	return float((s ^ (s >> 16)) & 0xFFFFFF) / 16777216.0


func _read(map: MapData, country_path: String, pictures_path: String) -> bool:
	_map = map
	_list = country_path
	art = FloraArt.shared(pictures_path)
	_country = map.country()
	var data: Variant = JsonFile.read(_list)
	if art == null or data == null or _country == null or not _country.is_ready():
		return false
	if int(data.get("format", 0)) != 1:
		push_error("%s: this build reads plant list format 1" % _list)
		return false
	_tell = data["telling"]
	_ice_snow = _tell.get("ice", 0.5)
	_rubble = {}
	var own_ground: Variant = JsonFile.read(map.beside("ground.json")) if FileAccess.file_exists(map.beside("ground.json")) else null
	if own_ground is Dictionary:
		for surface: Dictionary in own_ground.get("surfaces", []):
			if surface.get("id", "") == "rock" and surface.has("darker"):
				_rubble = surface["darker"]
	_sharp_rock = _tell.get("sharp_rock", 0.0) > 0.0
	_high_not_under = _tell.get("high_not_under_m", INF)
	_high_not.clear()
	for name: String in _tell.get("high_not", []):
		_high_not.append(GROUNDS.find(name))
	_coast_not_on = PackedStringArray(_tell.get("coast_not_on", []))
	var info: Dictionary = JsonFile.read(map.info_path())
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
	_follows.resize(LAYERS.size() * MEASURED)
	var sound := true
	for layer in LAYERS.size():
		var rule: Dictionary = layers[LAYERS[layer]]
		_layer_least.append(rule["least"])
		for part in MEASURED:
			_follows[layer * MEASURED + part] = rule["follows"].get(FloraMap.MEASURED[part], 0.0)
		for followed: String in rule["follows"]:
			if followed not in FloraMap.MEASURED:
				push_error("%s: the %s layer follows %s, which the map does not measure" % [_list, LAYERS[layer], followed])
				sound = false
	return sound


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
			push_error("%s: limits name %s, which has no pictures" % [_list, name])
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
			push_error("%s: stand %s has a floor of %s, which is not a kind of floor" % [_list, name, lies[0]])
			sound = false
		floor_kind.append(maxi(FLOORS.find(String(lies[0])), 0))
		floor_much.append(clampf(lies[1], 0.0, 1.0))
		floor_colour.append(Color(String(lies[2])))
		var creeks: String = stands[name].get("creeks", "some")
		if not CREEKS.has(creeks):
			push_error("%s: stand %s has creeks that are %s, which is not one of wet, some and dry" % [_list, name, creeks])
			sound = false
		creek_runs.append(CREEKS.get(creeks, CREEKS["some"]))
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
					push_error("%s: stand %s has %s, which has no pictures" % [_list, name, kind_name])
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
		_split_by_lon.append(0)
		_split_to.append_array(PackedInt32Array([-1, -1]))
		_open_under.append(0.0)
		_open_stand.append(-1)
		_dense_over.append(0.0)
		_dense_stand.append(-1)
		if region.has("split"):
			var cut: Dictionary = region["split"]
			var by_lon := cut.has("lon")
			var first: String = cut.get("west", "") if by_lon else cut.get("north", "")
			var second: String = cut.get("east", "") if by_lon else cut.get("south", "")
			_split[_split.size() - 1] = cut["lon"] if by_lon else cut["lat"]
			_split_by_lon[_split_by_lon.size() - 1] = 1 if by_lon else 0
			_split_to[_split_to.size() - 2] = names.find(first)
			_split_to[_split_to.size() - 1] = names.find(second)
			if names.find(first) < 0 or names.find(second) < 0:
				push_error("%s: %s is split into parts that are not listed" % [_list, name])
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
			push_error("%s: nothing is listed for the ecoregion %s" % [_list, _country.regions[value]])
			sound = false
	return sound


func _stand_named(name: String, region: String) -> int:
	var stand := stand_names.find(name)
	if stand < 0:
		push_error("%s: %s names the stand \"%s\", which is not listed" % [_list, region, name])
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
