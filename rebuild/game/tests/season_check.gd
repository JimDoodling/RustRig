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
	print("the leaves")
	_the_leaves_by_the_season()
	print("snow on things")
	_snow_on_things()
	print("the date changed on a drive")
	_the_date_changed_on_a_drive()
	print("grip in snow")
	_grip_in_snow()
	print("the water as the season")
	_the_water_as_the_season()
	print("the weather")
	_the_weather()
	print("ice")
	_water_freezes()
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
	var loose := _soils.index_of("loose_snow")
	var ice := _soils.index_of("ice")
	var found := [0, 0, 0, true]
	var x := 50.0
	while x < plain.end_x - 50.0:
		var own: Array = plain.stack(x, plain.height(x))
		if own[0][0] != snow and own[0][0] != ice and own[0][0] != loose:
			found[2] += 1
			var dressed: Array = winter.stack(x, winter.height(x))
			if (dressed[0][0] == snow or dressed[0][0] == loose) and dressed[0][1] > 0.05:
				found[0] += 1
				var under := dressed.slice(1)
				if not under.is_empty() and under[0][0] == snow and under.size() > own.size():
					under = under.slice(1)   # heavy snow: packed snow under the fresh
				found[3] = found[3] and under == own and winter.land_colour(x).get_luminance() >= plain.land_colour(x).get_luminance()
			if summer.stack(x, summer.height(x))[0][0] == snow:
				found[1] += 1
		x += 100.0
	return found


func _the_leaves_by_the_season() -> void:
	var july := Seasons.leaves(50.0, 100.0, DayClock.day_of(7, 15))
	var october := Seasons.leaves(50.0, 100.0, DayClock.day_of(10, 15))
	var january := Seasons.leaves(50.0, 100.0, DayClock.day_of(1, 15))
	_check(july == Vector2(1.0, 0.0), "at 50 N a deciduous tree is in full green leaf in July (%s)" % july)
	_check(october.y > 0.5 and october.x > 0.5, "in mid October it is turning (%.2f turned) and still mostly in leaf (%.2f)" % [october.y, october.x])
	_check(january.x == 0.0, "and in January it is bare (%.2f of its leaves)" % january.x)
	var late := Seasons.leaves(50.0, 100.0, DayClock.day_of(11, 25))
	_check(late.x < 0.25 and late.y == 1.0, "by late November the last leaves are coming down (%.2f left)" % late.x)
	var spring := Seasons.leaves(50.0, 100.0, DayClock.day_of(4, 30))
	_check(spring.x > 0.2 and spring.x < 0.9 and spring.y == 0.0, "on 30 April its new leaves are coming out (%.2f)" % spring.x)
	var south := [Seasons.leaves(-50.0, 100.0, DayClock.day_of(1, 15)), Seasons.leaves(-50.0, 100.0, DayClock.day_of(4, 15)), Seasons.leaves(-50.0, 100.0, DayClock.day_of(7, 15))]
	_check(south[0] == Vector2(1.0, 0.0) and south[1].y > 0.5 and south[2].x == 0.0,
			"at 50 S it is the other way about: green in January, turning in mid April (%.2f), bare in July" % south[1].y)
	var high := Seasons.leaves(46.0, 1800.0, DayClock.day_of(10, 1))
	var low := Seasons.leaves(46.0, 200.0, DayClock.day_of(10, 1))
	_check(high.y > low.y, "high in the mountains the leaves turn sooner (%.2f turned at 1,800 m on 1 Oct, %.2f at 200 m)" % [high.y, low.y])
	var vermont := Seasons.leaves(44.4, 485.0, DayClock.day_of(10, 5), -72.8)
	var eifel := Seasons.leaves(50.3, 485.0, DayClock.day_of(10, 5), 7.2)
	_check(vermont.y > 0.9 and vermont.x > 0.8 and eifel.y < 0.6,
			"in a continental autumn the leaves turn sooner: Vermont's maples at their height on 5 October (%.2f turned), the Eifel's beeches turning (%.2f)" % [vermont.y, eifel.y])
	var fallen := [Seasons.fallen(50.0, 100.0, DayClock.day_of(7, 15)), Seasons.fallen(50.0, 100.0, DayClock.day_of(11, 25)), Seasons.fallen(50.0, 100.0, DayClock.day_of(3, 1))]
	_check(fallen[0] == 0.0 and fallen[1] > 0.6 and fallen[2] < fallen[1] and fallen[2] > 0.0,
			"fresh fallen leaves lie under them in late November (%.2f), fewer and old by March (%.2f), none in July" % [fallen[1], fallen[2]])
	# the kinds, as painted: a beech loses its leaves and has bare twins; a spruce keeps its needles
	var art := FloraArt.shared("res://data/maps/europe/sprites.json")
	var beech := art.kind_of("beech")
	var spruce := art.kind_of("norway_spruce")
	var twins := 0
	for n in art.count[beech]:
		twins += int(art.bare[art.first[beech] + n] >= 0)
	_check(art.habit[beech] == FloraArt.DECIDUOUS and art.habit[spruce] == FloraArt.EVERGREEN and art.habit[art.kind_of("european_larch")] == FloraArt.LARCH,
			"a beech is deciduous, a larch a deciduous conifer, a spruce evergreen")
	_check(twins >= art.count[beech] - 1, "every leafy picture of a beech has its bare twin (%d of %d)" % [twins, art.count[beech]])
	_check(art.autumn[art.kind_of("silver_birch")].g > art.autumn[art.kind_of("sycamore")].g and art.autumn[art.kind_of("rowan")].r > 2.0 * art.autumn[art.kind_of("rowan")].g,
			"a birch turns yellow and a rowan red")
	_check(art.needles[spruce] == 1 and art.needles[beech] == 0, "needles fall from a spruce, leaves from a beech")
	# what the shader is told: an evergreen's code keeps all its leaves whatever the season
	var code := ScatterField.season_code(1.0, 0.0, 0.5, 1.0)
	_check(code % 32 == 31 and (code / 32) % 32 == 0 and (code / 1024) % 16 == 8 and code / 16384 == 3, "the season's code carries leaves, colour, snow and frost (%d)" % code)
	_check(not ScatterField.shown_now(FloraArt.BARE_TIME, Vector2(1.0, 0.0)) and ScatterField.shown_now(FloraArt.BARE_TIME, Vector2(0.0, 1.0))
			and ScatterField.shown_now(FloraArt.AUTUMN_TIME, Vector2(0.8, 1.0)) and not ScatterField.shown_now(FloraArt.AUTUMN_TIME, Vector2(1.0, 0.0)),
			"a tree painted bare is drawn only in winter, one painted in autumn colours only in autumn")
	_check(ScatterField.shown_now(FloraArt.FLOWER_TIME, Vector2(1.0, 0.0), true) and not ScatterField.shown_now(FloraArt.FLOWER_TIME, Vector2(1.0, 0.0), false),
			"a shrub painted in flower is drawn in flower only in the growing season (Jim: \"do these flowers stay in bloom at this time of year and with snow?\")")
	_check(art.dies_back[art.kind_of("meadow_flowers")] == 1 and art.dies_back[beech] == 0 and art.dies_back[spruce] == 0,
			"a meadow's flowers die back in winter (not drawn in the cold or under snow); trees do not")
	FloraArt.forget()


func _snow_on_things() -> void:
	var europe := MapData.load_pack("europe")
	var levels := []
	for row: Array in [[ALPS, 2400.0, 1, 20], [ALPS, 2400.0, 7, 15], [ALPS, 1300.0, 11, 25], [[6.95, 50.35], 550.0, 1, 20], [[6.95, 50.35], 550.0, 7, 15], [TAIGA, 400.0, 2, 1]]:
		var place: Array = row[0]
		var pack := europe if place != TAIGA else MapData.load_pack("siberia")
		var seasons := Seasons.for_map(pack, DayClock.day_of(row[2], row[3]))
		levels.append(Seasons.snow_level(seasons.snow_depth(place[0], place[1], row[1])))
	_check(levels[0] == 3 and levels[1] == 0, "high in the Alps (2,400 m) snow lies heavy on things in January (%d) and not at all in July (%d)" % [levels[0], levels[1]])
	_check(levels[2] >= 1 and levels[2] <= 2, "at 1,300 m in late November the first snow lies light or moderate (%d)" % levels[2])
	_check(levels[3] <= 2 and levels[4] == 0, "in the Eifel's hills (550 m) a January's snow is no more than moderate (%d), none in July" % levels[3])
	_check(levels[5] == 3, "in the taiga at the start of February it lies heavy (%d)" % levels[5])
	# moderate and heavy snow lie on the driven ground as fresh snow, heavy snow with packed snow under it; a dusting not at all
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, europe.beside("ground.json"))
	var route := Route.new()
	route.add(6.87, 45.92)
	route.add(6.99, 46.0)
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(1, 20))
	var ground := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	europe.seasons = null
	var loose := _soils.index_of("loose_snow")
	var packed := _soils.index_of("snow")
	var deepest := 0.0
	var packed_under := false
	var x := 50.0
	while x < ground.end_x - 50.0:
		var soils: Array = ground.stack(x, ground.height(x))
		if soils[0][0] == loose:
			deepest = maxf(deepest, soils[0][1] + (soils[1][1] if soils[1][0] == packed else 0.0))
			packed_under = packed_under or (soils[1][0] == packed and Seasons.snow_level(ground.snow_depth_at(x)) == 3)
		x += 100.0
	_check(deepest > 0.15 and packed_under, "up the Chamonix valley in January fresh snow lies up to %.2f m deep, with packed snow under it where it is heavy" % deepest)
	var bare := [[_soils.index_of("loam"), 0.3], [_soils.index_of("rock"), 0.0]]
	ground._dress(bare, Vector2(0.4, 0.0), 0.15)
	_check(bare.size() == 2, "a dusting lies on the ground for the eye only: it is driven as the ground it is")
	ground._dress(bare, Vector2(1.0, 0.0), 0.5)
	_check(bare[0][0] == loose and bare.size() == 3, "moderate snow is a layer of fresh snow (%.2f m)" % bare[0][1])


# Jim's F2 of 2026-12-11 9:05 PM: "changing the date doesn't seem to change the season". A drive set off in
# July up the Chamonix valley, its date then set to January: the ground and the land beside it are January's.
func _the_date_changed_on_a_drive() -> void:
	var europe := MapData.load_pack("europe")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, europe.beside("ground.json"))
	var route := Route.new()
	route.add(6.87, 45.92)
	route.add(6.99, 46.0)
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(7, 15))
	var ground := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	var land := ground.beside()
	var x := ground.end_x / 2.0
	var july := ground.snow_depth_at(x)
	var dry_mud := ground.season_at(x).y
	ground.rain_wet = 1.0
	_check(ground.season_at(x).y > maxf(dry_mud, 0.75), "rain soaking the ground turns its top to mud (%.2f, was %.2f)" % [ground.season_at(x).y, dry_mud])
	ground.rain_wet = 0.0
	var july_leaf := land.foliage(ground.on_map(x)[0], ground.on_map(x)[1], ground.height(x)).x
	ground.snow_depth_at(x + 300.0)   # (looked up, so kept)
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(1, 20))
	ground.set_seasons(europe.seasons)
	var january := ground.snow_depth_at(x)
	var top: Array = ground.stack(x, ground.height(x))[0]
	var january_leaf := land.foliage(ground.on_map(x)[0], ground.on_map(x)[1], ground.height(x)).x
	europe.seasons = null
	_check(july < 0.05 and january > 0.3 and (top[0] == _soils.index_of("loose_snow") or top[0] == _soils.index_of("snow")),
			"a July drive whose date is set to January lies under snow (%.2f deep, was %.2f)" % [january, july])
	_check(january_leaf < july_leaf, "and the trees beside it have lost their leaves (%.2f, were %.2f)" % [january_leaf, july_leaf])


func _the_weather() -> void:
	var taiga_winter := { "wet": 0.6, "snow": 1.0, "frozen": 1.0 }
	var wet_season := { "wet": 1.0, "snow": 0.0, "frozen": 0.0 }
	var dry_season := { "wet": 0.0, "snow": 0.0, "frozen": 0.0 }
	var counts := [{}, {}, {}]
	var weather := Weather.new(7)
	for k in 3:
		var here: Dictionary = [taiga_winter, wet_season, dry_season][k]
		for n in 600:
			var kind := weather._draw(here)
			counts[k][kind] = counts[k].get(kind, 0) + 1
	_check(counts[0].get(Weather.RAIN, 0) == 0 and counts[0].get(Weather.STORM, 0) == 0 and counts[0].get(Weather.SNOW, 0) > 60,
			"in a Siberian winter it snows (%d spells of 600) and never rains" % counts[0].get(Weather.SNOW, 0))
	var wet_rain: int = counts[1].get(Weather.RAIN, 0) + counts[1].get(Weather.STORM, 0)
	var dry_rain: int = counts[2].get(Weather.RAIN, 0) + counts[2].get(Weather.STORM, 0)
	_check(wet_rain > 3 * dry_rain and counts[2].get(Weather.CLEAR, 0) > 2 * counts[1].get(Weather.CLEAR, 0),
			"the wet season rains far more (%d spells) than the dry (%d), and the dry is clearer" % [wet_rain, dry_rain])
	weather.chosen = Weather.RAIN
	weather.start(taiga_winter)
	_check(weather.kind == Weather.SNOW, "rain chosen where it is freezing falls as snow")
	weather.chosen = Weather.STORM
	weather.start(wet_season)
	weather.wet = 0.0
	for n in 600:
		weather.step(1.0, wet_season)
	var soaked := weather.wet
	weather.choose(Weather.CLEAR, wet_season)
	for n in 2400:
		weather.step(1.0, wet_season)
	_check(soaked > 0.9 and weather.wet < 0.1, "ten minutes of storm soak the ground (%.2f wet), forty of sun dry it again (%.2f)" % [soaked, weather.wet])
	_check(weather.rain < 0.02 and weather.cloud < 0.05, "and the rain and cloud have cleared (%.2f, %.2f)" % [weather.rain, weather.cloud])
	weather.choose(Weather.FOG, wet_season)
	for n in 300:
		weather.step(1.0, wet_season)
	_check(weather.seen_m() < 200.0, "in thick fog one sees less than 200 m (%.0f m)" % weather.seen_m())


func _grip_in_snow() -> void:
	var loose := _soils.index_of("loose_snow")
	var packed := _soils.index_of("snow")
	var ice := _soils.index_of("ice")
	# a tyre in fresh snow sinks and its lugs bite: the snow's own shear (its friction, at road loads) is its grip;
	# on packed snow it hardly sinks and slides on the rubber's grip; ice is slickest
	var fresh := minf(_soils.value(loose, "rubber_grip"), tan(deg_to_rad(_soils.value(loose, "friction_angle_deg"))) + _soils.value(loose, "cohesion_kpa") / 100.0)
	var on_packed := minf(_soils.value(packed, "rubber_grip"), tan(deg_to_rad(_soils.value(packed, "friction_angle_deg"))) + _soils.value(packed, "cohesion_kpa") / 100.0)
	var on_ice := _soils.value(ice, "rubber_grip")
	_check(fresh > on_packed and on_packed > on_ice, "grip: fresh snow %.2f > packed snow %.2f > ice %.2f" % [fresh, on_packed, on_ice])
	_check(_soils.value(loose, "kphi_kn") < _soils.value(packed, "kphi_kn") / 10.0, "fresh snow bears far less than packed: a wheel sinks and drags in it")
	var rows := _soils.physics_rows()
	_check(rows[loose].get("packs_into", -1) == packed and rows[loose]["packs_after"] > 0.0, "the physics is told fresh snow packs under a wheel (rebuild/core/tests: the thrust and the packing measured)")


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


# A lake in Finland that a barge crosses in July is frozen over in December (Jim's F2s, 2026-12-11): no barge,
# and ice laid from its bed to its surface to drive on, with no water to float in; a creek freezes too.
func _water_freezes() -> void:
	var europe := MapData.load_pack("europe")
	var rules := RouteRules.load_file("res://data/route_ground.json", _soils, europe.beside("ground.json"))
	rules.game_m_per_real_km = 150.0
	rules.height_scale = 0.2
	var route := Route.new()
	for point: Array in [[26.2618171503643, 63.3218812771013], [25.7291074046873, 63.0930312506409], [25.8011348223992, 62.7632570725274]]:
		route.add(point[0], point[1])
	var lake := func(ground: RouteGround) -> Array: return ground.rivers.filter(func(river: RiverCrossing) -> bool: return river.to > 2700.0 and river.from < 3120.0)
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(7, 15))
	var summer := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	europe.seasons = Seasons.for_map(europe, DayClock.day_of(12, 11))
	var winter := RouteGround.new(RouteSurvey.new(route, europe, rules), europe, rules)
	europe.seasons = null
	var ice := _soils.index_of("ice")
	_check(lake.call(summer).size() == 1 and not summer.frozen(summer.pool_at(2900.0)), "in July a barge crosses the lake at 2,700 to 3,110 m, on open water")
	var over := winter.pools_between(2900.0, 2900.0)
	var chunk := winter.chunk_columns(floori(2900.0 / (RigSim.chunk_columns() * RigSim.column_width())))
	var k := int(fposmod(2900.0, RigSim.chunk_columns() * RigSim.column_width()) / RigSim.column_width())
	var top: float = chunk["tops"][k]
	_check(lake.call(winter).is_empty() and over.size() == 1 and winter.frozen(over[0]) and winter.pool_at(2900.0).is_empty(),
			"in December it is frozen over: no barge, and no water to float in (%d rivers, %d pools)" % [lake.call(winter).size(), over.size()])
	_check(over.size() == 1 and absf(top - over[0]["level"]) < 0.01 and chunk["materials"][k * RigSim.max_layers()] == ice and top > winter.height(2900.0) + 0.1,
			"its ice is laid from the bed (%.2f m) to the water's surface (%.2f m): driven on" % [winter.height(2900.0), top])
	var creeks := winter.pools_between(3150.0, 9000.0)
	_check(not creeks.is_empty() and creeks.all(func(pool: Dictionary) -> bool: return winter.frozen(pool)), "and so is the other water past it, fords and creeks (%d)" % creeks.size())
