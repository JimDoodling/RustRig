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
                         # out, behind and ahead: land far out swings round a bend slowly and never doubles back

const CROSSING_ALONG := 300.0      # metres along the route past a river's banks by which its water is at the map's level again,
const CROSSING_OUT_FROM := 300.0   # and metres out from the route from which,
const CROSSING_OUT_TO := 1500.0    # and by which

var grain := 0.0  # game metres across one pixel of the height map: the land has no shape finer than this
var _ground: RouteGround
var _route: Route
var _map: MapData
var _rules: RouteRules
var _m_per_km := 150.0
var _height_scale := 1.0
var _length_km := 0.0
var _start := PackedFloat64Array()  # [lon, lat, degrees of lon per km onward, degrees of lat per km onward]
var _end := PackedFloat64Array()
var _by := 0   # the river of the drive last asked about (water_level): the next asked about is mostly the same


func _init(ground: RouteGround, map: MapData, rules: RouteRules) -> void:
	_ground = ground
	_rules = rules
	var route := ground.route
	_route = route
	_map = map
	_m_per_km = rules.game_m_per_real_km
	_height_scale = rules.height_scale
	_length_km = route.length_km()
	grain = (map.north - map.south) * KM_PER_DEGREE / map.height * _m_per_km
	var last := route.waypoints() - 1
	_start = onward(route.lons[0], route.lats[0], route.lons[1], route.lats[1])
	_end = onward(route.lons[last], route.lats[last], route.lons[last - 1], route.lats[last - 1])


## Where x along the route and `out` to its left falls on the map, and the way the route is heading there:
## [longitude, latitude, east, north], the last two a direction one long.
func place(x: float, out: float) -> PackedFloat64Array:
	var km := x / _m_per_km
	var out_km := out / _m_per_km
	var reach := maxf(BEND_REACH * out_km, 0.05)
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


## The map the land is read from.
func map() -> MapData:
	return _map


## Height of the land at a place, as the driven ground has it: the map's, and by a river cut to the river.
func height(lon: float, lat: float) -> float:
	var high := _map.height_at(lon, lat) * _height_scale
	var river := _map.river_at(lon, lat)
	return Waters.shaped(high, river.y * _height_scale, river.x) if river.x < Waters.REACH else high


## How much of the ground about a place is water, 0 to 1: a half is the water's edge (MapData.wet_at).
func wet(lon: float, lat: float) -> float:
	return _map.wet_at(lon, lat)


## The height water about a place stands at, as the driven ground has heights; the place is x along the
## route and `out` to its left. NAN where there is none. By a river the drive crosses it is the river's own
## level, as the barge floats on it: the map's level comes in only well away from the crossing, so the water
## behind the barge is the water the barge is on.
func water_level(lon: float, lat: float, x: float, out: float) -> float:
	var level := _map.water_level_at(lon, lat) * _height_scale
	var rivers := _ground.rivers
	if rivers.is_empty() or out >= CROSSING_OUT_TO:
		return level
	while _by > 0 and x < rivers[_by].from - CROSSING_ALONG:
		_by -= 1
	while _by < rivers.size() - 1 and x > rivers[_by].to + CROSSING_ALONG:
		_by += 1
	var river := rivers[_by]
	var beyond := maxf(maxf(river.from - x, x - river.to), 0.0)
	var its := (1.0 - smoothstep(0.0, CROSSING_ALONG, beyond)) * (1.0 - smoothstep(CROSSING_OUT_FROM, CROSSING_OUT_TO, out))
	return lerpf(level, river.level, its)


## Colour of the land at a place with no light on it.
func colour(lon: float, lat: float) -> Color:
	return _map.land_colour(lon, lat)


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


# The route carried straight on before its start and past its end, as the driven ground is.
func _on_line(km: float) -> PackedFloat64Array:
	if km < 0.0:
		return PackedFloat64Array([_start[0] - km * _start[2], _start[1] - km * _start[3]])
	if km > _length_km:
		return PackedFloat64Array([_end[0] + (km - _length_km) * _end[2], _end[1] + (km - _length_km) * _end[3]])
	return _route.place_at(km)


## A waypoint at an end of the route and how longitude and latitude change per km going away from `inner`:
## [lon, lat, degrees of lon per km, degrees of lat per km]. The line that carries a route straight on.
static func onward(lon: float, lat: float, inner_lon: float, inner_lat: float) -> PackedFloat64Array:
	var narrowing := cos(deg_to_rad(lat))
	var east := (lon - inner_lon) * narrowing
	var north := lat - inner_lat
	var length := sqrt(east * east + north * north)
	return PackedFloat64Array([lon, lat, east / length / (KM_PER_DEGREE * narrowing), north / length / KM_PER_DEGREE])
