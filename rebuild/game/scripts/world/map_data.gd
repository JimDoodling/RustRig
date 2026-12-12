class_name MapData
extends RefCounted
## A continent's map as data: the real height, the surface and the colour of the land at any longitude and
## latitude, the picture the player sees, and the named places. The maps are built by rebuild/mapmaker into a
## folder of their own (a "pack": data/maps/australia, data/maps/north_america) and described by its map.json.
## The big layers are cut into sheets that are read as they are wanted (MapSheets), so a map costs the same
## memory however much land it holds.

const EARTH_RADIUS_KM := 6371.0088
const PACKS := "res://data/maps/packs.json"   # the packs the game has
const PICTURE := "picture.pictures"   # the picture the player sees, packed (PackedPictures) from the map maker's picture.jpg
const HEIGHTS_MB := 192.0    # the most of each layer held at once: all of Australia, a good part of a bigger map
const SURFACES_MB := 64.0
const LAND_MB := 48.0
const BANK_BACK := 3.0   # surface pixels back from the water at which a bank's colour is read (bank_colour)
const SHORE := 0.5   # where wet_at passes this is the water's edge
const WATER_LOWS_KEPT := 60000   # water pixels whose level is remembered before all are forgotten
const WATER := 1     # the surface map's value for fresh water; the sea's is 0
const FLOOD_MB := 32.0     # the most of the flood map held at once
const FLOOD_EDGE := 0.25   # real metres of flood water over which `wet_at` goes from the water's edge to all water
const FLOOD_MEET := 0.5    # between pixels that drain to different waters the lower water wins: how sharply, per metre apart
const LAKES_SHRINK := 0.45 # in the worst drought a lake's edge has drawn back this far: `wet_at` of its water is this much less

var pack := ""                            # the folder it is in: "australia"
var name := ""                            # as the player reads it: "Australia"
var folder := ""
var west := 0.0
var east := 0.0
var north := 0.0
var south := 0.0
var width := 0
var height := 0
var surface_names := PackedStringArray()  # a surface map value is a place in this list
var places: Array = []                    # { name, lon, lat, people, rank }
var credits := PackedStringArray()
var _heights: MapSheets    # three bytes a pixel, Terrain-RGB
var _surfaces: MapSheets   # one byte a pixel
var _land: MapSheets       # three bytes a pixel, the land map's own (coarser) pixels
var _land_width := 0
var _land_height := 0
var _step := 0.1
var _offset := -10000.0
var _picture_path := ""
var _picture: Texture2D
var _info_path := ""
var _fine: FinePicture   # the picture again, finer, in sheets read as they are wanted; null if the pack has none
var _names: MapNames
var _has_country := false
var _water_lows := {}      # the height water stands at in the pixels asked about so far, by pixel (_water_low)
var _country: FloraMap
var _rivers: Waters        # the map's rivers as bodies of water, once a drive has asked for them (use_rivers)
var _rivers_asked := false
var _water := 0.0          # how wet the times are: -1 the worst drought, 0 as the map has it, 1 the worst flood (use_water)
var seasons: Seasons       # the seasons on the trip's date (snow, mud, floods), as the map screen last set them; null: none (as the map has it)
var _flood: MapSheets      # four bytes a pixel on the land map's grid: the water that floods each pixel (two bytes), its rise, and 255 less the strength of flood from which it reaches the pixel; null on a map with no flood map
var _flood_step := 0.125   # metres to a step of the first,
var _flood_from := -500.0  # which starts here,
var _rise_step := 0.05     # and to a step of the second
var _flood_wade := INF     # real metres of flood water over a place from which it is water to a drive (surface_on)


## The packs the game has, in the order the map screen offers them: their folder names. A pack that is
## listed but whose maps are not built yet (no map.json in its folder) is left out.
static func packs() -> PackedStringArray:
	var listing: Variant = JsonFile.read(PACKS)
	var built := PackedStringArray()
	if listing != null:
		for pack: String in listing["packs"]:
			if FileAccess.file_exists(path_of(pack)):
				built.append(pack)
	return built


## Where a pack's map is described.
static func path_of(pack_name: String) -> String:
	return PACKS.get_base_dir().path_join(pack_name).path_join("map.json")


static func load_pack(pack_name: String) -> MapData:
	return load_file(path_of(pack_name))


static func load_file(info_path: String) -> MapData:
	var map := MapData.new()
	var info: Variant = JsonFile.read(info_path)
	if info == null:
		return map
	if int(info.get("format", 0)) != 2:
		push_error("%s: this build reads map format 2" % info_path)
		return map
	map.folder = info_path.get_base_dir()
	map.pack = map.folder.get_file()
	map.name = info.get("name", map.pack.capitalize())
	map._info_path = info_path
	map.west = info["west"]
	map.east = info["east"]
	map.north = info["north"]
	map.south = info["south"]
	map.width = info["width"]
	map.height = info["height"]
	map.surface_names = PackedStringArray(info["surfaces"]["values"])
	map.places = info["places"]
	map.credits = PackedStringArray(info["credits"])
	map._has_country = info.has("country")
	map._step = info["heights"]["metres_per_step"]
	map._offset = info["heights"]["offset_m"]
	map._picture_path = map.folder.path_join(PICTURE)
	map._fine = FinePicture.open(map.folder, info)
	var heights: Dictionary = info["heights"]
	var surfaces: Dictionary = info["surfaces"]
	var land: Dictionary = info["land"]
	map._heights = MapSheets.open(map.folder.path_join(heights["folder"]), heights["as"], heights["sheet"], map.width, map.height, Image.FORMAT_RGB8, HEIGHTS_MB)
	map._surfaces = MapSheets.open(map.folder.path_join(surfaces["folder"]), surfaces["as"], surfaces["sheet"], map.width, map.height, Image.FORMAT_L8, SURFACES_MB)
	map._land_width = land["width"]
	map._land_height = land["height"]
	map._land = MapSheets.open(map.folder.path_join(land["folder"]), land["as"], land["sheet"], map._land_width, map._land_height, Image.FORMAT_RGB8, LAND_MB)
	if info.has("flood"):
		var flood: Dictionary = info["flood"]
		map._flood = MapSheets.open(map.folder.path_join(flood["folder"]), flood["as"], flood["sheet"], flood["width"], flood["height"], Image.FORMAT_RGBA8, FLOOD_MB)
		map._flood_step = flood["base_m_per_step"]
		map._flood_from = flood["base_from_m"]
		map._rise_step = flood["rise_m_per_step"]
	return map


func is_ready() -> bool:
	return _heights != null and _heights.is_ready() and _surfaces.is_ready() and _land.is_ready()


## Where the map is described: its map.json.
func info_path() -> String:
	return _info_path


## A file that goes with the map, in its folder (its plant list, its ground rules ...).
func beside(file: String) -> String:
	return folder.path_join(file)


## The map's big layers, for anyone counting what is held: heights, surfaces, land.
func layers() -> Array[MapSheets]:
	return [_heights, _surfaces, _land]


func picture() -> Texture2D:
	if _picture == null:
		_picture = PackedPictures.one(_picture_path)   # unpacked once: the map screen and the mini map share it
	return _picture


## The picture again, finer, for a map looked at close (shared by the map screen and the mini map); null if this map has none.
func fine_picture() -> FinePicture:
	return _fine


## The names that can be written on the map, read when first asked for.
func names() -> MapNames:
	if _names == null:
		_names = MapNames.load_beside(self)
	return _names


## What the map knows of the country (its ecoregions, what covers the ground, its creek lines), read when
## first asked for and shared by all who ask. Null on a map that has none.
func country() -> FloraMap:
	if _country == null and _has_country:
		_country = FloraMap.load_file(_info_path)
	return _country


## Have the map's rivers be bodies of water (Waters), as wide as they are on a drive at `m_per_km` game
## metres to a real kilometre: from then on wet_at, water_level_at, surface_on and river_at know them.
## Call it from the main thread before the readings begin: the rivers are read from their files the first time.
func use_rivers(m_per_km: float) -> void:
	if not _rivers_asked:
		_rivers_asked = true
		_rivers = Waters.load_beside(self)
	if _rivers != null:
		_rivers.drive_at(m_per_km)


## How wet the times are, from -1 (the worst drought) through 0 (as the map has it) to 1 (the worst flood).
## In a flood every water rises and stands over the land that drains to it and lies lower (flood_level_at):
## wet_at and water_level_at take it in, and flood water deeper than `wade_m` (real metres) is water to a
## drive (surface_on). In a drought lakes draw back from their edges and rivers run narrow, the least of
## them dry (Waters.runs). Set it before the readings of a drive begin.
func use_water(wetness: float, wade_m: float = INF) -> void:
	_water = clampf(wetness, -1.0, 1.0)
	_flood_wade = wade_m
	_water_lows.clear()
	if _rivers != null:
		_rivers.use_water(_water)


func water() -> float:
	return _water


## Whether the map can tell a flood (it has a flood map).
func floods() -> bool:
	return _flood != null and _flood.is_ready()


## The real height flood water stands at about a place, in metres above the sea; -INF where there is no
## flood, the place never floods, or the flood has not reached it yet. The place is under it only if its
## ground is lower. Each of the flood map's pixels has the water that floods it, how far that rises, and the
## strength of flood from which it gets there (over the lip of a hollow, or the land between); between
## pixels under the same water the level runs smoothly, and between two under different waters the lower wins.
func flood_level_at(lon: float, lat: float) -> float:
	if _water <= 0.0 or _flood == null:
		return -INF
	var px := clampf((lon - west) / (east - west) * _flood.width - 0.5, 0.0, _flood.width - 1.001)
	var py := clampf((north - lat) / (north - south) * _flood.height - 0.5, 0.0, _flood.height - 1.001)
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var lowest := INF
	var levels: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var sheet := _flood.sheet
	var apart := i % sheet == sheet - 1 or j % sheet == sheet - 1   # the four pixels are not all on one sheet
	var index := j / sheet * _flood.columns + i / sheet
	var pixels := PackedByteArray() if apart else _flood.pixels(index)
	var at := 0 if apart else (j % sheet * _flood.widths[index] + i % sheet) * 4
	var row := 0 if apart else _flood.widths[index] * 4
	var strength := _water * 255.0
	for n in 4:
		var rise := 0
		var base := 0
		var starts := 0
		if apart:
			rise = _flood.byte_at(i + n % 2, j + n / 2, 2)
			base = _flood.byte_at(i + n % 2, j + n / 2, 0) * 256 + _flood.byte_at(i + n % 2, j + n / 2, 1)
			starts = 255 - _flood.byte_at(i + n % 2, j + n / 2, 3)
		else:
			var here := at + n % 2 * 4 + n / 2 * row
			rise = pixels[here + 2]
			base = pixels[here] * 256 + pixels[here + 1]
			starts = 255 - pixels[here + 3]
		levels[n] = base * _flood_step + _flood_from + _water * rise * _rise_step if rise > 0 and strength >= starts else INF
		lowest = minf(lowest, levels[n])
	if lowest == INF:
		return -INF
	var weight := 0.0
	var sum := 0.0
	for n in 4:
		if levels[n] < INF:
			var share := (tx if n % 2 == 1 else 1.0 - tx) * (ty if n / 2 == 1 else 1.0 - ty) + 1e-6
			weight += share
			sum += share * exp(-FLOOD_MEET * (levels[n] - lowest))
	return lowest - log(sum / weight) / FLOOD_MEET


## How deep flood water stands over the map's ground at a place, in real metres; 0 or less where it is dry.
func flood_depth_at(lon: float, lat: float) -> float:
	var level := flood_level_at(lon, lat)
	return level - height_at(lon, lat) if level > -INF else -INF


## The scale the rivers were last asked for at; 0 if the map has none in use.
func river_scale() -> float:
	return _rivers.m_per_km() if _rivers != null else 0.0


## The river a place lies in or by (Waters.at): x how far it is beyond the water's edge in game metres,
## y the height the water stands at in real metres. Waters.NONE if there is none near. It is the river's
## bed that is asked about unless `which` says otherwise: the land is cut to a river whether or not the
## times have dried it up or narrowed it.
func river_at(lon: float, lat: float, which: int = Waters.BED) -> Vector2:
	return _rivers.at(lon, lat, which) if _rivers != null else Waters.NONE


## How wide the river that has a place in its water is for its rank (Waters.ranked_at); 0 in no river.
func river_ranked_at(lon: float, lat: float) -> float:
	return _rivers.ranked_at(lon, lat) if _rivers != null else 0.0


func contains(lon: float, lat: float) -> bool:
	return lon >= west and lon <= east and lat <= north and lat >= south


## Pixel position of a place on the maps (and so on the picture); whole numbers are pixel corners.
func pixel_of(lon: float, lat: float) -> Vector2:
	return Vector2((lon - west) / (east - west) * width, (north - lat) / (north - south) * height)


func lon_of(pixel_x: float) -> float:
	return west + pixel_x / width * (east - west)


func lat_of(pixel_y: float) -> float:
	return north - pixel_y / height * (north - south)


## Real height in metres above sea level, curved smoothly through the map's pixels (both ways), so the
## ground between two pixels has no corners in it. The curve never goes above or below the four pixels a
## place lies among (_spline): one that may dips below the foot of a steep slope and rises above its brow,
## and a dip beside a lake is a trench deeper than the lake.
func height_at(lon: float, lat: float) -> float:
	var px := (lon - west) / (east - west) * width - 0.5
	var py := (north - lat) / (north - south) * height - 0.5
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var sheet := _heights.sheet
	var first := i - 1
	var top := j - 1
	if first >= 0 and top >= 0 and i + 2 < width and j + 2 < height and first / sheet == (i + 2) / sheet and top / sheet == (j + 2) / sheet:
		# as nearly always: the sixteen pixels round the place are on one sheet
		var index := top / sheet * _heights.columns + first / sheet
		var pixels := _heights.pixels(index)
		var row := _heights.widths[index] * 3
		var at := top % sheet * row + first % sheet * 3
		return _spline(_spline_along(pixels, at, tx), _spline_along(pixels, at + row, tx),
				_spline_along(pixels, at + 2 * row, tx), _spline_along(pixels, at + 3 * row, tx), ty)
	var rows: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for n in 4:
		rows[n] = _spline(_metres_at(i - 1, j + n - 1), _metres_at(i, j + n - 1), _metres_at(i + 1, j + n - 1), _metres_at(i + 2, j + n - 1), tx)
	return _spline(rows[0], rows[1], rows[2], rows[3], ty)


## The surface map's value at the pixel a place falls in (a place in surface_names).
func surface_at(lon: float, lat: float) -> int:
	var i := clampi(floori((lon - west) / (east - west) * width), 0, width - 1)
	var j := clampi(floori((north - lat) / (north - south) * height), 0, height - 1)
	var sheet := _surfaces.sheet
	var index := j / sheet * _surfaces.columns + i / sheet
	return _surfaces.pixels(index)[j % sheet * _surfaces.widths[index] + i % sheet]


## The surface at a place as it is driven: the surface map's, or water where one of the map's rivers runs
## or a flood stands too deep to wade (use_water).
func surface_on(lon: float, lat: float) -> int:
	var surface := surface_at(lon, lat)
	if surface <= WATER:
		return surface
	if _rivers != null and _rivers.at(lon, lat).x < 0.0:
		return WATER
	if _water > 0.0 and _flood != null and flood_depth_at(lon, lat) > _flood_wade:
		return WATER
	return surface


## How much of the ground about a place is water (sea, lake or river), 0 to 1, run smoothly between the
## surface map's pixels. Where it passes a half is the water's edge: a rounded line, not the pixels' squares.
## A river that has a line of its own (use_rivers) is water from bank to bank of its own width. In a flood
## the land the water stands over is water too, and in a drought a lake's edge has drawn back (use_water);
## `as_mapped` leaves both out: the water as the map has it, whatever the times (what grows where goes by that).
func wet_at(lon: float, lat: float, as_mapped: bool = false) -> float:
	var wet := _wet_on_map(lon, lat, 0.0 if as_mapped else minf(_water, 0.0))
	if _rivers != null and wet < 1.0:
		var river := _rivers.at(lon, lat, Waters.MAPPED if as_mapped else Waters.NOW)
		if river.x < Waters.SOFT:
			wet = maxf(wet, Waters.wet(river.x))
	if _water > 0.0 and wet < 1.0 and not as_mapped:
		var deep := flood_depth_at(lon, lat)
		if deep > -FLOOD_EDGE:
			wet = maxf(wet, clampf(SHORE + SHORE * deep / FLOOD_EDGE, 0.0, 1.0))
	return wet


# How much of the surface map about a place is water. In a drought (`dry` under 0) a lake's water counts for less.
func _wet_on_map(lon: float, lat: float, dry: float = 0.0) -> float:
	var px := (lon - west) / (east - west) * width - 0.5
	var py := (north - lat) / (north - south) * height - 0.5
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var sea := 0.0
	var fresh := 0.0
	for n in 4:
		var surface := _surface_pixel(i + n % 2, j + n / 2)
		if surface <= WATER:
			var share := (tx if n % 2 == 1 else 1.0 - tx) * (ty if n / 2 == 1 else 1.0 - ty)
			if surface == WATER:
				fresh += share
			else:
				sea += share
	return sea + maxf(fresh + dry * LAKES_SHRINK, 0.0) if dry < 0.0 and fresh > 0.0 else sea + fresh


## The colour of dry land at a place by the water's edge. The land map's pixels are coarse and run smoothly
## into one another, so the colour of a bank has the water's blue in it: the colour is taken a little
## way back from the water instead, where the land is all land.
func bank_colour(lon: float, lat: float) -> Color:
	var by_lon := (east - west) / width
	var by_lat := (north - south) / height
	var to_east := _wet_on_map(lon + by_lon, lat) - _wet_on_map(lon - by_lon, lat)
	var to_north := _wet_on_map(lon, lat + by_lat) - _wet_on_map(lon, lat - by_lat)
	var steep := sqrt(to_east * to_east + to_north * to_north)
	if steep < 1e-6:
		return land_colour(lon, lat)
	return land_colour(lon - to_east / steep * BANK_BACK * by_lon, lat - to_north / steep * BANK_BACK * by_lat)


## The real height at which water about a place stands, in metres above the sea, run smoothly between the
## water's own pixels round it, so a lake is level and a river falls as its bed does. A river with a line
## of its own stands at the water map's level, run into the surface map's water where it meets it (a lake
## it runs through). NAN where there is no water about the place.
func water_level_at(lon: float, lat: float) -> float:
	var px := (lon - west) / (east - west) * width - 0.5
	var py := (north - lat) / (north - south) * height - 0.5
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var weight := 0.0
	var level := 0.0
	for n in 4:
		var at_i := i + n % 2
		var at_j := j + n / 2
		if _surface_pixel(at_i, at_j) <= 1:
			var share := (tx if n % 2 == 1 else 1.0 - tx) * (ty if n / 2 == 1 else 1.0 - ty) + 1e-4
			weight += share
			level += share * _water_low(at_i, at_j)
	var stands := level / weight if weight > 0.0 else NAN
	if _rivers != null:
		var river := _rivers.at(lon, lat)
		if river.x < Waters.SOFT:
			stands = lerpf(river.y, level / weight, smoothstep(0.0, 1.0, weight)) if weight > 0.0 else river.y
	if _water > 0.0:   # in a flood the water stands at the flood's level wherever that is the higher
		var flood := flood_level_at(lon, lat)
		if flood > -INF and (is_nan(stands) or flood > stands):
			return flood
	return stands


# The height water stands at in a pixel that is water: the lowest of the water pixels about it. The height
# map's pixel takes in some of the bank where a river runs between hills, and water does not climb its banks.
func _water_low(i: int, j: int) -> float:
	var key := j * width + i
	if _water_lows.has(key):
		return _water_lows[key]
	var low := INF
	for dj in range(-1, 2):
		for di in range(-1, 2):
			if _surface_pixel(i + di, j + dj) <= 1:
				low = minf(low, _metres_at(i + di, j + dj))
	if _water_lows.size() >= WATER_LOWS_KEPT:
		_water_lows.clear()
	_water_lows[key] = low
	return low


# The surface map's value at a pixel, wherever it is (pixels off the map take the edge's).
func _surface_pixel(i: int, j: int) -> int:
	i = clampi(i, 0, width - 1)
	j = clampi(j, 0, height - 1)
	var sheet := _surfaces.sheet
	var index := j / sheet * _surfaces.columns + i / sheet
	return _surfaces.pixels(index)[j % sheet * _surfaces.widths[index] + i % sheet]


## The colour of the land with no light on it: what covers it, run smoothly between the land map's pixels.
func land_colour(lon: float, lat: float) -> Color:
	var px := clampf((lon - west) / (east - west) * _land_width - 0.5, 0.0, _land_width - 1.001)
	var py := clampf((north - lat) / (north - south) * _land_height - 0.5, 0.0, _land_height - 1.001)
	var i := floori(px)
	var j := floori(py)
	var tx := px - i
	var ty := py - j
	var w00 := (1.0 - tx) * (1.0 - ty) / 255.0
	var w10 := tx * (1.0 - ty) / 255.0
	var w01 := (1.0 - tx) * ty / 255.0
	var w11 := tx * ty / 255.0
	var sheet := _land.sheet
	if i % sheet == sheet - 1 or j % sheet == sheet - 1:   # the four pixels are not all on one sheet
		return Color(
				_land.byte_at(i, j, 0) * w00 + _land.byte_at(i + 1, j, 0) * w10 + _land.byte_at(i, j + 1, 0) * w01 + _land.byte_at(i + 1, j + 1, 0) * w11,
				_land.byte_at(i, j, 1) * w00 + _land.byte_at(i + 1, j, 1) * w10 + _land.byte_at(i, j + 1, 1) * w01 + _land.byte_at(i + 1, j + 1, 1) * w11,
				_land.byte_at(i, j, 2) * w00 + _land.byte_at(i + 1, j, 2) * w10 + _land.byte_at(i, j + 1, 2) * w01 + _land.byte_at(i + 1, j + 1, 2) * w11)
	var index := j / sheet * _land.columns + i / sheet
	var land := _land.pixels(index)
	var at := (j % sheet * _land.widths[index] + i % sheet) * 3
	var below := at + _land.widths[index] * 3
	return Color(
			land[at] * w00 + land[at + 3] * w10 + land[below] * w01 + land[below + 3] * w11,
			land[at + 1] * w00 + land[at + 4] * w10 + land[below + 1] * w01 + land[below + 4] * w11,
			land[at + 2] * w00 + land[at + 5] * w10 + land[below + 2] * w01 + land[below + 5] * w11)


## The named place nearest to a point, and how far away it is: { name, km }.
func nearest_place(lon: float, lat: float) -> Dictionary:
	var best := {}
	var best_km := INF
	for place: Dictionary in places:
		var km := distance_km(lon, lat, place["lon"], place["lat"])
		if km < best_km:
			best_km = km
			best = place
	return { "name": best.get("name", ""), "km": best_km, "lon": best.get("lon", lon), "lat": best.get("lat", lat) }


## The wild place (MapNames.wild_places) nearest to a point among those that are places to be in (a
## radius_km over 0; a route's starting point at a town is not): { name, km, lon, lat, inside }, `inside`
## if the point is within its radius. {} on a map with none.
func nearest_wild_place(lon: float, lat: float) -> Dictionary:
	var best := {}
	var best_km := INF
	for place in MapNames.wild_places(pack):
		var km := distance_km(lon, lat, place["lon"], place["lat"])
		if place["radius_km"] > 0.0 and km < best_km:
			best_km = km
			best = place
	if best.is_empty():
		return {}
	return { "name": best["name"], "km": best_km, "lon": best["lon"], "lat": best["lat"], "inside": best_km <= best["radius_km"] }


## A place as a GPS set shows it, in degrees and minutes: 23°41.9'S 133°52.8'E.
static func gps(lon: float, lat: float, decimals: int = 1) -> String:
	return "%s%s %s%s" % [_degrees_minutes(absf(lat), decimals), "S" if lat < 0.0 else "N", _degrees_minutes(absf(lon), decimals), "W" if lon < 0.0 else "E"]


static func _degrees_minutes(degrees: float, decimals: int) -> String:
	var minutes := snappedf((degrees - floorf(degrees)) * 60.0, pow(10.0, -decimals))
	var whole := int(degrees)
	if minutes >= 60.0:
		whole += 1
		minutes = 0.0
	return "%d°%s'" % [whole, ("%0*.*f" % [decimals + 3, decimals, minutes]) if decimals > 0 else "%02d" % int(minutes)]


## The way from one place to another, as a point of the compass: N, NE, E ...
static func compass(lon0: float, lat0: float, lon1: float, lat1: float) -> String:
	var east := (lon1 - lon0) * cos(deg_to_rad((lat0 + lat1) * 0.5))
	var north := lat1 - lat0
	return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][posmod(roundi(atan2(east, north) / (PI / 4.0)), 8)]


## Distance over the ground between two places (great circle).
static func distance_km(lon0: float, lat0: float, lon1: float, lat1: float) -> float:
	var a0 := deg_to_rad(lat0)
	var a1 := deg_to_rad(lat1)
	var h := sin((a1 - a0) * 0.5) ** 2 + cos(a0) * cos(a1) * sin(deg_to_rad(lon1 - lon0) * 0.5) ** 2
	return 2.0 * EARTH_RADIUS_KM * asin(sqrt(h))


# Four heights in a row on one sheet, starting at byte `at`, curved through at t.
func _spline_along(pixels: PackedByteArray, at: int, t: float) -> float:
	return _spline(_metres_in(pixels, at), _metres_in(pixels, at + 3), _metres_in(pixels, at + 6), _metres_in(pixels, at + 9), t)


# The height a sheet has at byte `at`.
func _metres_in(pixels: PackedByteArray, at: int) -> float:
	return (pixels[at] * 65536 + pixels[at + 1] * 256 + pixels[at + 2]) * _step + _offset


# The height at a pixel, wherever it is (pixels off the map take the edge's).
func _metres_at(i: int, j: int) -> float:
	i = clampi(i, 0, width - 1)
	j = clampi(j, 0, height - 1)
	var sheet := _heights.sheet
	var index := j / sheet * _heights.columns + i / sheet
	var pixels := _heights.pixels(index)
	var at := (j % sheet * _heights.widths[index] + i % sheet) * 3
	return (pixels[at] * 65536 + pixels[at + 1] * 256 + pixels[at + 2]) * _step + _offset


# Four values in a row, curved through between the middle two (b at t = 0, c at t = 1). It is a Catmull-Rom
# curve wherever that stays between b and c; where it would not (b or c is a top or a bottom of the four, or
# the steps either side of one differ too much) its slope there is held back until it does (a monotone cubic:
# no slope more than twice the gentler of the two steps beside it). Smooth from one pair to the next all the same.
static func _spline(a: float, b: float, c: float, d: float, t: float) -> float:
	var rise := c - b
	var t2 := t * t
	var t3 := t2 * t
	return b + (t3 - 2.0 * t2 + t) * _slope(b - a, rise) + (3.0 * t2 - 2.0 * t3) * rise + (t3 - t2) * _slope(rise, d - c)


# The slope of that curve at a value, from the steps to it and from it.
static func _slope(before: float, after: float) -> float:
	if before * after <= 0.0:
		return 0.0
	return signf(after) * minf(0.5 * absf(before + after), 2.0 * minf(absf(before), absf(after)))