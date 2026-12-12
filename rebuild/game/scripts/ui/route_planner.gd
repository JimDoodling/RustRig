class_name RoutePlanner
extends Control
## The map screen: lay a route by clicking the map, change it by dragging its places (the end too), its
## line (a new place there) and a place's knobs (RouteEditing), see how long it is, what it climbs and what it crosses,
## choose which names the maps show, find the rig, and set off. It edits the trip's route and asks to
## drive; the map data and the survey do the working out.

signal drive_requested
signal proving_ground_requested
signal garage_requested
signal pack_requested(pack: String)   # another continent was chosen
signal book_changed                   # a job was taken or given up: the haulage book wants saving

const INK := PanelKit.INK
const DIM := PanelKit.DIM
const AMBER := PanelKit.AMBER
const WATER := Color(0.3, 0.56, 0.72)
const PANEL := PanelKit.BOX
const PANEL_WIDTH := 430.0
const PROFILE_HEIGHT := 200.0
const EDGE := 20.0

var survey: RouteSurvey

var _map: MapData
var _rules: RouteRules
var _soils: SoilTable
var _trip: Trip
var _by_value: Array[Dictionary] = []  # the rule for each surface value of the map
var _colours: Array[Color] = []        # and its colour on the profile
var _scale_path := ""
var _view := MapView.new()
var _profile := HeightProfile.new()
var _numbers := Label.new()
var _pointer := Label.new()
var _notice := Label.new()
var _drive := Button.new()
var _blocked := false   # part of the route as it stands cannot be driven
const WORLD_TRIES := 4   # maps tried for an expedition anywhere in the world
const RULES_FILE := "res://data/route_ground.json"
const AWAY_KM := 0.5    # real km: a rig further than this from where the trip has it is somewhere else
var _distance := HSlider.new()
var _distance_value := Label.new()
var _heights := HSlider.new()
var _heights_value := Label.new()
var _water := HSlider.new()
var _water_value := Label.new()
var _by_season: CheckBox       # "As the season": the water is as the season has it where the rig is, not as the slider says
var _date := HSlider.new()     # the trip's date, a day of the year
var _date_value := Label.new()
var _find_rig: Button
var _packs := PackedStringArray()
var _continent := OptionButton.new()
var _credits := Label.new()
var _profile_box: FloatingPanel
var bar := ScreenBar.new()   # the strip along the top: menu, continent, the garage, proving ground, panels
var mods_screen := ModsScreen.new()   # mods and sharing: over the whole screen when asked for
var credits := CreditsScreen.new()   # everyone whose work is in the game, and the licences: over the whole screen when asked for
var _haulage: Haulage          # null: this map screen has no work to offer
var _book: HaulageBook
var _rig_kg := Callable()      # what the rig weighs as it would leave the garage
var _towns: Settlements
var _board := JobBoard.new()
var _offers: Array[Dictionary] = []   # the jobs on the board being read
var _picked := -1                     # which of them is picked
var _preview: Route                   # the straight road to where the picked job is bound
var _globe := GlobeView.new()         # all the maps on one turning globe (GameSettings "globe")
var _globe_words := Label.new()       # what is under the mouse on the globe
var _globe_button: Button
var _hidden_for_globe: Array[Control] = []   # the panels put out of sight while the globe is up
var creative := CreativePanel.new()   # creative drive: random expeditions to the player's wishes
var _creative_box: FloatingPanel
var _search := LineEdit.new()         # map search: a place's name typed in the bar along the top
var _found := PopupMenu.new()         # the names that match it, to pick from
var _found_names := PackedInt32Array()


## scale_path: where the two scale sliders are kept between runs.
## packs: the continents there are to choose from (their folder names), if more than the one.
## haulage, book, rig_kg: the rules of the work the settlements offer, the driver's book, and what the rig weighs.
func setup(map: MapData, rules: RouteRules, soils: SoilTable, trip: Trip, scale_path: String, packs: PackedStringArray = PackedStringArray(),
		haulage: Haulage = null, book: HaulageBook = null, rig_kg := Callable()) -> void:
	_haulage = haulage
	_book = book
	_rig_kg = rig_kg
	_soils = soils
	_scale_path = scale_path
	_packs = packs
	_map = map
	_rules = rules
	_build()
	_view.place_clicked.connect(_add)
	_view.back_requested.connect(_take_back)
	_view.pointed_at.connect(_point)
	_view.rig_drag = _drag_rig
	_view.zoomed_out_far.connect(func() -> void:
		if _globe_on():
			show_globe(true))
	_globe.map_picked.connect(_globe_picked)
	_globe.pointed_at.connect(func(words: String) -> void: _globe_words.text = words)
	creative.make_requested.connect(make_expedition)
	var settings: GameSettings = GameSettings._shared
	if settings != null:
		settings.changed.connect(_setting_changed)
	change_map(map, rules, trip, scale_path)


## Turn to another map, with its own rules for the ground and its own trip.
func change_map(map: MapData, rules: RouteRules, trip: Trip, scale_path: String) -> void:
	_scale_path = scale_path
	_map = map
	_rules = rules
	_trip = trip
	_by_value = rules.for_map(map)
	_colours.clear()
	for rule in _by_value:
		_colours.append(WATER if rule["ford"] else Color(String(_soils.looks[rule["top_soil"]]["light"])))
	survey = RouteSurvey.new(trip.route, map, rules)
	_towns = Settlements.new(map, _by_value) if _haulage != null else null
	_view.setup(map)
	_view.editing = RouteEditing.new(_view, trip.route, _route_to_change, _change_route, _takes_waypoint)
	_view.editing.told.connect(tell)
	_credits.text = "Map data: " + "  ".join(map.credits) + "  " + map.names().credit
	_distance.set_value_no_signal(rules.game_m_per_real_km)
	_heights.set_value_no_signal(rules.height_scale)
	_water.set_value_no_signal(rules.water)
	creative.use_map_scale(rules.game_m_per_real_km)
	_by_season.set_pressed_no_signal(rules.by_season)
	_date.set_value_no_signal(trip.clock.day)
	if _packs.find(map.pack) >= 0:
		_continent.select(_packs.find(map.pack))
	var rig := _rig_place()
	if rig.is_empty() and trip.route.waypoints() > 0:
		rig = trip.route.place_at(trip.at_km)
	if not rig.is_empty():
		_view.look_at_place(rig[0], rig[1], 2.5)
	show_trip()


## Bring everything on screen up to date with the trip (after a drive, or a change to the route).
func show_trip() -> void:
	var route := _trip.route
	_follow_the_season()
	survey.refresh()
	_picked = -1
	_show_work()
	var no_go: Array[bool] = []
	for rule in _by_value:
		no_go.append(not rule["drivable"] and not rule["ford"])   # water that cannot be driven is crossed by barge
	var blocked := survey.legs_crossing(no_go)
	var away := _rig_is_away()
	var under_way := not away and _trip.at_km > 0.0 and route.legs() > 0
	if _view.editing != null:
		_view.editing.rig_km = _trip.at_km if under_way else -INF
	_view.show_route(route, blocked, _rig_place() if _rig_known() else route.place_at(_trip.at_km) if under_way else PackedFloat64Array())
	_profile.show_survey(survey, _rules, _colours, _trip.at_km if under_way else -1.0)
	if _profile_box != null and _profile_box.is_inside_tree():
		_profile_box.fold_to(route.legs() == 0, false)   # just its bar while there is no route to show
	_drive.text = "Deliver the rig: %s" % _dollars(_delivery()["dollars"]) if away else "Carry on" if under_way else "Drive"
	_blocked = blocked.has(true)
	_drive.disabled = _book.has_job() if away else why_no_drive() != ""
	_find_rig.disabled = not under_way and not _rig_known()
	_distance_value.text = "%d m" % roundi(_rules.game_m_per_real_km)
	_heights_value.text = "x %.2f" % _rules.height_scale
	_water_value.text = RoutePlanner.water_words(_rules.water_now())
	_water.editable = not _rules.by_season or Seasons.left_out
	_date_value.text = DayClock.date_words(_trip.clock.day)
	if route.legs() == 0:
		_numbers.text = "The rig stands here.\nClick the map where the trip goes." if route.waypoints() == 1 and _rig_known() and not away else "Click the map where the trip starts,\nthen where it goes."
		_notice.text = _away_words() if away else ""
		return
	var summary := survey.summary()
	var lines := PackedStringArray()
	lines.append("%s km on the map, %s km to drive" % [_whole(summary["length_km"]), _whole(summary["length_km"] * _rules.game_m_per_real_km / 1000.0)])
	lines.append("Climbs %s m.  Lowest %d m, highest %d m." % [_whole(summary["climb_m"]), roundi(summary["lowest_m"]), roundi(summary["highest_m"])])
	lines.append("Steepest slope to drive: %d degrees" % roundi(_rules.driven_slope_deg(summary["steepest"])))
	var shares := PackedStringArray()
	for value in _by_value.size():
		var share: float = summary["km_by_surface"][value] / maxf(summary["length_km"], 0.001)
		if share >= 0.005:
			shares.append("%s %d%%" % [_by_value[value]["name"], roundi(share * 100.0)])
	lines.append("   ".join(shares))
	if under_way:
		var rig := route.place_at(_trip.at_km)
		lines.append("You are %s km in, at %s,\n%s." % [_whole(_trip.at_km), MapData.gps(rig[0], rig[1]), _from_place(rig[0], rig[1], _near(rig[0], rig[1]))])
	if _book != null and _book.metres_driven > 0.0:
		lines.append("Truly driven: %s m, %d milestones" % [_whole(_book.metres_driven), _book.milestones()])
	_numbers.text = "\n".join(lines)
	var by_barge := 0.0   # kilometres of water that cannot be driven: the sea
	for value in _by_value.size():
		if not _by_value[value]["drivable"] and _by_value[value]["ford"]:
			by_barge += summary["km_by_surface"][value]
	if away:
		_notice.text = _away_words()
	elif blocked.has(true):
		_notice.text = "The red part cannot be driven. Take it back, or go round."
	elif by_barge >= 0.05:
		_notice.text = "The route crosses %s km of sea: a barge takes you over." % (_whole(by_barge) if by_barge >= 1.0 else "%.1f" % by_barge)
	elif _trip.at_km >= route.length_km():
		_notice.text = "You have arrived. Click the map to go on from here."
	else:
		_notice.text = ""


# What the mouse may change of the route (RouteEditing): a copy of it, and the waypoint up to which nothing
# may change: the rig's place, if it is on the route (what has been driven is cut off there, on the copy).
func _route_to_change() -> Dictionary:
	var route := _trip.route.duplicate()
	var fixed := -1
	var cut := -1
	var away := _rig_is_away()
	if not away and _trip.at_km > 0.0 and route.legs() > 0:
		if _trip.at_km >= route.length_km() - 0.001:
			fixed = route.waypoints() - 1
		else:
			var at := route.leg_at(_trip.at_km)
			var leg := int(at[0])
			if at[1] <= 0.001:
				fixed = leg
			elif at[1] >= route.leg_length_km(leg) - 0.001:
				fixed = leg + 1
			else:
				fixed = route.split(leg, at[1])
				cut = leg
	elif not away and _rig_known() and route.waypoints() > 0 and not _rig_place().is_empty():
		fixed = 0   # the route starts where the rig stands
	elif _carrying():
		fixed = 0   # (the load is on the rig where the route starts)
	return { "route": route, "fixed": fixed, "cut_leg": cut }


# Take a copy of the route changed with the mouse as the route.
func _change_route(change: Dictionary) -> bool:
	var route: Route = change["route"]
	if _carrying() and route.waypoints() >= 2:   # an end dropped by where the load is bound ends there
		var to: Dictionary = _book.job["to"]
		var last := route.waypoints() - 1
		if MapData.distance_km(route.lons[last], route.lats[last], to["lon"], to["lat"]) <= _haulage.town_km(_rules.game_m_per_real_km):
			route.move(last, to["lon"], to["lat"])
	_trip.route.take(route)
	_trip.keep_on_route()
	show_trip()
	return true


func _takes_waypoint(lon: float, lat: float) -> bool:
	return _map.contains(lon, lat) and _by_value[_map.surface_at(lon, lat)]["drivable"]


func _add(lon: float, lat: float) -> void:
	_view.editing.forget()
	if _carrying():   # a click by where the load is bound ends the route there
		var to: Dictionary = _book.job["to"]
		if MapData.distance_km(lon, lat, to["lon"], to["lat"]) <= _haulage.town_km(_rules.game_m_per_real_km):
			lon = to["lon"]
			lat = to["lat"]
	if not _by_value[_map.surface_at(lon, lat)]["drivable"]:
		_notice.text = "That is the sea."
		return
	var rig := _rig_place()
	if _trip.route.waypoints() == 0 and _rig_known() and not rig.is_empty() and _haulage != null \
			and MapData.distance_km(lon, lat, rig[0], rig[1]) <= _haulage.town_km(_rules.game_m_per_real_km):   # a click by the rig starts the trip where it stands
		lon = rig[0]
		lat = rig[1]
	_trip.route.add(lon, lat)
	show_trip()


## Why the Drive button would not set off as things stand; "" if it would.
func why_no_drive() -> String:
	if _trip.route.legs() == 0:
		return "There is no route."
	if _blocked:
		return "Part of the route cannot be driven (the red part on the map)."
	if _rig_is_away():
		return "The rig is not at this route: lay the route from where the rig stands, or have the rig delivered to its start."
	if _trip.at_km >= _trip.route.length_km():
		return "The rig is at the end of the route."
	return ""


## For a helper program: lay a route through these [lon, lat] places in place of the one there, the rig at
## its start. Gives "" when it is laid, else why not (and the route is as it was).
func lay_route(points: Array) -> String:
	if _carrying():
		return "The rig has a load on, bound for a place on this map: its route is not laid afresh."
	var places := PackedFloat64Array()
	for point: Variant in points:
		if not (point is Array and point.size() == 2 and (point[0] is float or point[0] is int) and (point[1] is float or point[1] is int)):
			return "Each point is [lon, lat], two numbers."
		if not _map.contains(point[0], point[1]):
			return "%s, %s is off the map of %s." % [point[0], point[1], _map.name]
		if not _by_value[_map.surface_at(point[0], point[1])]["drivable"]:
			return "%s, %s is in the sea." % [point[0], point[1]]
		places.append(point[0])
		places.append(point[1])
	if places.size() < 4:
		return "A route has two places or more."
	_view.editing.forget()
	_trip.route.clear()
	_trip.at_km = 0.0
	for n in range(0, places.size(), 2):
		_trip.route.add(places[n], places[n + 1])
	if _book != null:
		_book.rig_at = { "pack": _map.pack, "lon": places[0], "lat": places[1] }   # a helper's rig is set down where its route starts
	show_trip()
	return ""


## For a helper program: the three scale sliders, set as if by hand (each keeps within its own ends).
func scale_to(game_m_per_real_km: float, heights: float, water: float) -> void:
	if is_equal_approx(game_m_per_real_km, _rules.game_m_per_real_km) and is_equal_approx(heights, _rules.height_scale) and is_equal_approx(water, _rules.water):
		return
	_distance.set_value_no_signal(game_m_per_real_km)
	_heights.set_value_no_signal(heights)
	_water.set_value_no_signal(water)
	if not is_equal_approx(water, _rules.water):
		_by_season.set_pressed_no_signal(false)   # a helper that sets the water wants that water, not the season's
	_scale_changed(0.0)


func _take_back() -> void:
	_view.editing.forget()
	if _carrying() and _trip.route.waypoints() <= 1:
		_notice.text = "The load is on the rig here."
		return
	var at_the_rig := _rig_known() and not _rig_is_away() and not _rig_place().is_empty()
	if at_the_rig:
		_start_at_the_rig()   # the rig stays where it is: the route is not taken back past it
	var only_the_rig := at_the_rig and _trip.route.waypoints() == 1
	_trip.route.remove_last()
	_trip.keep_on_route()
	show_trip()
	if only_the_rig:
		_notice.text = "The rig stays where it is. Click where another trip starts and the rig can be delivered there, or press Clear to go on from the rig."


func _clear() -> void:
	_view.editing.forget()
	var rig := _rig_place()
	_trip.route.clear()
	_trip.at_km = 0.0
	if not rig.is_empty() and (_carrying() or _rig_known()):   # the rig stays where it stands: the next trip goes on from there
		_trip.route.add(rig[0], rig[1])
	show_trip()


# What the rig has already driven of the route is let go: the route begins where the rig stands.
func _start_at_the_rig() -> void:
	var route := _trip.route
	if _trip.at_km <= 0.0 or route.legs() == 0:
		return
	if _trip.at_km >= route.length_km() - 0.001:
		var end := route.place_at(route.length_km())
		route.clear()
		route.add(end[0], end[1])
	else:
		var at := route.leg_at(_trip.at_km)
		var first := int(at[0])
		if at[1] >= route.leg_length_km(first) - 0.001:
			first += 1
		elif at[1] > 0.001:
			first = route.split(first, at[1])
		for n in first:
			route.remove(0)
	_trip.at_km = 0.0


# Where the rig is on this map: [lon, lat]. Empty if it is on another continent, or before it has been anywhere.
func _rig_place() -> PackedFloat64Array:
	if _rig_known():
		return PackedFloat64Array([_book.rig_at["lon"], _book.rig_at["lat"]]) if _book.rig_at["pack"] == _map.pack else PackedFloat64Array()
	return _trip.route.place_at(_trip.at_km) if _trip.route.waypoints() > 0 else PackedFloat64Array()


# True once the rig has been driven or delivered somewhere: from then on it is where it is.
func _rig_known() -> bool:
	return _book != null and not _book.rig_at.is_empty()


# True if the rig is not where this trip would set off from: it is on another continent, or the route was laid somewhere else.
func _rig_is_away() -> bool:
	if not _rig_known() or _trip.route.waypoints() == 0:
		return false
	if _book.rig_at["pack"] != _map.pack:
		return true
	var here := _trip.route.place_at(_trip.at_km)
	return MapData.distance_km(here[0], here[1], _book.rig_at["lon"], _book.rig_at["lat"]) > AWAY_KM


# What it would take to have the rig carried to the start of the route: { dollars, hours, km, by_sea }.
func _delivery() -> Dictionary:
	var start := _trip.route.place_at(0.0)
	var by_sea: bool = _book.rig_at["pack"] != _map.pack
	var km := MapData.distance_km(_book.rig_at["lon"], _book.rig_at["lat"], start[0], start[1])
	var offer := _haulage.rig_delivery(km, by_sea)
	offer["km"] = km
	offer["by_sea"] = by_sea
	return offer


func _away_words() -> String:
	var offer := _delivery()
	var where := "in %s" % String(_book.rig_at["pack"]).capitalize() if offer["by_sea"] else "%s km from this route's start, at %s" % [_whole(offer["km"]), MapData.gps(_book.rig_at["lon"], _book.rig_at["lat"])]
	if _book.has_job():
		return "The rig is %s, with a load on: hand the load over or give the job up before the rig is delivered anywhere." % where
	return "The rig is %s. It can be %s to the start of this route: %s, %s. Or press Clear to go on from the rig." % [where,
			"shipped" if offer["by_sea"] else "delivered by road", _dollars(offer["dollars"]), Haulage.hours_words(offer["hours"])]


# The Drive button: set off, or with the rig somewhere else, have it brought to the start of the route.
func _drive_pressed() -> void:
	if not _rig_is_away():
		drive_requested.emit()
		return
	if _book.has_job():
		return
	var offer := _delivery()
	var start := _trip.route.place_at(0.0)
	_book.pay_out(int(offer["dollars"]))
	_trip.clock.spend(float(offer["hours"]) * 60.0)
	_book.rig_at = { "pack": _map.pack, "lon": start[0], "lat": start[1] }
	_trip.at_km = 0.0
	book_changed.emit()
	show_trip()
	_notice.text = "The rig has been %s: %s, %s on the way. It is %s." % ["shipped here" if offer["by_sea"] else "delivered", _dollars(offer["dollars"]), Haulage.hours_words(offer["hours"]), _trip.clock.words()]


# True while the rig has a load on that is bound for a place on this map.
func _carrying() -> bool:
	return _haulage != null and _book.has_job() and _book.job["pack"] == _map.pack


# Bring the work panel up to date: the job in hand, or the board of the settlement the rig is at.
func _show_work() -> void:
	if _haulage == null:
		return
	_view.show_instead(null)
	_view.flag(0.0, 0.0, "")
	_offers.clear()
	_preview = null
	var rig := _rig_place()
	if not rig.is_empty() and _book.room() >= float(_haulage.fuel["least_to_fill"]):   # in a town the rig is filled up, tank and cans, and what goes in is paid for
		var pump := _towns.nearest(rig[0], rig[1])
		if not pump.is_empty() and pump["km"] <= _haulage.town_km(_rules.game_m_per_real_km) and _book.fill_up(_haulage, pump["name"]) > 0:
			book_changed.emit()
	var money := "In the book: %s" % _dollars(_book.money)
	if _book.tank_holds > 0.0:
		money += ".  %s" % _fuel_words()
	if _book.has_job():
		var job := _book.job
		if job["pack"] != _map.pack:
			_board.show_words("Work", "%s is on the rig on another continent, bound for %s.\n%s" % [_haulage.words(job), job["to"]["name"], money], _book.last)
			return
		var left := _book.hours_left(_trip.clock.elapsed)
		var kind := _haulage.cargo_of(job["cargo"])
		var lines := PackedStringArray()
		lines.append("%s (%s kg) from %s, for %s." % [_haulage.words(job), _whole(job["kg"]), job["from"]["name"], job["to"]["whom"]])
		lines.append("Pays $%s.  %s." % [_whole(job["pay"]), "Due in %s" % Haulage.hours_words(left) if left >= 0.0 else "%s late" % Haulage.hours_words(left)])
		lines.append("The load is %d%% whole; %d%% is asked." % [roundi(float(job["condition"]) * 100.0), roundi(float(job["standard"]) * 100.0)])
		if not rig.is_empty():
			var away := MapData.distance_km(rig[0], rig[1], job["to"]["lon"], job["to"]["lat"])
			lines.append("It is bound %s km %s of the rig: the green ring. Click by the ring to end your route there. The load is handed over when you pull up." % [
					"%.1f" % away if away < 9.95 else _whole(away), MapData.compass(rig[0], rig[1], job["to"]["lon"], job["to"]["lat"])])
		lines.append("It rides where you put it: open the garage and drag each piece. Left alone, the loaders put it where it rides lowest behind the seat." if not job.has("places") else
				"It rides where you put it in the garage.")
		_view.flag(job["to"]["lon"], job["to"]["lat"], "%s here" % _haulage.words(job))
		_board.show_job("On the rig", money, "\n".join(lines), _book.last)
		return
	if rig.is_empty():
		_board.show_words("Work", "Every town has loads waiting. Click the map at a town to start there, and its board comes up.\n%s" % money, _book.last)
		return
	var here := _towns.nearest(rig[0], rig[1])
	var drop := _book.drop
	if not drop.is_empty() and drop["pack"] == _map.pack and MapData.distance_km(rig[0], rig[1], drop["lon"], drop["lat"]) <= 2.0 * _haulage.deliver_km(_rules.game_m_per_real_km):
		# where a local load was handed over: there may be a load to take back to town
		_offers = _haulage.backload(drop, _rules.game_m_per_real_km, _trip.clock.day_minutes)
		var back_rows := PackedStringArray()
		for job in _offers:
			back_rows.append("%s  back to %s, %s km   $%s" % [_haulage.words(job), job["to"]["name"], "%.1f" % job["km"] if job["km"] < 9.95 else _whole(job["km"]), _whole(job["pay"])])
		var back_card := "A load back saves an empty run: it pays less than a run out, but the rig is going that way anyway." if not _offers.is_empty() else \
				"Nothing to take back today: the run home is empty. The board is at %s." % drop["town"]["name"]
		if _picked >= 0 and _picked < _offers.size():
			back_card = _card(_offers[_picked], rig)
		var place: String = drop["name"]   # "the homestead 21 km N of Alice Springs": the heading is "At the homestead"
		var number := RegEx.create_from_string(" [0-9]").search(place)
		_board.show_offers("At %s" % (place if number == null else place.left(number.get_start())), money, back_rows, _picked, back_card, _book.last)
		return
	if here.is_empty() or here["km"] > _haulage.town_km(_rules.game_m_per_real_km):
		var where := "" if here.is_empty() else "The nearest board is at %s, %s km %s of the rig." % [here["name"], "%.1f" % here["km"] if here["km"] < 9.95 else _whole(here["km"]),
				MapData.compass(rig[0], rig[1], here["lon"], here["lat"])]
		_board.show_words("Work", "No board out here. %s\n%s" % [where, money], _book.last)
		return
	var with_points := _book.points_at(_map.pack, here["name"])
	var rank: Dictionary = _haulage.standings[_haulage.standing(with_points)]
	var others := _towns.near(here["lon"], here["lat"], int(rank["reach"]), here["name"], float(_haulage.near["towns_from"]) * _haulage.town_km(_rules.game_m_per_real_km))
	_offers = _haulage.board(here, others, with_points, _book.turn + floori(_trip.clock.elapsed / 24.0), _map.pack, _book.heard, _rules.game_m_per_real_km, _trip.clock.day_minutes,
			func(lon: float, lat: float) -> bool: return _map.contains(lon, lat) and _by_value[_map.surface_at(lon, lat)]["drivable"])
	var rows := PackedStringArray()
	for job in _offers:
		rows.append("%s%s  to %s%s   $%s" % ["Asked for you:  " if job["asked_for"] else "", _haulage.words(job), job["to"]["name"], "" if job["local"] else ", %s km" % _whole(job["km"]), _whole(job["pay"])])
	var under := "%s knows you as: %s.    %s" % [here["name"], rank["name"], money]
	if _book.heard > 0:
		under += "\nWord of a load given up has got here: a job fewer on the board until you deliver one well."
	var card := "Pick a job to see the road it asks for." if not _offers.is_empty() else "Nothing on the board today."
	if _picked >= 0 and _picked < _offers.size():
		card = _card(_offers[_picked], rig)
	_board.show_offers("Work at %s" % here["name"], under, rows, _picked, card, _book.last)


## Say a line under the route's numbers.
func tell(line: String) -> void:
	_notice.text = line


## The towns of the map in view.
func towns() -> Settlements:
	return _towns


# "Tank dry: on the drive, G has fuel brought out", "Tank 43 of 60 litres, about 210 km, and 20 in cans"
func _fuel_words() -> String:
	if _book.dry():
		return "The tank is dry%s" % (": pour a can in on foot (R), or G on the drive has fuel brought out" if _book.in_cans > 0.0 else ": on the drive, G has fuel brought out")
	return "Tank %d of %d litres, about %s km%s" % [roundi(_book.in_tank), roundi(_book.tank_holds), _whole(_book.range_km(_haulage)),
			"" if _book.cans == 0 else ", and %d in cans" % roundi(_book.in_cans)]


# The card of a job on the board: its five facts, with the straight road to it drawn on the map and its
# heights and ground on the strip below.
func _card(job: Dictionary, rig: PackedFloat64Array) -> String:
	var kind := _haulage.cargo_of(job["cargo"])
	_preview = Route.new()
	_preview.add(rig[0], rig[1])
	_preview.add(job["to"]["lon"], job["to"]["lat"])
	var road := RouteSurvey.new(_preview, _map, _rules)
	_view.show_instead(_preview)
	_view.flag(job["to"]["lon"], job["to"]["lat"], "To here")
	_profile.show_survey(road, _rules, _colours, -1.0)
	var summary := road.summary()
	var lines := PackedStringArray()
	lines.append("%s for %s." % [_haulage.words(job), job["to"]["whom"]])
	var rig_kg: float = _rig_kg.call() if _rig_kg.is_valid() else 0.0
	lines.append("%s kg%s." % [_whole(job["kg"]), "" if rig_kg <= 0.0 else ", on a rig of %s kg" % _whole(rig_kg)])
	var shares := PackedStringArray()
	for value in _by_value.size():
		var share: float = summary["km_by_surface"][value] / maxf(summary["length_km"], 0.001)
		if share >= 0.05:
			shares.append("%s %d%%" % [_by_value[value]["name"], roundi(share * 100.0)])
	lines.append("Straight there: %s km to drive, climbing %s m. %s." % [_whole(summary["length_km"] * _rules.game_m_per_real_km / 1000.0), _whole(summary["climb_m"]), ", ".join(shares)])
	var price: float = _haulage.fuel[_book.fuel_kind]["price"]
	var per_100 := _book.litres_per_100_km(_haulage)
	if per_100 > 0.0:
		var litres := per_100 * float(summary["length_km"]) / 100.0
		lines.append("On its record your rig burns %d litres to 100 km: about %d litres there, $%d%s." % [roundi(per_100), roundi(litres), roundi(litres * price),
				", and as much to come back empty" if job["local"] else ""])
		if job.get("back", false):
			lines.append("The rig is going that way anyway: the fuel is spent with or without it.")
		var aboard := _book.in_tank + _book.in_cans
		if litres * (2.0 if job["local"] else 1.0) > aboard:
			lines.append("That is more than the %d litres aboard: plan a town to fill up at on the way, or carry more." % roundi(aboard))
	else:
		lines.append("Fuel is paid for when you fill up at a town: $%.2f a litre." % price)
	lines.append("Pays $%s ($%.2f a km), and $%s more on time: due in %s." % [_whole(job["pay"]), float(job["pay"]) / maxf(float(job["km"]), 0.1), _whole(float(job["pay"]) * float(_haulage.pay["on_time"])), Haulage.hours_words(job["hours"])])
	if kind.get("fragile", false):
		lines.append("Fragile: knocks over %s g harm it. $%s more if it arrives %d%% whole, less if it does not." % [str(kind["takes_g"]), _whole(float(job["pay"]) * float(kind["bonus"])),
				roundi(float(job["standard"]) * 100.0)])
	else:
		lines.append("Must arrive %d%% whole: only hard knocks and a rig that goes over harm it." % roundi(float(job["standard"]) * 100.0))
	lines.append("Taking it lays the straight road there. Change it as you like.")
	return "\n".join(lines)


func _pick(offer: int) -> void:
	_picked = -1 if offer == _picked else offer
	if _picked < 0:
		show_trip()   # the strip goes back to the trip's own road
	else:
		_show_work()


# The picked job goes into the book, and the trip is the road to where it is bound.
func _take_job() -> void:
	if _picked < 0 or _picked >= _offers.size() or _preview == null:
		return
	_book.take(_offers[_picked], _trip.clock.elapsed)
	_trip.route.take(_preview)
	_trip.at_km = 0.0
	book_changed.emit()
	show_trip()


func _give_up_job() -> void:
	if not _book.has_job():
		return
	_book.give_up(_haulage)
	book_changed.emit()
	show_trip()


func _point(lon: float, lat: float) -> void:
	if not _map.contains(lon, lat):
		_pointer.text = ""
		return
	_pointer.text = "%s    %d m    %s\n%s" % [MapData.gps(lon, lat), roundi(_map.height_at(lon, lat)),
			_by_value[_map.surface_at(lon, lat)]["name"], _from_place(lon, lat, _near(lon, lat))]
	var why := _view.why_under(_view.place_on_screen(lon, lat))   # over a wild place on the map: why it is known
	if why != "":
		_pointer.text += "\n" + why


# The place to tell a point by: the wild place it is in, else the nearest town or wild place.
func _near(lon: float, lat: float) -> Dictionary:
	var town := _map.nearest_place(lon, lat)
	var wild := _map.nearest_wild_place(lon, lat)
	return wild if not wild.is_empty() and (wild["inside"] or wild["km"] < town["km"]) else town


# "35 km NE of Alice Springs", "in Landmannalaugar"
func _from_place(lon: float, lat: float, near: Dictionary) -> String:
	if near.get("inside", false):
		return "in %s" % near["name"]
	if near["km"] < 1.0:
		return "at %s" % near["name"]
	return "%d km %s of %s" % [roundi(near["km"]), MapData.compass(near["lon"], near["lat"], lon, lat), near["name"]]


# The map search: show the names that match what is typed under the box.
func _search_typed(typed: String) -> void:
	_found_names = _map.names().find(typed, 10) if _map != null else PackedInt32Array()
	_found.clear()
	if _found_names.is_empty():
		_found.hide()
		return
	var names := _map.names()
	for k in _found_names.size():
		var n := _found_names[k]
		var at := names.at[n]
		var near := _from_place(_map.lon_of(at.x), _map.lat_of(at.y), _near(_map.lon_of(at.x), _map.lat_of(at.y)))
		var also := "" if near.begins_with("at ") or near.begins_with("in ") else "   (%s)" % near
		_found.add_item("%s, %s%s" % [names.words[n], names.kind[n], also], k)
	var box := _search.get_global_rect()
	_found.popup(Rect2i(Vector2i(box.position + Vector2(0.0, box.size.y + 2.0)), Vector2i(roundi(box.size.x), 0)))
	_search.grab_focus.call_deferred()   # (typing goes on in the box while the list is up)
	_search.caret_column = _search.text.length()


# Go to one of the names found: bring it to the middle of the view, close enough to see round it, and pin it.
func _go_to_name(k: int) -> void:
	if k < 0 or k >= _found_names.size():
		return
	var names := _map.names()
	var n := _found_names[k]
	var lon := _map.lon_of(names.at[n].x)
	var lat := _map.lat_of(names.at[n].y)
	_view.look_at_place(lon, lat, 6.0)
	_view.pin(lon, lat, names.words[n])
	_point(lon, lat)
	_found.hide()
	_search.release_focus()


## Somewhere on this map a rig could be driven, picked at random: [lon, lat], or empty if none was found.
func random_place(dice := RandomNumberGenerator.new()) -> PackedFloat64Array:
	for attempt in 400:
		var lon := _map.lon_of(dice.randf() * _map.width)
		var lat := _map.lat_of(dice.randf() * _map.height)
		if _takes_waypoint(lon, lat):
			return PackedFloat64Array([lon, lat])
	return PackedFloat64Array()


func _random_place() -> void:
	var place := random_place()
	if place.is_empty():
		return
	_view.look_at_place(place[0], place[1], 6.0)
	_point(place[0], place[1])
	var words := _from_place(place[0], place[1], _near(place[0], place[1]))   # "35 km NE of Alice Springs"
	_view.pin(place[0], place[1], words.substr(0, 1).to_upper() + words.substr(1))


# The rig dragged along the route on the map, to skip a stretch of the trip: the place on the route nearest
# (lon, lat), and once let go (done) the trip goes on from there. Nothing is counted as driven for it. Empty: it
# cannot be moved (no route here, the rig is away from it, or a load is on).
func _drag_rig(lon: float, lat: float, done: bool) -> PackedFloat64Array:
	var route := _trip.route
	if route.legs() == 0 or _rig_is_away():
		return PackedFloat64Array()
	if _carrying():
		if done:
			tell("A load is on: drive it there. The rig can be moved along the route once it is handed over.")
		return PackedFloat64Array()
	var km := route_km_near(lon, lat)
	var place := route.place_at(km)
	if done:
		_trip.at_km = km
		if _rig_known():
			_book.rig_at = { "pack": _map.pack, "lon": place[0], "lat": place[1] }
		show_trip()
		tell("The rig is moved to %s km along the route. Only the road driven counts as driven." % _whole(km))
		book_changed.emit()   # (saves the trip and the book)
	return place


## How far along the route its nearest place to (lon, lat) is, in km.
func route_km_near(lon: float, lat: float) -> float:
	var route := _trip.route
	var best := INF
	var km := 0.0
	for leg in route.legs():
		var near := route.nearest_on_leg(leg, lon, lat)
		if near[1] < best:
			best = near[1]
			km = route.km_at_waypoint(leg) + near[0]
	return clampf(km, 0.0, route.length_km())


func _look_at_rig() -> void:
	if _rig_known() and _book.rig_at["pack"] != _map.pack:
		pack_requested.emit(_book.rig_at["pack"])   # it is on another continent: that map comes up, at the rig
		return
	var rig := _rig_place()
	if not rig.is_empty():
		_view.look_at_place(rig[0], rig[1], 6.0)


func _scale_changed(_value: float) -> void:
	creative.use_map_scale(_distance.value)
	_rules.game_m_per_real_km = _distance.value
	_rules.height_scale = _heights.value
	_rules.water = _water.value
	_rules.by_season = _by_season.button_pressed
	_trip.clock.day = int(_date.value)
	_rules.save_tuning(_scale_path)
	show_trip()


## How wet the times are, in words: "As mapped", "Flood 40%", "Drought 25%".
static func water_words(water: float) -> String:
	return "As mapped" if absf(water) < 0.025 else "%s %d%%" % ["Flood" if water > 0.0 else "Drought", roundi(absf(water) * 100.0)]


# The seasons on the trip's date (MapData.seasons: the next drive's snow, mud and floods), and how high the
# water runs as the season has it where the rig is, or where the trip sets off.
func _follow_the_season() -> void:
	if _map.seasons == null or _map.seasons.day != _trip.clock.day:
		_map.seasons = Seasons.for_map(_map, _trip.clock.day)
	var at := _rig_place()
	if at.is_empty() and _trip.route.waypoints() > 0:
		at = _trip.route.place_at(_trip.at_km)
	_rules.season_water = _map.seasons.at(at[0], at[1])["flood"] if _map.seasons != null and at.size() >= 2 else 0.0


func _build() -> void:
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_globe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_globe.visible = false
	_globe.set_packs(_packs if not _packs.is_empty() else PackedStringArray([_map.pack]))
	add_child(_globe)
	var globe_help := PanelKit.text(_globe_words, "", 16, INK)
	globe_help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	globe_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	globe_help.autowrap_mode = TextServer.AUTOWRAP_OFF
	globe_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	globe_help.offset_top = -64.0
	globe_help.offset_bottom = -24.0
	globe_help.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	globe_help.add_theme_constant_override("outline_size", 6)
	_globe.add_child(globe_help)

	# The route: what is laid, what it is like, and setting off. Top left.
	var route_box := _box("map_route", "Route", Vector2(PANEL_WIDTH, 0.0), Vector2(0.0, 0.0))
	route_box.can_close = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	route_box.add_child(column)
	var how := PanelKit.hint("Click the map to lay the route; right-click takes the last point back. Drag the route's end, a place or its line to change it. Drag bare land to move the map, wheel to zoom.")
	how.visible = _hints_shown()
	column.add_child(how)
	column.add_child(PanelKit.text(_numbers, "", 17, INK))
	column.add_child(PanelKit.text(_notice, "", 16, AMBER))
	column.add_child(PanelKit.text(_pointer, "\n", 14, DIM))
	var buttons := HFlowContainer.new()   # (wraps when "Deliver the rig: $4,840" makes the row too wide for the panel)
	buttons.add_theme_constant_override("h_separation", 8)
	buttons.add_theme_constant_override("v_separation", 8)
	column.add_child(buttons)
	_drive.theme_type_variation = "Primary"
	_drive.focus_mode = Control.FOCUS_NONE
	_drive.custom_minimum_size = Vector2(170.0, 46.0)
	_drive.add_theme_font_size_override("font_size", 20)
	_drive.pressed.connect(_drive_pressed)
	buttons.add_child(_drive)
	buttons.add_child(PanelKit.button("Take back", _take_back))
	buttons.add_child(PanelKit.danger("Clear", _clear))
	_find_rig = PanelKit.button("Find the rig", _look_at_rig)
	column.add_child(_find_rig)
	add_child(route_box)

	# How the trip is scaled and how wet the times are: under the route
	var world_box := _box("map_world", "Scale and water", Vector2(PANEL_WIDTH, 0.0), Vector2(0.0, 0.55))
	var world := VBoxContainer.new()
	world.add_theme_constant_override("separation", 8)
	world_box.add_child(world)
	world.add_child(_slider_row("A real kilometre is driven as", _distance, _distance_value, 50.0, 1000.0, 10.0, _rules.game_m_per_real_km))
	world.add_child(_slider_row("Heights are stretched", _heights, _heights_value, 0.2, 2.0, 0.05, _rules.height_scale))
	world.add_child(_slider_row("Drought to flood", _water, _water_value, -1.0, 1.0, 0.05, _rules.water))
	_water_value.autowrap_mode = TextServer.AUTOWRAP_OFF
	_water_value.custom_minimum_size.x = 96.0
	_water.tooltip_text = "How wet the times are. To the left a drought: creeks and lesser rivers dry up, great rivers run narrow, lakes draw back.\nTo the right a flood: every water rises and spreads over the low land beside it, as far as the land lets it.\nIn the middle the water is as the map has it."
	_by_season = _switch("As the season", _rules.by_season, func(_on: bool) -> void: _scale_changed(0.0))
	_by_season.tooltip_text = "The water runs as high as it does in this season where the rig is: the Okavango floods in July, the Top End's creeks run in the Wet, the Amazon is highest in June.\nUntick it to set drought or flood with the slider."
	world.add_child(_by_season)
	world.add_child(_slider_row("Date", _date, _date_value, 0.0, DayClock.YEAR_DAYS - 1.0, 1.0, 0.0))
	_date_value.autowrap_mode = TextServer.AUTOWRAP_OFF
	_date.tooltip_text = "The trip's date. The seasons go by it: snow lies in the winter's mountains and the far north and south, the wet season turns clay and loam to mud, and the rivers rise and fall.\nThe sun goes by it too: long days in summer, short in winter, the midnight sun and the polar night."
	add_child(world_box)

	# What the maps show, and whose data they are: bottom left
	var layers_box := _box("map_layers", "Map layers", Vector2(PANEL_WIDTH, 0.0), Vector2(0.0, 1.0))
	var layer_rows := VBoxContainer.new()
	layer_rows.add_theme_constant_override("separation", 6)
	layers_box.add_child(layer_rows)
	var layers := MapLayers.shared()
	var switches := HFlowContainer.new()
	switches.add_theme_constant_override("h_separation", 12)
	layer_rows.add_child(switches)
	for group in MapNames.GROUPS.size():
		switches.add_child(_switch(MapNames.GROUPS[group], layers.groups[group], layers.show_group.bind(group)))
	switches.add_child(_switch("Latitude and longitude", layers.grid, layers.show_grid))
	switches.add_child(_switch("Contour lines", layers.contours, layers.show_contours))
	layer_rows.add_child(PanelKit.text(_credits, "", 11, DIM))
	_credits.add_theme_font_size_override("font_size", 12)
	_credits.custom_minimum_size.x = PANEL_WIDTH - 40.0   # wraps to the panel's width even while it is folded
	var foot := PanelKit.row()
	foot.add_child(PanelKit.button("Credits and licences", credits.bring_up, "Flat"))
	foot.add_child(PanelKit.button("Mods and sharing", mods_screen.bring_up, "Flat"))
	layer_rows.add_child(foot)
	add_child(layers_box)
	layers_box.fold_to(true, false)   # folded to its bar until the player opens it

	if _haulage != null:
		var work_box := _box("map_work", "Work", Vector2(JobBoard.WIDTH + 36.0, 0.0), Vector2(1.0, 0.0))
		_board.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		work_box.add_child(_board)
		add_child(work_box)
		_board.picked.connect(_pick)
		_board.take_requested.connect(_take_job)
		_board.give_up_requested.connect(_give_up_job)

	# Creative drive: random expeditions to the player's wishes. Top right, under the work board; closed until asked for
	_creative_box = _box("map_creative", "Creative drive", Vector2(CreativePanel.WIDTH, 0.0), Vector2(1.0, 0.35))
	_creative_box.add_child(creative)
	add_child(_creative_box)
	_creative_box.visible = false

	# The ground along the route, side on: along the bottom
	var strip := _box("map_profile", "The ground along the route", Vector2(1300.0, PROFILE_HEIGHT + 40.0), Vector2(1.0, 1.0))
	strip.scrolls = false
	strip.smallest = Vector2(500.0, 120.0)
	_profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(_profile)
	add_child(strip)
	_profile_box = strip

	add_child(bar)
	bar.set_title("The map")
	if _packs.size() > 1:
		for pack in _packs:
			var info: Variant = JsonFile.read(MapData.path_of(pack))
			_continent.add_item(info.get("name", pack.capitalize()) if info is Dictionary else pack.capitalize())
		_continent.focus_mode = Control.FOCUS_NONE
		_continent.tooltip_text = "Which continent the map shows. Each keeps its own trip."
		_continent.custom_minimum_size = Vector2(190.0, 36.0)
		_continent.item_selected.connect(func(chosen: int) -> void: pack_requested.emit(_packs[chosen]))
		bar.left.add_child(_continent)
	_search.placeholder_text = "Find a place"
	_search.tooltip_text = "Type a town, peak, river or wild place on this map; Enter goes to the best match."
	_search.custom_minimum_size = Vector2(220.0, 36.0)
	_search.clear_button_enabled = true
	_search.text_changed.connect(_search_typed)
	_search.text_submitted.connect(func(_typed: String) -> void:
		if not _found_names.is_empty():
			_go_to_name(0))
	bar.left.add_child(_search)
	_found.id_pressed.connect(_go_to_name)
	_found.allow_search = false
	add_child(_found)
	var random_button := PanelKit.button("Random place", _random_place)
	random_button.tooltip_text = "Go to somewhere on this map, anywhere a rig could be driven, picked at random."
	bar.left.add_child(random_button)
	_globe_button = PanelKit.button("Globe", func() -> void: show_globe(not _globe.visible))
	_globe_button.tooltip_text = "All the maps on one turning globe. Or roll the wheel out past a whole map."
	_globe_button.visible = _globe_on()
	bar.right.add_child(_globe_button)
	var creative_button := PanelKit.button("Creative drive", func() -> void:
		_creative_box.turn(not _creative_box.visible))
	creative_button.tooltip_text = "Make a random expedition: say how long, what country, how rough, where."
	bar.right.add_child(creative_button)
	bar.right.add_child(PanelKit.button("The garage", func() -> void: garage_requested.emit()))
	bar.right.add_child(PanelKit.button("Proving ground", func() -> void: proving_ground_requested.emit()))
	bar.right.move_child(bar.right.get_child(0), bar.right.get_child_count() - 1)   # Panels last
	add_child(mods_screen)
	add_child(credits)   # last, so over all the rest


func _box(id: String, words: String, starts: Vector2, at: Vector2) -> FloatingPanel:
	var made := FloatingPanel.new()
	made.id = id
	made.title = words
	made.starts_size = starts
	made.starts_at = at
	made.smallest = Vector2(minf(starts.x, 320.0), 90.0)
	return made


## The top bar's menu, the player's widgets and where the panels were left, once the game has them.
func bar_setup(menu: GameMenu, widgets: CustomWidgets, places: PanelPlaces) -> void:
	bar.setup("map", "The map", menu, widgets, places, ui_elements, self)
	for child in get_children():
		if child is FloatingPanel and not child is CustomWidget:
			child.setup(places)


## The pieces of the map screen a widget of the player's can hold.
func ui_elements() -> Array[Dictionary]:
	return [
		UiElements.element("drive", "Drive", "The map", func() -> Control: return UiElements.action("Drive", _drive_pressed, "Primary")),
		UiElements.element("take_back", "Take back", "The map", func() -> Control: return UiElements.action("Take back", _take_back)),
		UiElements.element("find_rig", "Find the rig", "The map", func() -> Control: return UiElements.action("Find the rig", _look_at_rig)),
		UiElements.element("garage", "The garage", "The map", func() -> Control: return UiElements.action("The garage", func() -> void: garage_requested.emit())),
		UiElements.element("proving", "Proving ground", "The map", func() -> Control: return UiElements.action("Proving ground", func() -> void: proving_ground_requested.emit())),
		UiElements.element("money", "Money", "The map", func() -> Control: return UiElements.readout("Money", func() -> String: return _dollars(_book.money) if _book != null else "-")),
		UiElements.element("trip", "The trip", "The map", func() -> Control: return UiElements.readout("Trip", func() -> String: return "%.0f km" % _trip.route.length_km() if _trip.route.waypoints() >= 2 else "none laid")),
	]


# ---- The globe ----

func _globe_on() -> bool:
	var settings: GameSettings = GameSettings._shared
	return settings == null or bool(settings.get_value("globe"))


func _setting_changed(key: String) -> void:
	if key in ["globe", "preset"]:
		if _globe_button != null:
			_globe_button.visible = _globe_on()
		if not _globe_on() and _globe.visible:
			show_globe(false)
	var settings: GameSettings = GameSettings._shared
	_globe.spins = settings == null or bool(settings.get_value("globe_spins"))


## Bring up the globe in place of the flat map (on), or go back to the flat map.
func show_globe(on: bool) -> void:
	if on == _globe.visible:
		return
	if on:
		var settings: GameSettings = GameSettings._shared
		_globe.spins = settings == null or bool(settings.get_value("globe_spins"))
		var middle := _view.centre_place()
		if not middle.is_empty():
			_globe.look_at_place(middle[0], middle[1])
		_globe.zoom = 1.0
		_globe.rig = PackedFloat64Array()
		if _rig_known():
			var info: Variant = JsonFile.read(MapData.path_of(_book.rig_at["pack"]))
			if info is Dictionary:
				_globe.rig = PackedFloat64Array([_book.rig_at["lon"], _book.rig_at["lat"]])
		_globe_words.text = "Drag to turn the globe, roll the wheel to come closer. Click a map to open it."
		_hidden_for_globe.clear()
		for child in get_children():
			if child is FloatingPanel and child != _creative_box and child.visible:
				_hidden_for_globe.append(child)
				child.visible = false
		_view.visible = false
		_globe.visible = true
		bar.set_title("The world")
	else:
		_globe.visible = false
		_view.visible = true
		for panel in _hidden_for_globe:
			if is_instance_valid(panel):
				panel.visible = true
		_hidden_for_globe.clear()
		bar.set_title("The map")
	if _globe_button != null:
		_globe_button.text = "Flat map" if on else "Globe"


## True while the globe is up.
func globe_shown() -> bool:
	return _globe.visible


func _globe_picked(pack: String, lon: float, lat: float) -> void:
	if pack != _map.pack:
		pack_requested.emit(pack)   # the game turns the map screen to that map (change_map)
	if pack != _map.pack:
		return   # (it could not: out on a drive)
	show_globe(false)
	_view.look_at_place(lon, lat, 3.0)


# ---- Creative drive ----

## Make an expedition to the maker's wishes and lay it as the trip, the rig at its start (for nothing).
func make_expedition(maker: ExpeditionMaker) -> void:
	if _book != null and _book.has_job():
		creative.say("The rig has a load on: hand it over or give the job up first.")
		return
	var middle := PackedFloat64Array()
	match maker.area:
		"world":
			var pack := _world_pack(maker)
			if pack != _map.pack:
				pack_requested.emit(pack)
			if pack != _map.pack:
				creative.say("The map cannot be changed now.")
				return
		"view":
			middle = _globe_middle() if _globe.visible else _view.centre_place()
		"rig":
			if _rig_known() and _book.rig_at["pack"] != _map.pack:
				pack_requested.emit(_book.rig_at["pack"])
			middle = _rig_place()
	var made := {}
	var first_seed := maker.seed
	for attempt in 4:   # a route the straight survey finds blocked (a lake the quick look stepped over) is made again
		maker.seed = first_seed + attempt
		made = maker.make(_map, _rules, middle)
		if not made["ok"]:
			break
		var laid := lay_route(made["points"])
		if laid != "":
			made = { "ok": false, "said": laid }
			break
		if not _blocked:
			break
		made = { "ok": false, "said": "Every route tried there crossed water that cannot be driven: try other water, or another place." }
	maker.seed = first_seed
	if not made["ok"]:
		creative.say(made["said"])
		return
	if _globe.visible:
		show_globe(false)
	var west := INF
	var east := -INF
	var north := -INF
	var south := INF
	for point: Array in made["points"]:
		west = minf(west, point[0])
		east = maxf(east, point[0])
		south = minf(south, point[1])
		north = maxf(north, point[1])
	_view.look_at_box(west, east, north, south)
	creative.say("%s Seed %d on %s." % [made["said"], first_seed, _map.name])
	tell("Creative drive: the rig is at the start of the expedition. Press Drive to set off.")


# For "Anywhere in the world": a few maps drawn by lot (by their land, and whether they can hold the wished
# country) are each tried, and the one whose expedition fits best is taken.
func _world_pack(maker: ExpeditionMaker) -> String:
	var packs := _packs if not _packs.is_empty() else PackedStringArray([_map.pack])
	var first := maker.pick_pack(packs)
	if maker.biome == "any" and maker.rough == "any":
		return first
	var best := first
	var best_fit := -INF
	var tried := PackedStringArray()
	for salt in WORLD_TRIES:
		var pack := maker.pick_pack(packs, salt)
		if pack in tried:
			continue
		tried.append(pack)
		var map := _map if pack == _map.pack else MapData.load_pack(pack)
		var rules := _rules if pack == _map.pack else RouteRules.load_file(RULES_FILE, _soils, map.beside("ground.json"))
		if pack != _map.pack:
			rules.game_m_per_real_km = _rules.game_m_per_real_km   # the same length to drive, as near as can be told before its own scale is read
		var made := maker.make(map, rules, PackedFloat64Array())
		if made["ok"] and made["fit"] > best_fit:
			best_fit = made["fit"]
			best = pack
		if best_fit >= 0.6:
			break
	return best


# The middle of the globe as seen, if it is on this map; else nothing (the maker then picks a place).
func _globe_middle() -> PackedFloat64Array:
	var at := PackedFloat64Array([_globe.centre_lon, _globe.centre_lat])
	var pack := _globe.pack_at(at[0], at[1])
	if pack != "" and pack != _map.pack:
		pack_requested.emit(pack)
	return at if _map.contains(at[0], at[1]) else PackedFloat64Array()


func _hints_shown() -> bool:
	var settings: GameSettings = GameSettings._shared
	return settings == null or bool(settings.get_value("hints"))


# A tick box that tells `changed` whether it is ticked.
func _switch(words: String, on: bool, changed: Callable) -> CheckBox:
	var box := PanelKit.tick_box(CheckBox.new(), words, on)
	box.add_theme_font_size_override("font_size", 14)
	box.toggled.connect(func(now: bool) -> void: changed.call(now))
	return box


func _slider_row(title: String, slider: HSlider, value: Label, least: float, most: float, step: float, now: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := PanelKit.text(Label.new(), title, 15, INK)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.custom_minimum_size.x = 215.0
	row.add_child(name_label)
	slider.min_value = least
	slider.max_value = most
	slider.step = step
	slider.value = now
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(_scale_changed)
	row.add_child(slider)
	value.custom_minimum_size.x = 60.0
	row.add_child(PanelKit.text(value, "", 15, AMBER))
	return row


# An amount of money in words: "$1,240", or "-$85" for money owed.
static func _dollars(amount: float) -> String:
	return "%s$%s" % ["-" if roundi(amount) < 0 else "", _whole(absf(amount))]


static func _whole(number: float) -> String:
	var digits := str(roundi(number))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return digits
