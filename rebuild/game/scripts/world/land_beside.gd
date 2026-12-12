class_name LandBeside
extends RefCounted
## The land to the left of a route, as the map has it. A rig driven from left to right across the screen is
## seen from its right-hand side, so the eye looks past it to the left of the way it is going. Distances are
## game metres, squeezed and scaled as the driven ground is, so what is seen joins what is driven. The map knows
## the land's big shape; the humps, ledges and dips of the ground being driven are known here too, because the
## land right beside the wheels lies the same way.

const KM_PER_DEGREE := 111.195   # of latitude, and of longitude at the equator
const EARTH_RADIUS_KM := 7433.0  # the real 6371, as light bending in the air makes it seem (7/6 of it)
const BEND_REACH := 2.0  # the way the route is heading is taken between points this many times the distance
const BEND_LEAST_KM := 0.05   # out from it either way along it, and no nearer than this
                         # out, behind and ahead: land far out swings round a bend slowly and never doubles back

const CROSSING_ALONG := 300.0      # metres along the route past a river's banks by which its water is at the map's level again,
const CROSSING_OUT_FROM := 300.0   # and metres out from the route from which,
const CROSSING_OUT_TO := 1500.0    # and by which

const CREEK_SAME_WATER := 3.0      # metres: water of the map's that stands within this of a creek the drive crosses is that creek's water

var grain := 0.0  # game metres across one pixel of the height map: the land has no shape finer than this
var _ground: RouteGround
var _map: MapData
var _rules: RouteRules
var _m_per_km := 150.0
var _height_scale := 1.0
var _seasons: Seasons   # the seasons on the drive's date (null: none)


func _init(ground: RouteGround, map: MapData, rules: RouteRules) -> void:
	_ground = ground
	_rules = rules
	_map = map
	_m_per_km = rules.game_m_per_real_km
	_height_scale = rules.height_scale
	_seasons = map.seasons
	grain = (map.north - map.south) * KM_PER_DEGREE / map.height * _m_per_km


## How many metres before a place where the route has been changed the land `out` from it may be other
## land than it was: the way the route is heading there is taken from that far along it either way.
func bends_before(out: float) -> float:
	return maxf(BEND_REACH * out, BEND_LEAST_KM * _m_per_km)


## Where x along the route and `out` to its left falls on the map, and the way the route is heading there:
## [longitude, latitude, east, north], the last two a direction one long.
func place(x: float, out: float) -> PackedFloat64Array:
	# past either end of the land the drive has (RouteGround.line_km) the land beside is that at the end, as the driven ground is
	var km := clampf(x / _m_per_km, _ground.near_x() / _m_per_km, _ground.far_x() / _m_per_km)
	var out_km := out / _m_per_km
	var reach := maxf(BEND_REACH * out_km, BEND_LEAST_KM)
	var here := _on_line(km)
	var behind := _on_line(km - reach)
	var ahead := _on_line(km + reach)
	var narrowing := cos(deg_to_rad(here[1]))  # a degree of longitude is shorter away from the equator
	var east := (ahead[0] - behind[0]) * narrowing
	var north := ahead[1] - behind[1]
	var length := sqrt(east * east + north * north)
	east /= length
	north /= length
	# left of (east, north) is (-north, east)
	return PackedFloat64Array([here[0] - north * out_km / (KM_PER_DEGREE * narrowing), here[1] + east * out_km / KM_PER_DEGREE, east, north])


## The driven ground the land lies beside.
func ground() -> RouteGround:
	return _ground


## The map the land is read from.
func map() -> MapData:
	return _map


## Height of the land at a place, as the driven ground has it: the map's, and by a river cut to the river.
func height(lon: float, lat: float) -> float:
	var high := _map.height_at(lon, lat) * _height_scale
	var river := _map.river_at(lon, lat)
	return Waters.shaped(high, river.y * _height_scale, river.x) if river.x < Waters.REACH else high


## How much of the ground about a place is water, 0 to 1: a half is the water's edge (MapData.wet_at).
## `as_mapped`: as the map has its water, whatever the times (what grows where goes by that).
func wet(lon: float, lat: float, as_mapped: bool = false) -> float:
	return _map.wet_at(lon, lat, as_mapped)


## Whether a flood stands anywhere on the map as the times are.
func flooding() -> bool:
	return _map.water() > 0.0 and _map.floods()


## How deep flood water stands over the land at a place that the map has as dry land, in metres as the
## driven ground has heights; 0 where none does. What grows there still stands on the ground under it.
func water_over(lon: float, lat: float) -> float:
	var level := _map.flood_level_at(lon, lat)
	return maxf(level * _height_scale - height(lon, lat), 0.0) if level > -INF else 0.0


## The height water about a place stands at, as the driven ground has heights; the place is x along the
## route and `out` to its left. NAN where there is none. By a river, a ford or a creek the drive crosses it
## is that water's own level, as the barge floats on it or the wheels wade it: the map's level comes in only
## well away from the crossing, so the water behind the rig is the water the rig is in. A creek is a small
## thing the drive has of its own: water of the map's that stands far above or below it is other water, and
## keeps its level. Nor is the map's water lifted to a creek's or a ford's: water stands no higher than the
## land about it.
func water_level(lon: float, lat: float, x: float, out: float) -> float:
	var level := _map.water_level_at(lon, lat) * _height_scale
	if out >= CROSSING_OUT_TO:
		return level
	var here := {}
	var beyond := CROSSING_ALONG
	for pool in _ground.pools_between(x - CROSSING_ALONG, x + CROSSING_ALONG):
		var off := maxf(maxf(pool["from"] - x, x - pool["to"]), 0.0)
		if off < beyond and not pool.get("flood", false):   # (a flood's level is the map's already)
			beyond = off
			here = pool
	if here.is_empty():
		return level
	var its := (1.0 - smoothstep(0.0, CROSSING_ALONG, beyond)) * (1.0 - smoothstep(CROSSING_OUT_FROM, CROSSING_OUT_TO, out))
	if here.get("creek", false):
		its *= 1.0 - smoothstep(CREEK_SAME_WATER, 2.0 * CREEK_SAME_WATER, absf(level - here["level"]))
	# the map's water is let down to a creek's or a ford's level, never lifted to it: lifted, it would stand
	# over the land about it that the crossing has not shaped, and row by row, as it eases back to its own
	# level, it would stand in steps (a barge's river shapes its banks beside the drive, and may lift it)
	var to: float = minf(here["level"], level) if here.get("creek", false) or here.get("ford", false) else here["level"]
	return lerpf(level, to, its) if its > 0.0 else level


## Colour of the land at a place with no light on it.
func colour(lon: float, lat: float) -> Color:
	return _map.land_colour(lon, lat)


## What the season makes of the land at a place whose height (as `height` gives it) is `high`: Vector2(how much
## of it lies under snow, how far its top has gone to mud), as on the driven ground (Seasons.ground).
func season(lon: float, lat: float, high: float) -> Vector2:
	return _seasons.ground(lon, lat, high / _height_scale) if _seasons != null else Vector2.ZERO


## The leaves of the trees that lose them at a place whose height is `high` (Seasons.foliage): Vector4(a
## deciduous tree's share of its leaves, how far they have turned; the same for a dry-season deciduous one).
## Without seasons every tree is in full green leaf.
func foliage(lon: float, lat: float, high: float) -> Vector4:
	return _seasons.foliage(lon, lat, high / _height_scale) if _seasons != null else Vector4(1.0, 0.0, 1.0, 0.0)


## How deep snow lies on things at a place whose height is `high`, 0 to 1 (Seasons.snow_depth), and how
## frozen the water is (frost and glaze on rocks): Vector2.
func on_things(lon: float, lat: float, high: float) -> Vector2:
	if _seasons == null:
		return Vector2.ZERO
	return Vector2(_seasons.snow_depth(lon, lat, high / _height_scale), _seasons.frozen_at(lon, lat))


## How much freshly fallen leaf lies under the trees that shed them at a place (Seasons.fallen), 0 to 1.
func fallen(lon: float, lat: float, high: float) -> float:
	return Seasons.fallen(lat, high / _height_scale, _seasons.day, lon) if _seasons != null else 0.0


## The seasons of a new date (the date was changed on the drive).
func set_seasons(seasons: Seasons) -> void:
	_seasons = seasons


## True if the drive has seasons (the trees, snow and floods go by the date).
func has_seasons() -> bool:
	return _seasons != null


## Colour of dry land by the water's edge: see MapData.bank_colour.
func bank_colour(lon: float, lat: float) -> Color:
	return _map.bank_colour(lon, lat)


## The driven ground's humps, ledges and dips at x: how far they put it above or below the map's smooth
## height. Its bumps are left out: a bump is a lump a stride or two across, not a ridge running off into the land.
func shape(x: float) -> float:
	return _ground.shape(x, false)


## The furthest those shapes can reach above or below, as the ground is tuned now.
func tallest_shape() -> float:
	return _rules.tallest_shape()


## The real distance that `out` stands for, and the other way about.
func real_km(out: float) -> float:
	return out / _m_per_km


func out_at(km: float) -> float:
	return km * _m_per_km


## How far land `out` away has dropped behind the curve of the earth.
func drop(out: float) -> float:
	var km := real_km(out)
	return km * km / (2.0 * EARTH_RADIUS_KM) * 1000.0 * _height_scale


# The route, the way on from its end and the line back from its start, as the driven ground has them.
func _on_line(km: float) -> PackedFloat64Array:
	return _ground.line_place(km)


## A waypoint at an end of the route and how longitude and latitude change per km going away from `inner`:
## [lon, lat, degrees of lon per km, degrees of lat per km]. The line that carries a route straight on.
static func onward(lon: float, lat: float, inner_lon: float, inner_lat: float) -> PackedFloat64Array:
	var narrowing := cos(deg_to_rad(lat))
	var east := (lon - inner_lon) * narrowing
	var north := lat - inner_lat
	var length := sqrt(east * east + north * north)
	return PackedFloat64Array([lon, lat, east / length / (KM_PER_DEGREE * narrowing), north / length / KM_PER_DEGREE])
