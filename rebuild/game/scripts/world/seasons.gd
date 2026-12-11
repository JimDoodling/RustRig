class_name Seasons
extends RefCounted
## The seasons on a map on a day of the year: at a place, how wet the ground is, how much of it lies under
## snow, how much of the water is frozen, and how high the rivers run (drought to flood). Every ecoregion of a
## pack lies in a climate region (data/maps/<pack>/climate.json), and each region has a calendar of the four,
## month by month (data/climate.json, from the seasonal calendar table of the reviewed research of 2026-12-10;
## both built by rebuild/mapmaker/climate_regions.py). Between the middles of two months the values run evenly.
## Snow also goes by height: it lies above a snowline that is lower the nearer the pole and lower in winter, so
## the Alps' passes are white in January while their valleys may not be.
## Looked up once per drive (the date the drive sets off on) and once per stretch of the route, never per frame.

const FILE := "res://data/climate.json"
const SNOW_FADES_M := 500.0      # under a region's snow_above_m its snow thins out to none over this many metres
const SNOWLINE_FADES_M := 300.0  # about the snowline: snow lies wholly this far above it, and none this far under
# The snowline by distance from the equator: [degrees, metres in the heart of winter, metres in high summer]. Rough
# figures for where snow lies through a season (not where a passing storm leaves some): about 4,800 m in the
# tropics, 1,200 m in the Alps' winter and 3,100 m in their summer, sea level in a winter north of 60 degrees.
const SNOWLINES := [[0.0, 4800.0, 4900.0], [15.0, 4700.0, 5000.0], [25.0, 3600.0, 5200.0], [35.0, 2200.0, 4300.0], [45.0, 1200.0, 3100.0],
		[55.0, 300.0, 1900.0], [65.0, 0.0, 1100.0], [75.0, 0.0, 400.0], [90.0, 0.0, 0.0]]
const MIDWINTER_NORTH := 15      # the day of the year (15 January) the north's winter is at its heart; the south's is half a year on
# What the ground makes of it (ground): snow lies over it from this share of snow in the calendar, and all over it from
# this; the ground's top goes to mud from this wetness, and most at the height of the wet season. Frozen ground, and
# ground under snow, does not go to mud.
const SNOW_FROM := 0.25
const SNOW_FULL := 0.8
const MUD_FROM := 0.5
const SNOW_WHITE := Color(0.93, 0.95, 0.98)   # the colour of lying snow, as the map colours the land
const WET_DARKER := 0.3          # ground at the height of the wet season is this much darker than dry

static var _regions := {}        # region id: its row of data/climate.json (read once)
static var _packs := {}          # pack: { ecoregion name: region id } (each read once)
## Tests that are not about the seasons leave them out, so they come out the same on any day of the
## real year: no seasons on the land, the fixed Drought-to-flood setting, and new trips on 21 March.
static var left_out := false

var day := 0                     # the day of the year these seasons are for (0 is 1 January)
var _map: MapData
var _of_ecoregion: Array[Dictionary] = []  # by ecoregion number on the map's country map: the region's row ({} none)
var _now := {}                   # region id: Vector4(wet, snow, frozen, flood) on `day`


## The seasons on `map` on `of_day` (a day of the year). Null where the map has no country map or no climate.
static func for_map(map: MapData, of_day: int) -> Seasons:
	if Seasons.left_out or map == null or map.country() == null:
		return null
	var regions := Seasons._regions_of(map.pack)
	if regions.is_empty():
		return null
	var seasons := Seasons.new()
	seasons._map = map
	seasons.day = posmod(of_day, DayClock.YEAR_DAYS)
	for name: String in map.country().regions:
		var id: String = regions.get(name, "")
		seasons._of_ecoregion.append(_regions.get(id, {}))
	for id: String in _regions:
		var row: Dictionary = _regions[id]
		seasons._now[id] = Vector4(Seasons.in_month(row["wet"], seasons.day), Seasons.in_month(row["snow"], seasons.day),
				Seasons.in_month(row["frozen"], seasons.day), Seasons.in_month(row["flood"], seasons.day))
	return seasons


## The climate region's row at a place ({} where there is none: the sea, off the map).
func region_at(lon: float, lat: float) -> Dictionary:
	if not _map.contains(lon, lat):
		return {}
	var at := _map.country().region_at(lon, lat)
	return _of_ecoregion[at] if at < _of_ecoregion.size() else {}


## The seasons at a place: { region (its id, "" none), name, wet, snow, frozen, flood } (each 0 to 1 but flood,
## -1 to 1). `metres`: the ground's real height there, if known (else read from the map); snow goes by it.
func at(lon: float, lat: float, metres: float = NAN) -> Dictionary:
	var row := region_at(lon, lat)
	if is_nan(metres):
		metres = _map.height_at(lon, lat)
	var now: Vector4 = _now.get(row.get("id", ""), Vector4.ZERO)
	return { "region": row.get("id", ""), "name": row.get("name", ""), "wet": now.x, "snow": snow_on(row, now.y, lat, metres),
			"frozen": now.z, "flood": now.w }


## What the season makes of the ground at a place (`metres` its real height): Vector2(how much of it lies under
## snow, how far its top has gone to mud), each 0 to 1. Read for the driven ground every stretch of the route and
## for the land behind at every reading, so it is kept cheap: one look at the country map.
func ground(lon: float, lat: float, metres: float) -> Vector2:
	var row := region_at(lon, lat)
	var now: Vector4 = _now.get(row.get("id", ""), Vector4.ZERO)
	var snow := smoothstep(SNOW_FROM, SNOW_FULL, snow_on(row, now.y, lat, metres))
	return Vector2(snow, smoothstep(MUD_FROM, 1.0, now.x) * (1.0 - now.z) * (1.0 - snow))


## The land's colour as the season dresses it: whitened by snow (ground.x), darkened by wet (ground.y).
static func dressed(colour: Color, on_ground: Vector2) -> Color:
	var dressed_colour := Color(colour.r, colour.g, colour.b).darkened(WET_DARKER * on_ground.y).lerp(SNOW_WHITE, on_ground.x)
	dressed_colour.a = colour.a
	return dressed_colour


# The region's own snow for the day (thinned out under its snow_above_m, if it has one), or the snow above the
# snowline, whichever is more.
func snow_on(row: Dictionary, region_snow: float, lat: float, metres: float) -> float:
	if row.has("snow_above_m"):
		region_snow *= smoothstep(float(row["snow_above_m"]) - SNOW_FADES_M, float(row["snow_above_m"]), metres)
	var line := Seasons.snowline(lat, day) + float(row.get("snowline_up_m", 0.0))
	return maxf(region_snow, smoothstep(line - SNOWLINE_FADES_M, line + SNOWLINE_FADES_M, metres))


## The height (m) above which snow lies at a latitude on a day of the year (SNOWLINES): its winter height in the
## heart of the hemisphere's winter, its summer height half a year on, and between them as the year turns.
static func snowline(lat: float, of_day: int) -> float:
	var from_midwinter := of_day - MIDWINTER_NORTH + (0 if lat >= 0.0 else DayClock.YEAR_DAYS / 2)
	var winter := 0.5 + 0.5 * cos(TAU * from_midwinter / DayClock.YEAR_DAYS)   # 1 in the heart of winter, 0 in high summer
	var away := absf(lat)
	for n in range(1, SNOWLINES.size()):
		if away <= SNOWLINES[n][0] or n == SNOWLINES.size() - 1:
			var t := clampf((away - SNOWLINES[n - 1][0]) / (SNOWLINES[n][0] - SNOWLINES[n - 1][0]), 0.0, 1.0)
			var cold := lerpf(SNOWLINES[n - 1][1], SNOWLINES[n][1], t)
			var warm := lerpf(SNOWLINES[n - 1][2], SNOWLINES[n][2], t)
			return lerpf(warm, cold, winter)
	return 0.0


## A month-by-month value (twelve, January first) on a day of the year: each month's value at its middle, run
## evenly between the middles of two months (December's runs on into January's).
static func in_month(values: Array, of_day: int) -> float:
	var month := DayClock.month_of(of_day)   # the month, and how far through it
	var m := int(month.x)
	var other := m + 1 if month.y >= 0.5 else m - 1
	var share := absf(month.y - 0.5)   # how far from this month's middle toward the other's, in months (near enough)
	return lerpf(float(values[m]), float(values[posmod(other, 12)]), share)


static func _regions_of(pack: String) -> Dictionary:
	if _regions.is_empty():
		var data: Variant = JsonFile.read(FILE)
		if data == null:
			return {}
		for row: Dictionary in data["regions"]:
			_regions[row["id"]] = row
	if not _packs.has(pack):
		var path := MapData.path_of(pack).get_base_dir().path_join("climate.json")
		var data: Variant = JsonFile.read(path) if FileAccess.file_exists(path) else null
		_packs[pack] = data["regions"] if data != null else {}
	return _packs[pack]
