class_name RouteGround
extends GroundSource
## A route across the map as ground to drive: x is game metres from the start of the route. The big shape is
## the map's real heights along the line; each stretch of surface lays its own soils and small shapes over it.

const LEAST_WATER := 0.1  # metres: a crossing with less water than this anywhere is left dry
const ON_ROUTE_KM := 0.03 # a saved place this close to the route's line (real km) is on the route
const ONWARD_STEP_KM := 0.1  # past the route's end the surface is looked at this often (a map pixel is about 0.5 km)
const ONWARD_EDGE_KM := 0.005

var route: Route
var _map: MapData
var _rules: RouteRules
var _stretches: Array[Dictionary] = []  # { from, to, rule, detail }: game metres, in order, no gaps
var _last := 0                          # the stretch the last question fell in (questions come in runs)
var _length_km := 0.0                   # the route as it was planned
var _far_km := 0.0                      # and with the line that carries straight on from its end, as far as that goes
var _onward := PackedFloat64Array()     # the route's end and the way on from it (LandBeside.onward)
var _far_name := ""                     # what stops the line: "the sea" or "the edge of the map"
var _beside: LandBeside


func _init(survey: RouteSurvey, map: MapData, rules: RouteRules) -> void:
	route = survey.route
	_map = map
	_rules = rules
	_length_km = route.length_km()
	end_x = _length_km * rules.game_m_per_real_km
	var seed := hash([snappedf(route.lons[0], 0.0001), snappedf(route.lats[0], 0.0001)])
	var by_value := rules.for_map(map)
	var last := route.waypoints() - 1
	_onward = LandBeside.onward(route.lons[last], route.lats[last], route.lons[last - 1], route.lats[last - 1])
	var found_along := survey.stretches(rules.shortest_stretch_m / rules.game_m_per_real_km)
	_carry_on(found_along, by_value, rules.shortest_stretch_m / rules.game_m_per_real_km)
	for found in found_along:
		_stretches.append({
			"from": found["from_km"] * rules.game_m_per_real_km, "to": found["to_km"] * rules.game_m_per_real_km,
			"rule": by_value[found["surface"]],
		})
	# the first surface carries on before the start, and the last past where the line stops
	_stretches[0]["from"] = -INF
	_stretches[_stretches.size() - 1]["to"] = INF
	for stretch in _stretches:
		# a stretch's shapes fade out over the blend distance at each end: its dunes keep clear of that
		stretch["detail"] = TerrainDetail.new(stretch["rule"]["detail"], seed, stretch["from"] + rules.blend_m, stretch["to"] - rules.blend_m)
	for stretch in _stretches:
		if stretch["rule"]["ford"]:
			_fill(stretch)


func height(x: float) -> float:
	return _smooth(x) + shape(x)


## The small shapes at x: how far the ground stands above or below the map's smooth height there.
## Without its bumps, only the humps, ledges and dips are left.
func shape(x: float, with_bumps: bool = true) -> float:
	var stretch := _stretches[_stretch_at(x)]
	var edge := minf(x - stretch["from"], stretch["to"] - x)
	var y: float = _rules.soils.shaped(stretch["rule"]["top_soil"], stretch["detail"], x, with_bumps) * smoothstep(0.0, _rules.blend_m, edge)
	if stretch["rule"]["ford"]:
		y -= _rules.ford_depth_m * smoothstep(0.0, _rules.ford_bank_m, edge)
	return y


func stack(x: float, _top: float) -> Array:
	var at := _stretch_at(x)
	var stretch := _stretches[at]
	var thickness: PackedFloat32Array = stretch["rule"]["thickness"]
	# within half the blend distance of a neighbour, the two surfaces' layers run into each other
	var other := thickness
	var share := 0.0
	if x - stretch["from"] < 0.5 * _rules.blend_m:
		other = _stretches[at - 1]["rule"]["thickness"]
		share = 0.5 - (x - stretch["from"]) / _rules.blend_m
	elif stretch["to"] - x < 0.5 * _rules.blend_m:
		other = _stretches[at + 1]["rule"]["thickness"]
		share = 0.5 - (stretch["to"] - x) / _rules.blend_m
	var soils := []
	var last := thickness.size() - 1
	for i in last:
		var thick := lerpf(thickness[i], other[i], share)
		if thick >= 0.005:
			soils.append([_rules.soil_order[i], thick])
	soils.append([_rules.soil_order[last], 0.0])
	# the physics keeps so many layers to a column: where two surfaces of many soils run together, the
	# thinnest soil above the bedrock is taken into the one under it
	while soils.size() > RigSim.max_layers():
		var thinnest := 0
		for n in soils.size() - 1:
			if soils[n][1] < soils[thinnest][1]:
				thinnest = n
		if thinnest < soils.size() - 2:
			soils[thinnest + 1][1] += soils[thinnest][1]
		soils.remove_at(thinnest)
	return soils


func place_name(x: float) -> String:
	return _stretches[_stretch_at(x)]["rule"]["name"]


func progress(x: float) -> String:
	var km := line_km(x)
	var place := _place(km)
	var high := roundi(_map.height_at(place[0], place[1]))
	if km <= _length_km:
		return "%d of %d km    %d m above the sea    %s" % [roundi(km), roundi(_length_km), high, place_name(x)]
	if km >= _far_km:
		return "%d km past the end of the route    %s: the land stops here" % [roundi(km - _length_km), _far_name]
	return "%d km past the end of the route    %d m above the sea    %s" % [roundi(km - _length_km), high, place_name(x)]


func beside() -> LandBeside:
	if _beside == null:
		_beside = LandBeside.new(self, _map, _rules)
	return _beside


func on_map(x: float) -> PackedFloat64Array:
	return beside().place(x, 0.0)


func place_of(x: float) -> Dictionary:
	var place := _place(line_km(x))
	return { "lon": place[0], "lat": place[1] }


## The route's legs are straight on the map, so along each the distance to a place falls and then rises:
## the nearest point of each is closed in on from both ends.
func x_of(place: Dictionary) -> float:
	if not place.has("lon"):
		return NAN
	var lon: float = place["lon"]
	var lat: float = place["lat"]
	var nearest := INF
	var nearest_km := 0.0
	for leg in route.legs():
		var low := 0.0
		var high := route.leg_length_km(leg)
		for narrowing in 60:
			var third := (high - low) / 3.0
			var a := route.place_on_leg(leg, low + third)
			var b := route.place_on_leg(leg, high - third)
			if MapData.distance_km(lon, lat, a[0], a[1]) < MapData.distance_km(lon, lat, b[0], b[1]):
				high -= third
			else:
				low += third
		var at := route.place_on_leg(leg, 0.5 * (low + high))
		var away := MapData.distance_km(lon, lat, at[0], at[1])
		if away < nearest:
			nearest = away
			nearest_km = route.km_at_waypoint(leg) + 0.5 * (low + high)
	# and the line that carries on from the end: straight, so the nearest point is found in one step
	var narrowing := cos(deg_to_rad(_onward[1]))
	var east := _onward[2] * narrowing
	var north := _onward[3]
	var along := ((lon - _onward[0]) * narrowing * east + (lat - _onward[1]) * north) / (east * east + north * north)
	if along > 0.0 and along <= _far_km - _length_km:
		var away := MapData.distance_km(lon, lat, _onward[0] + along * _onward[2], _onward[1] + along * _onward[3])
		if away < nearest and away <= ON_ROUTE_KM:
			return (_length_km + along) * _rules.game_m_per_real_km
	return x_at(nearest_km) if nearest <= ON_ROUTE_KM else NAN


## Real kilometres along the route at x, as far as the route was planned.
func km_at(x: float) -> float:
	return clampf(x / _rules.game_m_per_real_km, 0.0, _length_km)


## Real kilometres along the route and the line that carries straight on from its end, as far as that goes.
func line_km(x: float) -> float:
	return clampf(x / _rules.game_m_per_real_km, 0.0, _far_km)


## How far past the route's end the ground carries on, in game metres from the start.
func far_x() -> float:
	return _far_km * _rules.game_m_per_real_km


func x_at(km: float) -> float:
	return clampf(km, 0.0, _length_km) * _rules.game_m_per_real_km


# The ground without its small shapes: the map's real height along the line, stretched by the height scale.
func _smooth(x: float) -> float:
	var place := _place(line_km(x))
	return _map.height_at(place[0], place[1]) * _rules.height_scale


# Where `km` along the route falls, or past its end along the line that carries straight on.
func _place(km: float) -> PackedFloat64Array:
	if km <= _length_km:
		return route.place_at(km)
	return PackedFloat64Array([_onward[0] + (km - _length_km) * _onward[2], _onward[1] + (km - _length_km) * _onward[3]])


# Past the end of the route the drive carries straight on across the map, the way the last leg was going,
# until it meets the sea or the map's edge. The surfaces along that line are added to those found along
# the route, in the same form.
func _carry_on(found_along: Array[Dictionary], by_value: Array[Dictionary], shortest_km: float) -> void:
	_far_km = _length_km
	var surface: int = found_along.back()["surface"]
	var from := _length_km
	var km := _length_km
	while true:
		var next := km + ONWARD_STEP_KM
		var place := _place(next)
		if not _map.contains(place[0], place[1]):
			_far_name = "The edge of the map"
			break
		var here := _map.surface_at(place[0], place[1])
		if here != surface:
			# the change lies in the last step: close in on it
			var before := km
			var after := next
			while after - before > ONWARD_EDGE_KM:
				var middle := 0.5 * (before + after)
				var at := _place(middle)
				if _map.surface_at(at[0], at[1]) == surface:
					before = middle
				else:
					after = middle
			_add_onward(found_along, from, after, surface, shortest_km)
			from = after
			surface = here
			if not by_value[here]["drivable"]:
				_far_name = "The sea"
				km = after
				break
		km = next
	_far_km = km
	if not by_value[surface]["drivable"]:
		return
	_add_onward(found_along, from, km, surface, shortest_km)


func _add_onward(found_along: Array[Dictionary], from_km: float, to_km: float, surface: int, shortest_km: float) -> void:
	if found_along.back()["surface"] == surface or to_km - from_km < shortest_km:
		found_along.back()["to_km"] = to_km
	else:
		found_along.append({ "from_km": from_km, "to_km": to_km, "surface": surface })


func _stretch_at(x: float) -> int:
	while x < _stretches[_last]["from"]:
		_last -= 1
	while x >= _stretches[_last]["to"]:
		_last += 1
	return _last


# Water stands level, just under the lowest the smooth ground goes in the stretch; the bed is dug below
# that. Where the ground climbs along the stretch (a river followed uphill), the higher bed is left dry.
func _fill(stretch: Dictionary) -> void:
	var from := maxf(stretch["from"], 0.0)
	var to := minf(stretch["to"], far_x())
	var lowest := INF
	var steps := maxi(1, ceili((to - from) / 2.0))
	for i in steps + 1:
		lowest = minf(lowest, _smooth(lerpf(from, to, float(i) / steps)))
	var level := lowest - 0.05
	for i in steps + 1:
		if height(lerpf(from, to, float(i) / steps)) < level - LEAST_WATER:
			water.append({ "from": from, "to": to, "level": level })
			return
