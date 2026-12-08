class_name Waters
extends RefCounted
## The rivers of a map as bodies of water: the line each runs along (the map's names have them, MapNames),
## how high its water stands at each point of the line (the water map, waters.json: built by
## rebuild/mapmaker/waters.py so that every river runs downhill and meets the rivers it joins at their
## level), and how wide it is. A height map's pixels are wider than most rivers, so the land cannot say
## where a river's banks are: the river says, and the land beside it is cut to fit (shaped). What looks
## right on a drive wins over what the downloaded map has.
##
## A river's width is in game metres, whatever the scale of the drive: a river is a river to a rig at any
## scale. The rivers the map ranks first are wide enough to want a barge and no wider than a few minutes'
## ride; those it ranks last are streams that a rig drives through. How wide it is for its rank
## comes from the land (the water map's `widths`: wider where the land beside it lies open and low,
## narrower where it is held in between slopes). Rivers that run only now and then (the water map's `dry`)
## are dry beds, with no water laid in them, until the times are wet (use_water); in a drought every river
## runs narrower and the least of them run dry.
##
## Map readings are asked for from many threads at once: what is found is kept under a lock, and nothing
## else here changes once it is loaded.

const FILE := "waters.json"
const WIDEST := 120.0     # metres from bank to bank of the rivers the map ranks first,
const NARROWEST := 30.0   # and of those it ranks last: streams to drive through (RouteGround.FORD_WIDEST), not rivers for a barge
const RANK_FIRST := 1.5   # MapNames' river levels that go with those two
const RANK_LAST := 8.0
const WIDER_MOST := 1.6   # the most the land can widen a river past the width of its rank (the water map's widest)
const SOFT := 3.0         # metres either side of the water's edge over which `wet` goes from none to all
const BANK_UP := 0.3      # metres the land stands above the water at its edge
const GRADE := 0.25       # rise per metre of the banks cut down to a river through land that stands higher
const LEVEE := 60.0       # metres from the edge by which land lower than the water has come up to it
const REACH := 400.0      # metres from a river's edge within which the land is cut to it,
const EASES_FROM := 250.0 # the cutting running out into the map's own land from this far on
const MEET := 15.0        # metres: where two rivers are this near to being equally near a place, its level runs from the one's to the other's
const CELL := 2           # map pixels across a square of the squares the lines are looked up by
const NONE := Vector2(INF, 0.0)
const RUNS_FROM := 0.25      # how wet the times must be (MapData.use_water) for a river that runs only now and then to run
const DRIES_LAST := -0.35    # how dry they must be for the rivers the map ranks last to stop,
const DRIES_FIRST := -1.6    # and for those it ranks first: never (the worst drought is -1), so only the lesser ones do
const NARROWS := 0.6         # the share of its width a river has lost in the worst drought
const NARROWEST_DRY := 6.0   # metres from bank to bank it is never narrower than while it runs
enum { NOW, MAPPED, BED }    # which rivers a question is about: those that run as the times are, at the width they have now; those the map has running; or every bed there is water in at either time, at its full width (the land is cut to those)

var _map: MapData
var _lines: Array[PackedVector2Array] = []   # each running reach, in map pixels
var _levels: Array[PackedFloat32Array] = []  # and its water's height at each point, real metres above the sea
var _wide: Array[PackedFloat32Array] = []    # how wide the land lets it be at each point, as a share of its rank's width (empty: 1 throughout)
var _half := PackedFloat32Array()            # half the width of its rank, game metres
var _dries := PackedFloat32Array()           # how dry the times must be for it to stop running
var _seldom := PackedByteArray()             # 1 if it runs only now and then
var _water := 0.0                            # how wet the times are (MapData.use_water)
var _names: MapNames
var _reach_of := PackedInt32Array()          # for each of MapNames' reaches, its place in the lists above, or -1
var _m_per_km := 150.0
var _km_per_pixel := 1.0                     # north to south; east to west it is this times the cosine of the latitude
var _cells := {}                             # square -> the stretches of line that come near it, as [reach, point, reach, point ...]
var _lock := Mutex.new()


## The rivers of a map, or null if it has none (no water map, or no river that runs).
static func load_beside(map: MapData) -> Waters:
	var path := map.beside(FILE)
	if not FileAccess.file_exists(path):
		return null
	var listing: Variant = JsonFile.read(path)
	if listing == null:
		return null
	if int(listing.get("format", 0)) != 1:
		push_error("%s: this build reads water map format 1" % path)
		return null
	var names := map.names()
	var levels: Array = listing["levels"]
	var dry: Array = listing.get("dry", [])
	var widths: Array = listing.get("widths", [])
	if levels.size() != names.rivers.size():
		push_error("%s does not go with the map's names: %d reaches for %d" % [path, levels.size(), names.rivers.size()])
		return null
	var waters := Waters.new()
	waters._map = map
	waters._names = names
	waters._km_per_pixel = (map.north - map.south) / map.height * LandBeside.KM_PER_DEGREE
	waters._reach_of.resize(levels.size())
	waters._reach_of.fill(-1)
	for n in levels.size():
		waters._seldom.append(1 if n < dry.size() and int(dry[n]) == 1 else 0)
		waters._dries.append(remap(clampf(names.river_level[n], RANK_FIRST, RANK_LAST), RANK_FIRST, RANK_LAST, DRIES_FIRST, DRIES_LAST))
		waters._reach_of[n] = waters._lines.size()
		waters._lines.append(names.rivers[n])
		waters._levels.append(PackedFloat32Array(levels[n]))
		waters._wide.append(PackedFloat32Array(widths[n]) if n < widths.size() and widths[n].size() == levels[n].size() else PackedFloat32Array())
		waters._half.append(0.5 * remap(clampf(names.river_level[n], RANK_FIRST, RANK_LAST), RANK_FIRST, RANK_LAST, WIDEST, NARROWEST))
	return waters if not waters._lines.is_empty() else null   # (a map whose every river runs only now and then still has them for wet times)


## The scale of the drive the rivers are asked about for: game metres to a real kilometre.
func drive_at(m_per_km: float) -> void:
	if is_equal_approx(m_per_km, _m_per_km):
		return
	_lock.lock()
	_m_per_km = m_per_km
	_cells.clear()   # how far a river reaches on the map has changed with it
	_lock.unlock()


func m_per_km() -> float:
	return _m_per_km


## How wet the times are: see MapData.use_water.
func use_water(wetness: float) -> void:
	_water = wetness


## Whether a reach has water in it: as the times are (NOW), as the map has it (MAPPED), or at either (BED).
func runs(reach: int, which: int = NOW) -> bool:
	if _seldom[reach] == 1:
		return which != MAPPED and _water >= RUNS_FROM
	return which != NOW or _water > _dries[reach]


## The river nearest a place: x is how far the place is beyond the water's edge in game metres (less than
## nothing: in the water), y the height the water stands at there in real metres. NONE if no river's edge
## is within REACH. Between two rivers the level runs smoothly from the one's to the other's, so the land
## cut to them has no step in it where the nearer river changes.
func at(lon: float, lat: float, which: int = NOW) -> Vector2:
	var found := _nearest(lon, lat, which)
	return Vector2(found.x, found.y) if found.x < REACH else NONE


## How wide the river that has a place in its water is for its rank, in game metres, whatever the land has
## made of its width there: WIDEST for the rivers the map ranks first. 0 if the place is in no river.
func ranked_at(lon: float, lat: float) -> float:
	var found := _nearest(lon, lat)
	return 2.0 * _half[int(found.z)] if found.x < 0.0 else 0.0


# The river nearest a place: x and y as at() gives them (x INF if none is near), z which reach it is.
func _nearest(lon: float, lat: float, which: int = NOW) -> Vector3:
	var px := (lon - _map.west) / (_map.east - _map.west) * _map.width
	var py := (_map.north - lat) / (_map.north - _map.south) * _map.height
	var near := _near(floori(px / CELL), floori(py / CELL), lat)
	if near.is_empty():
		return Vector3(INF, 0.0, -1.0)
	var m_x := _km_per_pixel * cos(deg_to_rad(lat)) * _m_per_km   # game metres to a map pixel, east to west
	var m_y := _km_per_pixel * _m_per_km
	var best := INF
	var nearest := -1
	var levels := 0.0
	var shares := 0.0
	var narrow := 1.0 + NARROWS * minf(_water, 0.0) if which == NOW else 1.0
	for n in range(0, near.size(), 2):
		var reach := near[n]
		if not runs(reach, which):
			continue
		var k := near[n + 1]
		var line := _lines[reach]
		var ax := (line[k].x - px) * m_x
		var ay := (line[k].y - py) * m_y
		var bx := (line[k + 1].x - px) * m_x
		var by := (line[k + 1].y - py) * m_y
		var dx := bx - ax
		var dy := by - ay
		var long := dx * dx + dy * dy
		var t := clampf(-(ax * dx + ay * dy) / long, 0.0, 1.0) if long > 0.0 else 0.0
		var wide := _wide[reach]
		var half := _half[reach] if wide.is_empty() else maxf(_half[reach] * minf(lerpf(wide[k], wide[k + 1], t), WIDER_MOST), 0.5 * NARROWEST)
		if narrow < 1.0:
			half = maxf(half * narrow, 0.5 * NARROWEST_DRY)
		var beyond := sqrt((ax + t * dx) ** 2 + (ay + t * dy) ** 2) - half
		if beyond < best:
			best = beyond
			nearest = reach
		var share := exp(-beyond / MEET)
		shares += share
		levels += share * lerpf(_levels[reach][k], _levels[reach][k + 1], t)
	return Vector3(best, levels / shares, nearest) if nearest >= 0 else Vector3(INF, 0.0, -1.0)


## How much of the ground at a place `beyond` a river's edge is water, 0 to 1: a half at the edge itself.
static func wet(beyond: float) -> float:
	return clampf(0.5 - beyond / (2.0 * SOFT), 0.0, 1.0)


## The land beside a river, cut to it. `high` is where the map has the land, `level` where the river's
## water stands (both as the ground is driven, game metres), `beyond` how far the place is from the
## water's edge. By the edge the land stands just above the water (it rises to that over the first SOFT
## metres, so the ground has no step at the edge); land the map has higher comes down to
## it at a steady grade (a river's valley is narrower than the map's pixels, and the map's hillside would
## stand in the water); land the map has lower is brought up to it (water does not stand above its banks).
## In the river the answer is the water's level.
static func shaped(high: float, level: float, beyond: float) -> float:
	if beyond <= 0.0:
		return level
	var bank := level + BANK_UP * smoothstep(0.0, SOFT, beyond)
	var cut := minf(high, bank + GRADE * beyond) if high >= bank else lerpf(bank, high, smoothstep(0.0, LEVEE, beyond))
	return lerpf(cut, high, smoothstep(EASES_FROM, REACH, beyond))


# The stretches of line that come within reach of a square of the map: found once for each square.
func _near(i: int, j: int, lat: float) -> PackedInt32Array:
	var key := j * 1000000 + i
	_lock.lock()
	var found: Variant = _cells.get(key)
	_lock.unlock()
	if found != null:
		return found
	# a river reaches its half width and REACH from its line, in map pixels (more of them east to west far from the equator)
	var reach_km := (0.5 * WIDEST * WIDER_MOST + REACH) / _m_per_km
	var margin := Vector2(reach_km / (_km_per_pixel * maxf(cos(deg_to_rad(absf(lat) + 1.0)), 0.05)), reach_km / _km_per_pixel)
	var square := Rect2(Vector2(i, j) * CELL - margin, Vector2(CELL, CELL) + 2.0 * margin)
	var stretches := PackedInt32Array()
	for n in _names.rivers_in(square, INF):
		var reach := _reach_of[n]
		if reach < 0:
			continue
		var line := _lines[reach]
		for k in line.size() - 1:
			var a := line[k]
			var b := line[k + 1]
			if maxf(a.x, b.x) >= square.position.x and minf(a.x, b.x) <= square.end.x and maxf(a.y, b.y) >= square.position.y and minf(a.y, b.y) <= square.end.y:
				stretches.append(reach)
				stretches.append(k)
	_lock.lock()
	_cells[key] = stretches
	_lock.unlock()
	return stretches
