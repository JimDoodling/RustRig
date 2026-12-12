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
# The leaves of the trees and shrubs that lose them (artmaker/leaf_habits.py), by the place's frosts and day length:
# at 50 degrees from the equator, at sea level, autumn colour is at its height on LEAF_PEAK_DAY (22 October) and
# the new leaves are out on LEAF_OUT_DAY (30 April). Nearer the pole both come sooner in autumn and later in
# spring by these many days a degree, and higher up by these many days for each 100 m (the cold comes earlier).
# Rough figures from leaf-colour and budburst calendars (Europe's beech and oak, New England's maples, Japan's
# momiji): about late September in Lapland and the Alps' high valleys, late November in Kyoto.
const LEAF_PEAK_DAY := 295.0
const LEAF_PEAK_PER_DEGREE := 2.2
const LEAF_PEAK_PER_100M := 1.0
const LEAF_OUT_DAY := 120.0
const LEAF_OUT_PER_DEGREE := 2.5
const LEAF_OUT_PER_100M := 2.0
const COLOURS_BEFORE := 28.0     # days before the height of autumn colour that the leaves begin to turn
const FALL_FROM := 5.0           # days before it that they begin to fall,
const FALL_TO := 45.0            # and days after it that the last are down
const LEAF_OUT_SPREAD := 12.0    # the new leaves come out over this many days either side of the leaf-out day
# Those figures are for the west of a continent, where the sea keeps autumn mild. In the east and the heart of the
# northern continents the cold comes sooner and spring later: autumn colour is at its height so many days sooner
# (New England's maples about 5 October at 44 degrees, not the end of the month as in the Eifel at 50; Hokkaido and
# Manchuria mid-October; the taiga's birches mid-September), and the new leaves come out half that much later.
# Boxes of lon from, lon to, lat from, lat to, days sooner.
const CONTINENTAL_AUTUMN := [
	[-100.0, -52.0, 30.0, 62.0, 24.0],   # eastern North America, the Great Lakes, the Appalachians, Quebec
	[-115.0, -100.0, 40.0, 62.0, 14.0],  # the plains and the Rockies' east side
	[40.0, 180.0, 45.0, 75.0, 14.0],     # Russia east of the Volga, Siberia
	[115.0, 146.0, 38.0, 45.0, 18.0],    # Manchuria, northern Korea, Hokkaido
]
const DRY_LEAVES := [0.05, 0.4]  # dry-season deciduous trees: bare at this wetness of the season, in full leaf at this (of the year's wettest)
const DRY_BROWN := [0.25, 0.6]   # and their leaves dull to brown as it dries from this down to this
# Snow on things (trees, rocks, logs, obstacles): how deep it lies goes by how much of the ground lies under
# snow and how long it has been snowing there: the share of the last SNOW_AGE_DAYS that had snow lying. Under
# SNOW_DUSTING of it, a dusting; under SNOW_HEAVY, moderate; from there, heavy.
const SNOW_AGE_DAYS := 90
const SNOW_DUSTING := 0.3
const SNOW_HEAVY := 0.65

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


## How deep snow lies on things at a place (0 none to 1 the deepest), see SNOW_DUSTING: how much of the
## ground lies under snow, the more the longer it has lain this season.
func snow_depth(lon: float, lat: float, metres: float) -> float:
	var row := region_at(lon, lat)
	var now: Vector4 = _now.get(row.get("id", ""), Vector4.ZERO)
	var lying := smoothstep(SNOW_FROM, SNOW_FULL, snow_on(row, now.y, lat, metres))
	if lying <= 0.0:
		return 0.0
	var lain := 0.0   # the share of the season so far that snow has lain
	for back in 4:
		var then := posmod(day - back * SNOW_AGE_DAYS / 3, DayClock.YEAR_DAYS)
		var region_snow := Seasons.in_month(row["snow"], then) if row.has("snow") else 0.0
		lain += smoothstep(SNOW_FROM, SNOW_FULL, _snow_on_day(row, region_snow, lat, metres, then)) / 4.0
	return clampf(lying * (0.25 + 0.75 * lain), 0.0, 1.0)


## The level of snow on things for a depth (snow_depth): 0 none, 1 a light dusting, 2 moderate, 3 heavy.
static func snow_level(depth: float) -> int:
	if depth <= 0.02:
		return 0
	return 1 if depth < SNOW_DUSTING else (2 if depth < SNOW_HEAVY else 3)


## How much of the year's water lies frozen at a place (0 to 1): rocks and obstacles are frosted and glazed with it.
func frozen_at(lon: float, lat: float) -> float:
	var row := region_at(lon, lat)
	return Seasons.in_month(row["frozen"], day) if row.has("frozen") else 0.0


## The leaves at a place on this day: Vector4(how much of its leaves a deciduous tree has, 0 bare to 1 full;
## how far they have turned to autumn colour, 0 to 1; the same two for a dry-season deciduous tree). See
## Seasons.leaves for the first two, by latitude and height, and the dry season's by the place's wet season.
func foliage(lon: float, lat: float, metres: float) -> Vector4:
	var cold := Seasons.leaves(lat, metres, day, lon)
	var row := region_at(lon, lat)
	var dry := Vector2(1.0, 0.0)
	if row.has("wet"):
		var wettest := 0.0
		var driest := 1.0
		for value: float in row["wet"]:
			wettest = maxf(wettest, value)
			driest = minf(driest, value)
		if wettest - driest >= 0.2:   # a place with a dry season: the leaves go by how wet the last six weeks were
			var wet := 0.0
			for back in 3:
				wet += Seasons.in_month(row["wet"], posmod(day - back * 20, DayClock.YEAR_DAYS)) / 3.0
			wet = (wet - driest) / (wettest - driest)
			dry = Vector2(smoothstep(DRY_LEAVES[0], DRY_LEAVES[1], wet), 1.0 - smoothstep(DRY_BROWN[0], DRY_BROWN[1], wet))
	return Vector4(cold.x, cold.y, dry.x, dry.y)


## A deciduous tree's leaves at a latitude and height (m) on a day of the year: Vector2(how much of its leaves it
## has, 0 bare to 1 full; how far they have turned to autumn colour). The south's year is half a year on.
static func leaves(lat: float, metres: float, of_day: int, lon: float = NAN) -> Vector2:
	var away := absf(lat)
	var up := maxf(metres, 0.0) / 100.0
	var sooner := Seasons.continental(lon, lat)
	var peak := clampf(LEAF_PEAK_DAY + (50.0 - away) * LEAF_PEAK_PER_DEGREE - up * LEAF_PEAK_PER_100M - sooner, 230.0, 345.0)
	var out := clampf(LEAF_OUT_DAY - (50.0 - away) * LEAF_OUT_PER_DEGREE + up * LEAF_OUT_PER_100M + 0.5 * sooner, 30.0, 175.0)
	var d := float(posmod(of_day - (0 if lat >= 0.0 else DayClock.YEAR_DAYS / 2), DayClock.YEAR_DAYS))
	if d < out - LEAF_OUT_SPREAD or d > peak + FALL_TO:
		return Vector2(0.0, 1.0)   # bare: winter
	if d < out + LEAF_OUT_SPREAD:
		return Vector2(smoothstep(out - LEAF_OUT_SPREAD, out + LEAF_OUT_SPREAD, d), 0.0)   # the new leaves coming out
	return Vector2(1.0 - smoothstep(peak - FALL_FROM, peak + FALL_TO, d), smoothstep(peak - COLOURS_BEFORE, peak, d))


## How much freshly fallen leaf lies under a deciduous tree at a latitude and height (m) on a day of the year,
## 0 to 1: none in summer, more as the leaves come down, the most when they are all down, and fading to a
## little over the next two months as they rot down and darken.
static func fallen(lat: float, metres: float, of_day: int, lon: float = NAN) -> float:
	var away := absf(lat)
	var up := maxf(metres, 0.0) / 100.0
	var peak := clampf(LEAF_PEAK_DAY + (50.0 - away) * LEAF_PEAK_PER_DEGREE - up * LEAF_PEAK_PER_100M - Seasons.continental(lon, lat), 230.0, 345.0)
	var d := float(posmod(of_day - (0 if lat >= 0.0 else DayClock.YEAR_DAYS / 2), DayClock.YEAR_DAYS))
	if d < peak - 120.0:
		d += DayClock.YEAR_DAYS   # the winter after: the days of the new year still follow last autumn
	return smoothstep(peak - FALL_FROM, peak + FALL_TO, d) * (1.0 - 0.7 * smoothstep(peak + FALL_TO, peak + FALL_TO + 60.0, d))


## How many days sooner autumn comes at a place than by its latitude alone (CONTINENTAL_AUTUMN; 0 where no
## longitude is given). The boxes' edges are eased over 4 degrees, so no stand of trees turns at a ruled line.
static func continental(lon: float, lat: float) -> float:
	if is_nan(lon):
		return 0.0
	var most := 0.0
	for box: Array in CONTINENTAL_AUTUMN:
		var inside := minf(minf(lon - box[0], box[1] - lon), minf(lat - box[2], box[3] - lat))
		most = maxf(most, box[4] * clampf(inside / 4.0 + 0.5, 0.0, 1.0))
	return most


# The region's own snow for the day (thinned out under its snow_above_m, if it has one), or the snow above the
# snowline, whichever is more.
func snow_on(row: Dictionary, region_snow: float, lat: float, metres: float) -> float:
	return _snow_on_day(row, region_snow, lat, metres, day)


func _snow_on_day(row: Dictionary, region_snow: float, lat: float, metres: float, of_day: int) -> float:
	if row.has("snow_above_m"):
		region_snow *= smoothstep(float(row["snow_above_m"]) - SNOW_FADES_M, float(row["snow_above_m"]), metres)
	var line := Seasons.snowline(lat, of_day) + float(row.get("snowline_up_m", 0.0))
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
