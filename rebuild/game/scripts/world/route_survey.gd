class_name RouteSurvey
extends RefCounted
## What a route crosses, read off the map: the real height along it and each stretch of surface. Legs are
## surveyed once each, so adding a waypoint only reads the new leg.

const HEIGHT_STEP_KM := 0.25    # the height is read at least this often (a continent's map pixel is about 0.5 km)
const SURFACE_STEP_KM := 0.05   # the surface is looked at this often,
const EDGE_KM := 0.002          # and where it changes, the change is found to this
const KM_PER_DEGREE := 111.195

var route: Route
var _map: MapData
var _rules: RouteRules
var _height_step_km := HEIGHT_STEP_KM     # on a map finer than those steps (Hawaii's pixels are 40 m), both are
var _surface_step_km := SURFACE_STEP_KM   # read once in every pixel, so no gulch or beach is stepped over
var _legs: Array[Dictionary] = []  # { key, metres, stretches: [[from km in the leg, to, surface value], ...] }


## `rules`, if given, say at what scale the route will be driven and how wet the times are: the map's
## rivers are as wide as they are at that scale (MapData.use_rivers), in drought or in flood
## (MapData.use_water), and a change of either surveys the route again.
func _init(route_to_survey: Route, map: MapData, rules: RouteRules = null) -> void:
	route = route_to_survey
	_map = map
	_rules = rules
	if map.height > 0:
		var pixel_km := (map.north - map.south) / map.height * KM_PER_DEGREE
		_height_step_km = minf(HEIGHT_STEP_KM, pixel_km)
		_surface_step_km = minf(SURFACE_STEP_KM, pixel_km)
	refresh()


## Bring the survey up to date after the route has changed.
func refresh() -> void:
	if _rules != null:
		_map.use_rivers(_rules.game_m_per_real_km)
		_rules.wet(_map)
	# a leg that lies as one already surveyed lay is not surveyed again, wherever in the route it now comes
	var known := {}
	for leg in _legs:
		known[leg["key"]] = leg
	_legs.clear()
	for leg in route.legs():
		var key := _key(leg)
		_legs.append(known[key] if known.has(key) else _survey(leg))


## The real height along the route: { km, metres }, evenly spaced within each leg.
func profile() -> Dictionary:
	var km := PackedFloat32Array()
	var metres := PackedFloat32Array()
	var from := 0.0
	for leg in _legs.size():
		var samples: PackedFloat32Array = _legs[leg]["metres"]
		var length := route.leg_length_km(leg)
		for i in samples.size():
			km.append(from + length * i / (samples.size() - 1))
		metres.append_array(samples)
		from += length
	return { "km": km, "metres": metres }


## Each stretch of one surface along the route: { from_km, to_km, surface (the map's value) }. A stretch
## shorter than `shortest_km` is taken into the one before it.
func stretches(shortest_km: float = 0.0) -> Array[Dictionary]:
	# a surface that carries on through a waypoint is one stretch, however near the waypoint it began
	var found: Array[Dictionary] = []
	var from := 0.0
	for leg in _legs.size():
		for row: Array in _legs[leg]["stretches"]:
			if not found.is_empty() and found.back()["surface"] == row[2]:
				found.back()["to_km"] = from + row[1]
			else:
				found.append({ "from_km": from + row[0], "to_km": from + row[1], "surface": row[2] })
		from += route.leg_length_km(leg)
	var out: Array[Dictionary] = []
	for stretch in found:
		if out.is_empty():
			out.append(stretch)
		elif out.back()["surface"] == stretch["surface"] or stretch["to_km"] - stretch["from_km"] < shortest_km:
			out.back()["to_km"] = stretch["to_km"]
		elif out.size() == 1 and out[0]["to_km"] - out[0]["from_km"] < shortest_km:
			out[0]["surface"] = stretch["surface"]  # a sliver at the very start goes into what follows
			out[0]["to_km"] = stretch["to_km"]
		else:
			out.append(stretch)
	return out


## The trip in numbers: { length_km, climb_m, lowest_m, highest_m, steepest (rise in m per km, real),
## km_by_surface (by the map's surface value) }.
func summary() -> Dictionary:
	var climb := 0.0
	var lowest := INF
	var highest := -INF
	var steepest := 0.0
	var by_surface := PackedFloat64Array()
	by_surface.resize(_map.surface_names.size())
	for leg in _legs.size():
		var samples: PackedFloat32Array = _legs[leg]["metres"]
		var step := route.leg_length_km(leg) / (samples.size() - 1)
		for i in samples.size():
			lowest = minf(lowest, samples[i])
			highest = maxf(highest, samples[i])
			if i > 0:
				climb += maxf(samples[i] - samples[i - 1], 0.0)
				if step > 0.0:
					steepest = maxf(steepest, absf(samples[i] - samples[i - 1]) / step)
		for row: Array in _legs[leg]["stretches"]:
			by_surface[row[2]] += row[1] - row[0]
	return { "length_km": route.length_km(), "climb_m": climb, "lowest_m": lowest, "highest_m": highest,
			"steepest": steepest, "km_by_surface": by_surface }


## Per leg, whether it crosses any surface marked true in `surfaces` (by the map's surface value).
func legs_crossing(surfaces: Array[bool]) -> Array[bool]:
	var out: Array[bool] = []
	for leg: Dictionary in _legs:
		var crosses := false
		for row: Array in leg["stretches"]:
			crosses = crosses or surfaces[row[2]]
		out.append(crosses)
	return out


## A waypoint has been put on the route `km` along a leg, without moving the route (Route.split): what was
## found along the leg before the cut stays as it was found, to the metre, and the rest of that leg is read
## again at the next refresh().
func cut(leg: int, km: float) -> void:
	if leg >= _legs.size():
		return
	var rows := []
	for row: Array in _legs[leg]["stretches"]:
		if row[0] < km:
			rows.append([row[0], minf(row[1], km), row[2]])
	_legs[leg] = { "key": _key(leg), "metres": _heights(leg), "stretches": rows }


func _key(leg: int) -> String:
	# (in a flood, what is water goes by how deep it stands as the heights are stretched)
	return "%.6f %.6f %.6f %.6f %s %s %.2f %.3f %.3f" % [route.lons[leg], route.lats[leg], route.lons[leg + 1], route.lats[leg + 1],
			route.knobs(leg).slice(2), route.knobs(leg + 1).slice(0, 2), _map.river_scale(),
			_map.water(), _rules.height_scale if _rules != null and _map.water() > 0.0 else 0.0]


# The real height along a leg, evenly spaced.
func _heights(leg: int) -> PackedFloat32Array:
	var length := route.leg_length_km(leg)
	var metres := PackedFloat32Array()
	var count := maxi(1, ceili(length / _height_step_km))
	metres.resize(count + 1)
	for i in count + 1:
		var place := route.place_on_leg(leg, length * i / count)
		metres[i] = _map.height_at(place[0], place[1])
	return metres


func _survey(leg: int) -> Dictionary:
	var length := route.leg_length_km(leg)
	var metres := _heights(leg)
	var rows := []
	var from := 0.0
	var surface := _surface(leg, 0.0)
	var steps := maxi(1, ceili(length / _surface_step_km))
	for i in range(1, steps + 1):
		var km := length * i / steps
		var here := _surface(leg, km)
		if here == surface:
			continue
		# the change lies in the last step: close in on it
		var before := length * (i - 1) / steps
		var after := km
		while after - before > EDGE_KM:
			var middle := 0.5 * (before + after)
			if _surface(leg, middle) == surface:
				before = middle
			else:
				after = middle
		rows.append([from, after, surface])
		from = after
		surface = here
	rows.append([from, length, surface])
	return { "key": _key(leg), "metres": metres, "stretches": rows }


func _surface(leg: int, km: float) -> int:
	var place := route.place_on_leg(leg, km)
	return _map.surface_on(place[0], place[1])
