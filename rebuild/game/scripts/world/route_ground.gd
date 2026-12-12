class_name RouteGround
extends GroundSource
## A route across the map as ground to drive: x is game metres from the start of the route. The big shape is
## the map's real heights along the line; each stretch of surface lays its own soils and small shapes over it.

const LEAST_WATER := 0.1  # metres: a crossing with less water than this anywhere is left dry
const WATER_AHEAD := 6000.0   # metres ahead of the rig within which the fords' water is worked out before it is wanted,
const WATER_BEHIND := 1500.0  # and behind it
const FORD_SOUNDED := 0.5  # metres between the places a ford's bed is sounded for its deepest
const ON_ROUTE_KM := 0.03 # a saved place this close to the route's line (real km) is on the route
const ONWARD_STEP_KM := 0.1  # past the route's end the surface is looked at this often (a map pixel is about 0.5 km)
const ONWARD_EDGE_KM := 0.005
const DARKER_STEP_KM := 0.04   # a surface that is another where the map is darker: the map is looked at this often (half a pixel of Hawaii's land map)
const ONWARD_MOST_M := 400000.0   # the way on from the route's end is worked out for this much driving (game m)
const ONWARD_CROSSING_M := 400.0  # water no wider than this along the way (game m) is crossed; from wider water, and from the map's edge, the way turns
const ONWARD_TURN_DEG := 15.0     # it turns by the fewest steps of this that find dry land
const ONWARD_CLEAR_KM := 1.0      # for this far ahead (real km)
const BACK_MOST_KM := 50.0        # before the start the drive carries straight back this far at most (real km), or to the first water
const DRAIN_STEP_M := 15.0      # the ground is looked at this often for where water would run across it,
const DRAIN_REACH := 8          # a low point is the lowest ground for this many steps either way,
const DRAIN_RISE_M := 0.3       # with ground at least this much higher (game metres) on both sides within that;
const DRAIN_FULL_RISE_M := 3.0  # a dip this deep is as big as they are told apart
const CREEK_LEAST := 0.04       # the smallest creek line (0 to 1, of the map's country) that counts
const CREEK_CELL := 256.0       # metres: a route's creeks are looked for this much of the drive at a time, as it is come to
const CREEK_BELOW_LIP := 0.06   # a creek stands this far under the lower of its washout's two lips,
const CREEK_DEEPEST := 0.6      # and no deeper than this: every creek can be forded
const BED_ABOVE_WATER := 0.2   # metres above a river's water its bed's soil lies up the bank in full,
const BED_GIVES_WAY := 0.6     # and the metres more by which the land's own soil has taken over
const FORD_WIDEST := 150.0        # metres: a pond or a lagoon no wider than this, along the drive or across it, is shallow, and driven through
const BARGE_RIVERS := 90.0        # a river is one for a barge if it is this wide for its rank on the map (Waters.ranked_at); a lesser one is a stream to drive through
const SHALLOWS_REACH := 0.75      # wider water is still only its shallows where the drive clips its edge: dry land lies to one side of the drive, within this share of the stretch's own length
const SHALLOWS_FARTHEST := 300.0  # and no further off than this (m)
const SHALLOWS_LOOKS := 12        # places looked at going out to that
const RIVER_CLEAR_OF_ENDS := 20.0  # metres: water nearer the start of the drive or the end of the land is forded, not bridged
const FLOOD_STEP_M := 1.0         # the ground is looked at this often for where flood water stands over it,
const FLOOD_LEAST := 0.05         # and a sheet of it no deeper than this anywhere is left out
const FLOOD_LEVEL_APART := 0.08   # flood water falls as the land does: along the drive it is laid as level pools, a new one where it has risen or fallen this much
const LAYERS_RUN_M := 8.0         # metres to either side of where two kinds of ground meet over which the layers under them are evened out,
const LAYER_SLOPE := 0.3          # the steepest a soil's thickness changes toward where two kinds of ground meet (metres of it a metre along), but for what blend_m asks
const LAYER_SKIN := 0.05          # and a soil evened out onto ground that has none of it is left out where it would be thinner than this
const FLOOD_BANK := 0.3           # metres the silt a flood leaves falls for each metre out past the flood's edge,
const FLOOD_BANK_LOOKS: Array[float] = [1.5, 3.5]   # looked for this far either way,
const FLOOD_PROFILE_PAST := 200.0   # metres past a cell either way that the flood is followed, to find the land that holds it
const FLOOD_BANK_CELL := 0.5      # at places this far apart
const FLOOD_DEEPEST := 0.8        # the holes in ground a flood stands over have silted up: it is no deeper than this to drive (what is deeper than RouteRules.FLOOD_WADE_M over the map's own ground is open water)
const CREEKS_IN_FLOOD := 4.0      # in the worst flood a washout holds a creek with a quarter of the water run to it that it takes as the map has it, and in the worst drought it takes this many times as much
const CREEK_LOW := 0.4            # the share of its depth a creek has left in the worst drought,
const FORD_LOW := 0.5             # and a ford
const CHANGE_LOOKS_BACK := 400.0  # metres before where a changed route leaves the old that the ground is looked at for what the change has altered,
const CHANGE_LOOK_STEP := 1.0     # this often
const CHANGE_AT_WAYPOINT_KM := 0.001   # a route changed from this near a waypoint is changed from the waypoint
const SEASON_STEP_KM := 0.5       # the season (snow, mud) is looked up on the map this often along the route (real km), and run evenly between
const SNOW_DEEPEST := 0.5         # metres of snow over the ground under the deepest snow (Seasons.snow_depth 1); it goes as depth^1.5
const OBSTACLE_SNOW_CAP := 0.12  # metres of the ground's own snow over an obstacle frozen into snow and ice country
const SNOW_PACKED_MOST := 0.6     # the share of the deepest, oldest snow that has settled and packed under the fresh snow on top
const RAIN_MUD := 0.8             # ground soaked by rain has its top gone to mud this far (of the wet season's MUD_DEEPEST)
var rain_wet := 0.0               # how wet the weather has made the ground (Weather.wet, set by the drive)
const FREEZES := 0.5              # the share of the year's water frozen (Seasons.frozen_at) from which still water lies frozen over, to drive on
const MUD_DEEPEST := 0.12         # metres of the ground's top gone to mud at the height of the wet season
# The clay and loam soils that the wet season turns to mud at the top. Sand firms up when damp and rock does
# not care (the critic-checked design, section 2.3), so neither does.
const MUDDIES: Array[String] = ["red_dirt", "loam", "creek_bed"]

var route: Route
var _survey: RouteSurvey
var _map: MapData
var _rules: RouteRules
var _stretches: Array[Dictionary] = []  # { from, to, rule, detail }: game metres, in order, no gaps
var _last := 0                          # the stretch the last question fell in (questions come in runs)
var _length_km := 0.0                   # the route as it was planned
var _far_km := 0.0                      # and with the way that carries on from its end, as far as that goes
var _near_km := 0.0                     # how far before its start the line carries straight back (0 or less)
var _back := PackedFloat64Array()       # the route's start and the way back from it (LandBeside.onward)
var _legs_from := PackedFloat64Array()  # the way on from the end is straight legs: the km at which each starts,
var _legs := PackedFloat64Array()       # and for each its start and the way it goes: lon, lat, degrees of lon per km, of lat per km
var _far_name := ""                     # what stops the way: "The end of the way" (ONWARD_MOST_M on), "The sea", "The edge of the map"
var _beside: LandBeside
var _deck := 0                          # the soil a barge's landing is made of
var _unfilled: Array[Dictionary] = []   # fords whose water is not yet worked out, in order along the drive (lay_water_near)
var _creeks := {}                       # the creeks found so far: for each CREEK_CELL of the drive looked at, its pools
var _grows := PackedFloat32Array()      # room for Flora.look to work in
var _wetness := 0.0                     # how wet the times are (RouteRules.water)
var _flooding := false                  # whether flood water stands anywhere (the times are wet and the map can tell where)
var _ford_depth := 0.5                  # how far a ford's bed lies below its banks, as the times are
var _flood_profiles := {}               # the flood as it stands, by CREEK_CELL of the drive (_flood_profile)
var _flood_cells := {}                  # the flood's level by FLOOD_BANK_CELL place, for its banks (_flood_kept)
var _flood_lock := Mutex.new()
var _floods := {}                       # the flood water found so far: for each CREEK_CELL of the drive looked at, its pools
var _obstacles: Obstacles.Run           # the player's own obstacles, as they fall along this ground
var _rubble: Rubble.Run                 # the rocks and logs lying on it, by the country's own recipe (Rubble)
var _recipes := {}                      # each plant stand's recipe for them, once worked out
var _seasons: Seasons                   # the seasons on the date the drive set off (null: none, the ground as the map has it)
var _season := {}                       # what the season makes of the ground, by SEASON_STEP_KM step along the route: Vector2 (Seasons.ground)
var _season_lock := Mutex.new()         # (the ground is read from more than one thread)
var _snow := -1                         # the soils snow (packed), fresh snow and mud are
var _loose_snow := -1
var _mud := -1
var _ice := -1
var _rock := -1
var _muddies := PackedInt32Array()


func _init(survey: RouteSurvey, map: MapData, rules: RouteRules) -> void:
	route = survey.route
	_survey = survey
	_map = map
	_rules = rules
	_seasons = map.seasons
	_snow = rules.soils.ids.find("snow")
	_loose_snow = rules.soils.ids.find("loose_snow")
	_mud = rules.soils.ids.find("mud")
	_ice = rules.soils.ids.find("ice")
	_rock = rules.soils.ids.find("rock")
	for id in MUDDIES:
		if rules.soils.ids.has(id):
			_muddies.append(rules.soils.ids.find(id))
	_lay_out()


## The route has been changed (ahead of whoever is driving it): the ground is worked out again along it.
## Where the route lies as it lay, the ground is the ground it was, but for what reached back from ground
## that has changed (the run-in to a new surface, a dune or an obstacle that no longer fits). The physics
## and whatever draws the ground are told by whoever called (Driving.change_route).
func reroute() -> void:
	_stretches.clear()
	_last = 0
	_legs_from.clear()
	_legs.clear()
	_creeks.clear()
	_unfilled.clear()
	_floods.clear()
	_season.clear()
	rivers.clear()
	water.clear()
	_lay_out()


## A copy of the route for changes further on than x, and what take_route() needs to take it: { route,
## fixed (the copy's waypoint up to which nothing may be changed: where the new way leaves the old),
## at_x (where that waypoint is on the drive), cut_leg and cut_km (where it was put on the route to make it;
## cut_leg -1 if it was a waypoint already) }. A waypoint the route already has between `least_x` and
## `most_x` is the fixed one, if there is one (so that change after change does not leave waypoint after
## waypoint). Past the route's last waypoint there is nothing to cut: the fixed waypoint is then the last,
## and all that can be done is to add to the route.
func route_to_change(x: float, least_x: float = INF, most_x: float = -INF) -> Dictionary:
	var copy := route.duplicate()
	var km := x / _rules.game_m_per_real_km
	var change := { "route": copy, "fixed": copy.waypoints() - 1, "at_x": end_x, "cut_leg": -1, "cut_km": 0.0 }
	for waypoint in copy.waypoints():
		var at := copy.km_at_waypoint(waypoint) * _rules.game_m_per_real_km
		if at >= least_x and at <= most_x:
			change["fixed"] = waypoint
			change["at_x"] = at
			return change
	if km >= _length_km - CHANGE_AT_WAYPOINT_KM:
		return change
	var on := copy.leg_at(maxf(km, 0.0))
	var leg := int(on[0])
	if on[1] <= CHANGE_AT_WAYPOINT_KM or on[1] >= copy.leg_length_km(leg) - CHANGE_AT_WAYPOINT_KM:
		change["fixed"] = leg if on[1] <= CHANGE_AT_WAYPOINT_KM else leg + 1
		change["at_x"] = copy.km_at_waypoint(change["fixed"]) * _rules.game_m_per_real_km
		return change
	change["fixed"] = copy.split(leg, on[1])
	change["at_x"] = copy.km_at_waypoint(change["fixed"]) * _rules.game_m_per_real_km
	change["cut_leg"] = leg
	change["cut_km"] = on[1]
	return change


## Whether a waypoint can be put at a place: on the map, and not on the sea.
func takes_waypoint(lon: float, lat: float) -> bool:
	return _map.contains(lon, lat) and _rules.for_map(_map)[_map.surface_at(lon, lat)]["drivable"]


## Take a changed copy of the route (as route_to_change() gave it) as the route, and work the ground out
## again along it. Returns the x from which the ground is not the ground it was: where the new way leaves
## the old, or as far before that as the change has reached back.
func take_route(change: Dictionary) -> float:
	var at_x: float = change["at_x"]
	var from := maxf(at_x - CHANGE_LOOKS_BACK, near_x())
	var count := maxi(ceili((at_x - from) / CHANGE_LOOK_STEP), 0)
	var was := PackedFloat64Array()
	var was_of := PackedInt32Array()
	for n in count:
		var x := from + n * CHANGE_LOOK_STEP
		was.append(height(x))
		was_of.append(stack(x, 0.0)[0][0])
	var lying_was := _lying(from, at_x)   # (a root can be narrower than the step: the rocks and logs are compared one by one)
	route.take(change["route"])
	if change["cut_leg"] >= 0:
		_survey.cut(change["cut_leg"], change["cut_km"])
	reroute()
	var lying := _lying(from, at_x)
	var changed := at_x
	for n in mini(lying.size(), lying_was.size()) + 1:
		if n >= lying.size() or n >= lying_was.size() or lying[n] != lying_was[n]:
			var here: float = minf(lying[n][0] if n < lying.size() else INF, lying_was[n][0] if n < lying_was.size() else INF)
			changed = minf(changed, here - 1.0) if here < INF else changed
			break
	for n in count:
		var x := from + n * CHANGE_LOOK_STEP
		if x >= changed:
			break
		if absf(height(x) - was[n]) > 0.001 or stack(x, 0.0)[0][0] != was_of[n]:
			return x - CHANGE_LOOK_STEP
	return changed


# The rocks and logs between two x, each as [where it begins, its middle, how far it is let up or down,
# its outline], in order: enough to tell whether the same ones lie there.
func _lying(from: float, to: float) -> Array:
	var found := []
	for piece in _rubble.between(from, to):
		found.append([piece["x"] - piece["half"], piece["x"], piece["rise"], piece["radii"]])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found


func _lay_out() -> void:
	var survey := _survey
	var map := _map
	var rules := _rules
	_length_km = route.length_km()
	map.use_rivers(rules.game_m_per_real_km)   # the map's rivers at the width they have at this scale,
	rules.wet(map)                             # in drought or in flood,
	survey.refresh()                           # and the route's stretches of water as those rivers make them
	_wetness = map.water()
	_flooding = _wetness > 0.0 and map.floods()
	_ford_depth = rules.ford_depth_m * (1.0 + (1.0 - FORD_LOW) * minf(_wetness, 0.0))
	end_x = _length_km * rules.game_m_per_real_km
	var seed := hash([snappedf(route.lons[0], 0.0001), snappedf(route.lats[0], 0.0001)])
	place_seed = seed
	var by_value := rules.for_map(map)
	var found_along := survey.stretches(rules.shortest_stretch_m / rules.game_m_per_real_km)
	_carry_on(found_along, by_value, rules.shortest_stretch_m / rules.game_m_per_real_km)
	_carry_back(found_along[0]["surface"], by_value)
	for found in found_along:
		var rule := by_value[found["surface"]]
		if rule.has("darker"):   # one surface on the map, two kinds of ground by how dark the map is there
			var edges := _darker_runs(found["from_km"], found["to_km"], rule["darker"])
			for n in range(0, edges.size() - 1, 2):
				_stretches.append({ "from": edges[n] * rules.game_m_per_real_km, "to": edges[n + 2] * rules.game_m_per_real_km,
						"rule": rule["darker"]["rule"] if edges[n + 1] > 0.0 else rule })
			continue
		_stretches.append({
			"from": found["from_km"] * rules.game_m_per_real_km, "to": found["to_km"] * rules.game_m_per_real_km,
			"rule": rule,
		})
	# the first surface carries on before the start, and the last past where the line stops
	_stretches[0]["from"] = -INF
	_stretches[_stretches.size() - 1]["to"] = INF
	for stretch in _stretches:
		# a stretch's shapes fade out over the blend distance at each end: its dunes keep clear of that
		var detail := TerrainDetail.new(stretch["rule"]["detail"], seed, stretch["from"] + rules.blend_m, stretch["to"] - rules.blend_m, water_runs)
		stretch["detail"] = detail
		stretch["bed"] = rules.soil_order.find(rules.soils.index_of(detail.bed_soil())) if detail.bed_soil() != "" else -1
	_deck = rules.soils.index_of("deck")
	_obstacles = Obstacles.Run.new(Obstacles.shared(), seed, map.pack, obstacle_fits, func(place: Dictionary) -> float: return x_of(place))
	_recipes.clear()
	_rubble = Rubble.Run.new(seed, _rubble_recipe, obstacle_fits, func(x: float) -> float: return _smooth(x) + _bare_shape(x, true),
			func(from: float, to: float) -> bool: return _obstacles.between(from, to).is_empty())
	# The rivers a barge crosses are known from the start; the water standing in a ford is worked out as the
	# drive comes near it (lay_water_near): on a long route that is most of the time it took to set off.
	for stretch in _stretches:
		if stretch["rule"]["ford"] and not _bridge(stretch):
			_unfilled.append(stretch)
	_flood_profiles.clear()   # (looked at before every river was known)


## Work out the water of the fords within `behind` before x and `ahead` after it that are not worked out yet
## (at most `most` of them). Call it from the main thread: whatever reads the water there reads `water`.
## Gives how many were worked out.
func lay_water_near(x: float, ahead: float = WATER_AHEAD, behind: float = WATER_BEHIND, most: int = 1 << 30) -> int:
	var done := 0
	var n := 0
	while n < _unfilled.size() and done < most:
		var stretch := _unfilled[n]
		if stretch["from"] > x + ahead:
			break
		if stretch["to"] < x - behind:
			n += 1
			continue
		_unfilled.remove_at(n)
		_fill(stretch)
		done += 1
	return done


## Whether every ford's water has been worked out.
func water_laid() -> bool:
	return _unfilled.is_empty()


func height(x: float) -> float:
	var high := _smooth(x) + shape(x)
	if _flooding:
		var stretch := _stretches[_stretch_at(x)]
		if not (stretch.has("river") and stretch["river"].holds(x)):
			return maxf(high, _flood_bed(x))
	return high


## As height(), without the rocks and logs lying loose on the ground: water runs round them.
func water_floor(x: float) -> float:
	var high := _smooth(x) + _bare_shape(x, true)
	if _flooding:
		var stretch := _stretches[_stretch_at(x)]
		if not (stretch.has("river") and stretch["river"].holds(x)):
			return maxf(high, _flood_bed(x))
	return high


func frozen(pool: Dictionary) -> bool:
	if _seasons == null or _ice < 0:
		return false   # (and the pool is left as it is: none freezes)
	if not pool.has("frozen"):
		pool["frozen"] = _freezes(0.5 * (pool["from"] + pool["to"]))
	return pool["frozen"]


func ice_soil() -> int:
	return _ice


# Whether still water at x lies frozen over on the date the drive set off.
func _freezes(x: float) -> bool:
	if _seasons == null or _ice < 0:
		return false
	var place := _place(line_km(x))
	return _seasons.frozen_at(place[0], place[1]) >= FREEZES


## The small shapes at x: how far the ground stands above or below the map's smooth height there.
## Without its bumps, only the humps, ledges and dips are left.
func shape(x: float, with_bumps: bool = true) -> float:
	var y := _bare_shape(x, with_bumps)
	if with_bumps and _rubble != null and not _stretches[_stretch_at(x)].has("river"):
		var top := _rubble.top(x)   # a rock or a log lying there stands over the ground
		if top > -INF:
			y = maxf(y, top - _smooth(x))
	return y


# The small shapes at x, without the rocks and logs lying on them.
func _bare_shape(x: float, with_bumps: bool) -> float:
	var stretch := _stretches[_stretch_at(x)]
	if stretch.has("river"):
		# a river's banks, landings and bed are its own; the land beside is shown its banks and its water,
		# as far from the map's own height there as its shapes have room for
		var river: RiverCrossing = stretch["river"]
		if with_bumps:
			return river.height(x) - _smooth(x)
		return clampf(river.surface(x) - _smooth(x), -RouteRules.RIVER_ROOM, RouteRules.RIVER_ROOM)
	var edge := minf(x - stretch["from"], stretch["to"] - x)
	var y: float = _rules.soils.shaped(stretch["rule"]["top_soil"], stretch["detail"], x, with_bumps, place_seed) * smoothstep(0.0, _rules.blend_m, edge)
	if stretch["rule"]["ford"]:
		y -= _ford_depth * smoothstep(0.0, _rules.ford_bank_m, edge)
	return y + _obstacles.height(x, with_bumps)


## The player's obstacles lie whole on one dry surface, clear of where it runs into its neighbours.
func pack() -> String:
	return _map.pack


func obstacle_fits(from: float, to: float) -> String:
	if from < near_x() or to > far_x():
		return ""
	var stretch := _stretches[_stretch_at(from)]
	if stretch["rule"]["ford"] or from < stretch["from"] + _rules.blend_m or to > stretch["to"] - _rules.blend_m:
		return ""
	return stretch["rule"]["id"]


func obstacles_between(from: float, to: float) -> Array[Dictionary]:
	return _obstacles.between(from, to)


func rubble_between(from: float, to: float) -> Array[Dictionary]:
	return _rubble.between(from, to)


# What rocks and logs lie about x: the recipe of the plant stand there (Rubble.recipe_of), or of its surface.
func _rubble_recipe(x: float) -> Array:
	var flora := Flora.shared(_map)
	if flora != null:
		var room := PackedFloat32Array()   # (its own: this is worked out on whichever thread reads the ground)
		room.resize(Flora.LOOK_ROOM)
		var at := _place(line_km(x))
		var stand := flora.look(at[0], at[1], room)
		if stand >= 0:
			if not _recipes.has(stand):
				var things := {}
				var layer := stand * Flora.LAYERS.size() + Flora.LAYERS.find("thing")
				var before := 0.0
				for n in flora.kinds[layer].size():
					things[flora.art.kinds[flora.kinds[layer][n]]] = flora.upto[layer][n] - before
					before = flora.upto[layer][n]
				var trees := stand * Flora.LAYERS.size() + Flora.LAYERS.find("tree")
				_recipes[stand] = Rubble.recipe_of(things, flora.per_m2[layer] * Flora.HA, flora.per_m2[trees] * Flora.HA,
						Flora.FLOORS[flora.floor_kind[stand]])
			if not _recipes[stand].is_empty():
				return _recipes[stand]
	return Rubble.recipe_of_surface(_stretches[_stretch_at(x)]["rule"]["id"])


## Where water would run across the driven ground between two x, as [x, size (0 to 1), x, size ...]: the
## bottoms of the dips in the map's own ground (the deeper the dip, the bigger) and the creek lines the map
## has worked out from its heights (the more land drains through, the bigger). Washouts lie there.
func water_runs(from: float, to: float) -> PackedFloat64Array:
	var first := ceili(from / DRAIN_STEP_M)
	var count := ceili(to / DRAIN_STEP_M) - first
	var country := _map.country()
	# the ground and its creek lines, read two reaches further each way than the places asked about
	var high := PackedFloat64Array()
	var creek := PackedFloat64Array()
	for n in count + 4 * DRAIN_REACH:
		var x := (first - 2 * DRAIN_REACH + n) * DRAIN_STEP_M
		var place := _place(line_km(x))
		high.append(_smooth(x))
		creek.append(country.creek_at(place[0], place[1]) if country != null else 0.0)
	# a low point: the lowest ground for a reach either way, with ground that much higher on both sides
	var lows := PackedFloat64Array()
	lows.resize(high.size())
	for n in range(DRAIN_REACH, high.size() - DRAIN_REACH):
		var before := -INF
		var after := -INF
		var lowest := true
		for k in range(1, DRAIN_REACH + 1):
			before = maxf(before, high[n - k])
			after = maxf(after, high[n + k])
			lowest = lowest and high[n - k] > high[n] and high[n + k] >= high[n]
		if lowest and minf(before, after) - high[n] >= DRAIN_RISE_M:
			lows[n] = clampf((minf(before, after) - high[n]) / DRAIN_FULL_RISE_M, 0.05, 1.0)
	var found := PackedFloat64Array()
	for n in range(2 * DRAIN_REACH, 2 * DRAIN_REACH + count):
		# a creek line crosses where it is at its biggest along the route
		var crossing := creek[n] >= CREEK_LEAST and creek[n] > creek[n - 1] and creek[n] >= creek[n + 1]
		var low_near := false
		var creek_near := 0.0
		for k in range(-DRAIN_REACH, DRAIN_REACH + 1):
			low_near = low_near or lows[n + k] > 0.0
			if creek[n + k] >= CREEK_LEAST and creek[n + k] > creek[n + k - 1] and creek[n + k] >= creek[n + k + 1]:
				creek_near = maxf(creek_near, 0.3 + 0.7 * creek[n + k])
		if lows[n] > 0.0:   # the creek that crosses near a low point runs in it
			var bend := high[n - 1] - 2.0 * high[n] + high[n + 1]
			found.append((first + n - 2 * DRAIN_REACH + (0.5 * (high[n - 1] - high[n + 1]) / bend if bend > 0.0 else 0.0)) * DRAIN_STEP_M)
			found.append(maxf(lows[n], creek_near))
		elif crossing and not low_near:
			found.append((first + n - 2 * DRAIN_REACH) * DRAIN_STEP_M)
			found.append(0.3 + 0.7 * creek[n])
	return found


## The fords and rivers known from the start, and the creeks: washouts that hold water where enough runs
## to them for the country they lie in (Flora.CREEKS). Creeks are found a stretch of the drive at a time.
func pools_between(from: float, to: float) -> Array[Dictionary]:
	if not _unfilled.is_empty() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		lay_water_near(0.5 * (from + to), 0.5 * (to - from) + SPREAD_REACH, 0.5 * (to - from) + SPREAD_REACH)
	var found: Array[Dictionary] = []
	# the first of `water` that could reach: they lie in order and none overlaps another
	var low := 0
	var high := water.size()
	while low < high:
		var mid := (low + high) / 2
		if water[mid]["to"] < from:
			low = mid + 1
		else:
			high = mid
	while low < water.size() and water[low]["from"] <= to:
		found.append(water[low])
		low += 1
	for cell in range(floori(maxf(from, 0.0) / CREEK_CELL), floori(minf(to, far_x()) / CREEK_CELL) + 1):
		if not _creeks.has(cell):
			_creeks[cell] = _find_creeks(cell * CREEK_CELL, (cell + 1) * CREEK_CELL)
		for pool: Dictionary in _creeks[cell]:
			if pool["to"] >= from and pool["from"] <= to:
				found.append(pool)
	if _flooding:
		for cell in range(floori(maxf(from, near_x()) / CREEK_CELL), floori(minf(to, far_x()) / CREEK_CELL) + 1):
			if not _floods.has(cell):
				_floods[cell] = _find_floods(cell * CREEK_CELL, (cell + 1) * CREEK_CELL)
			for pool: Dictionary in _floods[cell]:
				if pool["to"] >= from and pool["from"] <= to:
					found.append(pool)
	if found.size() > 1:
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["from"] < b["from"])
	return found


func floor_about(x: float) -> String:
	var flora := Flora.shared(_map)
	if flora == null:
		return ""
	_grows.resize(Flora.LOOK_ROOM)
	var at := _place(line_km(x))
	var stand := flora.look(at[0], at[1], _grows)
	return Flora.FLOORS[flora.floor_kind[stand]] if stand >= 0 else ""


# How much water must run to a washout at x for it to hold a creek: by the country it lies in (Flora.CREEKS).
func _creek_runs_needed(x: float) -> float:
	var flora := Flora.shared(_map)
	if flora == null:
		return Flora.CREEKS["some"]
	_grows.resize(Flora.LOOK_ROOM)
	var at := _place(line_km(x))
	var stand := flora.look(at[0], at[1], _grows)
	return flora.creek_runs[stand] if stand >= 0 else float(Flora.CREEKS["some"])


func retuned() -> void:
	super()
	_creeks.clear()   # a washout retuned shallower or deeper holds a different pool
	_floods.clear()
	_flood_cells.clear()
	_flood_profiles.clear()
	_rubble.clear()   # (each rock and log sits on the ground as it was laid)


# How high the silt a flood has left stands at x: FLOOD_DEEPEST under its water, and past the flood's edge
# falling away as a bank (FLOOD_BANK), so the bed meets the land beside it with no step.
func _flood_bed(x: float) -> float:
	var level := _flood_level(x)
	if level > -INF:
		return level - FLOOD_DEEPEST   # (under the flood the bed is its own: the bank lies outside it)
	var bed := -INF
	var at := roundi(x / FLOOD_BANK_CELL)
	for off: float in FLOOD_BANK_LOOKS:
		var cells := roundi(off / FLOOD_BANK_CELL)
		bed = maxf(bed, maxf(_flood_kept(at - cells), _flood_kept(at + cells)) - FLOOD_DEEPEST - FLOOD_BANK * off)
	return bed


# The flood's level at a FLOOD_BANK_CELL place, kept once looked up (height() is asked a great deal, from
# more than one thread).
func _flood_kept(cell: int) -> float:
	_flood_lock.lock()
	var kept: Variant = _flood_cells.get(cell)
	_flood_lock.unlock()
	if kept != null:
		return kept
	var level := _flood_level(cell * FLOOD_BANK_CELL)
	_flood_lock.lock()
	if _flood_cells.size() > 40000:
		_flood_cells.clear()
	_flood_cells[cell] = level
	_flood_lock.unlock()
	return level


# The height flood water stands at over x, as the ground has heights; -INF where there is none.
func _flood_level(x: float) -> float:
	var cell := floori(x / CREEK_CELL)
	_flood_lock.lock()
	var profile: Variant = _flood_profiles.get(cell)
	_flood_lock.unlock()
	if profile == null:
		profile = _flood_profile(cell)
		_flood_lock.lock()
		if _flood_profiles.size() > 64:
			_flood_profiles.clear()
		_flood_profiles[cell] = profile
		_flood_lock.unlock()
	var levels: PackedFloat32Array = profile
	var k := clampi(roundi((x - (cell * CREEK_CELL - FLOOD_PROFILE_PAST)) / FLOOD_STEP_M), 0, levels.size() - 1)
	return levels[k] if levels[k] > -1.0e30 else -INF


# The map's flood level at x, as it has it.
func _flood_raw(x: float) -> float:
	var place := _place(line_km(x))
	return _map.flood_level_at(place[0], place[1]) * _rules.height_scale


# The flood as it stands along one CREEK_CELL of the drive (and FLOOD_PROFILE_PAST either side), by
# FLOOD_STEP_M: water stands no higher than the land that holds it. Each stretch the map floods unbroken is
# let down to the land just past its two ends, where it has no flood of its own; a stretch the map floods
# only where the land stands above the water is no flood at all. So a flood the map has over a narrow
# patch, higher than the land about it, does not stand there as a box of raised silt with water on top
# (Jim's F2, 2026-12-11: "this raised land and water on top, all wrong").
func _flood_profile(cell: int) -> PackedFloat32Array:
	var from := cell * CREEK_CELL - FLOOD_PROFILE_PAST
	var count := ceili((CREEK_CELL + 2.0 * FLOOD_PROFILE_PAST) / FLOOD_STEP_M) + 1
	var levels := PackedFloat32Array()
	var land := PackedFloat32Array()
	levels.resize(count)
	land.resize(count)
	for k in count:
		var x := from + k * FLOOD_STEP_M
		var raw := _flood_raw(x)
		levels[k] = raw if raw > -INF else -1.0e31
		land[k] = _smooth(x) + _bare_shape(x, false)
	var k := 0
	while k < count:
		if levels[k] < -1.0e30:
			k += 1
			continue
		var start := k
		while k < count and levels[k] > -1.0e30:
			k += 1
		var cap := INF   # the land at its ends that holds it (none known past what is looked at)
		if start > 0:
			cap = minf(cap, land[start - 1])
		if k < count:
			cap = minf(cap, land[k])
		for i in range(start, k):
			levels[i] = minf(levels[i], cap)
	return levels


# The flood water standing over the ground between two x. It falls as the land does, so it is laid as
# level pools one after another, each standing where the flood does at its middle. A river's own water,
# between its landings, is the river's.
func _find_floods(from: float, to: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var steps := ceili((to - from) / FLOOD_STEP_M)
	var began := NAN        # where the pool being followed began,
	var began_level := 0.0  # how high the flood stood there,
	var deepest := 0.0      # and the most water found over its ground yet
	var before := 0.0       # the water over the place looked at last (under 0: the ground stood that far out of it)
	var level_before := 0.0
	for n in steps + 1:
		var x := minf(from + n * FLOOD_STEP_M, to)
		var stretch := _stretches[_stretch_at(x)]
		var level := -INF if stretch.has("river") and stretch["river"].holds(x) else _flood_level(x)
		var deep := level - maxf(_smooth(x) + shape(x), level - FLOOD_DEEPEST) if level > -INF else -1.0
		var ends := x
		if deep <= 0.0 and before > 0.0:   # the water's edge lies between this place and the last
			ends = x - FLOOD_STEP_M * deep / (deep - before) if deep > -1.0 else x - FLOOD_STEP_M
		if not is_nan(began) and (deep <= 0.0 or absf(level - began_level) > FLOOD_LEVEL_APART or n == steps):
			if deepest >= FLOOD_LEAST:
				found.append({ "from": began, "to": ends, "level": 0.5 * (began_level + (level if deep > 0.0 else level_before)), "flood": true })
			began = NAN
		if deep > 0.0 and is_nan(began) and n < steps:
			began = x if before > 0.0 or n == 0 else x - FLOOD_STEP_M * deep / (deep - maxf(before, -1.0))
			began_level = level
			deepest = 0.0
		deepest = maxf(deepest, deep)
		before = deep
		level_before = level
	return found


# The creeks whose washouts have their lowest point between two x.
func _find_creeks(from: float, to: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var at := _stretch_at(clampf(from, 0.0, far_x()))
	while at < _stretches.size() and _stretches[at]["from"] < to:
		var stretch := _stretches[at]
		at += 1
		if stretch.has("river") or stretch["rule"]["ford"]:
			continue
		var detail: TerrainDetail = stretch["detail"]
		for washout in detail.washouts(maxf(from, stretch["from"]), minf(to, stretch["to"])):
			if washout["swale"] or washout["runs"] <= 0.0:
				continue   # water spreads thin over a swale, and none runs to a stray washout
			if washout["runs"] < _creek_runs_needed(washout["at"]) * pow(CREEKS_IN_FLOOD, -_wetness):
				continue
			var lowest: float = water_floor(washout["at"])
			var level := minf(minf(water_floor(washout["lip"]), water_floor(washout["lip_to"])) - CREEK_BELOW_LIP, lowest + CREEK_DEEPEST * (1.0 + (1.0 - CREEK_LOW) * minf(_wetness, 0.0)))
			if level - lowest < LEAST_WATER:
				continue
			if _flooding and _flood_level(washout["at"]) > level:
				continue   # the flood stands over it: its water is the flood's
			# from bank to bank: out from its lowest point each way to where the ground stands clear of the water,
			# wherever that is (an obstacle of the player's may have cut the washout's own bank away); water that
			# nothing holds on one side stands only as high as what does hold it (GroundSource.fit_pool)
			var pool := {}
			var after: float = found[-1]["to"] + SPREAD_STEP if not found.is_empty() else -INF
			for again in 3:
				pool = { "from": washout["at"], "to": washout["at"], "level": level, "creek": true }
				fit_pool(pool, water_floor, after)
				if is_equal_approx(pool["level"], level):
					break
				level = pool["level"]   # it ran out to a lower bank: fitted again at the height it is left standing
			if pool["level"] - lowest < LEAST_WATER or pool["to"] - pool["from"] < 2.0 * SPREAD_STEP:
				continue
			found.append(pool)
	_find_troughs(from, to, found)
	return found


# Water stands in a hollow of the player's (GroundSource._find_troughs) wherever the drive has no water of
# its own: not in a river's or a ford's stretch, nor under a flood.
func _holds_trough(x: float, level: float) -> bool:
	var stretch := _stretches[_stretch_at(x)]
	if stretch.has("river") or stretch["rule"]["ford"]:
		return false
	return not (_flooding and _flood_level(x) > level)


# How thick each of the ground's soils lies at x, in the rules' order (all but the last, which goes down for
# ever), as the surface there and the one it runs into have them.
func _layers(x: float) -> PackedFloat32Array:
	var at := _stretch_at(x)
	var stretch := _stretches[at]
	var thickness: PackedFloat32Array = stretch["rule"]["thickness"]
	var before: PackedFloat32Array = _stretches[at - 1]["rule"]["thickness"] if at > 0 else thickness
	var after: PackedFloat32Array = _stretches[at + 1]["rule"]["thickness"] if at < _stretches.size() - 1 else thickness
	var long: float = stretch["to"] - stretch["from"]
	var dry_before := 0.0
	var dry_after := 0.0
	if stretch.has("river"):
		# a river's bank above the water is the land's own ground, not the bed the water left: only its foot is bed
		var river: RiverCrossing = stretch["river"]
		var dry := clampf((river.bank(x) - river.level - BED_ABOVE_WATER) / BED_GIVES_WAY, 0.0, 1.0)
		if x < river.near:
			dry_before = dry
		elif x > river.far:
			dry_after = dry
	var thick := PackedFloat32Array()
	thick.resize(thickness.size() - 1)
	for i in thick.size():
		var own := thickness[i]
		thick[i] = (own + (before[i] - own) * maxf(_runs_in(own, before[i], x - stretch["from"], long), dry_before)
				+ (after[i] - own) * maxf(_runs_in(own, after[i], stretch["to"] - x, long), dry_after))
	return thick


# How much of a neighbouring surface's thickness of a soil the ground has, `from_it` metres from where the two
# meet: half at the meeting, none far enough in. A soil that lies much thicker on one side than the other runs
# out over a long way, as a sheet of sand laps onto rock (LAYER_SLOPE), not down a wall; no further than the
# stretch is long, so that it has its own thickness again by its other end.
func _runs_in(own: float, other: float, from_it: float, long: float) -> float:
	var over := minf(maxf(0.5 * _rules.blend_m, 0.5 * absf(other - own) / LAYER_SLOPE), long)
	return 0.5 * (1.0 - smoothstep(0.0, over, from_it))


func stack(x: float, _top: float) -> Array:
	var thick := _layers(x)
	var stretch := _stretches[_stretch_at(x)]
	# Where one kind of ground meets another, the layers under them do not end at a cut or change along a
	# ruled line: each thins and thickens gradually over LAYERS_RUN_M to either side (Jim, 2026-12-08:
	# "blend ground transitions visuals under ground, looks too sharp, make it smooth and gradual").
	var near_a_meeting := minf(x - stretch["from"], stretch["to"] - x) < LAYERS_RUN_M + 0.5 * _rules.blend_m
	if stretch.has("river"):
		var river: RiverCrossing = stretch["river"]
		near_a_meeting = near_a_meeting or x < river.near + LAYERS_RUN_M or x > river.far - LAYERS_RUN_M
	if near_a_meeting:
		var here := thick
		thick = PackedFloat32Array()
		thick.resize(here.size())
		for tap: int in [-2, -1, 0, 1, 2]:
			var there := here if tap == 0 else _layers(clampf(x + tap * 0.5 * LAYERS_RUN_M, _stretches[0]["from"], _stretches[-1]["to"] - 0.01))
			for i in thick.size():
				thick[i] += there[i] * (3 - absi(tap)) / 9.0
		for i in thick.size():
			if here[i] < 0.005 and thick[i] < LAYER_SKIN:
				thick[i] = 0.0   # a soil run out onto ground that has none of it is there, or it is not: no skin of it lies on top
		stretch = _stretches[_stretch_at(x)]
	var soils := []
	var last := thick.size()
	for i in last:
		var thick_here := thick[i]
		if i == stretch["bed"]:   # what a washout's water left on its bed lies over the ground's own soils
			thick_here += (stretch["detail"].bed(x) * smoothstep(0.0, _rules.blend_m, minf(x - stretch["from"], stretch["to"] - x))
					* minf(_rules.soils.value(stretch["rule"]["top_soil"], SoilTable.HUMPS), 1.0))
		if thick_here >= 0.005:
			soils.append([_rules.soil_order[i], thick_here])
	soils.append([_rules.soil_order[last], 0.0])
	var made_of := _obstacles.soil_over(x)   # an obstacle of the player's may be of a soil of its own, laid over the ground's
	if not made_of.is_empty() and made_of[1] >= 0.005 and _rules.soils.ids.has(made_of[0]):
		var own_top: int = soils[0][0]
		var icy := own_top == _snow or own_top == _ice or own_top == _loose_snow
		var room: float = made_of[2]   # what of it is let into the ground takes the place of the soils on top
		while room > 0.0 and soils.size() > 1:
			var taken := minf(room, soils[0][1])
			soils[0][1] -= taken
			room -= taken
			if soils[0][1] >= 0.005:
				break
			soils.remove_at(0)
		var obstacle_soil := _rules.soils.ids.find(made_of[0])
		if icy and obstacle_soil == _rock and _ice >= 0:
			# On ground that is snow and ice (the polar packs, a glacier) a rock ledge or boulder field is the local
			# ground's: ice, frozen through, with the snow lying on it (Jim's Ross Sea report, 2026-12-11)
			soils.push_front([_ice, made_of[1]])
			if own_top != _ice:
				soils.push_front([own_top, OBSTACLE_SNOW_CAP])
		else:
			soils.push_front([obstacle_soil, made_of[1]])
	var lies := _rubble.at(x) if not stretch.has("river") else []   # a rock or a log lying there, of its own stuff
	if not lies.is_empty() and _rules.soils.ids.has(lies[0]):
		var ground := _smooth(x) + _bare_shape(x, true)
		if lies[1] > ground + 0.005:
			var bottom: float = lies[2]
			if bottom > ground and soils.size() > 1:
				soils[0][1] += bottom - ground   # the ground's own soil under its overhang
			var room := ground - bottom          # what of it is under the ground takes the place of the soils there
			while room > 0.0 and soils.size() > 1:
				var taken := minf(room, soils[0][1])
				soils[0][1] -= taken
				room -= taken
				if soils[0][1] >= 0.005:
					break
				soils.remove_at(0)
			soils.push_front([_rules.soils.ids.find(lies[0]), lies[1] - bottom])
	if _seasons != null and not stretch["rule"]["ford"] and not stretch.has("river"):
		_dress(soils, season_at(x), snow_depth_at(x))   # (after the obstacles: snow lies on them too)
	if stretch.has("river") and stretch["river"].deck_over(x) >= 0.005:
		soils.push_front([_deck, stretch["river"].deck_over(x)])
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


# The season on the ground's soils (top first): in the wet season the top of clay and loam is mud, and where
# snow lies deeper than a dusting a cover of it is over the ground (not over ground that is snow or ice already):
# `depth` is Seasons.snow_depth. A dusting is only seen; moderate snow is a layer of fresh snow; heavy, old snow
# has settled and packed under the fresh snow on top. Fresh snow grips better than packed (Jim, 2026-12-11) but
# drags, the deeper the more; where a wheel has pressed it, it is packed (the physics: soils.json packs_into).
func _dress(soils: Array, on_ground: Vector2, depth: float = 0.0) -> void:
	var mud := MUD_DEEPEST * on_ground.y
	if mud >= 0.005 and _mud >= 0 and _muddies.has(soils[0][0]) and soils.size() > 1:
		var gone := minf(mud, soils[0][1])
		soils[0][1] -= gone
		if soils[0][1] < 0.005:
			soils.remove_at(0)
		soils.push_front([_mud, gone])
	if Seasons.snow_level(depth) < 2 or _snow < 0 or _loose_snow < 0 or soils[0][0] == _snow or soils[0][0] == _ice or soils[0][0] == _loose_snow:
		return
	var snow := SNOW_DEEPEST * pow(depth, 1.5)
	var packed := snow * SNOW_PACKED_MOST * smoothstep(Seasons.SNOW_HEAVY, 1.0, depth)
	if packed >= 0.005:
		soils.push_front([_snow, packed])
	soils.push_front([_loose_snow, snow - packed])


## What the season makes of the ground at x (Seasons.ground): Vector2(how much of it lies under snow, how far
## its top has gone to mud). Looked up on the map every SEASON_STEP_KM along the route and run evenly between.
func season_at(x: float) -> Vector2:
	if _seasons == null:
		return Vector2.ZERO
	var along := line_km(x) / SEASON_STEP_KM
	var step := floori(along)
	var here := _season_step(step).lerp(_season_step(step + 1), along - step)
	# and rain wets it: the ground laid from now on (ahead of the rig) has its top gone to mud as wet as the
	# weather has made it; ground already laid, ruts and all, stays as it was
	return Vector2(here.x, maxf(here.y, RAIN_MUD * rain_wet * (1.0 - here.x)))


## How deep snow lies at x (Seasons.snow_depth, 0 to 1): a dusting, moderate or heavy (Seasons.snow_level).
func snow_depth_at(x: float) -> float:
	if _seasons == null:
		return 0.0
	var along := line_km(x) / SEASON_STEP_KM
	var step := floori(along)
	return lerpf(_season_step(step).z, _season_step(step + 1).z, along - step)


func _season_step(step: int) -> Vector3:
	_season_lock.lock()
	var known: Variant = _season.get(step)
	_season_lock.unlock()
	if known != null:
		return known
	var place := _place(step * SEASON_STEP_KM)
	var metres := _map.height_at(place[0], place[1])
	var on_ground := _seasons.ground(place[0], place[1], metres)
	var found := Vector3(on_ground.x, on_ground.y, _seasons.snow_depth(place[0], place[1], metres))
	_season_lock.lock()
	_season[step] = found
	_season_lock.unlock()
	return found


func place_name(x: float) -> String:
	var stretch := _stretches[_stretch_at(x)]
	return stretch.get("name", stretch["rule"]["name"])   # (water driven through has a name of its own)


func land_colour(x: float) -> Color:
	if _stretches[_stretch_at(x)]["rule"]["ford"]:
		return Color(0.0, 0.0, 0.0, 0.0)   # a bed under water is its own stones and sand
	var place := _place(line_km(x))
	var wet := _map.wet_at(place[0], place[1], true)   # (ground a flood stands over is still the land's)
	if wet >= MapData.SHORE:
		return Color(0.0, 0.0, 0.0, 0.0)
	var colour := _map.bank_colour(place[0], place[1]) if wet > 0.0 else _map.land_colour(place[0], place[1])
	# the map's picture is water's blue round a river or a swamp further out than the water map says: no
	# ground is that colour, so there the ground is its own (Jim's 8:23 PM report: "this mud is the color of
	# the water", at a barge landing)
	if looks_like_water(colour):
		return Color(0.0, 0.0, 0.0, 0.0)
	return Seasons.dressed(as_ground(colour), season_at(x)) if _seasons != null else as_ground(colour)


## The map's colour taken as the colour of the ground: where the picture is green, it shows the leaves of
## the trees and grass over the ground, not the ground (a rainforest's canopy tinted the earth by the
## Congo grey-teal, the colour of its water: Jim's 9:24 AM report). No more green, nor blue, than red.
static func as_ground(colour: Color) -> Color:
	return Color(colour.r, minf(colour.g, colour.r), minf(colour.b, colour.r), colour.a)


## True for a map colour that is water's, not land's: bluer than it is red, and no less blue than green.
static func looks_like_water(colour: Color) -> bool:
	return colour.b > colour.r + 0.04 and colour.b >= colour.g - 0.02


func progress(x: float) -> String:
	var km := line_km(x)
	var place := _place(km)
	var high := roundi(_map.height_at(place[0], place[1]))
	if km <= _length_km:
		return "%d of %d km    %d m above the sea    %s" % [roundi(km), roundi(_length_km), high, place_name(x)]
	if km >= _far_km:
		return "%d km past the end of the route    %s: the land stops here" % [roundi(km - _length_km), _far_name]
	return "%d km past the end of the route    %d m above the sea    %s" % [roundi(km - _length_km), high, place_name(x)]


## The date has been changed on the drive: the season on the ground is the new date's (Driving.change_season
## lays the ground again from it).
func set_seasons(seasons: Seasons) -> void:
	_season_lock.lock()
	_seasons = seasons
	_season.clear()
	_season_lock.unlock()
	if _beside != null:
		_beside.set_seasons(seasons)


func beside() -> LandBeside:
	if _beside == null:
		_beside = LandBeside.new(self, _map, _rules)
	return _beside


func on_map(x: float) -> PackedFloat64Array:
	return beside().place(x, 0.0)


func place_of(x: float) -> Dictionary:
	var place := _place(line_km(x))
	return { "lon": place[0], "lat": place[1] }


## Where along the drive a place on the map is; NAN if the drive does not go there. The nearest point of each
## leg of the route is found (Route.nearest_on_leg).
func x_of(place: Dictionary) -> float:
	if not place.has("lon"):
		return NAN
	var lon: float = place["lon"]
	var lat: float = place["lat"]
	var nearest := INF
	var nearest_km := 0.0
	for leg in route.legs():
		var found := route.nearest_on_leg(leg, lon, lat)
		if found[1] < nearest:
			nearest = found[1]
			nearest_km = route.km_at_waypoint(leg) + found[0]
	# and the way that carries on from the end: its legs are straight, so the nearest point of each is found in one step
	var onward_km := NAN
	for leg in _legs_from.size():
		var to_km := _legs_from[leg + 1] if leg + 1 < _legs_from.size() else _far_km
		var narrowing := cos(deg_to_rad(_legs[4 * leg + 1]))
		var east := _legs[4 * leg + 2] * narrowing
		var north := _legs[4 * leg + 3]
		var along := ((lon - _legs[4 * leg]) * narrowing * east + (lat - _legs[4 * leg + 1]) * north) / (east * east + north * north)
		if along <= 0.0 and leg == 0:
			continue
		along = clampf(along, 0.0, to_km - _legs_from[leg])
		var away := MapData.distance_km(lon, lat, _legs[4 * leg] + along * _legs[4 * leg + 2], _legs[4 * leg + 1] + along * _legs[4 * leg + 3])
		if away < nearest and away <= ON_ROUTE_KM:
			nearest = away
			onward_km = _legs_from[leg] + along
	if not is_nan(onward_km):
		return onward_km * _rules.game_m_per_real_km
	# and the line back from the start
	if _near_km < 0.0:
		var narrowing := cos(deg_to_rad(_back[1]))
		var east := _back[2] * narrowing
		var north := _back[3]
		var back := clampf(((lon - _back[0]) * narrowing * east + (lat - _back[1]) * north) / (east * east + north * north), 0.0, -_near_km)
		var away := MapData.distance_km(lon, lat, _back[0] + back * _back[2], _back[1] + back * _back[3])
		if away < nearest and away <= ON_ROUTE_KM:
			return -back * _rules.game_m_per_real_km
	return x_at(nearest_km) if nearest <= ON_ROUTE_KM else NAN


## Real kilometres along the route at x, as far as the route was planned.
func km_at(x: float) -> float:
	return clampf(x / _rules.game_m_per_real_km, 0.0, _length_km)


## Real kilometres along the route, the way that carries on from its end and the line that carries straight
## back from its start, as far as those go.
func line_km(x: float) -> float:
	return clampf(x / _rules.game_m_per_real_km, _near_km, _far_km)


## Where `km` along that falls on the map, [longitude, latitude]. Beyond either end of it the place carries
## straight on, so the way it is heading can be told at its ends too.
func line_place(km: float) -> PackedFloat64Array:
	return _place(km)


## Where the way on from the route's end turns, in game metres from the start, in order.
func turns() -> PackedFloat64Array:
	var found := PackedFloat64Array()
	for leg in range(1, _legs_from.size()):
		found.append(_legs_from[leg] * _rules.game_m_per_real_km)
	return found


## How far before the route's start the ground carries on, in game metres from the start (0 or less).
func near_x() -> float:
	return _near_km * _rules.game_m_per_real_km


## How far past the route's end the ground carries on, in game metres from the start.
func far_x() -> float:
	return _far_km * _rules.game_m_per_real_km


func x_at(km: float) -> float:
	return clampf(km, 0.0, _length_km) * _rules.game_m_per_real_km


# The ground without its small shapes: the map's real height along the line, stretched by the height scale,
# and by a river cut to the river (Waters.shaped): the water map says where the water stands, not the land.
func _smooth(x: float) -> float:
	var place := _place(line_km(x))
	var high := _map.height_at(place[0], place[1]) * _rules.height_scale
	var river := _map.river_at(place[0], place[1])
	return Waters.shaped(high, river.y * _rules.height_scale, river.x) if river.x < Waters.REACH else high


# A stretch of a surface that is another surface where the map's land colour is darker (RouteRules: `darker`),
# cut into runs of the two: [from km, 1 if darker else 0, from km, ..., the stretch's end]. The land's colour
# is looked at every DARKER_STEP_KM and a change closed in on; a run shorter than the rule's shortest_m of
# driving is taken into the one before it (the first into the one after).
func _darker_runs(from_km: float, to_km: float, rule: Dictionary) -> PackedFloat64Array:
	var runs := PackedFloat64Array([from_km, 1.0 if _darker(from_km, rule) else 0.0])
	var shortest: float = rule["shortest_m"] / _rules.game_m_per_real_km
	# the places looked at are the same ones wherever the stretch ends, so a route changed further on leaves the runs behind as they were
	var looked := from_km
	for i in range(floori(from_km / DARKER_STEP_KM) + 1, ceili(to_km / DARKER_STEP_KM) + 1):
		var km := minf(i * DARKER_STEP_KM, to_km)
		var was := runs[runs.size() - 1] > 0.0
		var before := looked
		looked = km
		if _darker(km, rule) == was:
			continue
		var after := km
		while after - before > ONWARD_EDGE_KM:
			var middle := 0.5 * (before + after)
			if _darker(middle, rule) == was:
				before = middle
			else:
				after = middle
		if after - runs[runs.size() - 2] < shortest and runs.size() > 2:
			runs.resize(runs.size() - 2)   # too short a run: the one before it carries on
		elif after - runs[runs.size() - 2] < shortest:
			runs[1] = 0.0 if was else 1.0   # too short a first run: it is of the kind that follows
		else:
			runs.append_array([after, 0.0 if was else 1.0])
	if runs.size() > 2 and to_km - runs[runs.size() - 2] < shortest:
		runs.resize(runs.size() - 2)
	runs.append(to_km)
	return runs


func _darker(km: float, rule: Dictionary) -> bool:
	var place := _place(km)
	return RouteRules.darker_here(_map, place[0], place[1], rule)


# Where `km` along the route falls, or past its end along the way that carries on, or before its start
# along the line that carries straight back.
func _place(km: float) -> PackedFloat64Array:
	if km < 0.0:
		return PackedFloat64Array([_back[0] - km * _back[2], _back[1] - km * _back[3]])
	if km <= _length_km:
		return route.place_at(km)
	var leg := clampi(_legs_from.bsearch(km, false) - 1, 0, _legs_from.size() - 1)
	var along := km - _legs_from[leg]
	return PackedFloat64Array([_legs[4 * leg] + along * _legs[4 * leg + 2], _legs[4 * leg + 1] + along * _legs[4 * leg + 3]])


# Past the end of the route the drive carries on across the map, straight on the way the last leg was going.
# Water no wider than ONWARD_CROSSING_M is crossed as a route crosses it. From wider water and from the
# map's edge the way turns, by the least that finds dry land ahead, and carries straight on again: travel
# does not run out of land. The surfaces along the way are added to those found along the route, in the
# same form. Only where no turn finds land (a rock in the sea), or ONWARD_MOST_M on, does the land stop.
func _carry_on(found_along: Array[Dictionary], by_value: Array[Dictionary], shortest_km: float) -> void:
	var last := route.waypoints() - 1
	var inner := route.before_end()   # (a last leg that bends carries on the way it was heading as it ended)
	var end := LandBeside.onward(route.lons[last], route.lats[last], inner[0], inner[1])
	var heading := Vector2(end[2] * cos(deg_to_rad(end[1])), end[3]).normalized()   # east, north
	_leg(_length_km, end[0], end[1], heading)
	_far_km = _length_km
	var crossing_km := ONWARD_CROSSING_M / _rules.game_m_per_real_km
	var surface: int = found_along.back()["surface"]
	var from := _length_km
	var km := _length_km
	_far_name = "The end of the way"
	if by_value[surface]["ford"] and not _dry_within(km, crossing_km, by_value):
		# a route that ends out on the water: there is no way on from there
		_far_name = "The sea" if not by_value[surface]["drivable"] else "Open water"
		return
	while km - _length_km < ONWARD_MOST_M / _rules.game_m_per_real_km:
		var next := km + ONWARD_STEP_KM
		var place := _place(next)
		var here := _map.surface_on(place[0], place[1]) if _map.contains(place[0], place[1]) else -1
		if here == surface:
			km = next
			continue
		if not by_value[surface]["ford"] and (here < 0 or (by_value[here]["ford"] and not _dry_within(next, crossing_km, by_value))):
			# the map's edge, or water too wide to cross: turn from it
			var at := _place(km)
			var turned := _turned(at, heading, crossing_km, by_value)
			if turned == Vector2.ZERO:
				_far_name = "The edge of the map" if here < 0 else ("The sea" if not by_value[here]["drivable"] else "Open water")
				break
			heading = turned
			_leg(km, at[0], at[1], heading)
			continue
		if here < 0:
			_far_name = "The edge of the map"   # (water that runs off the map)
			break
		# the change lies in the last step: close in on it
		var before := km
		var after := next
		while after - before > ONWARD_EDGE_KM:
			var middle := 0.5 * (before + after)
			var between := _place(middle)
			if _map.surface_on(between[0], between[1]) == surface:
				before = middle
			else:
				after = middle
		_add_onward(found_along, from, after, surface, shortest_km)
		from = after
		surface = here
		km = next
	_far_km = km
	if not by_value[surface]["ford"]:
		_add_onward(found_along, from, km, surface, shortest_km)


# Before the start the drive carries straight back over the real land, the way the first leg came, as far
# as the first water, the map's edge or BACK_MOST_KM. The first stretch's ground carries back with it.
func _carry_back(surface: int, by_value: Array[Dictionary]) -> void:
	var inner := route.after_start()
	_back = LandBeside.onward(route.lons[0], route.lats[0], inner[0], inner[1])
	_near_km = 0.0
	if by_value[surface]["ford"]:
		return
	while _near_km > -BACK_MOST_KM:
		var place := _place(_near_km - ONWARD_STEP_KM)
		if not _map.contains(place[0], place[1]) or by_value[_map.surface_on(place[0], place[1])]["ford"]:
			return
		_near_km -= ONWARD_STEP_KM


# A leg of the way on: from `km`, at a place, heading (east, north).
func _leg(km: float, lon: float, lat: float, heading: Vector2) -> void:
	_legs_from.append(km)
	_legs.append_array([lon, lat, heading.x / (LandBeside.KM_PER_DEGREE * cos(deg_to_rad(lat))), heading.y / LandBeside.KM_PER_DEGREE])


# Whether there is dry land on the way's last leg within `reach` km on from `km`.
func _dry_within(km: float, reach: float, by_value: Array[Dictionary]) -> bool:
	for look in range(1, ceili(reach / ONWARD_STEP_KM) + 1):
		var place := _place(km + look * ONWARD_STEP_KM)
		if _map.contains(place[0], place[1]) and not by_value[_map.surface_on(place[0], place[1])]["ford"]:
			return true
	return false


# The heading nearest to `heading` with a way on from a place: dry land all the way for ONWARD_CLEAR_KM, or
# failing that a way that far with no water wider than can be crossed, which may be straight back. None
# if there is no such. Of two as near, the one to the right: the water turned from is then on the left,
# where the eye looks.
func _turned(at: PackedFloat64Array, heading: Vector2, crossing_km: float, by_value: Array[Dictionary]) -> Vector2:
	var narrowing := cos(deg_to_rad(at[1]))
	var steps := floori(180.0 / ONWARD_TURN_DEG)
	for widest: float in [0.0, crossing_km]:
		for turn in range(1, steps + 1):
			for side: float in [-1.0, 1.0]:
				var tried := heading.rotated(deg_to_rad(side * turn * ONWARD_TURN_DEG))
				var wet := 0.0   # how far the water being looked over has gone on
				var look := 1
				while wet <= widest and (look * ONWARD_STEP_KM <= ONWARD_CLEAR_KM or wet > 0.0):
					var lon := at[0] + tried.x * look * ONWARD_STEP_KM / (LandBeside.KM_PER_DEGREE * narrowing)
					var lat := at[1] + tried.y * look * ONWARD_STEP_KM / LandBeside.KM_PER_DEGREE
					if not _map.contains(lon, lat):
						wet = INF
					elif by_value[_map.surface_on(lon, lat)]["ford"]:
						wet += ONWARD_STEP_KM
					else:
						wet = 0.0
					look += 1
				if wet <= widest:
					return tried
				if turn == steps:
					break   # (straight back is one heading, not two)
	return Vector2.ZERO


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


# A stretch of water wide enough, and wholly on the drive, is a river that a barge crosses (RiverCrossing):
# level water over a deep bed, with a landing on each bank. An arm of the sea that the route crosses is
# crossed the same way. False if this one is not: it is a ford then.
func _bridge(stretch: Dictionary) -> bool:
	var from: float = stretch["from"]
	var to: float = stretch["to"]
	if from < RIVER_CLEAR_OF_ENDS or to > far_x() - RIVER_CLEAR_OF_ENDS:
		return false
	if _freezes(0.5 * (from + to)):
		stretch["name"] = "Ice"   # no barge runs: the water is frozen over, and driven across as a ford's would be
		return false
	var middle := _place(line_km(0.5 * (from + to)))
	var flood := _flooding and _map.wet_at(middle[0], middle[1], true) < MapData.SHORE   # no water of the map's: a flood's
	if _shallow(from, to, flood):
		stretch["name"] = "Shallows" if not stretch["rule"]["drivable"] else "Flood water" if flood else "Ford"
		return false
	# the sea stands at the sea's level, however high its shores (a cliff's top is not a tide mark); a flood
	# stands where it stands, over its banks
	var stands := -INF   # the flood, at whichever bank it stands lower (at the one it reaches, if it reaches only one)
	if _flooding and stretch["rule"]["drivable"]:   # (the sea does not rise)
		var at_from := _flood_raw(from)
		var at_to := _flood_raw(to)
		stands = minf(at_from, at_to) if minf(at_from, at_to) > -INF else maxf(at_from, at_to)
	var river := RiverCrossing.fit(from, to, _smooth(from), _smooth(to), INF if stretch["rule"]["drivable"] else 0.0, stands)
	if river == null:
		if flood:
			stretch["name"] = "Flood water"
		return false
	if flood:
		stretch["name"] = "Flood water"
	stretch["river"] = river
	rivers.append(river)
	water.append({ "from": river.near, "to": river.far, "level": river.level })
	return true


# Whether the water from `from` to `to` is shallow enough to drive through, not open water for a barge.
# One of the map's rivers is, unless it is one of its great ones: a stream, however long the drive stays
# in it. Other water (a lake, a lagoon, the sea) is where it is a pond no wider than FORD_WIDEST, along the
# drive or across it, or where the drive only clips the edge of a wider water (a beach the sea laps over,
# the corner of a lake): dry land close by on one side all along, and open water on the other. `flood`:
# the water is a flood's, not the map's.
func _shallow(from: float, to: float, flood: bool = false) -> bool:
	var middle := _place(line_km(0.5 * (from + to)))
	var ranked := _map.river_ranked_at(middle[0], middle[1])
	if ranked > 0.0:
		return ranked < BARGE_RIVERS
	if to - from <= FORD_WIDEST:
		return true
	var reach := minf(SHALLOWS_REACH * (to - from), SHALLOWS_FARTHEST)
	var ashore: Array[PackedFloat64Array] = []   # for each side, how far out dry land is from a quarter, half and three quarters of the way over
	for side: float in [-1.0, 1.0]:
		var found := PackedFloat64Array()
		for part: float in [0.25, 0.5, 0.75]:
			var out := INF
			for look in range(1, SHALLOWS_LOOKS + 1):
				var place := beside().place(lerpf(from, to, part), side * reach * look / SHALLOWS_LOOKS)
				if _map.wet_at(place[0], place[1], not flood) < MapData.SHORE:   # (land a flood stands over is still the shore of water the map has)
					out = reach * look / SHALLOWS_LOOKS
					break
			found.append(out)
		ashore.append(found)
	var left := maxf(ashore[0][0], maxf(ashore[0][1], ashore[0][2])) < INF
	var right := maxf(ashore[1][0], maxf(ashore[1][1], ashore[1][2])) < INF
	if left and right:
		return ashore[0][1] + ashore[1][1] <= FORD_WIDEST
	return left or right


# Water stands level, just under the lowest the smooth ground goes in the stretch; the bed is dug below
# that. Where the ground climbs along the stretch (a river followed uphill), the higher bed is left dry: the
# water lies only from bank to bank about the deepest of the bed, out to where the ground stands clear of it.
# Water never stands higher than the land that holds it: where the land falls away past the stretch (a
# stream crossed on a hillside), nothing holds it that way, and it stands only as high as what does
# (GroundSource.fit_pool, as a creek does).
func _fill(stretch: Dictionary) -> void:
	var from := maxf(stretch["from"], 0.0)
	var to := minf(stretch["to"], far_x())
	var lowest := INF
	var steps := maxi(1, ceili((to - from) / 2.0))
	for i in steps + 1:
		lowest = minf(lowest, _smooth(lerpf(from, to, float(i) / steps)))
	var level := lowest - 0.05
	if _flooding and _flood_level(0.5 * (from + to)) > level:
		return   # the flood stands over it: its water is the flood's (pools_between)
	var deepest := INF
	var deepest_at := NAN
	steps = maxi(1, ceili((to - from) / FORD_SOUNDED))
	for i in steps + 1:
		var x := lerpf(from, to, float(i) / steps)
		var bed := water_floor(x)
		if bed < deepest:
			deepest = bed
			deepest_at = x
	if deepest >= level - LEAST_WATER:
		return
	# it goes in among the water known already, in order, and reaches over neither neighbour
	var place := 0
	while place < water.size() and water[place]["from"] < from:
		place += 1
	var after: float = water[place - 1]["to"] + SPREAD_STEP if place > 0 else -INF
	var before: float = water[place]["from"] - SPREAD_STEP if place < water.size() else INF
	var pool := {}
	for again in 3:
		pool = { "from": deepest_at, "to": deepest_at, "level": level, "ford": true }
		fit_pool(pool, water_floor, after, before, to - from + SPREAD_REACH)
		if is_equal_approx(pool["level"], level):
			break
		level = pool["level"]   # it ran out to a lower bank: fitted again at the height it is left standing
	if pool["level"] - deepest < LEAST_WATER or pool["to"] - pool["from"] < 2.0 * SPREAD_STEP:
		return
	water.insert(place, pool)
