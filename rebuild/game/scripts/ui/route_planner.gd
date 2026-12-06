class_name RoutePlanner
extends Control
## The map screen: lay a route by clicking the map, see how long it is, what it climbs and what it crosses,
## and set off. It edits the trip's route and asks to drive; the map data and the survey do the working out.

signal drive_requested
signal proving_ground_requested

const INK := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.6)
const AMBER := Color(1.0, 0.72, 0.2)
const WATER := Color(0.3, 0.56, 0.72)
const PANEL := preload("res://scenes/panel_box.tres")
const PANEL_WIDTH := 430.0
const PROFILE_HEIGHT := 200.0
const EDGE := 20.0

var survey: RouteSurvey

var _map: MapData
var _rules: RouteRules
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


## scale_path: where the two scale sliders are kept between runs.
func setup(map: MapData, rules: RouteRules, soils: SoilTable, trip: Trip, scale_path: String) -> void:
	_map = map
	_rules = rules
	_trip = trip
	_scale_path = scale_path
	_by_value = rules.for_map(map)
	for rule in _by_value:
		_colours.append(WATER if rule["ford"] else Color(String(soils.looks[rule["top_soil"]]["light"])))
	survey = RouteSurvey.new(trip.route, map)
	_build()
	_view.setup(map)
	_view.place_clicked.connect(_add)
	_view.back_requested.connect(_take_back)
	_view.pointed_at.connect(_point)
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
		no_go.append(not rule["drivable"])
	var blocked := survey.legs_crossing(no_go)
	var under_way := _trip.at_km > 0.0 and route.legs() > 0
	_view.show_route(route, blocked, route.place_at(_trip.at_km) if under_way else PackedFloat64Array())
	_profile.show_survey(survey, _rules, _colours, _trip.at_km if under_way else -1.0)
	_drive.text = "Carry on" if under_way else "Drive"
	_drive.disabled = route.legs() == 0 or blocked.has(true) or _trip.at_km >= route.length_km()
	_distance_value.text = "%d m" % roundi(_rules.game_m_per_real_km)
	_heights_value.text = "x %.2f" % _rules.height_scale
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
		lines.append("You are %s km in." % _whole(_trip.at_km))
	_numbers.text = "\n".join(lines)
	if blocked.has(true):
		_notice.text = "The red part crosses the sea. Take it back, or go round."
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
	var near := _map.nearest_place(lon, lat)
	_pointer.text = "%.2f S  %.2f E    %d m    %s\n%d km from %s" % [-lat, lon, roundi(_map.height_at(lon, lat)),
			_by_value[_map.surface_at(lon, lat)]["name"], roundi(near["km"]), near["name"]]


func _scale_changed(_value: float) -> void:
	_rules.game_m_per_real_km = _distance.value
	_rules.height_scale = _heights.value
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
	column.add_child(_text(Label.new(), "Where to?", 24, INK))
	column.add_child(_text(Label.new(), "Click the map to lay the route. Right-click takes the last point back.\nDrag to move the map, roll the wheel to zoom.", 14, DIM))
	column.add_child(_text(_numbers, "", 17, INK))
	column.add_child(_text(_notice, "", 16, AMBER))
	column.add_child(_text(_pointer, "\n", 14, DIM))

	column.add_child(HSeparator.new())
	column.add_child(_slider_row("A real kilometre is driven as", _distance, _distance_value, 50.0, 1000.0, 10.0, _rules.game_m_per_real_km))
	column.add_child(_slider_row("Heights are stretched", _heights, _heights_value, 0.2, 2.0, 0.05, _rules.height_scale))
	column.add_child(HSeparator.new())

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	_drive.custom_minimum_size = Vector2(150.0, 44.0)
	_drive.add_theme_font_size_override("font_size", 20)
	_drive.pressed.connect(func() -> void: drive_requested.emit())
	buttons.add_child(_drive)
	buttons.add_child(_button("Take back", _take_back))
	buttons.add_child(_button("Clear", _clear))
	column.add_child(_button("Proving ground (the test track)", func() -> void: proving_ground_requested.emit()))
	column.add_child(_text(Label.new(), "Map data: " + "  ".join(_map.credits), 11, DIM))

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


func _slider_row(title: String, slider: HSlider, value: Label, least: float, most: float, step: float, now: float) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := _text(Label.new(), title, 15, INK)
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
	row.add_child(_text(value, "", 15, AMBER))
	return row


func _button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 44.0
	button.pressed.connect(pressed)
	return button


static func _text(label: Label, text: String, font_size: int, colour: Color) -> Label:
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _whole(number: float) -> String:
	var digits := str(roundi(number))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return digits
