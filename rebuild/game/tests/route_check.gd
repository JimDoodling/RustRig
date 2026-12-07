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
	_the_sea_stops_a_route()
	_the_land_beside_a_route()
	_a_trip_saves_and_comes_back()
	_the_day_turns()
	_a_place_is_found_again()
	_the_names_on_the_map()
	_the_drive_carries_on_past_the_end()
	_the_buggy_drives_a_route()
	_north_america()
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
	_check(_surface(137.5, -25.5) == "sand", "the Simpson Desert is sand")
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
			if k > 0 and absf(tops[k] - tops[k - 1]) > biggest_step:
				biggest_step = absf(tops[k] - tops[k - 1])
				where = (chunk * tops.size() + k) * RigSim.column_width()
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
	var deepest := 0.0
	var shallowest := INF
	for pool in ground.water:
		var depth := 0.0
		var x: float = pool["from"]
		while x < pool["to"]:
			depth = maxf(depth, pool["level"] - ground.height(x))
			x += 0.25
		deepest = maxf(deepest, depth)
		shallowest = minf(shallowest, depth)
	_check(ground.water.size() > 0 and shallowest >= RouteGround.LEAST_WATER and deepest < _rules.ford_depth_m + 0.1,
			"the %d water crossings can be waded: %.2f to %.2f m deep at their deepest" % [ground.water.size(), shallowest, deepest])


# The first 200 m west out of Alice Springs are red dirt. Its bumps and humps are tuned like its soil.
func _roughness_can_be_tuned() -> void:
	var ground := _ground([ALICE, [132.2, -23.9]])
	var dirt := _soils.index_of("red_dirt")
	_check(ground.place_name(100.0) == "Red dirt" and ground.place_name(200.0) == "Red dirt", "the route sets out over red dirt")
	var as_laid := _chatter(ground, 20.0, 200.0)
	_soils.set_value(dirt, SoilTable.BUMPS, 3.0)
	var rough := _chatter(ground, 20.0, 200.0)
	_soils.set_value(dirt, SoilTable.BUMPS, 0.0)
	var smooth := _chatter(ground, 20.0, 200.0)
	_check(rough > 2.5 * as_laid and smooth < 0.2 * as_laid, "bumps turned up make the dirt rougher, turned off smoother (chatter %.1f, %.1f, %.1f mm)" % [smooth * 1000.0, as_laid * 1000.0, rough * 1000.0])
	_soils.set_value(dirt, SoilTable.HUMPS, 0.0)
	var off_the_map := 0.0
	for x in range(20, 200):
		off_the_map = maxf(off_the_map, absf(ground.height(x) - ground._smooth(x)))
	_check(off_the_map < 1e-6, "with bumps and humps both off the ground is the map's own height")
	_soils.set_value(dirt, SoilTable.BUMPS, 1.0)
	_soils.set_value(dirt, SoilTable.BUMP_SPACING, 2.0)
	var wider := _chatter(ground, 20.0, 200.0)
	_check(wider < 0.5 * as_laid, "bumps spaced twice as far apart are gentler (chatter %.1f mm)" % (wider * 1000.0))
	_soils.reset(dirt)
	_soils.load_tuning("res://data/soil_tuning.json")
	_check(is_equal_approx(_chatter(ground, 20.0, 200.0), as_laid), "and back at its own values the ground is as it was laid")

	var track := Track.load_file("res://data/tracks/proving_ground.json", _soils)
	var before := track.height(165.3)
	_soils.set_value(dirt, SoilTable.BUMPS, 0.0)
	_check(before != 0.0 and track.height(165.3) == 0.0 and track.height(120.0) != 0.0, "the test track's dirt lies flat with its bumps off, and its sand does not")
	_soils.set_value(dirt, SoilTable.BUMPS, 1.0)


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
	_check(tallest <= _rules.tallest_shape() and _rules.tallest_shape() > 1.5 * reach_before, "set to vary 100%% the ground still stays within what the rules say it can reach (%.2f m of %.2f m; %.2f m as shipped)" % [tallest, _rules.tallest_shape(), reach_before])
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


func _the_sea_stops_a_route() -> void:
	var survey := RouteSurvey.new(_route([ADELAIDE, [147.33, -42.88]]), _map)  # to Hobart, across Bass Strait
	var no_go: Array[bool] = []
	for rule in _rules.for_map(_map):
		no_go.append(not rule["drivable"])
	_check(survey.legs_crossing(no_go) == [true], "Adelaide to Hobart is stopped by the sea")
	survey = RouteSurvey.new(_route([ALICE, [134.19, -19.65]]), _map)
	_check(survey.legs_crossing(no_go) == [false], "Alice Springs to Tennant Creek is not")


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
	var bumpiest := 0.0   # the steepest the ground gets over 10 cm, with its bumps and without
	var smoothest := 0.0
	for step in 4000:
		var along := 5000.0 + step * 0.1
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
	clock.hour = 12.0
	var noon := clock.sun(south)
	_check(noon.y > 0.3 and absf(noon.x) < 1e-6 and absf(clock.sun_height(south) - (90.0 + south)) < 0.01 and clock.moon(south).z < 0.0,
			"at noon the sun stands in the north, %.0f degrees up, and the moon is down" % clock.sun_height(south))
	_check(clock.daylight(south) == Color.WHITE and clock.night(south) == 0.0, "and things show in their own colours")
	clock.hour = 6.0
	var rising := clock.sun(south)
	clock.hour = 18.0
	var setting := clock.sun(south)
	_check(absf(rising.z) < 1e-6 and rising.x > 0.99 and absf(setting.z) < 1e-6 and setting.x < -0.99 and clock.moon(south).x > 0.99,
			"the sun comes up in the east at six and goes down in the west at six, as the moon comes up")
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
	var ground := _ground([ALICE, [132.2, -23.9], [131.04, -25.34]])
	var drove := _drive(ground, 1500.0)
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
		sim.set_drive(clampf((target - speed) * 0.6, 0.0, 0.8), clampf((speed - target - 1.0) * 0.3, 0.0, 1.0), false)
		sim.step_fixed(12)
		stream.update(bodies[0], 4)
	if trouble == "" and sim.rig_bodies()[0] <= far:
		trouble = "only got %.0f m in %.0f s" % [sim.rig_bodies()[0], sim.time()]
	return [trouble, ", ".join(seen.keys())]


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


# Past the end of a route the ground carries straight on over the real land, as far as the sea or the map's edge.
func _the_drive_carries_on_past_the_end() -> void:
	var began := Time.get_ticks_msec()
	var ground := _ground([[144.0, -34.5], [145.5, -34.5]])  # east across the Hay plain; the line runs on to the Tasman Sea
	var took := Time.get_ticks_msec() - began
	var m_per_km := _rules.game_m_per_real_km
	var past := ground.far_x() - ground.end_x
	_check(past > 400.0 * m_per_km and past < 800.0 * m_per_km and took < 3000, "a route east from Hay carries on %d km past its end, to the coast (worked out in %d ms)" % [roundi(past / m_per_km), took])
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
	var beyond := ground.far_x() + 5000.0
	_check(ground.progress(beyond).contains("The sea") and absf(ground.height(beyond) - ground.shape(beyond) - (ground.height(beyond + 800.0) - ground.shape(beyond + 800.0))) < 0.001
			and _surface(ground.place_of(ground.far_x() - 100.0)["lon"], ground.place_of(ground.far_x() - 100.0)["lat"]) != "sea"
			and _surface(ground.place_of(ground.far_x())["lon"] + 0.01, ground.place_of(ground.far_x())["lat"]) == "sea",
			"at the sea the land stops: the last of it lies level from there on")
	began = Time.get_ticks_msec()
	var long := _ground([[117.0, -26.0], [117.5, -26.0]])  # east from the Murchison: right across the continent
	took = Time.get_ticks_msec() - began
	_check(long.far_x() - long.end_x > 2500.0 * m_per_km and took < 5000, "a line right across Australia is worked out too (%d km in %d ms)" % [roundi((long.far_x() - long.end_x) / m_per_km), took])


# The ground of a route as the physics is given it, every `every`th chunk: [the biggest rise from one
# column to the next (m), whether every column has soil down to bedrock, how many columns were looked at].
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
			if k > 0:
				biggest_step = maxf(biggest_step, absf(tops[k] - tops[k - 1]))
			var last := -1
			for slot in layers:
				if data["materials"][k * layers + slot] != 255:
					last = slot
			sound = sound and last >= 0 and data["materials"][k * layers + last] == rock and data["thicknesses"][k * layers + last] == 0.0
	return [biggest_step, sound, columns]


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


func _ground(points: Array) -> RouteGround:
	return RouteGround.new(RouteSurvey.new(_route(points), _map), _map, _rules)


func _surface(lon: float, lat: float) -> String:
	return _map.surface_names[_map.surface_at(lon, lat)]


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
