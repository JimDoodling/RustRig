extends SceneTree
## Test: the seasons. The date and the real sun (day length, noon height, polar night and midnight sun in
## both hemispheres), the climate regions every ecoregion lies in, what the seasons do at a few well-known
## places (the Top End's Wet, the Alps' winter snow, the Okavango's dry-season flood, the frozen taiga), the
## snow and mud they lay on the driven ground, the map screen's "As the season" water, and a trip saved
## before there were dates.
## godot --headless --path rebuild/game -s tests/season_check.gd      (exit code 0 = all passed)

const KAKADU := [132.45, -12.62]
const ALPS := [7.05, 45.92]
const OKAVANGO := [22.8, -19.5]
const TAIGA := [112.0, 62.0]

var _failed := 0
var _soils: SoilTable


func _init() -> void:
	_soils = SoilTable.load_file("res://data/soils.json")
	_soils.load_tuning("res://data/soil_tuning.json")
	print("the date")
	_the_date_goes_on()
	print("the sun")
	_the_sun_keeps_the_seasons()
	print("the climate regions")
	_every_ecoregion_has_a_region()
	print("the seasons at places")
	_the_seasons_at_places()
	print("on the driven ground")
	_snow_and_mud_on_the_ground()
	print("the water as the season")
	_the_water_as_the_season()
	print("saved trips")
	_a_trip_keeps_its_date()
	print("season_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


func _the_date_goes_on() -> void:
	var clock := DayClock.new()
	var now := Time.get_date_dict_from_system()
	_check(clock.day == DayClock.day_of(now["month"], now["day"]) and clock.year == 1, "a new trip sets off on today's date (%s)" % clock.date())
	_check(DayClock.day_of(12, 11) == 344 and DayClock.date_words(344) == "11 Dec" and DayClock.date_words(0) == "1 Jan" and DayClock.date_words(DayClock.EQUINOX) == "21 Mar",
			"days of the year read as dates: 11 Dec, 1 Jan, and the equinox day 21 Mar")
	clock.day = 364
	clock.hour = 23.0
	clock.pass_time(DayClock.DAY_MINUTES * 60.0 / 12.0)   # two hours of the game's day
	_check(clock.day == 0 and clock.year == 2 and absf(clock.hour - 1.0) < 1e-6, "past midnight on 31 Dec it is 1 Jan of the next year (%s)" % clock.date())
	clock.spend(24.0 * 60.0 * 3.0)
	_check(clock.day == 3 and clock.year == 2, "three days' work later it is 4 Jan (%s)" % clock.date())


func _the_sun_keeps_the_seasons() -> void:
	var clock := DayClock.new()
	clock.hour = 12.0
	clock.day = DayClock.EQUINOX
	_check(absf(clock.sun_height(0.0) - 90.0) < 1.0, "at the equinox the noon sun stands overhead at the equator (%.1f degrees)" % clock.sun_height(0.0))
	clock.day = DayClock.day_of(12, 21)
	_check(absf(clock.sun_height(-80.0) - 33.4) < 1.0, "on 21 Dec at 80 S the noon sun stands about 33 degrees up (%.1f)" % clock.sun_height(-80.0))
	_check(clock.daylight(-80.0) == Color.WHITE, "and the light is white there: Antarctic snow in summer is not golden")
	var polar := clock.sun_height(78.0)
	_check(polar < 0.0 and clock.sun_hours(78.0) == Vector2(12.0, 12.0), "on 21 Dec at 78 N the sun does not rise, even at noon (%.1f degrees): the polar night" % polar)
	clock.day = DayClock.day_of(6, 21)
	clock.hour = 0.0
	_check(clock.sun_height(78.0) > 0.0 and clock.sun_hours(78.0) == Vector2(0.0, 24.0), "on 21 Jun at 78 N the sun is up at midnight (%.1f degrees): the midnight sun" % clock.sun_height(78.0))
	_check(clock.sun_height(-78.0) < 0.0 and clock.sun_hours(-78.0) == Vector2(12.0, 12.0), "and at 78 S it is the polar night")
	var june := clock.sun_hours(52.0)
	clock.day = DayClock.day_of(12, 21)
	var december := clock.sun_hours(52.0)
	_check(december.x > june.x + 3.0 and december.y < june.y - 3.0, "at 52 N the sun rises later and sets earlier in winter (%.2f to %.2f) than in summer (%.2f to %.2f)" % [december.x, december.y, june.x, june.y])
	var south := clock.sun_hours(-34.0)
	_check(south.y - south.x > 14.0, "while in the south December's days are long (%.1f hours at 34 S)" % (south.y - south.x))
	clock.hour = december.x
	var rising := clock.on_screen_at(52.0)
	clock.hour = december.y
	var setting := clock.on_screen_at(52.0)
	clock.hour = 12.0
	var noon := clock.on_screen_at(52.0)
	_check(absf(rising.y) < 0.01 and rising.x < -0.4 and absf(setting.y) < 0.01 and setting.x > 0.4 and noon.y > 0.0 and noon.y < DayClock.SKY_UP and absf(noon.x) < 1e-3,
			"on the screen the winter sun comes up at the left at sunrise, goes down at the right at sunset and stays low at noon (%.2f of the screen up)" % noon.y)
	clock.hour = 0.0
	clock.day = DayClock.day_of(6, 21)
	var midnight_sun := clock.on_screen_at(78.0)
	clock.day = DayClock.day_of(12, 21)
	clock.hour = 12.0
	var polar_noon := clock.on_screen_at(78.0)
	_check(midnight_sun.y > 0.0 and polar_noon.y < -DayClock.SKY_UNDER, "the midnight sun stays over the horizon on the screen; in the polar night it never comes up")
	clock.day = DayClock.EQUINOX
	clock.hour = 6.0
	_check(clock.on_screen_at(0.0).distance_to(DayClock.on_screen(6.0)) < 0.02, "at an equinox the screen's sun keeps the old six-to-six path")


func _every_ecoregion_has_a_region() -> void:
	var regions := {}
	for row: Dictionary in JsonFile.read(Seasons.FILE)["regions"]:
		regions[row["id"]] = row
		for part: String in ["wet", "snow", "frozen", "flood"]:
			if row[part].size() != 12:
				_check(false, "%s has twelve months of %s" % [row["id"], part])
	var rows := {}
	for id: String in regions:
		rows[int(regions[id]["row"])] = true
	_check(rows.size() == 71, "every one of the table's 71 rows is a climate region (%d)" % rows.size())
	var missing := PackedStringArray()
	var counted := 0
	for pack in MapData.packs():
		var info: Dictionary = JsonFile.read(MapData.path_of(pack))
		var mapped: Dictionary = JsonFile.read(MapData.path_of(pack).get_base_dir().path_join("climate.json"))["regions"]
		for name: String in info["country"]["ecoregions"].slice(1):
			counted += 1
			if not mapped.has(name) or not regions.has(mapped[name]):
				missing.append("%s: %s" % [pack, name])
	_check(missing.is_empty() and counted > 1000, "every ecoregion of every pack (%d) lies in a climate region%s" % [counted, "" if missing.is_empty() else ": not " + ", ".join(missing)])


func _the_seasons_at_places() -> void:
	var australia := MapData.load_pack("australia")
	var feb := Seasons.for_map(australia, DayClock.day_of(2, 15))
	var jul := Seasons.for_map(australia, DayClock.day_of(7, 15))
	var wet: Dictionary = feb.at(KAKADU[0], KAKADU[1])
	var dry: Dictionary = jul.at(KAKADU[0], KAKADU[1])
	_check(wet["region"] == "top_end" and wet["wet"] > 0.9 and dry["wet"] < 0.1 and wet["flood"] > 0.5 and dry["flood"] < 0.0,
			"Kakadu is in the Top End: wet in February (%.2f, rivers %.2f), dry in July (%.2f, rivers %.2f)" % [wet["wet"], wet["flood"], dry["wet"], dry["flood"]])
	var europe := MapData.load_pack("europe")
	var jan := Seasons.for_map(europe, DayClock.day_of(1, 15))
	var summer := Seasons.for_map(europe, DayClock.day_of(7, 15))
	var high: Dictionary = jan.at(ALPS[0], ALPS[1], 2000.0)
	var valley: Dictionary = jan.at(ALPS[0], ALPS[1], 500.0)
	var july: Dictionary = summer.at(ALPS[0], ALPS[1], 2000.0)
	_check(high["region"] == "alps" and high["snow"] > 0.9 and valley["snow"] < 0.3 and july["snow"] < 0.1,
			"in the Alps snow lies at 2,000 m in January (%.2f), not in a valley at 500 m (%.2f), nor at 2,000 m in July (%.2f)" % [high["snow"], valley["snow"], july["snow"]])
	_check(summer.at(ALPS[0], ALPS[1], 4200.0)["snow"] > 0.9, "though the highest peaks keep their snow in summer")
	_check(Seasons.snowline(46.0, DayClock.day_of(1, 15)) < Seasons.snowline(46.0, DayClock.day_of(7, 15)) and Seasons.snowline(-46.0, DayClock.day_of(7, 15)) < Seasons.snowline(-46.0, DayClock.day_of(1, 15))
			and Seasons.snowline(70.0, DayClock.day_of(1, 15)) < Seasons.snowline(46.0, DayClock.day_of(1, 15)),
			"the snowline is lower in winter (January in the north, July in the south) and nearer the poles")
	var africa := MapData.load_pack("africa")
	var flood: Dictionary = Seasons.for_map(africa, DayClock.day_of(7, 31)).at(OKAVANGO[0], OKAVANGO[1])
	var low: Dictionary = Seasons.for_map(africa, DayClock.day_of(12, 1)).at(OKAVANGO[0], OKAVANGO[1])
	var rain: Dictionary = Seasons.for_map(africa, DayClock.day_of(1, 15)).at(OKAVANGO[0], OKAVANGO[1])
	_check(flood["region"] == "okavango" and flood["flood"] > 0.8 and low["flood"] < -0.3 and rain["wet"] > flood["wet"],
			"the Okavango floods in July and August (%.2f), months after its rain (wet %.2f in January), and is low in December (%.2f)" % [flood["flood"], rain["wet"], low["flood"]])
	var siberia := MapData.load_pack("siberia")
	var winter: Dictionary = Seasons.for_map(siberia, DayClock.day_of(1, 15)).at(TAIGA[0], TAIGA[1])
	var thaw: Dictionary = Seasons.for_map(siberia, DayClock.day_of(7, 15)).at(TAIGA[0], TAIGA[1])
	_check(winter["region"] == "siberia_taiga" and winter["frozen"] > 0.9 and winter["snow"] > 0.9 and thaw["frozen"] < 0.1 and thaw["snow"] < 0.1,
			"the Siberian taiga is frozen and under snow in January, and thawed in July")
	_check(absf(Seasons.in_month([0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], DayClock.day_of(2, 14)) - 1.0) < 0.05
			and absf(Seasons.in_month([0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], DayClock.day_of(3, 1)) - 0.5) < 0.1,
			"a month's value is its own at its middle, and runs to the next month's between")


func _snow_and_mud_on_the_ground() -> void:
	var europe := MapData.load_pack("europe")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, europe.beside("ground.json"))
	var up := _snow_on([[6.87, 45.92], [6.99, 46.0]], europe, rules)   # up the Chamonix valley to Le Tour, 1,000 to 1,500 m
	_check(up[0] > up[2] / 2 and up[1] == 0 and up[3],
			"up the Chamonix valley in January the ground's top is snow (%d of %d places), and the land is whiter; in July none (%d)" % [up[0], up[2], up[1]])
	var low := _snow_on([[7.25, 45.74], [7.4, 45.74]], europe, rules)   # along the Aosta valley floor, about 600 m
	_check(low[0] < low[2] / 4, "while along the floor of the Aosta valley most of the ground stays clear in January (%d of %d places under snow, where the road climbs)" % [low[0], low[2]])

	var australia := MapData.load_pack("australia")
	var aus_rules := RouteRules.load_file("res://data/route_ground.json", _soils)
	var top_end := Route.new()
	top_end.add(132.4, -12.6)
	top_end.add(132.5, -12.65)
	australia.seasons = Seasons.for_map(australia, DayClock.day_of(2, 15))
	var wet := RouteGround.new(RouteSurvey.new(top_end, australia, aus_rules), australia, aus_rules)
	australia.seasons = Seasons.for_map(australia, DayClock.day_of(7, 15))
	var dry := RouteGround.new(RouteSurvey.new(top_end, australia, aus_rules), australia, aus_rules)
	australia.seasons = null
	var mud := _soils.index_of("mud")
	var muddy := 0
	var dry_muddy := 0
	var darker := true
	var places := 0
	var x := 50.0
	while x < wet.end_x - 50.0:
		places += 1
		var wet_top: Array = wet.stack(x, wet.height(x))[0]
		if wet_top[0] == mud and wet_top[1] > 0.05:
			muddy += 1
			darker = darker and wet.land_colour(x).get_luminance() < dry.land_colour(x).get_luminance()
		if dry.stack(x, dry.height(x))[0][0] == mud:
			dry_muddy += 1
		x += 100.0
	_check(muddy > places / 3 and dry_muddy < muddy / 3 and darker,
			"in Kakadu the Wet turns the top of the dirt to mud in February (%d of %d places) and darkens it; in July's Dry far less (%d)" % [muddy, places, dry_muddy])


# Along a route in Europe: [places with snow over the ground in January, in July, places looked at, whether the
# land is whiter where it lies]. Ground that is snow or ice of its own (a glacier) is not counted.
func _snow_on(points: Array, europe: MapData, rules: RouteRules) -> Array:
	var route := Route.new()
	for point: Array in points:
		route.add(point[0], point[1])
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(1, 15))
	var winter := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(7, 15))
	var summer := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	europe.seasons = null
	var plain := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	var snow := _soils.index_of("snow")
	var ice := _soils.index_of("ice")
	var found := [0, 0, 0, true]
	var x := 50.0
	while x < plain.end_x - 50.0:
		var own: Array = plain.stack(x, plain.height(x))
		if own[0][0] != snow and own[0][0] != ice:
			found[2] += 1
			var dressed: Array = winter.stack(x, winter.height(x))
			if dressed[0][0] == snow and dressed[0][1] > 0.1:
				found[0] += 1
				found[3] = found[3] and dressed.slice(1) == own and winter.land_colour(x).get_luminance() >= plain.land_colour(x).get_luminance()
			if summer.stack(x, summer.height(x))[0][0] == snow:
				found[1] += 1
		x += 100.0
	return found


func _the_water_as_the_season() -> void:
	var rules := RouteRules.new()
	rules.water = -0.5
	rules.season_water = 0.7
	rules.by_season = true
	_check(is_equal_approx(rules.water_now(), 0.7), "as the season, the water is the season's")
	rules.by_season = false
	_check(is_equal_approx(rules.water_now(), -0.5), "and with that unticked, the slider's")
	var path := "user://season_check_scale.json"
	rules.save_tuning(path)
	var back := RouteRules.new()
	back.load_tuning(path)
	_check(not back.by_season and is_equal_approx(back.water, -0.5), "the choice is kept with the scale")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({ "game_m_per_real_km": 150.0, "height_scale": 1.4, "water": 0.2 }))
	file.close()
	back.load_tuning(path)
	_check(back.by_season, "a player who never chose has the water as the season")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _a_trip_keeps_its_date() -> void:
	var path := "user://season_check_trip.json"
	var trip := Trip.new()
	trip.route.add(133.88, -23.70)
	trip.route.add(134.0, -23.0)
	trip.clock.day = DayClock.day_of(7, 4)
	trip.clock.year = 3
	trip.save(path)
	var back := Trip.load_saved(path)
	_check(back.clock.day == trip.clock.day and back.clock.year == 3, "a trip saved on 4 Jul of year 3 comes back on that date (%s)" % back.clock.date())
	var file := FileAccess.open(path, FileAccess.WRITE)   # a save from before there were dates
	file.store_string(JSON.stringify({ "format": Trip.FORMAT, "route": trip.route.to_rows(), "at_km": 2.0, "hour": 14.5, "day_minutes": 40.0, "elapsed": 3.0 }))
	file.close()
	var old := Trip.load_saved(path)
	_check(old.route.waypoints() == 2 and absf(old.clock.hour - 14.5) < 1e-6 and old.clock.day == DayClock.today() and old.clock.year == 1,
			"a trip saved before there were dates still loads, at its hour, on today's date (%s)" % old.clock.date())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
