class_name RouteSurvey
extends RefCounted
## What a route crosses, read off the map: the real height along it and each stretch of surface. Legs are
## surveyed once each, so adding a waypoint only reads the new leg.

const HEIGHT_STEP_KM := 0.25    # the height is read at least this often (a map pixel is about 0.5 km)
const SURFACE_STEP_KM := 0.05   # the surface is looked at this often,
const EDGE_KM := 0.002          # and where it changes, the change is found to this

var route: Route
var _map: MapData
var _legs: Array[Dictionary] = []  # { key, metres, stretches: [[from km in the leg, to, surface value], ...] }


func _init(route_to_survey: Route, map: MapData) -> void:
	route = route_to_survey
	_map = map
	refresh()


## Bring the survey up to date after the route has changed.
func refresh() -> void:
	var same := 0
	while same < mini(_legs.size(), route.legs()) and _legs[same]["key"] == _key(same):
		same += 1
	_legs.resize(same)
	for leg in range(same, route.legs()):
		_legs.append(_survey(leg))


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
	var out: Array[Dictionary] = []
	var from := 0.0
	for leg in _legs.size():
		for row: Array in _legs[leg]["stretches"]:
			var stretch := { "from_km": from + row[0], "to_km": from + row[1], "surface": row[2] }
			if out.is_empty():
				out.append(stretch)
			elif out.back()["surface"] == stretch["surface"] or stretch["to_km"] - stretch["from_km"] < shortest_km:
				out.back()["to_km"] = stretch["to_km"]
			elif out.size() == 1 and out[0]["to_km"] - out[0]["from_km"] < shortest_km:
				out[0]["surface"] = stretch["surface"]  # a sliver at the very start goes into what follows
				out[0]["to_km"] = stretch["to_km"]
			else:
				out.append(stretch)
		from += route.leg_length_km(leg)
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


func _key(leg: int) -> String:
	return "%.6f %.6f %.6f %.6f" % [route.lons[leg], route.lats[leg], route.lons[leg + 1], route.lats[leg + 1]]


func _survey(leg: int) -> Dictionary:
	var length := route.leg_length_km(leg)
	var metres := PackedFloat32Array()
	var count := maxi(1, ceili(length / HEIGHT_STEP_KM))
	metres.resize(count + 1)
	for i in count + 1:
		var place := route.place_on_leg(leg, length * i / count)
		metres[i] = _map.height_at(place[0], place[1])

	var rows := []
	var from := 0.0
	var surface := _surface(leg, 0.0)
	var steps := maxi(1, ceili(length / SURFACE_STEP_KM))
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
	return _map.surface_at(place[0], place[1])
