class_name RoutePlanner
extends Control
## The map screen: lay a route by clicking the map, see how long it is, what it climbs and what it crosses,
## choose which names the maps show, find the rig, and set off. It edits the trip's route and asks to
## drive; the map data and the survey do the working out.

signal drive_requested
signal proving_ground_requested
signal garage_requested
signal pack_requested(pack: String)   # another continent was chosen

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
var _distance := HSlider.new()
var _distance_value := Label.new()
var _heights := HSlider.new()
var _heights_value := Label.new()
var _water := HSlider.new()
var _water_value := Label.new()
var _find_rig: Button
var _packs := PackedStringArray()
var _continent := OptionButton.new()
var _credits := Label.new()


## scale_path: where the two scale sliders are kept between runs.
## packs: the continents there are to choose from (their folder names), if more than the one.
func setup(map: MapData, rules: RouteRules, soils: SoilTable, trip: Trip, scale_path: String, packs: PackedStringArray = PackedStringArray()) -> void:
	_soils = soils
	_scale_path = scale_path
	_packs = packs
	_map = map
	_rules = rules
	_build()
	_view.place_clicked.connect(_add)
	_view.back_requested.connect(_take_back)
	_view.pointed_at.connect(_point)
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
	_view.setup(map)
	_credits.text = "Map data: " + "  ".join(map.credits) + "  " + map.names().credit
	_distance.set_value_no_signal(rules.game_m_per_real_km)
	_heights.set_value_no_signal(rules.height_scale)
	_water.set_value_no_signal(rules.water)
	if _packs.find(map.pack) >= 0:
		_continent.select(_packs.find(map.pack))
	if trip.route.waypoints() > 0:
		var rig := trip.route.place_at(trip.at_km)
		_view.look_at_place(rig[0], rig[1], 2.5)
	show_trip()


## Bring everything on screen up to date with the trip (after a drive, or a change to the route).
func show_trip() -> void:
	var route := _trip.route
	survey.refresh()
	var no_go: Array[bool] = []
	for rule in _by_value:
		no_go.append(not rule["drivable"] and not rule["ford"])   # water that cannot be driven is crossed by barge
	var blocked := survey.legs_crossing(no_go)
	var under_way := _trip.at_km > 0.0 and route.legs() > 0
	_view.show_route(route, blocked, route.place_at(_trip.at_km) if under_way else PackedFloat64Array())
	_profile.show_survey(survey, _rules, _colours, _trip.at_km if under_way else -1.0)
	_drive.text = "Carry on" if under_way else "Drive"
	_drive.disabled = route.legs() == 0 or blocked.has(true) or _trip.at_km >= route.length_km()
	_find_rig.disabled = not under_way
	_distance_value.text = "%d m" % roundi(_rules.game_m_per_real_km)
	_heights_value.text = "x %.2f" % _rules.height_scale
	_water_value.text = "As mapped" if absf(_rules.water) < 0.025 else "%s %d%%" % ["Flood" if _rules.water > 0.0 else "Drought", roundi(absf(_rules.water) * 100.0)]
	if route.legs() == 0:
		_numbers.text = "Click the map where the trip starts,\nthen where it goes."
		_notice.text = ""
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
		var near := _map.nearest_place(rig[0], rig[1])
		lines.append("You are %s km in, at %s,\n%s." % [_whole(_trip.at_km), MapData.gps(rig[0], rig[1]), _from_place(rig[0], rig[1], near)])
	_numbers.text = "\n".join(lines)
	var by_barge := 0.0   # kilometres of water that cannot be driven: the sea
	for value in _by_value.size():
		if not _by_value[value]["drivable"] and _by_value[value]["ford"]:
			by_barge += summary["km_by_surface"][value]
	if blocked.has(true):
		_notice.text = "The red part cannot be driven. Take it back, or go round."
	elif by_barge >= 0.05:
		_notice.text = "The route crosses %s km of sea: a barge takes you over." % (_whole(by_barge) if by_barge >= 1.0 else "%.1f" % by_barge)
	elif _trip.at_km >= route.length_km():
		_notice.text = "You have arrived. Click the map to go on from here."
	else:
		_notice.text = ""


func _add(lon: float, lat: float) -> void:
	if not _by_value[_map.surface_at(lon, lat)]["drivable"]:
		_notice.text = "That is the sea."
		return
	_trip.route.add(lon, lat)
	show_trip()


func _take_back() -> void:
	_trip.route.remove_last()
	_trip.keep_on_route()
	show_trip()


func _clear() -> void:
	_trip.route.clear()
	_trip.at_km = 0.0
	show_trip()


func _point(lon: float, lat: float) -> void:
	if not _map.contains(lon, lat):
		_pointer.text = ""
		return
	_pointer.text = "%s    %d m    %s\n%s" % [MapData.gps(lon, lat), roundi(_map.height_at(lon, lat)),
			_by_value[_map.surface_at(lon, lat)]["name"], _from_place(lon, lat, _map.nearest_place(lon, lat))]


# "35 km NE of Alice Springs"
func _from_place(lon: float, lat: float, near: Dictionary) -> String:
	if near["km"] < 1.0:
		return "at %s" % near["name"]
	return "%d km %s of %s" % [roundi(near["km"]), MapData.compass(near["lon"], near["lat"], lon, lat), near["name"]]


func _look_at_rig() -> void:
	var rig := _trip.route.place_at(_trip.at_km)
	_view.look_at_place(rig[0], rig[1], 6.0)


func _scale_changed(_value: float) -> void:
	_rules.game_m_per_real_km = _distance.value
	_rules.height_scale = _heights.value
	_rules.water = _water.value
	_rules.save_tuning(_scale_path)
	show_trip()


func _build() -> void:
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)

	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", PANEL)
	side.position = Vector2(EDGE, EDGE)
	side.custom_minimum_size.x = PANEL_WIDTH
	add_child(side)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	side.add_child(column)
	var heading := PanelKit.row()
	column.add_child(heading)
	var where := PanelKit.text(Label.new(), "Where to?", 24, INK)
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(where)
	if _packs.size() > 1:
		for pack in _packs:
			var info: Variant = JsonFile.read(MapData.path_of(pack))
			_continent.add_item(info.get("name", pack.capitalize()) if info is Dictionary else pack.capitalize())
		_continent.focus_mode = Control.FOCUS_NONE
		_continent.add_theme_font_size_override("font_size", 16)
		_continent.tooltip_text = "Which continent the map shows. Each keeps its own trip."
		_continent.item_selected.connect(func(chosen: int) -> void: pack_requested.emit(_packs[chosen]))
		heading.add_child(_continent)
	column.add_child(PanelKit.text(Label.new(), "Click the map to lay the route. Right-click takes the last point back.\nDrag to move the map, roll the wheel to zoom.\nOn the drive you look out to the side with the ticks.", 14, DIM))
	column.add_child(PanelKit.text(_numbers, "", 17, INK))
	column.add_child(PanelKit.text(_notice, "", 16, AMBER))
	column.add_child(PanelKit.text(_pointer, "\n", 14, DIM))

	column.add_child(HSeparator.new())
	column.add_child(_slider_row("A real kilometre is driven as", _distance, _distance_value, 50.0, 1000.0, 10.0, _rules.game_m_per_real_km))
	column.add_child(_slider_row("Heights are stretched", _heights, _heights_value, 0.2, 2.0, 0.05, _rules.height_scale))
	column.add_child(_slider_row("Drought to flood", _water, _water_value, -1.0, 1.0, 0.05, _rules.water))
	_water_value.autowrap_mode = TextServer.AUTOWRAP_OFF
	_water_value.custom_minimum_size.x = 96.0
	_water.tooltip_text = "How wet the times are. To the left a drought: creeks and lesser rivers dry up, great rivers run narrow, lakes draw back.\nTo the right a flood: every water rises and spreads over the low land beside it, as far as the land lets it.\nIn the middle the water is as the map has it."
	column.add_child(HSeparator.new())

	var buttons := PanelKit.row()
	column.add_child(buttons)
	_drive.custom_minimum_size = Vector2(150.0, 44.0)
	_drive.add_theme_font_size_override("font_size", 20)
	_drive.pressed.connect(func() -> void: drive_requested.emit())
	buttons.add_child(_drive)
	buttons.add_child(PanelKit.button("Take back", _take_back))
	buttons.add_child(PanelKit.button("Clear", _clear))
	var places := PanelKit.row()
	column.add_child(places)
	places.add_child(PanelKit.button("The garage: build your rig", func() -> void: garage_requested.emit()))
	places.add_child(PanelKit.button("Proving ground", func() -> void: proving_ground_requested.emit()))
	_find_rig = PanelKit.button("Find the rig", _look_at_rig)
	places.add_child(_find_rig)
	column.add_child(HSeparator.new())
	column.add_child(PanelKit.text(Label.new(), "Show on the maps", 15, INK))
	var layers := MapLayers.shared()
	var switches := HFlowContainer.new()
	switches.add_theme_constant_override("h_separation", 12)
	column.add_child(switches)
	for group in MapNames.GROUPS.size():
		switches.add_child(_switch(MapNames.GROUPS[group], layers.groups[group], layers.show_group.bind(group)))
	switches.add_child(_switch("Latitude and longitude", layers.grid, layers.show_grid))
	column.add_child(PanelKit.text(_credits, "", 11, DIM))

	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", PANEL)
	strip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = EDGE + PANEL_WIDTH + EDGE + 32.0
	strip.offset_right = -EDGE
	strip.offset_top = -EDGE - PROFILE_HEIGHT
	strip.offset_bottom = -EDGE
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	_profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(_profile)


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


static func _whole(number: float) -> String:
	var digits := str(roundi(number))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return digits
