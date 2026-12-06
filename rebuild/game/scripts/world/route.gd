class_name Route
extends RefCounted
## A route across the map: waypoints joined by lines that are straight on the map. It knows how long it
## really is and where any distance along it falls. Longitude and latitude are kept as separate 64-bit
## numbers, because a metre of Australia is too small for a 32-bit pair.

const TABLE_STEP_KM := 5.0  # a leg's distance table has an entry at least this often

var lons := PackedFloat64Array()  # the waypoints
var lats := PackedFloat64Array()
var _leg_km := PackedFloat64Array()        # length of the leg that starts at each waypoint
var _leg_tables: Array[PackedFloat64Array] = []  # per leg: km from its start at evenly spaced shares of it


func waypoints() -> int:
	return lons.size()


func legs() -> int:
	return maxi(lons.size() - 1, 0)


func add(lon: float, lat: float) -> void:
	lons.append(lon)
	lats.append(lat)
	if lons.size() < 2:
		return
	var n := lons.size() - 2
	var steps := maxi(1, ceili(MapData.distance_km(lons[n], lats[n], lon, lat) / TABLE_STEP_KM))
	var table := PackedFloat64Array()
	table.resize(steps + 1)
	var km := 0.0
	for k in steps:
		var t0 := float(k) / steps
		var t1 := float(k + 1) / steps
		km += MapData.distance_km(lerpf(lons[n], lon, t0), lerpf(lats[n], lat, t0), lerpf(lons[n], lon, t1), lerpf(lats[n], lat, t1))
		table[k + 1] = km
	_leg_tables.append(table)
	_leg_km.append(km)


func remove_last() -> void:
	if lons.is_empty():
		return
	lons.remove_at(lons.size() - 1)
	lats.remove_at(lats.size() - 1)
	if not _leg_tables.is_empty():
		_leg_tables.pop_back()
		_leg_km.remove_at(_leg_km.size() - 1)


func clear() -> void:
	lons.clear()
	lats.clear()
	_leg_km.clear()
	_leg_tables.clear()


func length_km() -> float:
	var km := 0.0
	for leg in _leg_km:
		km += leg
	return km


func leg_length_km(leg: int) -> float:
	return _leg_km[leg]


## Real distance from the start to a waypoint.
func km_at_waypoint(waypoint: int) -> float:
	var km := 0.0
	for leg in mini(waypoint, _leg_km.size()):
		km += _leg_km[leg]
	return km


## Where `km` along the route falls: [longitude, latitude]. Before the start and past the end it stays at the ends.
func place_at(km: float) -> PackedFloat64Array:
	if lons.is_empty():
		return PackedFloat64Array([0.0, 0.0])
	var leg := 0
	while leg < _leg_km.size() - 1 and km > _leg_km[leg]:
		km -= _leg_km[leg]
		leg += 1
	if _leg_km.is_empty():
		return PackedFloat64Array([lons[0], lats[0]])
	return place_on_leg(leg, km)


## Where `km` from the start of one leg falls: [longitude, latitude].
func place_on_leg(leg: int, km: float) -> PackedFloat64Array:
	var table := _leg_tables[leg]
	var steps := table.size() - 1
	km = clampf(km, 0.0, _leg_km[leg])
	var k := clampi(table.bsearch(km) - 1, 0, steps - 1)
	var span := table[k + 1] - table[k]
	var t := (k + (0.0 if span <= 0.0 else (km - table[k]) / span)) / steps
	return PackedFloat64Array([lerpf(lons[leg], lons[leg + 1], t), lerpf(lats[leg], lats[leg + 1], t)])


func to_rows() -> Array:
	var rows := []
	for n in lons.size():
		rows.append([lons[n], lats[n]])
	return rows


static func from_rows(rows: Array) -> Route:
	var route := Route.new()
	for row: Array in rows:
		route.add(row[0], row[1])
	return route
