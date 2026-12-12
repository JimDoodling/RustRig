extends SceneTree
## Test: the maps of Australia and North America, routes across them, and the ground they become.
## godot --headless --path rebuild/game -s tests/route_check.gd      (exit code 0 = all passed)

const ADELAIDE := [138.60, -34.93]
const DARWIN := [130.84, -12.46]
const ALICE := [133.88, -23.70]

var _failed := 0
var _map: MapData
var _soils: SoilTable
var _rules: RouteRules


func _init() -> void:
	Rubble.shared().set_knobs({ "amount": 0.0, "logs": 0.0 })   # the ground's own shapes are checked without the rocks and logs that lie on them (but where said)
	_soils = SoilTable.load_file("res://data/soils.json")
	_soils.load_tuning("res://data/soil_tuning.json")
	_map = MapData.load_pack("australia")
	_rules = RouteRules.load_file("res://data/route_ground.json", _soils)
	_check(_map.is_ready(), "the maps load")
	_the_map_is_australia()
	_routes_measure_true()
	_same_route_same_ground()
	_ground_has_no_breaks()
	_roughness_can_be_tuned()
	_the_lie_of_the_ground_varies()
	_the_sea_is_crossed_by_barge()
	_the_land_beside_a_route()
	_a_trip_saves_and_comes_back()
	_the_day_turns()
	_a_place_is_found_again()
	_the_names_on_the_map()
	_the_wild_places()
	_the_drive_carries_on_past_the_end()
	_the_buggy_drives_a_route()
	_dunes_are_dunes()
	_the_simpson_desert()
	_rolls_come_unevenly()
	_washouts_are_washouts()
	_washouts_lie_where_water_runs()
	_rocks_and_logs_by_country()
	_creeks_hold_water()
	_north_america()
	_rivers_are_bodies_of_water()
	_packs_and_their_looks()
	_drought_and_flood()
	_the_players_obstacles()
	_hawaiis_two_lavas()
	_routes_that_bend()
	_check(RouteGround.looks_like_water(Color(0.24, 0.42, 0.55)) and RouteGround.looks_like_water(Color(0.45, 0.6, 0.66))
			and not RouteGround.looks_like_water(Color(0.71, 0.33, 0.18)) and not RouteGround.looks_like_water(Color(0.37, 0.27, 0.2))
			and not RouteGround.looks_like_water(Color(0.33, 0.42, 0.22)) and not RouteGround.looks_like_water(Color(0.8, 0.72, 0.55)),
			"the map's water blue is not taken as the ground's colour, and red dirt, mud, scrub and dry grass are (Jim's 8:23 PM report)")
	var canopy := RouteGround.as_ground(Color(0.45, 0.51, 0.43))
	var dirt := RouteGround.as_ground(Color(0.71, 0.33, 0.18))
	_check(canopy.g <= canopy.r and canopy.b <= canopy.r and dirt == Color(0.71, 0.33, 0.18),
			"the green of a forest's leaves on the map is not the ground's colour; red dirt is kept as it is (Jim's 9:24 AM report)")
	print("route_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


func _the_map_is_australia() -> void:
	var top := _map.height_at(148.263, -36.456)
	_check(top > 2000.0 and top < 2300.0, "Mount Kosciuszko stands about 2,200 m (%.0f m)" % top)
	var eyre := _map.height_at(137.3, -28.5)
	_check(eyre < 0.0 and eyre > -25.0, "Lake Eyre lies below the sea (%.0f m)" % eyre)
	var alice := _map.height_at(ALICE[0], ALICE[1])
	_check(absf(alice - 580.0) < 60.0, "Alice Springs is near 580 m (%.0f m)" % alice)
	_check(_map.height_at(120.0, -40.0) == 0.0 and _surface(120.0, -40.0) == "sea", "the Southern Ocean is sea, and level")
	_check(_surface(137.5, -25.5) == "dunes", "the Simpson Desert is dunes")
	_check(_surface(137.3, -28.5) == "mud", "Lake Eyre's bed is mud")
	_check(_surface(150.3, -33.7) == "rock", "the Blue Mountains are rock")
	_check(_surface(136.0, -19.5) == "dirt", "the Barkly Tableland is dirt")
	_check(_map.nearest_place(133.9, -23.7)["name"] == "Alice Springs", "the nearest town to 23.7 S 133.9 E is Alice Springs")


func _routes_measure_true() -> void:
	var route := _route([ADELAIDE, DARWIN])
	# 2,617 km by great circle; a line straight on the map is a touch longer
	_check(route.length_km() > 2617.0 and route.length_km() < 2617.0 * 1.01, "Adelaide to Darwin is about 2,620 km (%.0f km)" % route.length_km())
	var half := route.place_at(route.length_km() * 0.5)
	var to_start := MapData.distance_km(ADELAIDE[0], ADELAIDE[1], half[0], half[1])
	_check(absf(to_start - route.length_km() * 0.5) < 3.0, "half way along is half way there (%.0f km from the start)" % to_start)
	var end := route.place_at(1e9)
	_check(is_equal_approx(end[0], DARWIN[0]) and is_equal_approx(end[1], DARWIN[1]), "past the end is the end")
	route.add(ALICE[0], ALICE[1])
	route.remove_last()
	_check(route.legs() == 1 and route.length_km() < 2617.0 * 1.01, "a waypoint taken back leaves the route as it was")


func _same_route_same_ground() -> void:
	var once := _ground([ALICE, [132.2, -23.9]])
	var again := _ground([ALICE, [132.2, -23.9]])
	var longer := _ground([ALICE, [132.2, -23.9], [131.04, -25.34]])
	var same := true
	var same_when_longer := true
	for chunk: int in [0, 1, 37, 400, 1500]:
		same = same and once.chunk_columns(chunk) == again.chunk_columns(chunk)
		same_when_longer = same_when_longer and once.chunk_columns(chunk) == longer.chunk_columns(chunk)
	_check(same, "the same route always builds the same ground")
	_check(same_when_longer, "adding a waypoint leaves the ground already laid as it was")


# Along a route that crosses every kind of surface: no step in the ground where two surfaces meet, soil
# under every column, and bedrock at the bottom.
func _ground_has_no_breaks() -> void:
	var ground := _ground([ADELAIDE, [137.8, -32.5], ALICE])
	var rock := _soils.index_of("rock")
	var layers := RigSim.max_layers()
	var biggest_step := 0.0
	var where := 0.0
	var sound := true
	var crossings := 0
	var name_before := ""
	var columns := 0
	for chunk in range(0, int(ground.end_x / (RigSim.chunk_columns() * RigSim.column_width())), 7):
		var data := ground.chunk_columns(chunk)
		var tops: PackedFloat64Array = data["tops"]
		for k in tops.size():
			columns += 1
			var x := (chunk * tops.size() + k) * RigSim.column_width()
			if k > 0 and absf(tops[k] - tops[k - 1]) > biggest_step and not _on_a_landing(ground, x):
				biggest_step = absf(tops[k] - tops[k - 1])
				where = x
			var last := -1
			for slot in layers:
				if data["materials"][k * layers + slot] != 255:
					last = slot
			sound = sound and last >= 0 and data["materials"][k * layers + last] == rock
		var name_now := ground.place_name(chunk * tops.size() * RigSim.column_width())
		crossings += int(name_now != name_before)
		name_before = name_now
	_check(crossings > 20, "the route crosses from one surface to another many times (%d seen)" % crossings)
	_check(biggest_step < 0.08, "no step in the ground: the biggest rise between columns is %.0f mm, at %.0f m" % [biggest_step * 1000.0, where])
	_check(sound, "every column of %d looked at has soil, down to bedrock" % columns)
	# water is a ford to wade or a river too deep to: a river's pool runs from the one landing to the other
	var deepest := 0.0
	var shallowest := INF
	var fords := 0
	var rivers_deep := true
	_check(not ground.water_laid() and ground.lay_water_near(0.0, INF, INF) > 0 and ground.water_laid(), "the fords' water is left until a drive comes near it, and can all be laid at once")
	for pool in ground.water:
		var depth := 0.0
		var x: float = pool["from"]
		while x < pool["to"]:
			depth = maxf(depth, pool["level"] - ground.height(x))
			x += 0.25
		if ground.rivers.any(func(river: RiverCrossing) -> bool: return river.near == pool["from"]):
			rivers_deep = rivers_deep and depth > 2.5
			continue
		fords += 1
		deepest = maxf(deepest, depth)
		shallowest = minf(shallowest, depth)
	_check(fords > 0 and shallowest >= RouteGround.LEAST_WATER and deepest < _rules.ford_depth_m + 0.1,
			"the %d fords can be waded: %.2f to %.2f m deep at their deepest" % [fords, shallowest, deepest])
	_check(ground.rivers.size() > 0 and fords + ground.rivers.size() == ground.water.size() and rivers_deep,
			"and the %d rivers cannot: each is over 2.5 m deep, and has a barge" % ground.rivers.size())
	# a river's two landings are the only steps in the ground: the gate at the barge's river end and the drop off it
	var stepped := 0
	for river in ground.rivers:
		for landing: Vector2 in [Vector2(river.near, 1.0), Vector2(river.far, -1.0)]:
			var gate := landing.x + landing.y * (RiverCrossing.RAMP + RiverCrossing.deck_long)
			var level := true
			var x := landing.x + landing.y * RiverCrossing.RAMP
			while absf(x - gate) > 0.3:
				level = level and absf(ground.height(x) - river.deck) < 1e-6
				x += landing.y * 0.25
			stepped += int(level and ground.height(gate + landing.y * 0.5 * RiverCrossing.GATE) > river.deck + 0.5 and ground.height(gate + landing.y * (RiverCrossing.GATE + 0.1)) < river.level)
	_check(stepped == 2 * ground.rivers.size(), "each river has a level landing on both banks with a gate at its river end and deep water beyond (%d of %d)" % [stepped, 2 * ground.rivers.size()])


# The first 200 m west out of Alice Springs are red dirt. Its bumps and humps are tuned like its soil.
func _roughness_can_be_tuned() -> void:
	var ground := _ground([ALICE, [132.2, -23.9]])
	var dirt := _soils.index_of("red_dirt")
	_check(ground.place_name(100.0) == "Red dirt" and ground.place_name(200.0) == "Red dirt", "the route sets out over red dirt")
	var from := _clear_of_washouts(ground, 20.0, 180.0)   # a washout's banks are no part of the dirt's roughness
	var to := from + 180.0
	_check(from < 2000.0 and ground.place_name(from) == "Red dirt" and ground.place_name(to) == "Red dirt", "and has 180 m of it with no washout in it, %.0f m out" % from)
	var as_laid := _chatter(ground, from, to)
	_soils.set_value(dirt, SoilTable.BUMPS, 3.0)
	var rough := _chatter(ground, from, to)
	_soils.set_value(dirt, SoilTable.BUMPS, 0.0)
	var smooth := _chatter(ground, from, to)
	_check(rough > 2.5 * as_laid and smooth < 0.2 * as_laid, "bumps turned up make the dirt rougher, turned off smoother (chatter %.1f, %.1f, %.1f mm)" % [smooth * 1000.0, as_laid * 1000.0, rough * 1000.0])
	_soils.set_value(dirt, SoilTable.HUMPS, 0.0)
	var off_the_map := 0.0
	for x in range(20, 200):   # (a washout and all)
		off_the_map = maxf(off_the_map, absf(ground.height(x) - ground._smooth(x)))
	_check(off_the_map < 1e-6, "with bumps and humps both off the ground is the map's own height")
	_soils.set_value(dirt, SoilTable.BUMPS, 1.0)
	_soils.set_value(dirt, SoilTable.BUMP_SPACING, 2.0)
	var wider := _chatter(ground, from, to)
	_check(wider < 0.5 * as_laid, "bumps spaced twice as far apart are gentler (chatter %.1f mm)" % (wider * 1000.0))
	_soils.reset(dirt)
	_soils.load_tuning("res://data/soil_tuning.json")
	_check(is_equal_approx(_chatter(ground, from, to), as_laid), "and back at its own values the ground is as it was laid")

	var track := Track.load_file("res://data/tracks/proving_ground.json", _soils)
	var before := track.height(165.3)
	_soils.set_value(dirt, SoilTable.BUMPS, 0.0)
	_check(before != 0.0 and track.height(165.3) == 0.0 and track.height(120.0) != 0.0, "the test track's dirt lies flat with its bumps off, and its sand does not")
	_soils.set_value(dirt, SoilTable.BUMPS, 1.0)


# Where the first stretch of a route's ground `length` metres long at or after `from` begins that has no
# washout in it or within 80 m of it (the hollow a washout lies in reaches 70 m at the most).
func _clear_of_washouts(ground: RouteGround, from: float, length: float) -> float:
	while true:
		var last := -INF   # the furthest washout in the way
		for stretch: Dictionary in ground._stretches:
			for washout: Dictionary in stretch["detail"].washouts(from - 80.0, from + length + 80.0):
				last = maxf(last, washout["at"])
		if last == -INF:
			break
		from = last + 81.0
	return from


# As shipped the height of a soil's bumps and humps varies along a route, in smooth stretches and rough ones
# (every check in this file is run with that as shipped). The route west out of Alice Springs sets out over red dirt.
func _the_lie_of_the_ground_varies() -> void:
	var ground := _ground([ALICE, [132.2, -23.9]])
	var dirt := _soils.index_of("red_dirt")
	var shipped := _soils.value(dirt, SoilTable.BUMPS_VARY)
	var by := shipped / 100.0
	var xs := PackedFloat64Array()
	var x := 30.0
	while ground.place_name(x) == "Red dirt" and ground.place_name(x + 30.0) == "Red dirt" and x < 4000.0:
		xs.append(x)
		x += 0.5
	var varying := PackedFloat64Array()
	for at in xs:
		varying.append(ground.shape(at))
	_soils.set_value(dirt, SoilTable.BUMPS_VARY, 0.0)
	# over the rough stretches and over the smooth ones, how far the ground stands off the map's height with
	# the variation on, against the same ground without it
	var rough := Vector2.ZERO
	var smooth := Vector2.ZERO
	var smoothest := 1.0
	var roughest := 1.0
	var plain := true
	for k in xs.size():
		var steady := ground.shape(xs[k])
		_soils.set_value(dirt, SoilTable.BUMPS_VARY, shipped)
		var here := _soils.roughness(dirt, xs[k], ground.place_seed)
		_soils.set_value(dirt, SoilTable.BUMPS_VARY, 0.0)
		plain = plain and _soils.roughness(dirt, xs[k], ground.place_seed) == 1.0
		smoothest = minf(smoothest, here)
		roughest = maxf(roughest, here)
		if here > 1.0 + 0.4 * by:
			rough += Vector2(absf(varying[k]), absf(steady))
		elif here < 1.0 - 0.4 * by:
			smooth += Vector2(absf(varying[k]), absf(steady))
	_check(xs.size() > 1000 and by >= 0.05 and smoothest >= 1.0 / (1.0 + by) - 1e-9 and roughest <= 1.0 + by + 1e-9 and smoothest < 1.0 - 0.4 * by and roughest > 1.0 + 0.5 * by and plain,
			"over %.1f km of red dirt its bumps and humps stand from %.2fx to %.2fx their set height (set to vary %d%%), and 1x everywhere when set not to vary" % [xs.size() * 0.0005, smoothest, roughest, roundi(shipped)])
	_check(rough.y > 0.0 and smooth.y > 0.0 and rough.x > (1.0 + 0.4 * by) * rough.y and smooth.x < (1.0 - 0.3 * by) * smooth.y,
			"its rough stretches stand %.0f%% further off the map's height than the same ground unvarying, its smooth ones %.0f%% less" % [(rough.x / rough.y - 1.0) * 100.0, (1.0 - smooth.x / smooth.y) * 100.0])

	# turned right up: still within what the rules say the ground can reach, the same every time it is
	# laid, and the land beside and the physics have the same ground
	var reach_before := _rules.tallest_shape()
	for soil in _soils.ids.size():
		_soils.set_value(soil, SoilTable.BUMPS_VARY, 100.0)
	var long := _ground([ALICE, DARWIN])
	var tallest := 0.0
	for step in 4000:
		tallest = maxf(tallest, absf(long.shape(step * 37.3)))
	_check(tallest <= _rules.tallest_shape() and _rules.tallest_shape() > reach_before, "set to vary 100%% the ground still stays within what the rules say it can reach (%.2f m of %.2f m; %.2f m as shipped)" % [tallest, _rules.tallest_shape(), reach_before])
	var again := _ground([ALICE, [132.2, -23.9]])
	var elsewhere := _ground([[133.5, -23.9], [132.2, -23.9]])
	var land := ground.beside()
	var same := true
	var beside_same := true
	var other := false
	for k in range(0, xs.size(), 7):
		same = same and ground.height(xs[k]) == again.height(xs[k])
		beside_same = beside_same and land.shape(xs[k]) == ground.shape(xs[k], false)
		other = other or absf(_soils.roughness(dirt, xs[k], ground.place_seed) - _soils.roughness(dirt, xs[k], elsewhere.place_seed)) > 0.2
	_check(same and other and ground.place_seed == again.place_seed and ground.place_seed != elsewhere.place_seed, "the same route has the same smooth and rough stretches every time it is laid, and another route has others")
	_check(beside_same, "the land beside the route takes the same varied humps")
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	var stream := GroundStream.new(sim, ground)
	stream.load_all_around(1000.0)
	var off := 0.0
	var wide := RigSim.column_width()
	for column in range(roundi(900.0 / wide), roundi(1100.0 / wide)):
		off = maxf(off, absf(sim.ground_height(column * wide) - ground.height(column * wide)))
	var second := RigSim.new()
	second.set_soils(_soils.physics_rows())
	GroundStream.new(second, again)
	var unplaced := RigSim.new()
	unplaced.set_soils(_soils.physics_rows())
	_check(off < 1e-9 and sim.soil_patch(dirt, 1000.0) == second.soil_patch(dirt, 1000.0) and sim.soil_patch(dirt, 1000.0) != unplaced.soil_patch(dirt, 1000.0),
			"the physics drives on that same ground (%.1f mm off at most over 200 m), with the route's own soft and hard patches" % (off * 1000.0))
	for soil in _soils.ids.size():
		_soils.set_value(soil, SoilTable.BUMPS_VARY, _soils.book_value(soil, SoilTable.BUMPS_VARY))
	_check(_soils.value(dirt, SoilTable.BUMPS_VARY) == shipped and ground.shape(xs[100]) == varying[100], "and set back as shipped the ground is as it was")


# How sharply the ground changes slope from half metre to half metre, on average, in metres.
func _chatter(ground: GroundSource, from: float, to: float) -> float:
	var sum := 0.0
	var count := 0
	var x := from
	while x < to:
		sum += absf(ground.height(x - 0.5) - 2.0 * ground.height(x) + ground.height(x + 0.5))
		count += 1
		x += 0.5
	return sum / count


# The sea cannot be driven, but it does not stop a route: a barge takes the rig over, as over a river.
func _the_sea_is_crossed_by_barge() -> void:
	var survey := RouteSurvey.new(_route([ADELAIDE, [147.33, -42.88]]), _map)  # to Hobart, across Bass Strait
	var no_go: Array[bool] = []
	for rule in _rules.for_map(_map):
		no_go.append(not rule["drivable"] and not rule["ford"])
	var by_sea: float = survey.summary()["km_by_surface"][_map.surface_names.find("sea")]
	_check(survey.legs_crossing(no_go) == [false] and by_sea > 200.0, "Adelaide to Hobart is not stopped by the sea: %.0f km of it are crossed by barge" % by_sea)
	# Cape Jervis to Kangaroo Island, over Backstairs Passage, between cliffs
	var ground := _ground([[138.12, -35.58], [137.90, -35.76]])
	var widest: RiverCrossing = null
	var level := true
	for river in ground.rivers:
		level = level and is_zero_approx(river.level)
		if widest == null or river.ride() > widest.ride():
			widest = river
	_check(widest != null and widest.ride() > 1000.0 and level, "Backstairs Passage has a barge: %.1f km from landing to landing, and the sea stands at the sea's level under its cliffs" % ((widest.ride() if widest != null else 0.0) / 1000.0))
	if widest != null:
		var mid := 0.5 * (widest.near + widest.far)
		_check(ground.height(mid) < -2.0 and ground.water.any(func(pool: Dictionary) -> bool: return is_zero_approx(pool["level"]) and pool["from"] <= widest.near and pool["to"] >= widest.far),
				"deep water stands from shore to shore (%.1f m of it in the middle)" % -ground.height(mid))
		_check(widest.high_from > 3.0 or widest.high_to > 3.0, "a shore that stands high above the sea is cut down to its landing (%.1f and %.1f m)" % [widest.high_from, widest.high_to])


# Rivers are bodies of water: each has its line, a level of its own that only ever falls on its way down (the
# water map), a width, and the land beside cut to its banks. Lakes stand level between their shores.
func _rivers_are_bodies_of_water() -> void:
	var map := MapData.load_pack("north_america")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, map.beside("ground.json"))
	var listing: Dictionary = JsonFile.read(map.beside(Waters.FILE))
	var rises := 0
	var widths_fit: bool = listing["widths"].size() == listing["levels"].size()
	for n in listing["levels"].size():
		var levels: Array = listing["levels"][n]
		var way := 1.0 if int(listing["down"][n]) == 1 else -1.0
		widths_fit = widths_fit and listing["widths"][n].size() == levels.size()
		for k in levels.size() - 1:
			if (float(levels[k + 1]) - float(levels[k])) * way > 0.01:
				rises += 1
	_check(listing["levels"].size() == map.names().rivers.size() and rises == 0 and widths_fit,
			"the water map has a level and a width at every point of the map's %d river reaches, and no river runs uphill (%d rises)" % [map.names().rivers.size(), rises])
	_check(map.river_at(-90.1, 35.13).x == INF, "until a drive asks for them, the map's rivers are lines on the map and no more")
	map.use_rivers(rules.game_m_per_real_km)
	# the Mississippi at Memphis: the real river stands about 56 m above the sea there
	var memphis := Waters.NONE
	for k in 400:
		var lon := lerpf(-90.25, -90.02, k / 400.0)
		var river := map.river_at(lon, 35.10 + (lon + 90.25) / 0.23 * 0.06)
		if river.x < 0.0:
			memphis = river
	_check(memphis.y > 45.0 and memphis.y < 70.0, "the Mississippi at Memphis stands %.0f m above the sea (56 m in life)" % memphis.y)
	var at := Vector2(-90.25, 35.10).lerp(Vector2(-90.02, 35.16), 0.0)
	for k in 400:
		var place := Vector2(-90.25, 35.10).lerp(Vector2(-90.02, 35.16), k / 400.0)
		if map.river_at(place.x, place.y).x < 0.0:
			at = place
			break
	_check(map.surface_names[map.surface_on(at.x, at.y)] == "water" and map.wet_at(at.x, at.y) >= 0.5 and absf(map.water_level_at(at.x, at.y) - memphis.y) < 1.0,
			"in the river the ground is water to a drive, wet, and at the river's level")
	# the land beside a river is cut to it
	_check(Waters.shaped(50.0, 10.0, -1.0) == 10.0 and is_equal_approx(Waters.shaped(50.0, 10.0, 20.0), 10.0 + Waters.BANK_UP + Waters.GRADE * 20.0)
			and is_equal_approx(Waters.shaped(50.0, 10.0, Waters.REACH), 50.0), "land that stands above a river comes down to its bank at a steady grade, and is the map's own again %.0f m out" % Waters.REACH)
	_check(Waters.shaped(5.0, 10.0, Waters.SOFT) > 10.0 and is_equal_approx(Waters.shaped(5.0, 10.0, Waters.LEVEE), 5.0) and Waters.shaped(5.0, 10.0, 0.5 * Waters.LEVEE) > 5.0,
			"land the map has below a river is brought up to its bank: the water does not stand above its banks")
	_check(absf(Waters.shaped(50.0, 10.0, 0.001) - 10.0) < 0.01 and absf(Waters.shaped(5.0, 10.0, 0.001) - 10.0) < 0.01, "and there is no step in the ground at the water's edge")
	# Wiwili on the Rio Coco, where the map had no water at all and a route found a soft creek bed
	var survey := RouteSurvey.new(_route([[-85.8102, 13.70], [-85.8102, 13.62]]), map, rules)
	var ground := RouteGround.new(survey, map, rules)
	_check(ground.rivers.size() >= 1 and ground.rivers[0].to < ground.end_x, "a route across the Rio Coco at Wiwili has a river on it, with a barge (%d)" % ground.rivers.size())
	if ground.rivers.size() >= 1:
		var river: RiverCrossing = ground.rivers[0]
		_check(river.to - river.from >= Waters.NARROWEST and river.to - river.from < 4.0 * Waters.WIDEST and absf(river.level / rules.height_scale - 300.0) < 25.0, "%.0f m wide, its water %.0f m above the sea (the water map has 300)" % [river.to - river.from, river.level / rules.height_scale])
		var land := ground.beside()
		var mid := land.place(0.5 * (river.near + river.far), 20.0)
		var bank := land.place(river.from - 150.0, 20.0)   # the river is crossed at a slant: its edge behind is not where the route meets it
		_check(land.wet(mid[0], mid[1]) >= MapData.SHORE and land.wet(bank[0], bank[1]) < MapData.SHORE and land.height(bank[0], bank[1]) > land.water_level(mid[0], mid[1], 0.5 * (river.near + river.far), 20.0),
				"the land behind has the river too, with its bank above its water")
	# a barge is for the map's great rivers and for open water; a lesser river is a stream to drive through
	var stream := RouteGround.new(RouteSurvey.new(_route([[-96.05, 43.025], [-95.97, 42.985]]), map, rules), map, rules)
	var at_stream := -1.0
	for x in range(0, int(stream.end_x), 5):
		if stream.place_name(x) == "Ford":
			at_stream = x + 10.0
			break
	var pool := stream.pool_at(at_stream) if at_stream >= 0.0 else {}
	_check(at_stream >= 0.0 and not stream.rivers.any(func(river: RiverCrossing) -> bool: return river.from < stream.end_x) and not pool.is_empty()
			and pool["level"] - stream.height(at_stream + 10.0) < rules.ford_depth_m + 0.1 and pool["level"] - stream.height(at_stream + 10.0) > RouteGround.LEAST_WATER,
			"a lesser river south of Sioux Falls is a ford with no barge: %.2f m of water over its bed" % ((pool["level"] - stream.height(at_stream + 10.0)) if not pool.is_empty() else 0.0))
	# and so is the edge of the sea where a route along a beach clips it: 'Ewa beach on O'ahu, at the scale it was reported at
	var hawaii := MapData.load_pack("hawaii")
	var beach_rules := RouteRules.load_file("res://data/route_ground.json", _soils, hawaii.beside("ground.json"))
	beach_rules.game_m_per_real_km = 1000.0
	beach_rules.height_scale = 0.4
	var beach := RouteGround.new(RouteSurvey.new(_route([[-158.105936682224, 21.2969684539516], [-158.101873850822, 21.2959484577664], [-158.096930003166, 21.2957653448468], [-158.091299510002, 21.2958569013066],
			[-158.085897898674, 21.296131570686], [-158.077566599846, 21.2986951515609], [-158.050146555901, 21.301624958275], [-158.020391917229, 21.3068894547145]]), hawaii, beach_rules), hawaii, beach_rules)
	var barges := beach.rivers.filter(func(river: RiverCrossing) -> bool: return river.from < beach.end_x).size()   # (not counting the way on from its end)
	_check(barges == 0 and beach.place_name(6500.0) == "Shallows" and not beach.pool_at(6500.0).is_empty(),
			"a route along 'Ewa beach has no barge on it: where the sea laps over the beach it is shallows to drive through (%d barges, %s at 6.5 km)" % [barges, beach.place_name(6500.0)])
	var harbour := RouteGround.new(RouteSurvey.new(_route([[-157.97, 21.33], [-157.95, 21.36], [-157.99, 21.39]]), hawaii, beach_rules), hawaii, beach_rules)
	_check(harbour.rivers.size() >= 1, "but open water is still a barge's: a route over Pearl Harbor has %d" % harbour.rivers.size())
	# a lake stands level: a reservoir in the Andes' foothills that lay across the slopes of two hills
	var from := Vector2(-71.4863756299019, 7.839784739961)
	var to := Vector2(-71.3545439839363, 7.7835610477093)
	var lowest := INF
	var highest := -INF
	for k in 9:
		var place := from.lerp(to, lerpf(7.9, 9.0, k / 8.0) / 15.811)
		if map.surface_names[map.surface_at(place.x, place.y)] == "water":
			lowest = minf(lowest, map.height_at(place.x, place.y))
			highest = maxf(highest, map.height_at(place.x, place.y))
	_check(highest - lowest < 1.0 and lowest > 250.0, "a lake's water stands level from shore to shore (%.1f to %.1f m)" % [lowest, highest])
	var shore := INF
	for k in 9:
		var place := from.lerp(to, lerpf(7.0, 7.5, k / 8.0) / 15.811)
		shore = minf(shore, map.height_at(place.x, place.y))
	_check(shore > lowest - 0.5, "and its shore is not below it: the map's heights are not curved into a trench at the foot of a hill (%.1f m)" % shore)


func _the_land_beside_a_route() -> void:
	var sea := _map.land_colour(120.0, -40.0)
	var desert := _map.land_colour(137.5, -25.5)
	var forest := _map.land_colour(145.9, -42.6)
	_check(sea.b > sea.r + 0.2 and desert.r > desert.b + 0.2 and forest.g > forest.r,
			"the land map has the sea blue, the Simpson Desert red and Tasmania's south-west green")

	# east along 23.95 S, south of the MacDonnell Ranges: the drive looks left of its way, which is north
	var east := _ground([[132.6, -23.95], [134.6, -23.95]]).beside()
	var x := east.out_at(100.0)
	var on := east.place(x, 0.0)
	var far := east.place(x, east.out_at(20.0))
	_check(absf(on[1] + 23.95) < 1e-6 and absf(MapData.distance_km(132.6, -23.95, on[0], on[1]) - 100.0) < 0.5, "no way out from the route is on the route")
	_check(absf(far[0] - on[0]) < 1e-6 and far[1] > on[1] and absf(MapData.distance_km(on[0], on[1], far[0], far[1]) - 20.0) < 0.1,
			"going east, 20 km out is 20 km north (%.1f km)" % MapData.distance_km(on[0], on[1], far[0], far[1]))
	var west := _ground([[134.6, -23.95], [132.6, -23.95]]).beside()
	_check(west.place(x, west.out_at(20.0))[1] < -23.95, "going west it is south")
	var before := east.place(east.out_at(-30.0), 0.0)
	_check(before[0] < 132.6 and absf(before[1] + 23.95) < 1e-6 and absf(MapData.distance_km(132.6, -23.95, before[0], before[1]) - 30.0) < 0.2,
			"before its start the route carries straight on")
	var highest := 0.0
	for km: float in [15.0, 20.0, 25.0, 30.0, 35.0, 40.0]:
		var at := east.place(x, east.out_at(km))
		highest = maxf(highest, _map.height_at(at[0], at[1]))
	_check(highest > _map.height_at(on[0], on[1]) + 150.0, "the MacDonnell Ranges stand north of the route (%.0f m, the route is at %.0f m)" % [highest, _map.height_at(on[0], on[1])])
	_check(absf(east.drop(east.out_at(100.0)) - 100.0 * 100.0 / (2.0 * 7433.0) * 1000.0 * _rules.height_scale) < 0.01 and east.drop(east.out_at(5.0)) < 2.0,
			"the curve of the earth hides %.0f m of land 100 km off, and next to none 5 km off" % east.drop(east.out_at(100.0)))

	var ground := _ground([ALICE, DARWIN])
	var tallest := 0.0
	for step in 4000:
		tallest = maxf(tallest, absf(ground.shape(step * 37.3)))
	_check(tallest > 0.3 and tallest <= _rules.tallest_shape(), "the ground's humps and dips stay within what the rules say they can reach (%.2f m of %.2f m)" % [tallest, _rules.tallest_shape()])
	var bumpiest := 0.0   # the steepest the ground gets over 10 cm, with its bumps and without (off the banks of any washout)
	var smoothest := 0.0
	var clear := _clear_of_washouts(ground, 5000.0, 400.0)
	for step in 4000:
		var along := clear + step * 0.1
		bumpiest = maxf(bumpiest, absf(ground.shape(along + 0.1) - ground.shape(along)))
		smoothest = maxf(smoothest, absf(ground.shape(along + 0.1, false) - ground.shape(along, false)))
	_check(smoothest < bumpiest and absf(east.shape(5000.0) - _ground([[132.6, -23.95], [134.6, -23.95]]).shape(5000.0, false)) < 1e-9,
			"the land beside takes the ground's humps without its bumps (steepest %.0f mm in 10 cm, against %.0f mm with them)" % [smoothest * 1000.0, bumpiest * 1000.0])

	# round a sharp left turn, land far out on the inside of the bend must never be gone over twice
	var bend := _ground([[133.0, -25.0], [134.0, -25.0], [134.0, -24.0]]).beside()
	var out := bend.out_at(60.0)
	var went_back := 0
	var last := bend.place(bend.out_at(20.0), out)
	for step in range(1, 160):
		var next := bend.place(bend.out_at(20.0 + step), out)
		var onward := (next[0] - last[0]) * cos(deg_to_rad(next[1])) * next[2] + (next[1] - last[1]) * next[3]
		if onward < 0.0:
			went_back += 1
		last = next
	_check(went_back == 0, "round a sharp bend the land 60 km out on the inside is never gone over twice")

	var light := LandLight.new(JsonFile.read("res://data/backdrop.json"))
	var ground_colour := Color(0.6, 0.4, 0.3)
	var flat := light.lit(ground_colour, 0.0, 0.0, Vector2.RIGHT, 0.0)
	var facing_south := light.lit(ground_colour, 0.0, 0.5, Vector2.RIGHT, 0.0)   # going east, rising to the north: it faces south
	var facing_north := light.lit(ground_colour, 0.0, -0.5, Vector2.RIGHT, 0.0)  # falling to the north: it faces the northern sun
	_check(flat.is_equal_approx(ground_colour) and facing_north.r > flat.r and facing_south.r < flat.r, "level ground shows its own colour; a slope facing the sun in the north is brighter, one facing south darker")
	_check(light.lit(ground_colour, 0.0, 0.0, Vector2.RIGHT, 1.0).is_equal_approx(light.haze) and light.hazed(light.haze_km) > 0.6 and light.hazed(1.0) < 0.05,
			"far land is lost in the haze, near land is not")


func _a_trip_saves_and_comes_back() -> void:
	var path := "user://route_check_trip.json"
	var trip := Trip.new()
	trip.route = _route([ADELAIDE, [137.812345678, -32.512345678], ALICE])
	trip.at_km = 412.75
	trip.clock.hour = 21.5
	trip.clock.day_minutes = 15.0
	trip.lamps_on = true
	trip.save(path)
	var back := Trip.load_saved(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(back.route.lons == trip.route.lons and back.route.lats == trip.route.lats and back.at_km == trip.at_km, "a saved trip comes back exactly")
	_check(back.clock.hour == 21.5 and back.clock.day_minutes == 15.0, "with the time of day it was, and how long its days last")
	_check(back.lamps_on and not Trip.new().lamps_on, "and the lamps as they were left: on (a new trip sets off with them off)")


# The clock, the sun and the moon over Alice Springs, and the light they give.
func _the_day_turns() -> void:
	var clock := DayClock.new()
	var south: float = ALICE[1]
	_check(clock.hour == DayClock.START_HOUR and clock.words() == "9:00 AM", "a new trip sets off at nine in the morning (%s)" % clock.words())
	clock.pass_time(DayClock.DAY_MINUTES * 60.0 / 4.0)
	_check(absf(clock.hour - 15.0) < 1e-6 and clock.words() == "3:00 PM", "a quarter of a day's minutes on it is three in the afternoon (%s)" % clock.words())
	clock.pass_time(DayClock.DAY_MINUTES * 60.0 / 2.0)
	_check(absf(clock.hour - 3.0) < 1e-6 and clock.words() == "3:00 AM", "half a day more and it is three the next morning (%s)" % clock.words())
	clock.day_minutes = 0.0
	clock.pass_time(1000.0)
	_check(absf(clock.hour - 3.0) < 1e-6, "a day of no minutes stops the clock")
	clock.day = DayClock.EQUINOX   # the sun keeps the seasons (season_check): these are an equinox's hours
	clock.hour = 12.0
	var noon := clock.sun(south)
	_check(noon.y > 0.3 and absf(noon.x) < 1e-6 and absf(clock.sun_height(south) - (90.0 + south)) < 0.01 and clock.moon(south).z < 0.0,
			"at noon the sun stands in the north, %.0f degrees up, and the moon is down" % clock.sun_height(south))
	_check(clock.daylight(south) == Color.WHITE and clock.night(south) == 0.0, "and things show in their own colours")
	clock.hour = 6.0
	var rising := clock.sun(south)
	clock.hour = 18.0
	var setting := clock.sun(south)
	_check(absf(rising.z) < 0.01 and rising.x > 0.99 and absf(setting.z) < 0.01 and setting.x < -0.99 and clock.moon(south).x > 0.99,
			"the sun comes up in the east at six and goes down in the west at six, as the moon comes up")
	var up := DayClock.on_screen(6.0)
	var down := DayClock.on_screen(18.0)
	_check(up.x < -0.4 and absf(up.y) < 1e-6 and DayClock.on_screen(12.0).is_equal_approx(Vector2(0.0, DayClock.SKY_UP)) and down.x > 0.4 and absf(down.y) < 1e-6
			and DayClock.on_screen(0.0).y < -DayClock.SKY_UNDER and DayClock.on_screen(0.0 + 12.0).y > 0.0 and DayClock.on_screen(30.0).is_equal_approx(up),
			"on the screen the sun comes up at the left at six, stands in the middle at noon and goes down at the right at six, by the clock alone (no bend in a route moves it); the moon keeps the same path twelve hours on")
	var dusk := clock.daylight(south)
	_check(dusk.r > dusk.b * 1.5 and dusk.r < 1.0, "the low sun warms the light")
	clock.hour = 0.0
	var dark := clock.daylight(south)
	_check(clock.sun_height(south) < -60.0 and clock.night(south) == 1.0 and dark.get_luminance() < 0.3 and dark.b > dark.r and clock.moon(south).z > 0.9 and clock.words() == "12:00 AM",
			"at midnight the sun is far under, the moon stands high, and the light is dim and blue (%.2f of day)" % dark.get_luminance())
	var before := 2.0
	var steady := true
	for step in 97:   # from midnight to noon the light only grows, with no jump in it
		clock.hour = 12.0 * step / 96.0
		var light := clock.daylight(south).get_luminance()
		steady = steady and (step == 0 or (light >= before - 1e-6 and light - before < 0.2))
		before = light
	_check(steady, "from midnight to noon the light grows without a jump")


# West from Alice Springs: red dirt, then sand, then the rock of the ranges. Four wheel drive, 30 km/h.
func _the_buggy_drives_a_route() -> void:
	Rubble.shared().set_knobs({ "amount": 1.0, "logs": 1.0 })
	var ground := _ground([ALICE, [132.2, -23.9], [131.04, -25.34]])
	var drove := _drive(ground, 1500.0)
	Rubble.shared().set_knobs({ "amount": 0.0, "logs": 0.0 })
	_check(drove[0] == "", "the buggy drives the first 1.5 km out of Alice Springs (over %s)%s" % [drove[1], "" if drove[0] == "" else ": " + drove[0]])


# The starting buggy driven along a route's ground from its start, in Drive at 30 km/h, as far as `far`
# metres: [what went wrong ("" if nothing), the surfaces it crossed].
func _drive(ground: RouteGround, far: float) -> Array:
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	var stream := GroundStream.new(sim, ground)
	stream.load_all_around(0.0)
	sim.place_rig(RigPhysics.spec(rig), 0.0)
	sim.set_selector(RigSim.SELECT_DRIVE)
	var target := 30.0 / 3.6
	var stuck_for := 0.0
	var trouble := ""
	var seen := {}
	while sim.time() < 400.0 and trouble == "":
		var bodies := sim.rig_bodies()
		var speed: float = sim.rig_readings()["speed"]
		seen[ground.place_name(bodies[0])] = true
		if bodies[0] > far:
			break
		if absf(rad_to_deg(bodies[2])) > 100.0:
			trouble = "rolled over on %s at %.0f m" % [ground.place_name(bodies[0]), bodies[0]]
		stuck_for = stuck_for + 0.1 if absf(speed) < 0.15 else 0.0
		if stuck_for > 8.0:
			trouble = "stuck on %s at %.0f m" % [ground.place_name(bodies[0]), bodies[0]]
		# (as a driver would, it crawls over rocks and logs of any size: the robot looks 12 m ahead)
		var aim := target
		for piece in ground.rubble_between(bodies[0] - 2.0, bodies[0] + 12.0):
			if piece["above"] > 0.2:
				aim = 10.0 / 3.6
		sim.set_drive(clampf((aim - speed) * 0.6, 0.0, 0.8), clampf((speed - aim - 1.0) * 0.3, 0.0, 1.0), false)
		sim.step_fixed(12)
		stream.update(bodies[0])
	if trouble == "" and sim.rig_bodies()[0] <= far:
		trouble = "only got %.0f m in %.0f s" % [sim.rig_bodies()[0], sim.time()]
	return [trouble, ", ".join(seen.keys())]


# The dunes the rules lay on dune country, on level ground with no map under them: 20 km of the train.
func _dunes_are_dunes() -> void:
	var rule: Dictionary = _rules.surfaces.filter(func(surface: Dictionary) -> bool: return surface["id"] == "dunes")[0]
	var sand := _soils.index_of("dry_sand")
	var term: Dictionary = rule["detail"].filter(func(row: Dictionary) -> bool: return row["kind"] == "dunes")[0]
	_check(rule["name"] == "Dunes" and rule["top_soil"] == sand and rule["thickness"][_rules.soil_order.find(sand)] > term["height"],
			"dune country is sand, and deeper than its tallest dune stands (%.0f m of sand, dunes to %.0f m)" % [rule["thickness"][_rules.soil_order.find(sand)], term["height"]])
	var far := 20000.0
	var bare := TerrainDetail.new([term], 4711)   # the dunes alone, without the ripples that lie on them
	var dunes := _dunes(func(x: float) -> float: return bare.height(x), 0.0, far)
	var lowest := INF
	var tallest := 0.0
	var nearest := INF
	var furthest := 0.0
	var flats := 0
	var up := Vector2(INF, 0.0)     # the least and the most of each dune's steepest climb, in degrees
	var down := Vector2(INF, 0.0)   # and of its slip face
	var mean_up := Vector2(INF, 0.0)   # and of its whole windward side, foot to crest
	for k in dunes.size():
		var dune: Dictionary = dunes[k]
		lowest = minf(lowest, dune["height"])
		tallest = maxf(tallest, dune["height"])
		up = Vector2(minf(up.x, dune["up"]), maxf(up.y, dune["up"]))
		down = Vector2(minf(down.x, dune["down"]), maxf(down.y, dune["down"]))
		var whole := rad_to_deg(atan(dune["height"] / (dune["crest"] - dune["from"])))
		mean_up = Vector2(minf(mean_up.x, whole), maxf(mean_up.y, whole))
		if k > 0:
			nearest = minf(nearest, dune["crest"] - dunes[k - 1]["crest"])
			furthest = maxf(furthest, dune["crest"] - dunes[k - 1]["crest"])
			flats += int(dune["from"] - dunes[k - 1]["to"] > 0.5 * term["spacing"])
	var cells := far / float(term["spacing"])
	_check(dunes.size() > 0.7 * cells and dunes.size() < cells, "the ground is a train of dunes: %d in %.0f km, and %d flats between them wider than half the %.0f m from one dune to the next" % [dunes.size(), far / 1000.0, flats, term["spacing"]])
	_check(flats >= 10, "some dunes have a flat between them")
	_check(lowest >= term["lowest"] - 0.05 and lowest < term["lowest"] + 1.0 and tallest <= term["height"] and tallest > term["height"] - 1.0,
			"they stand from %.1f to %.1f m tall (the rules say %.1f to %.0f m)" % [lowest, tallest, term["lowest"], term["height"]])
	# no two alike, and in fields: a run of big ones here, of small ones there
	var by_height := dunes.map(func(dune: Dictionary) -> float: return dune["height"])
	by_height.sort()
	var runs := PackedFloat64Array()   # the mean height of each eight dunes in a row
	for k in range(0, dunes.size() - 7, 8):
		var sum := 0.0
		for n in 8:
			sum += dunes[k + n]["height"]
		runs.append(sum / 8.0)
	var low_run := INF
	var high_run := 0.0
	for mean in runs:
		low_run = minf(low_run, mean)
		high_run = maxf(high_run, mean)
	var quarter: float = by_height[by_height.size() / 4]
	var three_quarters: float = by_height[3 * by_height.size() / 4]
	_check(three_quarters > 1.6 * quarter and three_quarters - quarter > 2.0 and high_run > 1.8 * low_run,
			"their heights are spread: a quarter of them under %.1f m and a quarter over %.1f m; eight in a row stand %.1f m tall on the whole in one place and %.1f m in another" % [quarter, three_quarters, low_run, high_run])
	_check(nearest > 30.0 and nearest < 0.7 * term["spacing"] and furthest > 1.5 * term["spacing"] and furthest < 4.0 * term["spacing"], "crest follows crest unevenly: %.0f to %.0f m apart" % [nearest, furthest])
	_check(up.x > term["windward_deg"] - 0.5 and up.y < term["windward_deg"] + 0.05 and mean_up.x > 7.5 and mean_up.y < 11.5,
			"the windward side is a long gentle climb: %.1f to %.1f degrees from foot to crest, %.1f at its steepest" % [mean_up.x, mean_up.y, up.y])
	_check(down.x > term["slip_deg"] - 0.5 and down.y < term["slip_deg"] + 0.05 and down.x > 2.0 * up.y, "the slip face is steep: %.1f to %.1f degrees" % [down.x, down.y])
	# with the ripples on, as it is driven
	var driven := TerrainDetail.new(rule["detail"], 4711)
	var steepest := 0.0
	var x := 0.0
	while x < far:
		steepest = maxf(steepest, absf(_soils.shaped(sand, driven, x + 0.1) - _soils.shaped(sand, driven, x)) / 0.1)
		x += 0.1
	var repose := _soils.value(sand, "repose_deg")
	_check(rad_to_deg(atan(steepest)) < repose and term["slip_deg"] < repose, "with its ripples on it no dune is steeper than sand stands: %.1f degrees at the steepest 10 cm, and sand stands at %.0f" % [rad_to_deg(atan(steepest)), repose])
	_check(is_equal_approx(driven.height(7777.7), TerrainDetail.new(rule["detail"], 4711).height(7777.7)) and _dunes(func(at: float) -> float: return TerrainDetail.new([term], 4712).height(at), 0.0, 1000.0)[0]["crest"] != dunes[0]["crest"],
			"the same route always has the same dunes, and another route has its own")
	# Humps on the tuning panel makes dunes taller or lower, never steeper
	var half := _dunes(func(at: float) -> float: return bare.height(at, 1.0, 1.0, 0.5), 0.0, 3000.0, 0.1)
	var twice := _dunes(func(at: float) -> float: return bare.height(at, 1.0, 1.0, 2.0), 0.0, 3000.0)
	var tall := 0.0
	var steep := 0.0
	var low_twice := INF
	for dune: Dictionary in twice:
		low_twice = minf(low_twice, dune["height"])
	for dune: Dictionary in half + twice:
		tall = maxf(tall, dune["height"])
		steep = maxf(steep, dune["down"])
	_check(twice.size() > 20 and low_twice < 0.5 * tall, "grown as tall as fits, they still stand at all heights: %.1f to %.1f m" % [low_twice, tall])
	_check(half.size() > 20 and half.all(func(dune: Dictionary) -> bool: return dune["height"] < 0.5 * term["height"] + 0.01 and dune["down"] > term["slip_deg"] - 1.5) and tall > term["height"] and tall < 1.1 * term["height"]
			and steep < term["slip_deg"] + 0.05 and bare.height(1234.5, 1.0, 1.0, 0.0) == 0.0 and TerrainDetail.tallest([term], 1.0, 2.0) >= tall,
			"Humps at a half makes the dunes half as tall and at twice as tall as fits between them (%.1f m), with the same slip face (%.1f degrees at most); at nothing the sand lies flat" % [tall, steep])
	# on a stretch of dune country 420 m long, only the dunes that fit on it whole
	var fenced := TerrainDetail.new([term], 4711, 1000.0, 1420.0)
	var inside := _dunes(func(at: float) -> float: return fenced.height(at), 900.0, 1500.0)
	var as_before := not inside.is_empty()
	for dune: Dictionary in inside:
		as_before = as_before and dune["from"] >= 999.5 and dune["to"] <= 1420.5 and dunes.any(func(other: Dictionary) -> bool: return other["crest"] == dune["crest"] and other["height"] == dune["height"])
	_check(as_before and fenced.height(1000.0) == 0.0 and fenced.height(1420.0) == 0.0 and bare.height(1420.0) > 1.0,
			"where dune country ends, a dune that would be cut off is left out: %d stand whole on 420 m of it, as they would anywhere" % inside.size())
	# a map built before there were dunes knows seven surfaces: each still has its rule
	var old := MapData.new()
	old.surface_names = PackedStringArray(["sea", "water", "mud", "sand", "dirt", "rock", "ice"])
	var old_rules := _rules.for_map(old)
	_check(old_rules.size() == 7 and old_rules.all(func(found: Dictionary) -> bool: return not found.is_empty() and found["id"] != "dunes") and old_rules[3]["name"] == "Sand",
			"a map built before there were dunes still gets a rule for each of its seven surfaces")


# West from Birdsville along 25.9 S, across the Simpson Desert: the map calls it dunes, the ground is dunes,
# and the buggy gets over them.
func _the_simpson_desert() -> void:
	var dunes_value := _map.surface_names.find("dunes")
	_check(dunes_value == 7 and _map.surface_names.slice(0, 7) == PackedStringArray(["sea", "water", "mud", "sand", "dirt", "rock", "ice"]), "dunes are the map's eighth surface: the seven before it keep their values")
	_check(_surface(123.0, -20.5) == "dunes" and _surface(128.0, -28.5) == "dunes" and _surface(114.5, -25.5) == "sand",
			"the Great Sandy and the Great Victoria deserts are dunes too; the sand plain inland of Shark Bay is sand and no dune field")
	var survey := RouteSurvey.new(_route([[139.35, -25.90], [136.5, -25.9]]), _map)
	var summary := survey.summary()
	_check(summary["km_by_surface"][dunes_value] > 0.9 * summary["length_km"], "a route west from Birdsville is dunes nearly all the way (%.0f of %.0f km)" % [summary["km_by_surface"][dunes_value], summary["length_km"]])
	var ground := RouteGround.new(survey, _map, _rules)
	var term: Dictionary = _rules.for_map(_map)[dunes_value]["detail"].filter(func(row: Dictionary) -> bool: return row["kind"] == "dunes")[0]
	var dunes := _dunes(func(x: float) -> float: return ground.shape(x, false), 300.0, 3300.0)
	var lowest := INF
	var tallest := 0.0
	var gentlest_slip := INF
	var steepest_slip := 0.0
	var steepest_climb := 0.0
	for dune: Dictionary in dunes:
		lowest = minf(lowest, dune["height"])
		tallest = maxf(tallest, dune["height"])
		gentlest_slip = minf(gentlest_slip, dune["down"])
		steepest_slip = maxf(steepest_slip, dune["down"])
		steepest_climb = maxf(steepest_climb, dune["up"])
	# the long ripples (15 cm in 9 m) count as part of the shape here: they add up to a degree and a half
	_check(ground.place_name(1000.0) == "Dunes" and dunes.size() >= 25 and lowest > term["lowest"] - 0.2 and tallest < term["height"] + 0.2 and tallest > lowest + 2.0,
			"the first 3 km of its sand has %d dunes, %.1f to %.1f m tall" % [dunes.size(), lowest, tallest])
	_check(gentlest_slip > 28.0 and steepest_slip < _soils.value(_soils.index_of("dry_sand"), "repose_deg") and steepest_climb < 14.0,
			"each with a slip face (%.1f to %.1f degrees) and a windward side no steeper than %.1f" % [gentlest_slip, steepest_slip, steepest_climb])
	var crest: float = dunes[0]["crest"]
	var under: Array = ground.stack(crest, ground.height(crest))
	_check(_soils.ids[under[0][0]] == "dry_sand" and under[0][1] > dunes[0]["height"] and _soils.ids[under[under.size() - 1][0]] == "rock", "a dune is sand right through (%.0f m of it under a crest %.1f m up)" % [under[0][1], dunes[0]["height"]])
	var joins := 0
	var cut := 0.0   # the most any dune stands where its sand meets another surface
	for stretch: Dictionary in ground._stretches:
		if stretch["rule"]["id"] == "dunes":
			for edge: float in [stretch["from"], stretch["to"]]:
				if is_finite(edge):
					joins += 1
					for k in range(-40, 41):
						cut = maxf(cut, ground.shape(edge + k * 0.25, false))
	var laid := _laid(ground, 7)
	_check(joins >= 2 and cut < 1.0 and laid[0] < 0.08 and laid[1], "no dune is cut off where the dunes meet other ground (%d joins), and there is no step anywhere (%.0f mm at most between columns)" % [joins, laid[0] * 1000.0])
	# six dunes at 25 km/h with a light foot: the buggy flat out digs itself into sand
	var from: float = dunes[0]["from"] - 20.0
	var to: float = dunes[5]["to"] + 20.0
	var drove := _cross(ground, from, to, 25.0, 0.5)
	_check(drove["trouble"] == "" and drove["slowest"] > 10.0 / 3.6, "the buggy crosses six dunes at 25 km/h with half throttle and never bogs (%.0f m in %.0f s, never slower than %.0f km/h)%s" % [
			to - from, drove["seconds"], drove["slowest"] * 3.6, "" if drove["trouble"] == "" else ": " + drove["trouble"]])
	_check(drove["bends"] == 0 and drove["breaks"] == 0 and drove["steepest"] > 25.0 and drove["steepest"] < 60.0,
			"and breaks nothing: no tyre, coilover, shaft or tube, nose down %.0f degrees at the most on the slip faces (hardest knock %.0f kN)" % [drove["steepest"], drove["hardest"] / 1000.0])


# The rolls every surface is made of: a crest or a hollow to about every unit of length, as before, but no
# longer at even distances and no longer level at every knot (which read as a row of even steps).
func _rolls_come_unevenly() -> void:
	var numbers := []
	for rolls: Callable in [TerrainDetail.rolling, TerrainDetail.noise]:   # as they are now, and as they were
		var low := INF
		var high := -INF
		var off := 0.0      # how far from the middle, on average
		var steep := 0.0    # the slope, on average
		var crests := PackedFloat64Array()
		var turns := 0      # crests and hollows
		var levels := 0     # places where the ground lies level
		var was_level := false
		var before := 0.0
		var slope_before := 0.0
		for k in 200000:
			var x := k * 0.01
			var here: float = rolls.call(x, 77)
			var slope := (here - before) / 0.01
			low = minf(low, here)
			high = maxf(high, here)
			off += absf(here - 0.5) / 200000.0
			steep += absf(slope) / 200000.0
			if k > 1:
				if slope_before > 0.0 and slope <= 0.0:
					crests.append(x)
				turns += int(slope_before * slope < 0.0)
				levels += int(absf(slope) < 0.03 and not was_level)
				was_level = absf(slope) < 0.03
			before = here
			slope_before = slope
		var whole := 0   # crests a whole number of lengths after the one before
		for k in range(1, crests.size()):
			whole += int(absf(crests[k] - crests[k - 1] - roundf(crests[k] - crests[k - 1])) < 0.03)
		numbers.append({ "low": low, "high": high, "off": off, "steep": steep, "crests": crests.size(), "turns": turns, "levels": levels, "whole": float(whole) / (crests.size() - 1) })
	var now: Dictionary = numbers[0]
	var was: Dictionary = numbers[1]
	_check(now["low"] >= 0.0 and now["high"] <= 1.0 and now["high"] - now["low"] > 0.98 and absf(now["off"] - was["off"]) < 0.05 * was["off"] and absf(now["steep"] - was["steep"]) < 0.05 * was["steep"] and absi(now["crests"] - was["crests"]) < 0.03 * was["crests"],
			"rolls are as tall, as steep and as many as they were (%d crests in 2000 lengths, %d before; %.3f from the middle on average, %.3f before)" % [now["crests"], was["crests"], now["off"], was["off"]])
	_check(now["whole"] < 0.2 and was["whole"] > 0.99, "but crest follows crest at uneven distances: %.0f%% of them a whole number of lengths after the one before, where all were" % (now["whole"] * 100.0))
	_check(now["levels"] < 1.05 * now["turns"] and was["levels"] > 1.3 * was["turns"], "and the ground lies level only at its crests and hollows (%d level places for %d of those; it was %d for %d: a step at every knot)" % [now["levels"], now["turns"], was["levels"], was["turns"]])


# The washouts the rules cut in dirt, on level ground with no map under them, where they fall by chance: 60 km of them.
func _washouts_are_washouts() -> void:
	var rule: Dictionary = _rules.surfaces.filter(func(surface: Dictionary) -> bool: return surface["id"] == "dirt")[0]
	var term: Dictionary = rule["detail"].filter(func(row: Dictionary) -> bool: return row["kind"] == "washouts")[0]
	var ice: Array = _rules.surfaces.filter(func(surface: Dictionary) -> bool: return surface["id"] == "ice")[0]["detail"]
	_check(ice.any(func(row: Dictionary) -> bool: return row["kind"] == "washouts") and _rules.surfaces.all(func(surface: Dictionary) -> bool: return surface["detail"].all(func(row: Dictionary) -> bool: return row["kind"] != "gullies")),
			"dirt and ice have washouts, and no surface has the old gullies")
	var far := 60000.0
	var lone := TerrainDetail.new([term], 4711)   # the washouts alone, without the rolls of the dirt they are cut in
	var washouts := lone.washouts(0.0, far)
	var every: float = far / washouts.size()
	_check(every > 0.6 * term["every"] and every < 1.6 * term["every"], "there is a washout to about every %.0f m on the whole (%d in %.0f km: one to %.0f m)" % [term["every"], washouts.size(), far / 1000.0, every])
	var gaps := PackedFloat64Array()
	var mean := 0.0
	var near := 0       # washouts within 30 m of the one before
	var swales := 0
	var ditches := 0
	var lopsided := 0   # ditches with one bank at least a third steeper than the other
	var widths := Vector2(INF, 0.0)
	var depths := Vector2(INF, 0.0)
	var narrowest_bed := INF
	var deep_for_wide := 0.0   # the most any is deep for its width from lip to lip
	var steepest := 0.0
	var deepest := 0.0
	var straightest := INF   # the least any ditch's bank is steeper at its steepest than from lip to toe
	var sharpest_end := 0.0  # the most any ditch's bank slopes in the gentler of its first and last tenth, against from lip to toe
	var shapes := {}
	var shoulders := 0
	for n in washouts.size():
		var washout := washouts[n]
		if n > 0:
			gaps.append(washout["at"] - washouts[n - 1]["at"])
			mean += gaps[n - 1] / (washouts.size() - 1)
			near += int(washout["from"] - washouts[n - 1]["to"] < 30.0)
		var wide: float = washout["lip_to"] - washout["lip"]
		widths = Vector2(minf(widths.x, wide), maxf(widths.y, wide))
		depths = Vector2(minf(depths.x, washout["depth"]), maxf(depths.y, washout["depth"]))
		narrowest_bed = minf(narrowest_bed, washout["toe_to"] - washout["toe"])
		deep_for_wide = maxf(deep_for_wide, washout["depth"] / wide)
		shapes["%.2f %.2f %.2f %.2f" % [wide, washout["depth"], washout["toe"] - washout["lip"], washout["lip_to"] - washout["toe_to"]]] = true
		var banks := [0.0, 0.0]   # the steepest 10 cm of the bank met first and of the one climbed out by
		var highest := -INF
		var x: float = washout["from"]
		while x < washout["to"]:
			var slope := (lone.height(x + 0.1) - lone.height(x)) / 0.1
			banks[0] = maxf(banks[0], -slope)
			banks[1] = maxf(banks[1], slope)
			deepest = maxf(deepest, -lone.height(x))
			highest = maxf(highest, lone.height(x) - lone.height(washout["from"]))
			x += 0.1
		steepest = maxf(steepest, maxf(banks[0], banks[1]))
		shoulders += int(highest > 0.01)
		swales += int(washout["swale"])
		if washout["swale"]:
			continue
		ditches += 1
		lopsided += int(maxf(banks[0], banks[1]) > 1.33 * minf(banks[0], banks[1]))
		for side in 2:
			var lip: float = washout["lip"] if side == 0 else washout["lip_to"]
			var toe: float = washout["toe"] if side == 0 else washout["toe_to"]
			var fall: float = (lone.height(lip) - lone.height(toe)) / absf(toe - lip)   # the bank's slope from lip to toe
			straightest = minf(straightest, banks[side] / fall)
			sharpest_end = maxf(sharpest_end, minf(absf(lone.height(lip) - lone.height(lerpf(lip, toe, 0.1))), absf(lone.height(toe) - lone.height(lerpf(lip, toe, 0.9)))) / (0.1 * absf(toe - lip)) / fall)
	var spread := 0.0
	for gap in gaps:
		spread += (gap - mean) ** 2 / gaps.size()
	gaps.sort()
	_check(gaps[0] < 0.1 * term["every"] and gaps[gaps.size() - 1] > 4.0 * term["every"] and sqrt(spread) > mean and near > 0.15 * washouts.size(),
			"they come in groups, not at even distances: from %.0f m to %.0f m from one to the next (half of them within %.0f m), and %d of the %d within 30 m of the one before" % [gaps[0], gaps[gaps.size() - 1], gaps[gaps.size() / 2], near, washouts.size()])
	_check(shapes.size() == washouts.size(), "no two have the same shape (%d widths, depths and banks among %d)" % [shapes.size(), washouts.size()])
	_check(widths.x >= Washouts.DITCH_WIDE.x * term["width"] - 0.01 and widths.y <= Washouts.SWALE_WIDE.y * term["width"] + 0.01 and depths.y <= Washouts.DITCH_DEEP.y * term["depth"] and depths.x > 0.1
			and deepest > term["depth"] and deepest <= Washouts.deepest(term) and TerrainDetail.tallest([term], 1.0, 1.0) == Washouts.deepest(term),
			"they are %.1f to %.1f m from lip to lip and %.2f to %.2f m deep; with the hollow it lies in the deepest is %.2f m down (the rules allow %.2f)" % [widths.x, widths.y, depths.x, depths.y, deepest, Washouts.deepest(term)])
	_check(rad_to_deg(atan(steepest)) <= term["steepest_deg"] + 0.01 and rad_to_deg(atan(steepest)) > term["steepest_deg"] - 3.0 and deep_for_wide < 0.15,
			"none is deep or steep out of all proportion to its width: the deepest for its width is a %.0fth as deep as it is wide, and the steepest bank is %.1f degrees (the rules allow %.0f)" % [1.0 / deep_for_wide, rad_to_deg(atan(steepest)), term["steepest_deg"]])
	_check(straightest > 1.3 and sharpest_end < 0.5 and narrowest_bed > 0.5, "none is a straight-sided V: every bank is at least %.2f times steeper at its steepest than from lip to toe and eases off at its lip or its toe (to %.2f of that at the most in its first or last tenth), and every bed is at least %.1f m across" % [straightest, sharpest_end, narrowest_bed])
	_check(lopsided > 0.5 * ditches and swales > 0.15 * washouts.size() and swales < 0.4 * washouts.size() and shoulders > 0.2 * washouts.size() and shoulders < 0.8 * washouts.size(),
			"%d of the %d ditches have a cut bank a third steeper than the other; %d more are wide shallow swales; %d have a shoulder at a lip" % [lopsided, ditches, swales, shoulders])
	var again := TerrainDetail.new([term], 4711).washouts(0.0, 3000.0)
	var other := TerrainDetail.new([term], 4712).washouts(0.0, 3000.0)
	var at: float = washouts[0]["at"]
	_check(again.size() > 0 and again[0]["at"] == at and again[0]["depth"] == washouts[0]["depth"] and (other.is_empty() or other[0]["at"] != at) and lone.height(at) == TerrainDetail.new([term], 4711).height(at),
			"the same route always has the same washouts, and another route has its own")
	var ditch: Dictionary = washouts.filter(func(washout: Dictionary) -> bool: return not washout["swale"])[0]
	var swale: Dictionary = washouts.filter(func(washout: Dictionary) -> bool: return washout["swale"])[0]
	_check(lone.height(at, 1.0, 1.0, 0.0) == 0.0 and is_equal_approx(lone.height(at, 1.0, 1.0, 2.0), 2.0 * lone.height(at)) and lone.bed(ditch["at"]) == term["bed"]["thickness"] and lone.bed(ditch["lip"]) == 0.0
			and lone.bed(swale["at"]) == 0.0 and lone.bed_soil() == "creek_bed",
			"Humps on the tuning panel makes them deeper or does away with them; %.2f m of creek bed lies on a ditch's bed, none at its lip and none in a swale" % lone.bed(ditch["at"]))
	var old := TerrainDetail.new([{ "kind": "gullies", "depth": 0.5, "width": 5, "every": 150, "chance": 0.5 }], 4711).washouts(0.0, far)
	_check(absf(old.size() - washouts.size()) < 0.3 * washouts.size(), "a ground file that still asks for gullies gets washouts (%d in %.0f km)" % [old.size(), far / 1000.0])


# On a route the washouts lie where water would run: at the bottoms of the dips in the map's own ground and
# where its creek lines cross. East from west of Alice Springs along 23.95 S, south of the MacDonnell Ranges.
func _washouts_lie_where_water_runs() -> void:
	var ground := _ground([[132.6, -23.95], [134.6, -23.95]])
	var far := ground.end_x
	var runs := ground.water_runs(0.0, far)
	var in_dips := 0     # places water runs that are the lowest ground for 100 m either way
	for n in runs.size() / 2:
		var x := runs[2 * n]
		in_dips += int(ground._smooth(x) < ground._smooth(x - 100.0) and ground._smooth(x) < ground._smooth(x + 100.0))
	var washouts: Array[Dictionary] = []
	var dirt := 0.0
	for stretch: Dictionary in ground._stretches:
		if stretch["rule"]["id"] == "dirt":
			dirt += maxf(minf(far, stretch["to"]) - maxf(0.0, stretch["from"]), 0.0)
			washouts.append_array(stretch["detail"].washouts(maxf(0.0, stretch["from"]), minf(far, stretch["to"])))
	var by_water := 0
	var deepest := 0.0
	for washout in washouts:
		var nearest := INF
		for n in runs.size() / 2:
			nearest = minf(nearest, absf(runs[2 * n] - washout["at"]))
		by_water += int(nearest < 40.0)
		deepest = maxf(deepest, washout["depth"])
	_check(runs.size() / 2 > 20 and in_dips > 0.8 * runs.size() / 2 and ground.water_runs(1000.0, 2000.0) == ground.water_runs(0.0, 3000.0).slice(ground.water_runs(0.0, 1000.0).size(), ground.water_runs(0.0, 2000.0).size()),
			"water runs across the route at %d places in %.0f km of driving, %d of them the bottom of a dip in the map's own ground; asked for a part of the route, the same places are found" % [runs.size() / 2, far / 1000.0, in_dips])
	_check(washouts.size() > 20 and by_water > 0.8 * washouts.size() and dirt / washouts.size() > 300.0,
			"%d of its %d washouts lie within 40 m of one of those places; the rest are strays (a washout to %.0f m of dirt on the whole)" % [by_water, washouts.size(), dirt / washouts.size()])
	# a creek line with no dip to run in gets a washout too
	var country := _map.country()
	var creeks := 0
	for n in runs.size() / 2:
		var place := ground.on_map(runs[2 * n])
		creeks += int(country.creek_at(place[0], place[1]) >= RouteGround.CREEK_LEAST)
	_check(country.creek_at(ALICE[0], ALICE[1]) > 0.1 and country.creek_at(137.5, -25.5) == 0.0 and creeks > 0, "the map's creek lines are read (the Todd runs through Alice Springs, nothing through the dunes of the Simpson), and %d of the places are on one" % creeks)
	# three washouts in a row, driven
	var first := 0
	while first + 2 < washouts.size() - 1 and (washouts[first + 2]["at"] - washouts[first]["at"] > 900.0 or washouts[first]["swale"] or washouts[first]["depth"] < 0.4):
		first += 1
	var from: float = washouts[first]["from"] - 40.0
	var to: float = washouts[first + 2]["to"] + 40.0
	var bed: Array = ground.stack(washouts[first]["at"], 0.0)
	_check(_soils.ids[bed[0][0]] == "creek_bed" and bed[0][1] < 0.3 and _soils.ids[bed[1][0]] == "red_dirt" and _soils.ids[ground.stack(washouts[first]["lip"], 0.0)[0][0]] == "red_dirt",
			"a washout's bed is creek bed (%.2f m of it) over the dirt it is cut in; its banks are dirt" % bed[0][1])
	for kmh: float in [12.0, 30.0]:
		var drove := _cross(ground, from, to, kmh, 1.0)
		_check(drove["trouble"] == "" and drove["bends"] == 0 and drove["breaks"] == 0 and drove["slowest"] > 0.5 * kmh / 3.6,
				"the buggy crosses three washouts in a row (%.2f, %.2f and %.2f m deep) at %.0f km/h and breaks nothing (%.0f m in %.0f s, never slower than %.0f km/h, hardest knock %.0f kN)%s" % [
				washouts[first]["depth"], washouts[first + 1]["depth"], washouts[first + 2]["depth"], kmh, to - from, drove["seconds"], drove["slowest"] * 3.6, drove["hardest"] / 1000.0, "" if drove["trouble"] == "" else ": " + drove["trouble"]])


# The dunes in a stretch of ground, from its shape (metres above the flat at x): each { from, to (its feet),
# crest, height, up, down (the steepest 25 cm of its climb and of its slip face, in degrees) }. Ground lower
# than `flat` metres is the flat between dunes, ripples and all.
# In wet country the washouts that water runs to hold it: creeks to ford. In the desert nearly all are dry beds.
func _creeks_hold_water() -> void:
	var wet := _ground([[145.6, -17.2], [146.0, -18.2]])     # the wet tropics behind Cairns
	var dry := _ground([ALICE, [134.19, -19.65]])             # north from Alice Springs
	var shares := PackedFloat64Array()
	for ground: RouteGround in [wet, dry]:
		var washouts: Array[Dictionary] = []
		for stretch in ground._stretches:
			if not stretch.has("river") and not stretch["rule"]["ford"]:
				washouts.append_array(stretch["detail"].washouts(maxf(stretch["from"], 0.0), minf(stretch["to"], ground.end_x)))
		var creeks: Array[Dictionary] = []
		for pool in ground.pools_between(0.0, ground.end_x):
			if not ground.water.has(pool):
				creeks.append(pool)
		shares.append(float(creeks.size()) / maxf(washouts.size(), 1.0))
		var sound := true
		var shallowest := INF
		var deepest := 0.0
		for pool in creeks:
			var mid: float = 0.5 * (pool["from"] + pool["to"])
			var held := {}
			for washout in washouts:
				if mid > washout["from"] and mid < washout["to"]:
					held = washout
			# in a washout that water runs to, not a swale, from bank to bank and under both its lips
			sound = sound and not held.is_empty() and held["runs"] > 0.0 and not held["swale"] and pool["from"] >= held["from"] - 0.2 and pool["to"] <= held["to"] + 0.2
			if held.is_empty():
				continue
			sound = sound and pool["level"] < ground.height(held["lip"]) and pool["level"] < ground.height(held["lip_to"])
			sound = sound and ground.height(pool["from"] - 0.3) >= pool["level"] - 0.05 and ground.height(pool["to"] + 0.3) >= pool["level"] - 0.05
			var depth := 0.0
			var x: float = pool["from"]
			while x < pool["to"]:
				depth = maxf(depth, pool["level"] - ground.height(x))
				x += 0.1
			shallowest = minf(shallowest, depth)
			deepest = maxf(deepest, depth)
		if ground == wet:
			_check(creeks.size() >= 3 and sound and shallowest >= RouteGround.LEAST_WATER and deepest <= RouteGround.CREEK_DEEPEST + 0.15,
					"in the wet tropics %d of %d washouts hold a creek, each in a washout that water runs to, from bank to bank and under its lips, %.2f to %.2f m deep: all can be forded" % [creeks.size(), washouts.size(), shallowest, deepest])
			# asked for a piece of the drive at a time, the same creeks are found, and again once the ground has been retuned
			var piecemeal: Array[Dictionary] = []
			var x := 0.0
			while x < ground.end_x:
				for pool in ground.pools_between(x, x + 99.999):
					if not ground.water.has(pool) and not piecemeal.has(pool):
						piecemeal.append(pool)
				x += 100.0
			ground.retuned()
			var again: Array[Dictionary] = []
			for pool in ground.pools_between(0.0, ground.end_x):
				if not ground.water.has(pool):
					again.append(pool)
			_check(piecemeal == creeks and again == creeks and ground.pool_at(0.5 * (creeks[0]["from"] + creeks[0]["to"])) == creeks[0] and ground.pool_at(creeks[0]["from"] - 3.0).is_empty(),
					"looked for a stretch at a time the same creeks are found, and the same again after the ground is retuned; the pool over a place is found by the place")
		else:
			_check(sound, "the desert's few creeks lie as soundly (%d of %d washouts)" % [creeks.size(), washouts.size()])
	_check(shares[0] > 0.25 and shares[1] < 0.15 and shares[0] > 2.0 * shares[1], "wet country has creeks and the desert dry beds: %d%% of washouts hold water behind Cairns, %d%% north of Alice Springs" % [roundi(shares[0] * 100.0), roundi(shares[1] * 100.0)])


func _dunes(shape: Callable, from: float, to: float, flat: float = 0.3) -> Array[Dictionary]:
	const STEP := 0.25
	var found: Array[Dictionary] = []
	var dune := {}
	var before: float = shape.call(from)
	var x := from
	while x < to:
		x += STEP
		var here: float = shape.call(x)
		if dune.is_empty() and before < flat and here >= flat:
			dune = { "from": x - STEP, "crest": x, "height": here, "up": 0.0, "down": 0.0 }
		if not dune.is_empty():
			var slope := rad_to_deg(atan((here - before) / STEP))
			dune["up"] = maxf(dune["up"], slope)
			dune["down"] = maxf(dune["down"], -slope)
			if here > dune["height"]:
				dune["height"] = here
				dune["crest"] = x
			if here < flat:
				dune["to"] = x
				found.append(dune)
				dune = {}
		before = here
	return found


# The starting buggy driven over a route's ground from `from` to `to` in four wheel drive at `kmh`, the
# driver's foot never further down than `foot`: { trouble ("" if none), seconds, slowest (m/s, once under
# way), steepest (the most it pitched, degrees), bends, breaks, hardest (N) }.
func _cross(ground: RouteGround, from: float, to: float, kmh: float, foot: float) -> Dictionary:
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	var stream := GroundStream.new(sim, ground)
	stream.load_all_around(from)
	sim.place_rig(RigPhysics.spec(rig), from)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_four_wheel_drive(true)
	sim.step_fixed(240)
	var blows := Blows.new(sim, [rig])
	var target := kmh / 3.6
	var stuck_for := 0.0
	var out := { "trouble": "", "slowest": INF, "steepest": 0.0 }
	while out["trouble"] == "":
		var bodies := sim.rig_bodies()
		var speed: float = sim.rig_readings()["speed"]
		if bodies[0] > to:
			break
		out["steepest"] = maxf(out["steepest"], absf(rad_to_deg(bodies[2])))
		if bodies[0] > from + 20.0:
			out["slowest"] = minf(out["slowest"], speed)
		stuck_for = stuck_for + 0.1 if absf(speed) < 0.15 else 0.0
		if absf(rad_to_deg(bodies[2])) > 100.0:
			out["trouble"] = "rolled over at %.0f m" % bodies[0]
		elif stuck_for > 8.0:
			out["trouble"] = "stuck at %.0f m" % bodies[0]
		elif sim.time() > 600.0:
			out["trouble"] = "only got to %.0f m in %.0f s" % [bodies[0], sim.time()]
		sim.set_drive(clampf((target - speed) * 0.6, 0.0, foot), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
		for k in 12:
			blows.hold()
			sim.step_fixed(1)
			blows.take()
		stream.update(bodies[0])
	out.merge({ "seconds": sim.time(), "bends": blows.bends, "breaks": blows.breaks, "hardest": blows.hardest })
	return out


# A pack is offered only once its maps are built; a pack may draw the soils its own way, and the looks go
# back when the game turns to another pack; Hawaii's ground, which can be read before its maps are there.
func _packs_and_their_looks() -> void:
	var listed: Array = JsonFile.read(MapData.PACKS)["packs"]
	var offered := MapData.packs()
	var built := 0
	var right := true
	for pack: String in listed:
		var has_maps := FileAccess.file_exists(MapData.path_of(pack))
		built += int(has_maps)
		right = right and (pack in offered) == has_maps
	_check("hawaii" in listed and right and offered.size() == built and built >= 2,
			"of the %d packs listed (%s) the game offers the %d whose maps are built (%s)" % [listed.size(), ", ".join(listed), built, ", ".join(offered)])
	# looks
	var book: Array = JsonFile.read("res://data/soils.json")["soils"]
	var sand := _soils.index_of("dry_sand")
	var orange: String = book[sand]["look"]["light"]
	var as_book := func() -> bool:
		for soil in _soils.ids.size():
			if _soils.looks[soil] != book[soil]["look"]:
				return false
		return true
	_check(as_book.call(), "with no pack's looks every soil is drawn as soils.json has it (sand %s)" % orange)
	var north := RouteRules.load_file("res://data/route_ground.json", _soils, MapData.path_of("north_america").get_base_dir().path_join("ground.json"))
	_soils.use_looks(north.looks)
	var tan: String = _soils.looks[sand]["light"]
	_check(tan != orange and tan == north.looks["dry_sand"]["light"] and _soils.looks[sand]["pattern"] == book[sand]["look"]["pattern"]
			and _soils.looks[_soils.index_of("rock")] == book[_soils.index_of("rock")]["look"],
			"North America draws sand its own tan (%s), with the grain the sand has everywhere, and leaves the other soils alone" % tan)
	var hawaii := RouteRules.load_file("res://data/route_ground.json", _soils, MapData.path_of("hawaii").get_base_dir().path_join("ground.json"))
	_soils.use_looks(hawaii.looks)
	var known := true
	for look in _soils.looks:
		known = known and GroundView.PATTERNS.has(look["pattern"]) and Color.html_is_valid(String(look["light"])) and Color.html_is_valid(String(look["dark"])) and look["grain_m"] > 0.0
	var coral := Color(String(_soils.looks[sand]["light"]))
	var basalt := Color(String(_soils.looks[_soils.index_of("rock")]["light"]))
	_check(known and _soils.looks[sand]["light"] != tan and coral.get_luminance() > 0.8 and coral.s < 0.25 and basalt.get_luminance() < 0.35 and hawaii.looks.size() >= 3,
			"Hawaii's looks take North America's place: pale coral sand (%s), dark basalt (%s), every look one the ground shader can draw" % [_soils.looks[sand]["light"], _soils.looks[_soils.index_of("rock")]["light"]])
	var beach: Dictionary
	for surface in hawaii.surfaces:
		if surface["id"] == "sand":
			beach = surface
	_check(hawaii.game_m_per_real_km == 400.0 and is_equal_approx(hawaii.height_scale, 0.4) and absf(hawaii.driven_slope_deg(100.0) - rad_to_deg(atan(0.1))) < 1e-4
			and hawaii.shortest_stretch_m == 12.0 and _rules.shortest_stretch_m == 30.0 and beach["name"] == "Beach sand" and _soils.ids[beach["top_soil"]] == "dry_sand",
			"Hawaii is driven at %d m to the km with heights x %.1f, so a real slope of 1 in 10 is driven as 1 in 10 (%.1f degrees); its sand is beach" % [
			roundi(hawaii.game_m_per_real_km), hawaii.height_scale, hawaii.driven_slope_deg(100.0)])
	# a route is read off a fine map as finely as the map is drawn
	var fine := MapData.new()
	fine.north = 22.4
	fine.south = 18.8
	fine.height = 9830   # Hawaii's box at about 40 m a pixel
	var on_fine := RouteSurvey.new(Route.new(), fine)
	var on_australia := RouteSurvey.new(Route.new(), _map)
	var on_north := RouteSurvey.new(Route.new(), MapData.load_pack("north_america"))
	_check(absf(on_fine._height_step_km - 0.0407) < 0.001 and on_fine._surface_step_km == on_fine._height_step_km
			and on_australia._height_step_km == RouteSurvey.HEIGHT_STEP_KM and on_australia._surface_step_km == RouteSurvey.SURFACE_STEP_KM
			and on_north._height_step_km == RouteSurvey.HEIGHT_STEP_KM and on_north._surface_step_km == RouteSurvey.SURFACE_STEP_KM,
			"a route over a map of 40 m pixels is read every %.0f m, heights and surfaces; over the continents every 250 m and 50 m as before" % (on_fine._height_step_km * 1000.0))
	_soils.use_looks(_rules.looks)   # Australia, which has none of its own
	_check(as_book.call() and _soils.looks[sand]["light"] == orange, "and back on Australia the soils are drawn as before (sand %s)" % orange)


# The second continent: its map in sheets, its own ground, a route planned, surveyed and driven, and no
# more of the map held in memory than the sheets' limits allow.
func _north_america() -> void:
	_check("north_america" in MapData.packs() and MapData.packs()[0] == "australia", "the game has its continents: %s" % ", ".join(MapData.packs()))
	var began := Time.get_ticks_msec()
	var map := MapData.load_pack("north_america")
	_check(map.is_ready() and map.name == "North America" and map.pack == "north_america" and Time.get_ticks_msec() - began < 1000,
			"North America's maps open (%d x %d, in %d ms: no sheet is read until it is wanted)" % [map.width, map.height, Time.get_ticks_msec() - began])
	var denali := map.height_at(-151.007, 63.069)
	_check(denali > 5500.0 and denali < 6250.0 and map.surface_names[map.surface_at(-151.007, 63.069)] == "ice", "Denali stands about 6,190 m, under ice (%.0f m on the map's half-kilometre pixels)" % denali)
	var badwater := map.height_at(-116.83, 36.24)
	_check(badwater < -50.0 and badwater > -100.0, "Death Valley lies below the sea (%.0f m)" % badwater)
	_check(map.surface_names[map.surface_at(-87.5, 47.7)] == "water" and absf(map.height_at(-87.5, 47.7) - 183.0) < 5.0, "Lake Superior is water, 183 m up (%.0f m)" % map.height_at(-87.5, 47.7))
	_check(map.surface_names[map.surface_at(-85.0, 60.0)] == "sea" and map.height_at(-85.0, 60.0) == 0.0, "Hudson Bay is sea, and level")
	_check(map.nearest_place(-105.0, 39.7)["name"] == "Denver", "the nearest town to 39.7 N 105.0 W is Denver")
	_check(map.names().words.size() > 20000 and map.names().words.has("Mississippi River"), "the map has its names (%d)" % map.names().words.size())
	_names_looked_up(map, "North America")
	_check(MapData.gps(-104.99, 39.74) == "39°44.4'N 104°59.4'W", "a place there is written north and west (%s)" % MapData.gps(-104.99, 39.74))
	# its own ground
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, map.beside("ground.json"))
	var by_value := rules.for_map(map)
	var dirt: Dictionary = by_value[map.surface_names.find("dirt")]
	var ice: Dictionary = by_value[map.surface_names.find("ice")]
	var red: Dictionary = _rules.for_map(_map)[_map.surface_names.find("dirt")]
	_check(dirt["name"] == "Dirt" and _soils.ids[dirt["top_soil"]] == "loam" and red["name"] == "Red dirt" and _soils.ids[red["top_soil"]] == "red_dirt",
			"North America's dirt is brown loam; Australia's is still red")
	_check(_soils.ids[ice["top_soil"]] == "snow" and by_value.size() == map.surface_names.size(), "every surface on the map has its rule, and ice lies under snow")
	var dunes: Dictionary = rules.surfaces.filter(func(surface: Dictionary) -> bool: return surface["id"] == "dunes")[0]
	_check(_soils.ids[dunes["top_soil"]] == "dry_sand" and dunes["thickness"][rules.soil_order.find(_soils.index_of("loam"))] > 0.0 and dunes["thickness"][rules.soil_order.find(_soils.index_of("red_dirt"))] == 0.0,
			"North America's dunes are sand over loam, with no red dirt under them")
	# a route across the high plains east of Denver
	var route := _route([[-104.6, 39.7], [-102.0, 39.5]])
	var survey := RouteSurvey.new(route, map)
	var summary := survey.summary()
	_check(absf(summary["length_km"] - 224.0) < 3.0 and summary["lowest_m"] > 1000.0 and summary["highest_m"] < 1900.0 and summary["km_by_surface"][map.surface_names.find("dirt")] > 200.0,
			"a route east from Denver is surveyed: %.0f km over the high plains, %.0f to %.0f m" % [summary["length_km"], summary["lowest_m"], summary["highest_m"]])
	var ground := RouteGround.new(survey, map, rules)
	var top: Array = ground.stack(500.0, ground.height(500.0))
	_check(ground.place_name(500.0) == "Dirt" and _soils.ids[top[0][0]] == "loam" and _soils.ids[top[top.size() - 1][0]] == "rock", "its ground is loam over rock")
	var laid := _laid(ground, 7)
	_check(laid[0] < 0.08 and laid[1], "with no step in it (the biggest rise between columns is %.0f mm) and soil down to bedrock in every column of %d looked at" % [laid[0] * 1000.0, laid[2]])
	var drove := _drive(ground, 1000.0)
	_check(drove[0] == "", "the buggy drives the first kilometre of it (over %s)%s" % [drove[1], "" if drove[0] == "" else ": " + drove[0]])
	var beside := ground.beside()
	var north := beside.place(2000.0, beside.out_at(10.0))
	_check(north[1] > 39.7 and beside.colour(north[0], north[1]).get_luminance() > 0.05, "and has the map's land beside it")
	# up the Kahiltna Glacier under Denali
	var glacier := RouteGround.new(RouteSurvey.new(_route([[-151.2, 62.95], [-151.05, 63.03]]), map), map, rules)
	var on_ice: Array = glacier.stack(300.0, glacier.height(300.0))
	_check(glacier.place_name(300.0) == "Snow and ice" and _soils.ids[on_ice[0][0]] == "snow" and _soils.ids[on_ice[1][0]] == "ice", "a route on a glacier is snow over ice")
	# from the sea at Anchorage up onto Denali: sea, water, mud, dirt, rock and ice, and every join between them
	var climb := RouteGround.new(RouteSurvey.new(_route([[-149.9, 61.2], [-151.0, 63.07]]), map), map, rules)
	laid = _laid(climb, 5)
	_check(laid[1] and laid[2] > 20000, "where snow and ice run into mud, sand or water the ground still goes down to bedrock (%d columns looked at)" % laid[2])
	# the whole map looked at: what is held stays within the sheets' limits
	began = Time.get_ticks_msec()
	var reads := 0
	for j in 45:
		for i in 80:
			var lon := lerpf(map.west, map.east, (i + 0.5) / 80.0)
			var lat := lerpf(map.north, map.south, (j + 0.5) / 45.0)
			map.height_at(lon, lat)
			map.surface_at(lon, lat)
			map.land_colour(lon, lat)
	var held := 0.0
	var within := true
	var whole := 0.0
	for layer in map.layers():
		held += layer.held_mb()
		reads += layer.loads
		whole += layer.width * layer.height * layer.bytes / 1048576.0
		within = within and layer.held_mb() <= layer.most_mb()
	_check(within and held < 320.0 and reads > 100, "3,600 places right across the continent: %d sheets were read, and %.0f MB of the map's %.0f MB is held, each layer within its limit (%d ms)" % [
			reads, held, whole, Time.get_ticks_msec() - began])
	var again := map.height_at(-151.007, 63.069)
	_check(again == denali, "and a place whose sheet was let go reads the same when it is wanted again")


# Past the end of a route the ground carries straight on over the real land. At the sea and at the map's edge
# the way turns and carries on: travel does not run out of land, and the driven ground and the land drawn
# beside it are always the same land.
func _the_drive_carries_on_past_the_end() -> void:
	var began := Time.get_ticks_msec()
	var ground := _ground([[144.0, -34.5], [145.5, -34.5]])  # east across the Hay plain; the line runs on to the Tasman Sea
	var took := Time.get_ticks_msec() - began
	var m_per_km := _rules.game_m_per_real_km
	var turns := ground.turns()
	var past := (turns[0] if turns.size() > 0 else ground.far_x()) - ground.end_x   # straight on, as far as the coast
	_check(past > 400.0 * m_per_km and past < 800.0 * m_per_km and took < 3000, "a route east from Hay carries straight on %d km past its end, to the coast (worked out in %d ms)" % [roundi(past / m_per_km), took])
	var lowest := INF
	var highest := -INF
	var off_map := 0.0
	var off_line := 0.0
	for k in range(1, 200):
		var x := ground.end_x + past * k / 200.0
		var smooth := ground.height(x) - ground.shape(x)
		lowest = minf(lowest, smooth)
		highest = maxf(highest, smooth)
		var place := ground.place_of(x)
		if _map.river_at(place["lon"], place["lat"]).x == INF:   # by a river the land is cut to its banks
			off_map = maxf(off_map, absf(smooth - _map.height_at(place["lon"], place["lat"]) * _rules.height_scale))
		off_line = maxf(off_line, absf(place["lat"] + 34.5))
		var beside := ground.beside().place(x, 0.0)
		off_line = maxf(off_line, MapData.distance_km(place["lon"], place["lat"], beside[0], beside[1]))
	_check(highest - lowest > 100.0 * _rules.height_scale and off_map < 0.001, "the ground past the end is the map's real land, not a flat (it climbs %d m over the ranges)" % roundi((highest - lowest) / _rules.height_scale))
	_check(off_line < 0.001, "it runs straight on the way the last leg was going, and the land drawn beside it is the land there")
	var step := 0.0
	for k in range(-40, 40):
		step = maxf(step, absf(ground.height(ground.end_x + (k + 1) * 0.25) - ground.height(ground.end_x + k * 0.25)))
	_check(step < 0.5, "there is no step in the ground where the route ends (most %.2f m in 25 cm)" % step)
	var spot := ground.place_of(ground.end_x + 0.37 * past)
	_check(absf(ground.x_of(spot) - (ground.end_x + 0.37 * past)) < 0.5 and ground.progress(ground.end_x + 0.37 * past).contains("past the end"), "a place past the end is found again, and the drive says how far past it is")
	# at the coast the way turns from the sea and carries on over the land
	var on := ground.far_x() - ground.end_x
	var wet_most := _wettest(ground, turns[0] - 2000.0, turns[0] + 30000.0) if turns.size() > 0 else INF
	var round_turn := 0.0
	for k in range(-40, 40):
		round_turn = maxf(round_turn, absf(ground.height(turns[0] + (k + 1) * 0.25) - ground.height(turns[0] + k * 0.25)))
	_check(turns.size() > 0 and on >= RouteGround.ONWARD_MOST_M - 0.2 * m_per_km and wet_most <= RouteGround.ONWARD_CROSSING_M + 0.2 * m_per_km and round_turn < 0.5
			and not ground.progress(turns[0] + 5000.0).contains("stops"),
			"at the sea the land does not stop: the way turns from it and carries on, %d km in all, with no step at the turn and no water on it wider than is crossed (%d m)" % [roundi(on / m_per_km), roundi(wet_most)])
	var spot_on := ground.place_of(turns[0] + 12345.0)
	_check(absf(ground.x_of(spot_on) - (turns[0] + 12345.0)) < 0.5, "a place past a turn is found again")
	_check(_apart(ground, ground.end_x - 2000.0, ground.end_x + 150000.0, 61.0) < 0.001, "all the way the land drawn beside the drive is the land that is driven, turns and all")
	# where the way is known no further, and before the start, the last of the land lies on for good, driven and drawn alike
	var beyond := ground.far_x() + 5000.0
	var last := ground.beside().place(ground.far_x(), 0.0)
	var after := ground.beside().place(beyond, 0.0)
	_check(ground.progress(beyond).contains("The end of the way") and absf(ground.height(beyond) - ground.shape(beyond) - (ground.height(beyond + 800.0) - ground.shape(beyond + 800.0))) < 0.001
			and MapData.distance_km(last[0], last[1], after[0], after[1]) < 0.001 and _apart(ground, ground.far_x() - 500.0, beyond, 37.0) < 0.001,
			"past the last of the way the ground lies level, and so does the land drawn beside it: no wall stands across the drive")
	var back := ground.near_x()
	var behind := ground.place_of(0.5 * back)
	_check(back < -10.0 * m_per_km and absf(behind["lat"] + 34.5) < 1e-6 and behind["lon"] < 144.0
			and absf(ground.height(0.5 * back) - ground.shape(0.5 * back) - _map.height_at(behind["lon"], behind["lat"]) * _rules.height_scale) < 0.5
			and _apart(ground, back - 3000.0, 100.0, 53.0) < 0.001 and absf(ground.x_of(behind) - 0.5 * back) < 0.5,
			"before the start the drive carries straight back over the real land (%d km), a place there is found again, and further back than that both lie level" % roundi(-back / m_per_km))
	began = Time.get_ticks_msec()
	var long := _ground([[117.0, -26.0], [117.5, -26.0]])  # east from the Murchison: right across the continent
	took = Time.get_ticks_msec() - began
	_check(long.far_x() - long.end_x > 2500.0 * m_per_km and took < 5000, "a line right across Australia is worked out too (%d km in %d ms)" % [roundi((long.far_x() - long.end_x) / m_per_km), took])
	# a route that ends on the shore with the sea ahead, as it was reported on the island of Hawai'i
	var hawaii := MapData.load_pack("hawaii")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, hawaii.beside("ground.json"))
	rules.game_m_per_real_km = 1000.0
	var shore := RouteGround.new(RouteSurvey.new(_route([[-155.90, 19.75], [-156.02, 19.735]]), hawaii, rules), hawaii, rules)
	var worst := 0.0
	var climbs := 0.0
	var x := shore.end_x
	while x < shore.end_x + 120000.0:
		var at := shore.beside().place(x, 0.0)
		worst = maxf(worst, absf(shore.beside().height(at[0], at[1]) - (shore.height(x) - shore.shape(x))))
		climbs = maxf(climbs, shore.height(x) - shore.height(shore.end_x))
		x += 43.0
	_check(shore.turns().size() >= 2 and shore.far_x() - shore.end_x >= RouteGround.ONWARD_MOST_M - 200.0 and worst < 0.001
			and not shore.progress(shore.turns()[0] + 3000.0).contains("stops") and climbs > 100.0 * rules.height_scale,
			"a route that ends at the shore of Hawai'i turns along the land and carries on (%d turns in %d km), and nowhere does the land beside stand apart from the drive (%.3f m)" % [
			shore.turns().size(), roundi((shore.far_x() - shore.end_x) / 1000.0), worst])


# How far the smooth ground driven and the land drawn beside it at the drive stand apart at most, from one x to another.
func _apart(ground: RouteGround, from: float, to: float, every: float) -> float:
	var most := 0.0
	var x := from
	while x < to:
		var at := ground.beside().place(x, 0.0)
		most = maxf(most, absf(ground.beside().height(at[0], at[1]) - (ground.height(x) - ground.shape(x))))
		x += every
	return most


# The longest run of water (sea, lake or river) on the drive from one x to another, in game metres.
func _wettest(ground: RouteGround, from: float, to: float) -> float:
	var most := 0.0
	var run := 0.0
	var x := from
	while x < to:
		var place := ground.place_of(x)
		run = run + 10.0 if _surface(place["lon"], place["lat"]) in ["sea", "water"] else 0.0
		most = maxf(most, run)
		x += 10.0
	return most


# The ground of a route as the physics is given it, every `every`th chunk: [the biggest rise from one
# column to the next (m), whether every column has soil down to bedrock, how many columns were looked at].
# Whether x is on a barge's landing: a steel deck with a gate at its river end, which is a step and is meant to be.
func _on_a_landing(ground: RouteGround, x: float) -> bool:
	for river in ground.rivers:
		if (x >= river.near - 0.5 and x <= river.near + RiverCrossing.berth() + 0.5) or (x <= river.far + 0.5 and x >= river.far - RiverCrossing.berth() - 0.5):
			return true
	return false


func _laid(ground: RouteGround, every: int) -> Array:
	var rock := _soils.index_of("rock")
	var layers := RigSim.max_layers()
	var biggest_step := 0.0
	var sound := true
	var columns := 0
	for chunk in range(0, int(ground.end_x / (RigSim.chunk_columns() * RigSim.column_width())), every):
		var data := ground.chunk_columns(chunk)
		var tops: PackedFloat64Array = data["tops"]
		for k in tops.size():
			columns += 1
			if k > 0 and not _on_a_landing(ground, (chunk * tops.size() + k) * RigSim.column_width()):
				biggest_step = maxf(biggest_step, absf(tops[k] - tops[k - 1]))
			var last := -1
			for slot in layers:
				if data["materials"][k * layers + slot] != 255:
					last = slot
			sound = sound and last >= 0 and data["materials"][k * layers + last] == rock and data["thicknesses"][k * layers + last] == 0.0
	return [biggest_step, sound, columns]


# From the worst drought to the worst flood (RouteRules.water): in a flood every water rises and stands over
# the land that lies lower, as far as the land lets it; in a drought the lesser rivers dry up and the great
# ones run narrow. What grows stays where it grew.
func _drought_and_flood() -> void:
	var map := MapData.load_pack("north_america")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, map.beside("ground.json"))
	_check(map.floods(), "North America has a flood map")
	map.use_rivers(rules.game_m_per_real_km)
	# the Mississippi at Memphis: flat bottom land to the west, the city on its bluff to the east
	var memphis := [Vector2(-90.25, 35.10), Vector2(-90.02, 35.16)]
	var wiwili := [Vector2(-85.8102, 13.70), Vector2(-85.8102, 13.62)]   # the Rio Coco between hills
	rules.water = 0.0
	rules.wet(map)
	var bottom := Vector2(-90.21, 35.1104)
	var bluff := Vector2(-90.03, 35.1574)
	_check(map.flood_level_at(bottom.x, bottom.y) == -INF and map.wet_at(bottom.x, bottom.y) == 0.0 and map.wet_at(bottom.x, bottom.y, true) == 0.0,
			"as the map has its water, no flood stands anywhere")
	var wide := _wet_km(map, memphis)
	var narrow := _wet_km(map, wiwili)
	rules.water = 1.0
	rules.wet(map)
	var wide_flooded := _wet_km(map, memphis)
	var narrow_flooded := _wet_km(map, wiwili)
	_check(wide_flooded > wide + 6.0, "in the worst flood the Mississippi at Memphis spreads over the flat land beside it: %.1f km of a line across it under water, from %.1f" % [wide_flooded, wide])
	_check(narrow_flooded < narrow + 1.5, "the Rio Coco, held between hills, hardly widens: %.1f km from %.1f" % [narrow_flooded, narrow])
	_check(map.wet_at(bottom.x, bottom.y) >= MapData.SHORE and map.flood_depth_at(bottom.x, bottom.y) > 1.0 and map.wet_at(bluff.x, bluff.y) == 0.0 and map.flood_depth_at(bluff.x, bluff.y) < 0.0,
			"the bottom land west of the river is under %.1f m of water, the bluff the city stands on is dry" % map.flood_depth_at(bottom.x, bottom.y))
	_check(map.wet_at(bottom.x, bottom.y, true) == 0.0, "and the map's own water is still what it was, for what grows there")
	_check(absf(map.water_level_at(bottom.x, bottom.y) - map.flood_level_at(bottom.x, bottom.y)) < 0.001, "flood water stands at the flood's level")
	# the flood stands level: across the valley it nowhere steps
	for strength: float in [0.5, 1.0]:
		rules.water = strength
		rules.wet(map)
		var steepest := 0.0
		var lowest := INF
		var highest := -INF
		var last := NAN
		for k in 401:
			var place: Vector2 = memphis[0].lerp(memphis[1], k / 400.0)
			if map.wet_at(place.x, place.y) < MapData.SHORE:
				last = NAN
				continue
			var level := map.water_level_at(place.x, place.y)
			if not is_nan(last):
				steepest = maxf(steepest, absf(level - last))
			last = level
			lowest = minf(lowest, level)
			highest = maxf(highest, level)
		_check(steepest < 0.5 and highest - lowest < 4.0, "in a flood of strength %.1f the water across the valley stands between %.1f and %.1f m above the sea, with no step in it (%.2f m in 55 m at the most)" % [strength, lowest, highest, steepest])
	# a route across it
	rules.water = 0.0
	var route := _route([[-90.25, 35.10], [-90.02, 35.16]])
	var as_mapped := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	rules.water = 0.5
	var flooded := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var under := 0.0
	var deepest := 0.0
	var apart := 0.0
	var pools := flooded.pools_between(0.0, flooded.end_x)
	for n in pools.size():
		under += pools[n]["to"] - pools[n]["from"]
		if n > 0 and pools[n]["from"] - pools[n - 1]["to"] < 0.01 and not _in_river(flooded, pools[n]["from"] + 0.1) and not _in_river(flooded, pools[n - 1]["to"] - 0.1):
			apart = maxf(apart, absf(pools[n]["level"] - pools[n - 1]["level"]))
	var x := 0.0
	while x < flooded.end_x:
		var pool := flooded.pool_at(x)
		if not pool.is_empty() and not _in_river(flooded, x):
			deepest = maxf(deepest, pool["level"] - flooded.height(x))
		x += 0.5
	var under_mapped := 0.0
	for pool in as_mapped.pools_between(0.0, as_mapped.end_x):
		under_mapped += pool["to"] - pool["from"]
	_check(under > under_mapped + 300.0, "in half a flood a drive across the Mississippi has %.0f m more of its ground under water (%.0f m, from %.0f)" % [under - under_mapped, under, under_mapped])
	_check(deepest > 0.3 and deepest <= RouteGround.FLOOD_DEEPEST + 0.1, "flood water over the land is waded: %.2f m at the deepest" % deepest)
	_check(apart <= RouteGround.FLOOD_LEVEL_APART + 0.05, "it is laid as level pools that meet with hardly a step (%.2f m at the most)" % apart)
	var rose := true
	var barges := 0
	for river in flooded.rivers:
		if river.from < flooded.end_x:
			barges += 1
			rose = rose and river.level > as_mapped.rivers[0].level + 0.2
	_check(barges >= 1 and rose, "the river itself is still a barge's, its water higher than it was (%d barges)" % barges)
	var again := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	_check(again.pools_between(0.0, again.end_x) == pools, "the same flood lays the same water every time")
	# what grows there stays, with the water over it
	rules.water = 1.0
	var drowned := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var land := drowned.beside()
	var flora := Flora.shared(map)
	var grows := PackedFloat32Array()
	grows.resize(Flora.LOOK_ROOM)
	_check(flora != null and flora.look(bottom.x, bottom.y, grows) >= 0 and land.flooding() and land.water_over(bottom.x, bottom.y) > 0.1 and land.wet(bottom.x, bottom.y) >= MapData.SHORE and land.wet(bottom.x, bottom.y, true) < MapData.SHORE,
			"under the flood the bottom land still has what grows on it, with %.2f m of water over its foot as the ground is driven" % land.water_over(bottom.x, bottom.y))
	# a drought
	rules.water = -1.0
	var dry := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var widest := 0.0
	var widest_dry := 0.0
	for river in as_mapped.rivers:
		if river.from < as_mapped.end_x:
			widest = maxf(widest, river.to - river.from)
	for river in dry.rivers:
		if river.from < dry.end_x:
			widest_dry = maxf(widest_dry, river.to - river.from)
	_check(widest_dry > 0.0 and widest_dry < 0.7 * widest, "in the worst drought the Mississippi runs narrow but runs: %.0f m to cross, from %.0f" % [widest_dry, widest])
	var mid := as_mapped.rivers[0]
	_check(absf(dry.height(mid.from - 30.0) - as_mapped.height(mid.from - 30.0)) < 0.01, "and the land beside it is cut to its banks as it was")
	var stream_route := _route([[-96.05, 43.025], [-95.97, 42.985]])
	var stream := RouteGround.new(RouteSurvey.new(stream_route, map, rules), map, rules)
	var fords := 0
	for at in range(0, int(stream.end_x), 5):
		if stream.place_name(at) == "Ford":
			fords += 1
	_check(fords == 0 and stream.pools_between(0.0, stream.end_x).filter(func(pool: Dictionary) -> bool: return pool["to"] - pool["from"] > 20.0).is_empty(),
			"the lesser river south of Sioux Falls has dried up: no ford on the route")
	# and back as it was
	rules.water = 0.0
	var back := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	_check(back.pools_between(0.0, back.end_x) == as_mapped.pools_between(0.0, as_mapped.end_x) and back.rivers.size() == as_mapped.rivers.size() and map.water() == 0.0,
			"set back to the map's own water, a route is laid as it was before")
	# the setting is kept with the scale
	rules.water = 0.35
	var path := "user://route_check_scale.json"
	rules.save_tuning(path)
	var read := RouteRules.load_file("res://data/route_ground.json", _soils, map.beside("ground.json"))
	read.load_tuning(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(is_equal_approx(read.water, 0.35) and is_equal_approx(read.height_scale, rules.height_scale), "how wet the times are is kept with the map's scale")
	rules.water = 0.0
	rules.wet(map)
	for pack: String in ["australia", "hawaii"]:
		_check(MapData.load_pack(pack).floods(), "%s has a flood map" % pack.capitalize())


# How many km of a line from one place to another is water as the times are.
func _wet_km(map: MapData, line: Array) -> float:
	var wet := 0
	for k in 400:
		var place: Vector2 = line[0].lerp(line[1], (k + 0.5) / 400.0)
		if map.wet_at(place.x, place.y) >= MapData.SHORE:
			wet += 1
	var north: float = (line[1].y - line[0].y) * LandBeside.KM_PER_DEGREE
	var east: float = (line[1].x - line[0].x) * LandBeside.KM_PER_DEGREE * cos(deg_to_rad(line[0].y))
	return sqrt(north * north + east * east) * wet / 400.0


func _in_river(ground: RouteGround, x: float) -> bool:
	for river in ground.rivers:
		if river.holds(x):
			return true
	return false


func _route(points: Array) -> Route:
	var route := Route.new()
	for point: Array in points:
		route.add(point[0], point[1])
	return route


func _a_place_is_found_again() -> void:
	var ground := _ground([ADELAIDE, ALICE, DARWIN])
	var worst := 0.0
	for km: float in [0.4, 731.25, 1500.0, 2610.0]:
		var x := ground.x_at(km)
		worst = maxf(worst, absf(ground.x_of(ground.place_of(x)) - x))
	_check(worst < 0.01, "a spot on a route, kept as a place on the map, is found again at the same spot (%.1f mm off at worst)" % (worst * 1000.0))
	var other := _ground([ALICE, DARWIN])
	var spot := ground.place_of(ground.x_at(2000.0))
	var there := other.x_of(spot)
	var back := other.place_of(there)
	_check(MapData.distance_km(spot["lon"], spot["lat"], back["lon"], back["lat"]) < 0.001, "and on another route that runs through it")
	_check(is_nan(other.x_of(ground.place_of(ground.x_at(300.0)))), "but not on a route that does not go there")
	_check(is_nan(ground.x_of({ "track": "Proving ground", "x": 12.0 })), "a place on a test track is nowhere on the map")


# A map zoomed in looks its names and rivers up by where they are, not by going through a whole continent's:
# it must find the same ones, in the same order.
func _names_looked_up(map: MapData, where: String) -> void:
	var names := map.names()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var same := true
	var found := 0
	var reaches := 0
	for view_n in 80:
		var wide := pow(2.0, rng.randf_range(4.0, 13.5))   # 16 to 11,000 map pixels across: a mini map zoomed right in, to most of the map
		var view := Rect2(rng.randf() * map.width - 0.5 * wide, rng.randf() * map.height - 0.25 * wide, wide, 0.5 * wide)
		var closeness := rng.randf_range(1.0, 80.0)
		var by_place := PackedInt32Array()
		for n in names.names_in(view, closeness):
			if view.has_point(names.at[n]):
				by_place.append(n)
		var in_turn := PackedInt32Array()
		for n in names.words.size():
			if names.level[n] <= closeness and view.has_point(names.at[n]):
				in_turn.append(n)
		var rivers_in_turn := PackedInt32Array()
		for n in names.rivers.size():
			if names.river_level[n] <= closeness and view.intersects(names.river_box[n]):
				rivers_in_turn.append(n)
		same = same and by_place == in_turn and names.rivers_in(view, closeness) == rivers_in_turn
		found += in_turn.size()
		reaches += rivers_in_turn.size()
	_check(same and found > 100, "%s: looked up by where they are, the names and rivers in 80 views are the ones going through every one finds, in the same order (%d names, %d reaches)" % [where, found, reaches])


func _the_names_on_the_map() -> void:
	var names := _map.names()
	_check(names.words.size() > 2000 and names.rivers.size() > 200, "the map has its names (%d) and rivers (%d reaches)" % [names.words.size(), names.rivers.size()])
	var in_order := true
	var on_the_map := true
	var first := 0
	for n in names.words.size():
		in_order = in_order and (n == 0 or names.level[n] >= names.level[n - 1])
		on_the_map = on_the_map and Rect2(0.0, 0.0, _map.width, _map.height).has_point(names.at[n]) and names.group[n] >= 0 and names.group[n] < MapNames.GROUPS.size()
		first += int(names.level[n] <= 1.0)
	_check(in_order and on_the_map, "the first to show come first, and every one lies on the map")
	_names_looked_up(_map, "Australia")
	_check(first >= 40 and first <= 110, "the whole map shows enough names to find your way, not a crowd (%d)" % first)
	for known: Array in [["Sydney", 151.21, -33.87, 1.0], ["Alice Springs", 133.88, -23.70, 1.0], ["Birdsville", 139.35, -25.90, 4.0],
			["Mount Kosciuszko  2228 m", 148.263, -36.456, 1.0], ["SIMPSON DESERT", 137.5, -25.0, 3.0], ["Lake Eyre North", 137.3, -28.4, 3.0]]:
		var n := names.words.find(known[0])
		var km := INF if n < 0 else MapData.distance_km(_map.lon_of(names.at[n].x), _map.lat_of(names.at[n].y), known[1], known[2])
		_check(km < (150.0 if names.kind[maxi(n, 0)] in ["desert", "lake"] else 12.0) and names.level[n] <= known[3],
				"%s is where it should be (%.0f km off) and shows by zoom %.0f" % [known[0], km, known[3]])
	var off := 0   # a sharp little peak is lost in a map of 500 m squares, so a few may read low
	var peaks := 0
	for n in names.words.size():
		if names.kind[n] == "peak":
			peaks += 1
			var said := float(names.words[n].get_slice("  ", 1))
			off += int(absf(_map.height_at(_map.lon_of(names.at[n].x), _map.lat_of(names.at[n].y)) - said) > said * 0.2)
	_check(peaks > 40 and off <= peaks / 6, "the %d peaks stand on high ground (%d of them more than a fifth off the map's own height)" % [peaks, off])
	var mildura: Vector2 = _map.pixel_of(142.16, -34.19)
	var nearest := INF
	for line in names.rivers:
		for point in line:
			nearest = minf(nearest, point.distance_to(mildura))
	_check(nearest < 12.0 and names.words.has("Murray River"), "the Murray runs past Mildura (%.0f map pixels off)" % nearest)
	_check(MapData.gps(133.88, -23.698) == "23°41.9'S 133°52.8'E" and MapData.gps(-0.5, 10.9999, 0) == "11°00'N 0°30'W" and MapData.gps(133.88, -23.698, 2) == "23°41.88'S 133°52.80'E",
			"a place is written as a GPS set shows it (%s)" % MapData.gps(133.88, -23.698))
	_check(MapData.compass(133.88, -23.7, 133.88, -22.0) == "N" and MapData.compass(133.88, -23.7, 135.0, -24.7) == "SE" and MapData.compass(133.88, -23.7, 130.0, -23.6) == "W",
			"and the way from one place to another as a point of the compass")


# The wild places (data/wild_places.json): each one a pack lists lies in that pack's box and on its land (a lake marked "water" on its water), every
# pack whose box holds one lists it, and its map shows it as a name of its own kind with its line on why it is known.
func _the_wild_places() -> void:
	var listing: Dictionary = JsonFile.read(MapNames.WILD_PLACES)
	var boxes := {}
	for pack in MapData.packs():
		var info: Dictionary = JsonFile.read(MapData.path_of(pack))
		boxes[pack] = Rect2(info["west"], info["south"], info["east"] - info["west"], info["north"] - info["south"])
	var wrong := PackedStringArray()
	var listed := 0
	for place: Dictionary in listing["places"]:
		var at := Vector2(place["lon"], place["lat"])
		for pack: String in boxes:
			var holds: bool = boxes[pack].grow(1e-6).has_point(at)
			if holds != (pack in place["packs"]):
				wrong.append("%s %s %s's box" % [place["id"], "is in" if holds else "is listed in but lies outside", pack])
		for pack: String in place["packs"]:
			listed += 1
			var map := MapData.load_pack(pack)
			if map.surface_at(at.x, at.y) <= MapData.WATER and not place.get("water", false):   # a lake known in itself lies on its water
				wrong.append("%s lies on %s in %s" % [place["id"], map.surface_names[map.surface_at(at.x, at.y)], pack])
		if place["why"] == "" or place["why"].split(" ").size() >= 25:
			wrong.append("%s wants a short line on why it is known" % place["id"])
	_check(listing["places"].size() > 100 and wrong.is_empty(), "the %d wild places lie on land in each pack that holds them (%d in all), and every pack holding one lists it%s" % [
			listing["places"].size(), listed, "" if wrong.is_empty() else ": " + ", ".join(wrong)])
	var names := _map.names()
	var uluru := names.words.find("Uluṟu")
	_check(uluru >= 0 and names.kind[uluru] == "wild" and names.group[uluru] == MapNames.GROUPS.find("Wild places") and names.level[uluru] == 1.0 and names.why[uluru].contains("sandstone"),
			"Uluṟu is on the map of Australia as a wild place, from the whole map out, with why it is known")
	var near := _map.nearest_wild_place(131.05, -25.35)
	var off := _map.nearest_wild_place(131.3, -25.34)
	_check(near["name"] == "Uluṟu" and near["inside"] and off["name"] == "Uluṟu" and not off["inside"] and off["km"] > 20.0 and _map.nearest_wild_place(133.88, -23.70)["name"] != "Finke Desert Race",
			"a rig beside Uluṟu is in it, one 26 km east is near it, and a race's start in a town is no place to be in")


# The player's own obstacles (Obstacles): shapes drawn in the game, laid along the ground by their rules.
func _the_players_obstacles() -> void:
	var points := [[132.6, -23.95], [134.6, -23.95]]
	var span := 20000.0
	Obstacles.use(Obstacles.new())
	var plain := _ground(points)   # this ground goes by a list with nothing on it, whatever is done below
	var reach_plain := _rules.tallest_shape()
	var all := Obstacles.new()
	all.load_file("")   # the ones the game comes with; nothing done here is kept
	all.path = ""
	Obstacles.use(all)
	var unused := _ground(points)
	var track := Track.load_file("res://data/tracks/proving_ground.json", _soils)
	var track_plain := PackedFloat64Array()
	for n in 1000:
		track_plain.append(track.height(n * 0.5))
	_check(all.kinds.size() >= 3 and not all.kinds.any(func(kind: Dictionary) -> bool: return kind["on"]) and unused.obstacles_between(0.0, span).is_empty() and all.tallest() == 0.0 and unused.height(1234.5) == plain.height(1234.5),
			"the game comes with %d obstacles to start from and none is in use: the ground has none" % all.kinds.size())
	# two of the player's own: a mound 8 m long and half a metre high as drawn, and a short step of rock
	var mound := all.add("Test mound")
	mound["on"] = true
	mound["every_m"] = 200.0
	mound["size"] = [0.5, 1.5]
	var step := all.add("Test step")
	step["on"] = true
	step["length"] = 3.0
	step["every_m"] = 150.0
	step["size"] = [1.0, 1.0]
	step["soil"] = "rock"
	step["soil_m"] = 0.3
	step["not_on"] = [Obstacles.TRACK, "sand", "dunes"]
	all.touch()
	var ground := _ground(points)
	var again := _ground(points)
	var found := ground.obstacles_between(0.0, span)
	var found_again := again.obstacles_between(0.0, span)
	var same := found.size() == found_again.size()
	var fit := true
	var apart := true
	var sized := true
	var mounds := 0
	var steps := 0
	var rise_off := 0.0     # how far a mound's top is from where its drawing and its size put it
	var break_most := 0.0   # the most the ground steps at an obstacle's ends
	var beside_off := 0.0   # how far the land beside is from the driven ground's long shapes
	var short_carried := 0.0
	var rock := _soils.index_of("rock")
	var of_rock := true
	for n in found.size():
		var one := found[n]
		same = same and n < found_again.size() and one["from"] == found_again[n]["from"] and one["size"] == found_again[n]["size"] and one["flipped"] == found_again[n]["flipped"]
		var on := ground.obstacle_fits(one["from"], one["to"])
		fit = fit and on != "" and on not in one["kind"]["not_on"]
		apart = apart and (n == 0 or one["from"] >= found[n - 1]["to"] + Obstacles.CLEAR - 1e-6)
		sized = sized and one["size"] >= one["kind"]["size"][0] and one["size"] <= one["kind"]["size"][1] and is_equal_approx(one["to"] - one["from"], one["kind"]["length"] * one["size"])
		var mid: float = 0.5 * (one["from"] + one["to"])
		for end: float in [one["from"], one["to"]]:
			break_most = maxf(break_most, absf((ground.shape(end - 0.01) - plain.shape(end - 0.01)) - (ground.shape(end + 0.01) - plain.shape(end + 0.01))))
		beside_off = maxf(beside_off, absf(ground.beside().shape(mid) - ground.shape(mid, false)))
		if is_same(one["kind"], mound):
			mounds += 1
			rise_off = maxf(rise_off, absf(ground.shape(mid) - plain.shape(mid) - 0.5 * one["size"]))
			of_rock = of_rock and ground.stack(mid, ground.height(mid)) == plain.stack(mid, plain.height(mid))
		else:
			steps += 1
			short_carried = maxf(short_carried, absf(ground.shape(mid, false) - plain.shape(mid, false)))
			var soils := ground.stack(mid, ground.height(mid))
			of_rock = of_rock and soils[0][0] == rock and absf(soils[0][1] - 0.8) < 0.01 and soils.size() <= RigSim.max_layers()
	var elsewhere := 0.0   # the most the ground differs from the plain ground where no obstacle lies
	for n in 2000:
		var x := n * 10.0 + 3.3
		if ground.obstacles_between(x, x).is_empty():
			elsewhere = maxf(elsewhere, absf(ground.height(x) - plain.height(x)))
	_check(same and mounds > 0.5 * span / 200.0 and mounds <= span / 200.0 and steps > 0.4 * span / 150.0 and steps <= span / 150.0,
			"two obstacles in use turn up about as often as they are set to (%d mounds and %d steps in %.0f km of driving), the same ones every time the route is laid" % [mounds, steps, span / 1000.0])
	_check(fit and apart and sized, "each lies whole on one dry surface it may lie on, clear of the next, at a size within its two sizes")
	_check(rise_off < 1e-6 and break_most < 0.02 and elsewhere < 1e-9, "a mound stands as high as it was drawn, times its size; the ground has no step at an obstacle's ends and is as it was everywhere else (%.6f m, %.4f m, %.6f m off)" % [rise_off, break_most, elsewhere])
	_check(beside_off < 1e-9 and short_carried < 1e-9 and is_equal_approx(_rules.tallest_shape(), reach_plain + all.tallest()) and absf(all.tallest() - 0.75) < 0.01,
			"the land beside carries the long ones and not the short, and the rules know how far they can put the ground (%.2f m more)" % all.tallest())
	_check(of_rock, "an obstacle made of rock is rock on top, as deep as it stands and is let in, and one of the ground's own soil leaves the soils as they were")
	# one put down by hand stays at its place on the map, and what falls by chance keeps clear of it
	var at := 700.0
	while plain.obstacle_fits(at - 8.0, at + 8.0) == "" or not ground.obstacles_between(at - 12.0, at + 12.0).is_empty():
		at += 37.0
	all.put(mound, plain.place_of(at), 2.0)
	all.touch()
	var put := ground.obstacles_between(at, at)
	var near := ground.obstacles_between(at - 8.0 - 0.9 * Obstacles.CLEAR, at + 8.0 + 0.9 * Obstacles.CLEAR)
	_check(put.size() == 1 and put[0]["placed"] and absf(put[0]["from"] - (at - 8.0)) < 0.5 and near.size() == 1 and absf(ground.shape(at) - plain.shape(at) - 1.0) < 0.02,
			"one put down by hand lies where it was put, at the size it was given (%.0f m along: %d there, from %.2f, %d near, %.3f m high)" % [at, put.size(), put[0]["from"] if put.size() > 0 else NAN, near.size(), ground.shape(at) - plain.shape(at)])
	# one that is never laid by chance (Muse, 2026-12-12): in use, but only where it was put
	mound["scatter"] = false
	all.touch()
	var only_put := ground.obstacles_between(0.0, span).filter(func(one: Dictionary) -> bool: return is_same(one["kind"], mound))
	var from_every_0 := Obstacles.as_shared({ "name": "Zero", "shape": [0.0, 1.0, 0.0], "every_m": 0, "on": true })
	_check(only_put.size() == 1 and only_put[0]["placed"] and not from_every_0["scatter"] and Obstacles.as_shared({ "name": "Some", "shape": [0.0, 1.0, 0.0] })["scatter"],
			"one set never to be laid by chance lies only where it was put (%d of it on %.0f km), and every_m 0 says the same" % [only_put.size(), span / 1000.0])
	mound["scatter"] = true
	all.touch()
	var path := "user://route_check_obstacles.json"
	all.path = path
	all.save()
	var read := Obstacles.new()
	read.load_file(path)
	var kept := read.kinds.size() == all.kinds.size() and read.placed.size() == 1
	for n in mini(read.kinds.size(), all.kinds.size()):
		for share: float in [0.13, 0.5, 0.81]:
			kept = kept and absf(Obstacles.high(read.kinds[n], share) - Obstacles.high(all.kinds[n], share)) < 0.002
		for key: String in ["id", "name", "on", "length", "tall", "every_m", "size", "flips", "not_on", "not_in", "soil", "soil_m", "scatter"]:
			kept = kept and read.kinds[n][key] == all.kinds[n][key]
	all.path = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(kept, "the obstacles file keeps them all as they are, with the one put down by hand")
	# the starters: one the player has deleted stays deleted, and one the game gains later is added to their list
	var deleted: Dictionary = all.kinds[1]
	var gained: Dictionary = all.kinds[2]
	var before := all.kinds.size()
	all.path = path
	all.remove(deleted)
	all.remove(gained)
	all.offered.erase(gained["id"])   # (as if the game had not had this one when the file was written)
	all.save()
	read = Obstacles.new()
	read.load_file(path)
	_check(read.kinds.size() == before - 1 and read.kind_of(deleted["id"]).is_empty() and read.kinds.back()["id"] == gained["id"] and not read.kinds.back()["on"]
			and read.kinds.back()["name"] == gained["name"] and mound["id"] > 0 and deleted["id"] < 0 and read.kind_of(mound["id"])["name"] == "Test mound",
			"a starter the player deleted stays deleted (%s), one the game gains later joins their list (%s), and their own are untouched" % [deleted["name"], gained["name"]])
	all.path = ""
	# a list from before the starters were set further apart: each still at the spacing it came with takes the new one, once
	var shipped: Dictionary = JsonFile.read(Obstacles.SHIPPED)
	var first: Dictionary = shipped["kinds"][0]
	var second: Dictionary = shipped["kinds"][1]
	var first_was := first.duplicate()
	first_was["every_m"] = first["every_was"]
	var second_mine := second.duplicate()
	second_mine["every_m"] = 770.0
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({ "kinds": [first_was, second_mine], "placed": [], "starters": [first["id"], second["id"]] }))
	read = Obstacles.new()
	read.load_file(path)
	var took: bool = (float(first["every_m"]) > 3.0 * float(first["every_was"]) and is_equal_approx(read.kind_of(int(first["id"]))["every_m"], float(first["every_m"]))
			and is_equal_approx(read.kind_of(int(second["id"]))["every_m"], 770.0))
	read.kind_of(int(first["id"]))["every_m"] = float(first["every_was"])   # the player sets it back to what it was
	read.save()
	var read_again := Obstacles.new()
	read_again.load_file(path)
	_check(took and is_equal_approx(read_again.kind_of(int(first["id"]))["every_m"], float(first["every_was"])),
			"a list from before takes the starters' wider spacing (%s: every %d m, was %d) but for one the player had set, and only once" % [first["name"], int(first["every_m"]), int(first["every_was"])])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# kept out of a continent, and off the proving ground until that is ticked
	mound["not_in"] = ["australia"]
	step["not_in"] = ["australia"]
	all.touch()
	var here := ground.obstacles_between(0.0, span)
	var on_track := track.obstacles_between(0.0, 500.0)
	var track_same := true
	for n in 1000:
		track_same = track_same and track.height(n * 0.5) == track_plain[n]
	_check(here.size() == 1 and here[0]["placed"] and on_track.is_empty() and track_same, "kept out of Australia, none falls on this route; and none lies on the proving ground while that is not ticked")
	mound["not_on"] = []
	all.touch()
	on_track = track.obstacles_between(0.0, 500.0)
	var whole := not on_track.is_empty()
	for one in on_track:
		whole = (whole and track.section_at(one["from"]) == track.section_at(one["to"]) and (one["to"] < track.start_x - Track.OBSTACLES_CLEAR or one["from"] > track.start_x + Track.OBSTACLES_CLEAR)
				and track.pools_between(one["from"], one["to"]).is_empty() and absf(track.height(0.5 * (one["from"] + one["to"])) - track_plain[roundi(one["from"] + one["to"])] - 0.5 * one["size"]) < 0.05)
	_check(whole, "ticked for the proving ground, mounds lie there too (%d), each whole in one section, out of its creek and clear of where the rig sets off" % on_track.size())
	# a hollow that holds water: a wading trough, 30 m long and 0.6 m deep, put down by hand
	var trough := all.add("Trough")
	var dip: Array = []
	for n in Obstacles.SAMPLES + 1:
		dip.append(-1.0 if n > 4 and n < Obstacles.SAMPLES - 4 else -float(mini(n, Obstacles.SAMPLES - n)) / 5.0)
	trough["shape"] = PackedFloat32Array(dip)
	trough["length"] = 30.0
	trough["tall"] = 0.6
	trough["not_in"] = []
	var trough_at := 7000.0
	all.put(trough, ground.place_of(trough_at), 1.0)
	all.touch()
	(ground as RouteGround).retuned()
	var wet := ground.pools_between(trough_at - 20.0, trough_at + 20.0).filter(func(pool: Dictionary) -> bool: return pool.get("trough", false))
	_check(wet.is_empty(), "a hollow that is not set to hold water stays dry")
	trough["holds_water"] = true
	all.touch()
	(ground as RouteGround).retuned()
	wet = ground.pools_between(trough_at - 20.0, trough_at + 20.0).filter(func(pool: Dictionary) -> bool: return pool.get("trough", false))
	var deep: float = wet[0]["level"] - ground.height(trough_at) if wet.size() == 1 else 0.0
	_check(wet.size() == 1 and deep > 0.15 and deep < 0.75 and wet[0]["to"] - wet[0]["from"] > 20.0 and wet[0]["level"] <= minf(ground.height(wet[0]["from"] - 0.5), ground.height(wet[0]["to"] + 0.5)),
			"set to hold water, it fills to under its lower lip: a wading trough %.0f m long, %.2f m deep" % [wet[0]["to"] - wet[0]["from"] if wet.size() == 1 else 0.0, deep])
	# and on the proving ground too, where Muse lays the test course
	all.put(trough, track.place_of(520.0), 1.0)
	all.touch()
	track.retuned()
	wet = track.pools_between(500.0, 545.0).filter(func(pool: Dictionary) -> bool: return pool.get("trough", false))
	deep = wet[0]["level"] - track.height(520.0) if wet.size() == 1 else 0.0
	_check(wet.size() == 1 and deep > 0.3 and not track.pool_at(520.0).is_empty(), "on the proving ground it fills too (%.2f m deep)" % deep)
	# and so does one from a mod's collection, the mod written in the older format (1), as Muse's test course is
	var mod_folder := "user://route_check_trough_mod"
	DirAccess.make_dir_recursive_absolute(mod_folder.path_join("tester.course"))
	FileAccess.open(mod_folder.path_join("tester.course/mod.json"), FileAccess.WRITE).store_string(JSON.stringify({ "format": 1, "id": "tester.course", "name": "Course", "author": "Tester", "version": "1.0" }))
	FileAccess.open(mod_folder.path_join("tester.course/obstacles.json"), FileAccess.WRITE).store_string(JSON.stringify({ "kinds": [{ "name": "Mod trough", "shape": dip, "length": 30.0,
			"tall": 0.6, "size": [1.0, 1.0], "on": true, "scatter": false, "holds_water": true, "not_on": [], "not_in": [] }] }))
	var course := Mods.read(PackedStringArray([mod_folder]), null)
	all.placed.clear()
	all.use_collection("tester.course", true, course)
	var from_mod := all.from_mods[0] if all.from_mods.size() == 1 else {}
	if not from_mod.is_empty():
		all.put(from_mod, track.place_of(620.0), 1.0)
	all.touch()
	track.retuned()
	wet = track.pools_between(600.0, 645.0).filter(func(pool: Dictionary) -> bool: return pool.get("trough", false))
	_check(from_mod.get("holds_water", false) and Array(from_mod.get("shape", [])) == Array(PackedFloat32Array(dip)) and wet.size() == 1 and not track.pool_at(620.0).is_empty(), "a trough from a mod's collection (a format 1 mod) fills on the proving ground too: kind %s, pools %s" % [from_mod.get("holds_water"), wet])
	all.use_collection("tester.course", false, course)
	for file in ["tester.course/obstacles.json", "tester.course/mod.json", "tester.course", ""]:
		DirAccess.remove_absolute(mod_folder.path_join(file))
	all.kinds.clear()
	all.placed.clear()
	all.touch()
	Obstacles.use(Obstacles.new())
	_check(is_equal_approx(_rules.tallest_shape(), reach_plain) and ground.obstacles_between(0.0, span).is_empty() and ground.height(at) == plain.height(at), "and with them all taken away the ground is as it was")


# Hawaii's bare rock is lava, and lava is two grounds of its own: smooth (pahoehoe) and rubble (a'a).
func _hawaiis_two_lavas() -> void:
	var map := MapData.load_pack("hawaii")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, map.beside("ground.json"))
	var smooth := {}
	var rubble := {}
	for surface in rules.surfaces:
		if surface["id"] == "rock":
			smooth = surface
		if surface["id"] == "aa":
			rubble = surface
	_check(not smooth.is_empty() and not rubble.is_empty() and smooth["name"] == "Smooth lava" and rubble["name"] == "Rubble lava"
			and _soils.ids[smooth["top_soil"]] == "pahoehoe" and _soils.ids[rubble["top_soil"]] == "aa" and _soils.is_rock(smooth["top_soil"]) and _soils.is_rock(rubble["top_soil"])
			and _soils.value(rubble["top_soil"], "rubber_grip") < _soils.value(smooth["top_soil"], "rubber_grip") and smooth.has("darker") and is_same(smooth["darker"]["rule"], rubble),
			"Hawaii's rock is smooth lava, hard ground of its own soil, and where its rule says so rubble lava, of its own soil too, which grips less")
	# across the saddle between Mauna Kea and Mauna Loa: old pale flows and young black ones
	var ground := RouteGround.new(RouteSurvey.new(_route([[-155.57, 19.697], [-155.47, 19.687]]), map, rules), map, rules)
	var flora := Flora.shared(map)
	var runs: Array[Array] = []   # [from, to, name]
	var x := 0.0
	while x < ground.end_x:
		var name := ground.place_name(x)
		if runs.is_empty() or runs.back()[2] != name:
			runs.append([x, x, name])
		runs.back()[1] = x
		x += 1.0
	var smooth_m := 0.0
	var rubble_m := 0.0
	var shortest := INF
	var looked := 0
	var same_floor := 0
	var soils_right := 0
	var young_smooth := 0.0   # metres of smooth lava that is as dark on the map as rubble is
	var rough := { "Smooth lava": 0.0, "Rubble lava": 0.0 }
	var tallest_mound := 0.0
	for n in runs.size():
		var run := runs[n]
		if run[2] != "Smooth lava" and run[2] != "Rubble lava":
			continue
		var long: float = run[1] - run[0]
		if n > 0 and n < runs.size() - 1:
			shortest = minf(shortest, long)
		if run[2] == "Smooth lava":
			smooth_m += long
		else:
			rubble_m += long
		var at: float = run[0] + 45.0
		var bends := 0.0
		var count := 0
		while at < run[1] - 45.0:
			# the land behind has the same lava as the ground driven: its floor is that lava's
			# (but for a patch too short to be a run of its own on the drive, and a creek line's own country)
			looked += 1
			same_floor += int(ground.floor_about(at) == ("lava" if run[2] == "Smooth lava" else "clinker"))
			var stack := ground.stack(at, ground.height(at))
			soils_right += int(_soils.ids[stack[0][0]] == ("pahoehoe" if run[2] == "Smooth lava" else "aa") and _soils.ids[stack.back()[0]] == "rock")
			if run[2] == "Smooth lava" and ground.land_colour(at).get_luminance() < smooth["darker"]["below"]:
				young_smooth += 20.0
			# how sharply the ground's top line bends, 10 cm at a time
			for k in 40:
				var p := at + k * 0.1
				bends += absf(ground.shape(p - 0.1) - 2.0 * ground.shape(p) + ground.shape(p + 0.1))
				count += 1
			at += 20.0
		if count > 0:
			rough[run[2]] = maxf(rough[run[2]], bends / count)
		if run[2] == "Smooth lava":
			var p: float = run[0] + 10.0
			while p < run[1] - 10.0:
				tallest_mound = maxf(tallest_mound, ground.shape(p, false) - 0.5 * (ground.shape(p - 6.0, false) + ground.shape(p + 6.0, false)))
				p += 0.5
	_check(smooth_m > 800.0 and rubble_m > 800.0 and shortest >= smooth["darker"]["shortest_m"] - 2.0,
			"a drive over the saddle crosses both: %.0f m of smooth lava and %.0f m of rubble, in runs no shorter than %.0f m" % [smooth_m, rubble_m, shortest])
	_check(looked > 100 and soils_right == looked and same_floor >= 0.95 * looked and flora != null,
			"each is its own soil over the island's rock (%d of %d places), and the land behind is the same lava as the ground driven (%d of them)" % [soils_right, looked, same_floor])
	_check(young_smooth >= 100.0, "a young black flow is rubble in places and smooth in others: %.0f m of the smooth lava is as dark on the map as the rubble" % young_smooth)
	_check(rough["Rubble lava"] > 2.5 * rough["Smooth lava"] and rough["Smooth lava"] > 0.0 and tallest_mound > 0.4 and tallest_mound < 3.5,
			"rubble's top line is jagged (it bends %.1f times as sharply as smooth lava's, which rolls in billows), and smooth lava has its pressure ridges (the tallest %.1f m)" % [
			rough["Rubble lava"] / maxf(rough["Smooth lava"], 1e-9), tallest_mound])
	# the same place is the same lava whoever asks, and from either end of a drive
	var back := RouteGround.new(RouteSurvey.new(_route([[-155.47, 19.687], [-155.57, 19.697]]), map, rules), map, rules)
	var agree := 0
	var asked := 0
	for n in range(1, 40):
		var there := n * ground.end_x / 40.0
		var place := ground.on_map(there)
		var from_back := back.place_name(back.end_x - there)
		var name := ground.place_name(there)
		# (but within a run's shortest length of a change, where each drive rounds its own way)
		var settled := ground.place_name(there - 45.0) == name and ground.place_name(there + 45.0) == name
		if settled and (name == "Smooth lava" or name == "Rubble lava"):
			asked += 1
			agree += int(from_back == name and RouteRules.darker_here(map, place[0], place[1], smooth["darker"]) == (name == "Rubble lava"))
	_check(agree >= asked - 1 and asked >= 15, "driven the other way %d of the same %d places are the same lava" % [agree, asked])
	Flora.shared(_map)   # the plants are Australia's again for anything that follows


# A waypoint's knobs bend the route through it; a route can be changed further on without the ground
# before the change changing.
func _routes_that_bend() -> void:
	var straight := _route([ALICE, [134.19, -19.65], [136.0, -18.0]])
	var bent := Route.from_rows(straight.to_rows())
	_check(straight.to_rows()[1].size() == 2 and not straight.is_bent(0) and not straight.is_bent(1), "a route with no knobs is straight legs, and is saved as it always was")
	bent.set_knobs(1, -40.0, -60.0, 40.0, 60.0)
	var whole := bent.length_km()
	_check(bent.is_bent(0) and bent.is_bent(1) and whole > straight.length_km() + 1.0 and bent.to_rows()[1].size() == 6 and bent.to_rows()[0].size() == 2,
			"a waypoint's knobs bend the legs that meet at it: the way round is longer (%.0f km for %.0f)" % [whole, straight.length_km()])
	var least := INF
	var most := 0.0
	var last := bent.place_at(0.0)
	var places := [last]
	for n in range(1, 2001):
		var here := bent.place_at(whole * n / 2000.0)
		var step := MapData.distance_km(last[0], last[1], here[0], here[1])
		least = minf(least, step)
		most = maxf(most, step)
		last = here
		places.append(here)
	_check(most / least < 1.01 and absf(most - whole / 2000.0) < 0.01 * whole / 2000.0 and absf(last[0] - 136.0) < 1e-9 and absf(last[1] + 18.0) < 1e-9,
			"distances along a bent route fall evenly, from its first waypoint to its last (steps of %.4f to %.4f km)" % [least, most])
	var at := bent.km_at_waypoint(1)
	var before := bent.place_at(at - 0.05)
	var after := bent.place_at(at + 0.05)
	var through := Route.off_km(before[0], before[1], after[0], after[1])
	var heads := Vector2(through[0], through[1]).normalized().dot(Vector2(40.0, 60.0).normalized())
	_check(heads > 0.9999, "the route goes through the waypoint the way its knobs point (%.5f)" % heads)
	var first := bent.split(0, 123.0)
	var second := bent.split(2, 77.0)
	var worst := 0.0
	for n in places.size():
		var here := bent.place_at(whole * n / 2000.0)
		worst = maxf(worst, MapData.distance_km(here[0], here[1], places[n][0], places[n][1]))
	_check(first == 1 and second == 3 and bent.waypoints() == 5 and absf(bent.length_km() - whole) < 1e-9 and worst < 1e-9,
			"a waypoint put on a bent route leaves every place along it where it was (%.9f km off at most)" % worst)
	var kept := Route.from_rows(JSON.parse_string(JSON.stringify(bent.to_rows(), "", false, true)))
	worst = 0.0
	for n in places.size():
		var here := kept.place_at(kept.length_km() * n / 2000.0)
		worst = maxf(worst, MapData.distance_km(here[0], here[1], places[n][0], places[n][1]))
	_check(kept.waypoints() == 5 and absf(kept.length_km() - whole) < 0.001 and worst < 0.002, "saved and read back it is the same route (%.9f km off at most)" % worst)
	var near := bent.nearest_on_leg(3, places[1700][0], places[1700][1])
	_check(near[1] < 1e-6 and absf(bent.km_at_waypoint(3) + near[0] - whole * 1700.0 / 2000.0) < 1e-4, "a place on a bent leg is found on it")
	bent.remove(3)
	bent.remove(1)
	_check(bent.waypoints() == 3 and bent.lons[1] == 134.19 and not bent.is_bent(0) == false, "waypoints can be taken out again")
	var smooth := straight.smooth_knobs(1)
	_check(absf(smooth[0] * smooth[3] - smooth[1] * smooth[2]) < 1e-6 and smooth[0] * smooth[2] + smooth[1] * smooth[3] < 0.0
			and absf(sqrt(smooth[2] * smooth[2] + smooth[3] * smooth[3]) - straight.leg_length_km(1) / 3.0) < 0.5,
			"a waypoint's smooth knobs lie in line, one each way, a third of a leg long")

	# on the drive: Hawaii's saddle, where the ground changes most often (the two lavas)
	var map := MapData.load_pack("hawaii")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, map.beside("ground.json"))
	var route := _route([[-155.57, 19.697], [-155.47, 19.687]])
	var ground := RouteGround.new(RouteSurvey.new(route, map, rules), map, rules)
	var end_was := ground.end_x
	for round in 2:
		var from_x := (0.3 if round == 0 else 0.55) * end_was
		var was := PackedFloat64Array()
		var was_named := PackedStringArray()
		var x := ground.near_x() if round == 0 else 0.0
		var first_x := x
		while x < from_x:
			was.append(ground.height(x))
			was_named.append(ground.place_name(x))
			x += 0.5
		var legs_were := route.waypoints()
		var change := ground.route_to_change(from_x)
		var copy: Route = change["route"]
		var fixed: int = change["fixed"]
		_check(copy.waypoints() == legs_were + 1 and route.waypoints() == legs_were and absf(change["at_x"] - from_x) < 0.01 and fixed == legs_were - 1,
				"a copy of the route to change has a waypoint where the change may begin, %.0f m along; the route itself is as it was" % from_x)
		if round == 0:
			copy.move(fixed + 1, -155.50, 19.735)   # the end goes off up the mountain, and the way there swings out
			copy.set_knobs(fixed, 0.0, 0.0, 1.2, -0.12)
			copy.set_knobs(fixed + 1, 0.5, -1.5, 0.0, 0.0)
		else:
			copy.add(-155.46, 19.76)                # a bent leg is cut, and the route carried on
		var from := ground.take_route(change)
		var off := 0.0
		var renamed := 0
		var looked := 0
		x = first_x
		while x < from:
			off = maxf(off, absf(ground.height(x) - was[looked]))
			renamed += int(ground.place_name(x) != was_named[looked])
			looked += 1
			x += 0.5
		_check(ground.route == route and route.waypoints() == legs_were + 1 + round and route.is_bent(fixed),
				"taken, the changed copy is the route (%d waypoints)" % route.waypoints())
		_check(from <= from_x and from >= from_x - RouteGround.CHANGE_LOOKS_BACK and off < 0.001 and renamed == 0,
				"the ground before the change is the ground it was to the millimetre, to %.0f m short of it (%.9f m off, %d renamed, over %d places)" % [from_x - from, off, renamed, looked])
	_check(absf(ground.end_x - end_was) > 100.0 and absf(ground.end_x - route.length_km() * rules.game_m_per_real_km) < 1e-6,
			"the drive is as long as the route now is (%.0f m, was %.0f)" % [ground.end_x, end_was])
	var end := ground.place_of(ground.end_x)
	_check(absf(end["lon"] + 155.46) < 1e-6 and absf(end["lat"] - 19.76) < 1e-6, "and ends where the route now ends")
	var lost := 0.0
	var turned := 1.0
	var beside := ground.beside()
	for share: float in [0.35, 0.45, 0.6, 0.8, 0.95]:
		var x := share * ground.end_x
		lost = maxf(lost, absf(ground.x_of(ground.place_of(x)) - x))
		var behind := ground.place_of(x - 5.0)
		var ahead := ground.place_of(x + 5.0)
		var along := Route.off_km(behind["lon"], behind["lat"], ahead["lon"], ahead["lat"])
		var land := beside.place(x, 0.0)
		turned = minf(turned, Vector2(along[0], along[1]).normalized().dot(Vector2(land[2], land[3])))
	_check(lost < 0.05, "a place on the bent route is found again on the drive (%.3f m off at most)" % lost)
	_check(turned > 0.995, "and the land beside it is looked at square to the way the route bends (%.4f)" % turned)
	var names := {}
	var x := 0.3 * end_was
	while x < ground.end_x:
		names[ground.place_name(x)] = true
		x += 2.0
	_check(names.has("Smooth lava") and names.has("Rubble lava") and is_finite(ground.height(ground.end_x + 300.0)),
			"the new way is laid as any route is: %s" % ", ".join(names.keys()))
	Flora.shared(_map)   # the plants are Australia's again for anything that follows


# Rocks and logs on the driven ground (Rubble): each country its own, none alike, none too tall to climb,
# the same route the same ones, and the ground stands over each.
func _rocks_and_logs_by_country() -> void:
	Rubble.shared().set_knobs({ "amount": 1.0, "logs": 1.0 })
	var range_ground := _ground([[118.0, -22.4], [119.0, -22.4]])   # the Pilbara's ranges: ironstone and sandstone
	var from := range_ground.x_at(40.0)
	var pieces := range_ground.rubble_between(from, from + 600.0)
	var families := {}
	for piece in pieces:
		families[Rubble.family_names()[piece["family"]]] = true
	_check(pieces.size() >= 8 and families.has("laterite"), "the Pilbara's ranges have their own rocks on the track (%d in 600 m: %s)" % [pieces.size(), ", ".join(families.keys())])
	var again := _ground([[118.0, -22.4], [119.0, -22.4]]).rubble_between(from, from + 600.0)
	_check(again.size() == pieces.size() and again.all(func(p: Dictionary) -> bool: return pieces.any(func(q: Dictionary) -> bool: return is_equal_approx(p["x"], q["x"]) and p["radii"] == q["radii"])),
			"the same route has the same rocks and logs")
	var alike := 0
	var tallest := -INF
	var stands_over := 0
	for n in pieces.size():
		for m in range(n + 1, pieces.size()):
			if pieces[n]["radii"] == pieces[m]["radii"]:
				alike += 1
		tallest = maxf(tallest, pieces[n]["above"] - Rubble.family(pieces[n]["family"]).get("most_up_m", Rubble.table()["most_up_m"]))
		var top: float = pieces[n]["base"] + pieces[n]["above"]
		if absf(range_ground.height(pieces[n]["x"]) - top) < 0.15 or range_ground.height(pieces[n]["x"]) > top:
			stands_over += 1
	_check(alike == 0, "no two rocks are the same shape (%d pairs alike)" % alike)
	_check(tallest <= 0.001, "none stands out of the ground further than its kind may (a rig can climb), %.2f m over at most" % tallest)
	_check(stands_over == pieces.size(), "the ground stands over every rock and log (%d of %d)" % [stands_over, pieces.size()])
	var middle := pieces[0] if not pieces.is_empty() else {}
	if not middle.is_empty():
		var soils := range_ground.stack(middle["x"], 0.0)
		_check(_soils.ids[soils[0][0]] == middle["soil"], "a rock or a log is of its own stuff to the wheels (%s)" % _soils.ids[soils[0][0]])
	var forest := _ground([[146.0, -42.0], [146.4, -42.1]])   # Tasmania's wet forest: logs and roots
	var wood := forest.rubble_between(forest.x_at(10.0), forest.x_at(10.0) + 600.0)
	_check(wood.any(func(p: Dictionary) -> bool: return Rubble.family(p["family"])["what"] == "log"), "Tasmania's wet forest has logs and roots across the track")
	var plain := _ground([[139.3, -25.6], [140.3, -25.6]])   # gibber and sand near Bedourie: next to nothing
	_check(plain.rubble_between(plain.x_at(50.0), plain.x_at(50.0) + 600.0).size() < pieces.size(), "open plain has fewer than the ranges")
	Rubble.shared().set_knobs({ "amount": 0.0, "logs": 0.0 })


func _ground(points: Array) -> RouteGround:
	return RouteGround.new(RouteSurvey.new(_route(points), _map), _map, _rules)


func _surface(lon: float, lat: float) -> String:
	return _map.surface_names[_map.surface_at(lon, lat)]


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
