class_name Route
extends RefCounted
## A route across the map: waypoints joined by legs. A leg is a straight line on the map unless a waypoint
## at either end of it has a knob on that side: a handle set off from the waypoint, as a drawing program's
## pen has. The leg then leaves the one waypoint towards its knob and comes in to the other from that
## one's, bending between (a cubic curve). The route knows how long it really is and where any distance
## along it falls. Longitude and latitude are kept as separate 64-bit numbers, because a metre of Australia
## is too small for a 32-bit pair.

const TABLE_STEP_KM := 5.0      # a straight leg's distance table has an entry at least this often,
const BENT_STEP_KM := 0.1       # and a bent one's about this often,
const BENT_STEPS_LEAST := 16    # with no fewer entries than this
const BENT_STEPS_MOST := 4000   # and no more
const KM_PER_DEGREE := 111.195  # of latitude, and of longitude at the equator
const HEADING_OVER_KM := 0.02   # the way a bent leg is heading at its end is taken over this much of it
const NEAREST_LOOKS := 48       # a bent leg is looked at in this many places for the part of it nearest somewhere

var lons := PackedFloat64Array()  # the waypoints
var lats := PackedFloat64Array()
var _knobs := PackedFloat64Array()         # four to a waypoint: its knob for the leg coming in (km east and km north of it), and for the leg going out; 0, 0 is no knob
var _leg_km := PackedFloat64Array()        # length of the leg that starts at each waypoint
var _leg_tables: Array[PackedFloat64Array] = []  # per leg: km from its start at each entry of its table,
var _leg_shares: Array[PackedFloat64Array] = []  # and how far through the leg (0 to 1, as the curve counts) each entry is; empty where they are evenly spaced
var _leg_curves: Array[PackedFloat64Array] = []  # per bent leg: its four control points, lon and lat each; empty for a straight one


func waypoints() -> int:
	return lons.size()


func legs() -> int:
	return maxi(lons.size() - 1, 0)


func add(lon: float, lat: float) -> void:
	lons.append(lon)
	lats.append(lat)
	_knobs.append_array([0.0, 0.0, 0.0, 0.0])
	if lons.size() < 2:
		return
	_leg_km.append(0.0)
	_leg_tables.append(PackedFloat64Array())
	_leg_shares.append(PackedFloat64Array())
	_leg_curves.append(PackedFloat64Array())
	_measure(lons.size() - 2)


func remove_last() -> void:
	if lons.is_empty():
		return
	lons.remove_at(lons.size() - 1)
	lats.remove_at(lats.size() - 1)
	_knobs.resize(4 * lons.size())
	if not _leg_tables.is_empty():
		_drop_leg(_leg_tables.size() - 1)


func clear() -> void:
	lons.clear()
	lats.clear()
	_knobs.clear()
	_leg_km.clear()
	_leg_tables.clear()
	_leg_shares.clear()
	_leg_curves.clear()


## A waypoint's knobs: [km east, km north] of it for the leg coming in, then for the leg going out.
func knobs(waypoint: int) -> PackedFloat64Array:
	return _knobs.slice(4 * waypoint, 4 * waypoint + 4)


func set_knobs(waypoint: int, in_east: float, in_north: float, out_east: float, out_north: float) -> void:
	_knobs[4 * waypoint] = in_east
	_knobs[4 * waypoint + 1] = in_north
	_knobs[4 * waypoint + 2] = out_east
	_knobs[4 * waypoint + 3] = out_north
	_measure_about(waypoint)


## Where one of a waypoint's knobs is on the map: [longitude, latitude]. side 0 is the one for the leg coming in, 1 for the leg going out.
func knob_place(waypoint: int, side: int) -> PackedFloat64Array:
	return off_from(lons[waypoint], lats[waypoint], _knobs[4 * waypoint + 2 * side], _knobs[4 * waypoint + 2 * side + 1])


## Move a waypoint. Its knobs go with it.
func move(waypoint: int, lon: float, lat: float) -> void:
	lons[waypoint] = lon
	lats[waypoint] = lat
	_measure_about(waypoint)


## Take a waypoint out: the ones before and after it are joined by one leg.
func remove(waypoint: int) -> void:
	if waypoint == lons.size() - 1:
		remove_last()
		return
	lons.remove_at(waypoint)
	lats.remove_at(waypoint)
	for n in 4:
		_knobs.remove_at(4 * waypoint)
	_drop_leg(waypoint)
	if waypoint > 0:
		_measure(waypoint - 1)


## Whether a leg bends: a waypoint at either end of it has a knob on its side.
func is_bent(leg: int) -> bool:
	return not _leg_curves[leg].is_empty()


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


## The leg `km` along the route falls on, and how far along that leg: [leg, km from its start].
func leg_at(km: float) -> PackedFloat64Array:
	var leg := 0
	while leg < _leg_km.size() - 1 and km > _leg_km[leg]:
		km -= _leg_km[leg]
		leg += 1
	return PackedFloat64Array([leg, km])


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
	return _at(leg, _share(leg, km))


## A leg as points to draw a line through: [lon, lat, lon, lat ...]. A straight leg is its two ends; a bent
## one is cut into `pieces`.
func leg_line(leg: int, pieces: int) -> PackedFloat64Array:
	if not is_bent(leg):
		return PackedFloat64Array([lons[leg], lats[leg], lons[leg + 1], lats[leg + 1]])
	var line := PackedFloat64Array()
	for n in pieces + 1:
		line.append_array(_at(leg, float(n) / pieces))
	return line


## The part of a leg nearest a place: [km from the leg's start, km away]. Along a straight leg the distance
## to a place falls and then rises, so its nearest point is closed in on from both ends; a bent leg is looked
## at all along first, and closed in on about the nearest of those places.
func nearest_on_leg(leg: int, lon: float, lat: float) -> PackedFloat64Array:
	var low := 0.0
	var high := _leg_km[leg]
	if is_bent(leg):
		var nearest := INF
		var at := 0
		for n in NEAREST_LOOKS + 1:
			var here := place_on_leg(leg, high * n / NEAREST_LOOKS)
			var away := MapData.distance_km(lon, lat, here[0], here[1])
			if away < nearest:
				nearest = away
				at = n
		low = high * maxi(at - 1, 0) / NEAREST_LOOKS
		high = high * mini(at + 1, NEAREST_LOOKS) / NEAREST_LOOKS
	for narrowing in 60:
		var third := (high - low) / 3.0
		var a := place_on_leg(leg, low + third)
		var b := place_on_leg(leg, high - third)
		if MapData.distance_km(lon, lat, a[0], a[1]) < MapData.distance_km(lon, lat, b[0], b[1]):
			high -= third
		else:
			low += third
	var found := place_on_leg(leg, 0.5 * (low + high))
	return PackedFloat64Array([0.5 * (low + high), MapData.distance_km(lon, lat, found[0], found[1])])


## A place the route comes through just before its end: [longitude, latitude]. The way the route is heading
## as it ends is from there to the end. (For a straight last leg it is the waypoint before the last.)
func before_end() -> PackedFloat64Array:
	var last := lons.size() - 1
	if not is_bent(last - 1):
		return PackedFloat64Array([lons[last - 1], lats[last - 1]])
	return place_on_leg(last - 1, _leg_km[last - 1] - minf(HEADING_OVER_KM, 0.5 * _leg_km[last - 1]))


## A place the route comes through just after its start: the way it sets off is from the start to there.
func after_start() -> PackedFloat64Array:
	if not is_bent(0):
		return PackedFloat64Array([lons[1], lats[1]])
	return place_on_leg(0, minf(HEADING_OVER_KM, 0.5 * _leg_km[0]))


## The knobs that would carry the route smoothly through a waypoint, as knobs() gives them: in line with
## each other, along the way from the waypoint before to the one after, each a third as long as its leg is
## straight across. (An end of the route has the one, pointing at its neighbour.)
func smooth_knobs(waypoint: int) -> PackedFloat64Array:
	var before := PackedFloat64Array([0.0, 0.0])
	var after := PackedFloat64Array([0.0, 0.0])
	if waypoint > 0:
		before = off_km(lons[waypoint], lats[waypoint], lons[waypoint - 1], lats[waypoint - 1])
	if waypoint < lons.size() - 1:
		after = off_km(lons[waypoint], lats[waypoint], lons[waypoint + 1], lats[waypoint + 1])
	var east := after[0] - before[0]
	var north := after[1] - before[1]
	var length := sqrt(east * east + north * north)
	if length <= 0.0:
		return PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	east /= length
	north /= length
	var into := sqrt(before[0] * before[0] + before[1] * before[1]) / 3.0
	var out := sqrt(after[0] * after[0] + after[1] * after[1]) / 3.0
	return PackedFloat64Array([-east * into, -north * into, east * out, north * out])


## Put a waypoint on the route, `km` along one of its legs, without moving the route: the two legs it
## makes lie where the one lay, and every distance along the route falls where it fell. Returns the new
## waypoint's number.
func split(leg: int, km: float) -> int:
	var table := _leg_tables[leg]
	var steps := table.size() - 1
	var whole := _leg_km[leg]
	km = clampf(km, 0.0, whole)
	var k := clampi(table.bsearch(km) - 1, 0, steps - 1)
	var at := _share(leg, km)
	var shares := _leg_shares[leg]
	var here := _at(leg, at)
	# each part's table is the leg's own on its side of the cut, counted from that part's ends
	var first_km := PackedFloat64Array()
	var first_shares := PackedFloat64Array()
	var second_km := PackedFloat64Array([0.0])
	var second_shares := PackedFloat64Array([0.0])
	for n in steps + 1:
		var share := float(n) / steps if shares.is_empty() else shares[n]
		if n <= k and table[n] < km:
			first_km.append(table[n])
			first_shares.append(share / at if at > 0.0 else 0.0)
		elif n > k and table[n] > km:
			second_km.append(table[n] - km)
			second_shares.append((share - at) / (1.0 - at) if at < 1.0 else 1.0)
	if first_km.is_empty():
		first_km.append(0.0)
		first_shares.append(0.0)
	first_km.append(km)
	first_shares.append(1.0)
	if second_km.size() < 2:
		second_km.append(whole - km)
		second_shares.append(1.0)
	# a bent leg cut in two is two bent legs: each waypoint's knob is drawn in, and the new one has a knob for each
	var new_knobs := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	if is_bent(leg):
		var c := _leg_curves[leg]
		var q0 := _between(c[0], c[1], c[2], c[3], at)
		var q1 := _between(c[2], c[3], c[4], c[5], at)
		var q2 := _between(c[4], c[5], c[6], c[7], at)
		var r0 := _between(q0[0], q0[1], q1[0], q1[1], at)
		var r1 := _between(q1[0], q1[1], q2[0], q2[1], at)
		here = _between(r0[0], r0[1], r1[0], r1[1], at)
		var out := off_km(c[0], c[1], q0[0], q0[1])
		_knobs[4 * leg + 2] = out[0]
		_knobs[4 * leg + 3] = out[1]
		var into := off_km(c[6], c[7], q2[0], q2[1])
		_knobs[4 * leg + 4] = into[0]
		_knobs[4 * leg + 5] = into[1]
		new_knobs = off_km(here[0], here[1], r0[0], r0[1])
		new_knobs.append_array(off_km(here[0], here[1], r1[0], r1[1]))
	lons.insert(leg + 1, here[0])
	lats.insert(leg + 1, here[1])
	for n in 4:
		_knobs.insert(4 * (leg + 1) + n, new_knobs[n])
	_leg_km[leg] = km
	_leg_tables[leg] = first_km
	_leg_shares[leg] = first_shares
	_leg_km.insert(leg + 1, whole - km)
	_leg_tables.insert(leg + 1, second_km)
	_leg_shares.insert(leg + 1, second_shares)
	_leg_curves.insert(leg + 1, PackedFloat64Array())
	_leg_curves[leg] = _curve(leg)
	_leg_curves[leg + 1] = _curve(leg + 1)
	return leg + 1


## A route of its own that is the same as this one.
func duplicate() -> Route:
	var other := Route.new()
	other.take(self)
	return other


## Become the same as another route.
func take(other: Route) -> void:
	lons = other.lons.duplicate()
	lats = other.lats.duplicate()
	_knobs = other._knobs.duplicate()
	_leg_km = other._leg_km.duplicate()
	_leg_tables.clear()
	_leg_shares.clear()
	_leg_curves.clear()
	for leg in other._leg_tables.size():
		_leg_tables.append(other._leg_tables[leg].duplicate())
		_leg_shares.append(other._leg_shares[leg].duplicate())
		_leg_curves.append(other._leg_curves[leg].duplicate())


## A row for each waypoint: [longitude, latitude], and for one with a knob its four numbers after (knobs()).
func to_rows() -> Array:
	var rows := []
	for n in lons.size():
		var row := [lons[n], lats[n]]
		var has := knobs(n)
		if has[0] != 0.0 or has[1] != 0.0 or has[2] != 0.0 or has[3] != 0.0:
			row.append_array(has)
		rows.append(row)
	return rows


static func from_rows(rows: Array) -> Route:
	var route := Route.new()
	for row: Array in rows:
		route.add(row[0], row[1])
	for n in rows.size():
		var row: Array = rows[n]
		if row.size() >= 6:
			route.set_knobs(n, row[2], row[3], row[4], row[5])
	return route


## How far east and north of one place another is: [km east, km north], as knobs are kept.
static func off_km(lon: float, lat: float, to_lon: float, to_lat: float) -> PackedFloat64Array:
	return PackedFloat64Array([(to_lon - lon) * KM_PER_DEGREE * cos(deg_to_rad(lat)), (to_lat - lat) * KM_PER_DEGREE])


## The place that far east and north of a place: [longitude, latitude].
static func off_from(lon: float, lat: float, east: float, north: float) -> PackedFloat64Array:
	return PackedFloat64Array([lon + east / (KM_PER_DEGREE * cos(deg_to_rad(lat))), lat + north / KM_PER_DEGREE])


# How far through a leg (0 to 1, as its line or curve counts) `km` from its start falls.
func _share(leg: int, km: float) -> float:
	var table := _leg_tables[leg]
	var steps := table.size() - 1
	km = clampf(km, 0.0, _leg_km[leg])
	var k := clampi(table.bsearch(km) - 1, 0, steps - 1)
	var span := table[k + 1] - table[k]
	var part := 0.0 if span <= 0.0 else (km - table[k]) / span
	var shares := _leg_shares[leg]
	return (k + part) / steps if shares.is_empty() else lerpf(shares[k], shares[k + 1], part)


# The place that share of the way through a leg.
func _at(leg: int, share: float) -> PackedFloat64Array:
	var c := _leg_curves[leg]
	if c.is_empty():
		return PackedFloat64Array([lerpf(lons[leg], lons[leg + 1], share), lerpf(lats[leg], lats[leg + 1], share)])
	var left := 1.0 - share
	var a := left * left * left
	var b := 3.0 * left * left * share
	var d := 3.0 * left * share * share
	var e := share * share * share
	return PackedFloat64Array([a * c[0] + b * c[2] + d * c[4] + e * c[6], a * c[1] + b * c[3] + d * c[5] + e * c[7]])


static func _between(lon: float, lat: float, to_lon: float, to_lat: float, share: float) -> PackedFloat64Array:
	return PackedFloat64Array([lerpf(lon, to_lon, share), lerpf(lat, to_lat, share)])


# A bent leg's four control points: its start, the knob it leaves by, the knob it comes in by, its end.
# Empty for a leg with neither knob.
func _curve(leg: int) -> PackedFloat64Array:
	var out_east := _knobs[4 * leg + 2]
	var out_north := _knobs[4 * leg + 3]
	var in_east := _knobs[4 * leg + 4]
	var in_north := _knobs[4 * leg + 5]
	if out_east == 0.0 and out_north == 0.0 and in_east == 0.0 and in_north == 0.0:
		return PackedFloat64Array()
	var curve := PackedFloat64Array([lons[leg], lats[leg]])
	curve.append_array(off_from(lons[leg], lats[leg], out_east, out_north))
	curve.append_array(off_from(lons[leg + 1], lats[leg + 1], in_east, in_north))
	curve.append_array([lons[leg + 1], lats[leg + 1]])
	return curve


# Measure a leg afresh: how long it is, and the table that says where each distance along it falls.
func _measure(leg: int) -> void:
	var curve := _curve(leg)
	_leg_curves[leg] = curve
	var steps := maxi(1, ceili(MapData.distance_km(lons[leg], lats[leg], lons[leg + 1], lats[leg + 1]) / TABLE_STEP_KM))
	if not curve.is_empty():
		var round_about := (MapData.distance_km(curve[0], curve[1], curve[2], curve[3]) + MapData.distance_km(curve[2], curve[3], curve[4], curve[5])
				+ MapData.distance_km(curve[4], curve[5], curve[6], curve[7]))
		steps = clampi(ceili(round_about / BENT_STEP_KM), BENT_STEPS_LEAST, BENT_STEPS_MOST)
	var table := PackedFloat64Array()
	table.resize(steps + 1)
	var km := 0.0
	var from := _at(leg, 0.0)
	for k in steps:
		var to := _at(leg, float(k + 1) / steps)
		km += MapData.distance_km(from[0], from[1], to[0], to[1])
		table[k + 1] = km
		from = to
	_leg_tables[leg] = table
	_leg_shares[leg] = PackedFloat64Array()
	_leg_km[leg] = km


# The legs that meet at a waypoint.
func _measure_about(waypoint: int) -> void:
	if waypoint > 0:
		_measure(waypoint - 1)
	if waypoint < lons.size() - 1:
		_measure(waypoint)


func _drop_leg(leg: int) -> void:
	_leg_km.remove_at(leg)
	_leg_tables.remove_at(leg)
	_leg_shares.remove_at(leg)
	_leg_curves.remove_at(leg)
