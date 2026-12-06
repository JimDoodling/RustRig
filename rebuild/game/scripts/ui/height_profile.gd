class_name HeightProfile
extends Control
## The route seen from the side: real height against real distance, coloured by the surface, with the
## stretches that will be steep to drive marked. It shows a RouteSurvey; it works nothing out about the map.

const INK := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.5)
const STEEP := Color(0.95, 0.25, 0.18)
const MARK := Color(0.98, 0.96, 0.9)
const MARGIN := Vector2(64.0, 26.0)  # left and right, top and bottom
const LEAST_RANGE_M := 100.0         # a dead flat route is still drawn flat, not as noise

var steep_deg := 30.0  # slopes steeper than this to drive are marked

var _font: Font = ThemeDB.fallback_font
var _km := PackedFloat32Array()
var _metres := PackedFloat32Array()
var _stretches: Array[Dictionary] = []
var _colours: Array[Color] = []       # by the map's surface value
var _waypoint_km := PackedFloat32Array()
var _rig_km := -1.0
var _rules: RouteRules


func _ready() -> void:
	resized.connect(queue_redraw)


## colours: one per surface value of the map.  rig_km: where the rig is, or -1.
func show_survey(survey: RouteSurvey, rules: RouteRules, colours: Array[Color], rig_km: float) -> void:
	var profile := survey.profile()
	_km = profile["km"]
	_metres = profile["metres"]
	_stretches = survey.stretches()
	_colours = colours
	_rules = rules
	_rig_km = rig_km
	_waypoint_km.clear()
	for n in survey.route.waypoints():
		_waypoint_km.append(survey.route.km_at_waypoint(n))
	queue_redraw()


func _draw() -> void:
	if _km.size() < 2:
		draw_string(_font, Vector2(MARGIN.x, size.y * 0.5), "Pick two places on the map to see the ground between them.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, DIM)
		return
	var total := _km[_km.size() - 1]
	var lowest := INF
	var highest := -INF
	for metres in _metres:
		lowest = minf(lowest, metres)
		highest = maxf(highest, metres)
	var spare := maxf(LEAST_RANGE_M - (highest - lowest), 0.0)
	var bottom_m := lowest - spare * 0.5
	var top_m := highest + spare * 0.5
	var left := MARGIN.x
	var width := size.x - 2.0 * MARGIN.x
	var floor_y := size.y - MARGIN.y
	var tall := size.y - 2.0 * MARGIN.y

	# one upright line per pixel: the height there, in the colour of the surface there
	var sample := 0
	var stretch := 0
	var before := Vector2.ZERO
	for column in int(width) + 1:
		var km := total * column / width
		while sample < _km.size() - 2 and _km[sample + 1] < km:
			sample += 1
		while stretch < _stretches.size() - 1 and _stretches[stretch]["to_km"] < km:
			stretch += 1
		var span := _km[sample + 1] - _km[sample]
		var metres := lerpf(_metres[sample], _metres[sample + 1], 0.0 if span <= 0.0 else clampf((km - _km[sample]) / span, 0.0, 1.0))
		var top := Vector2(left + column, floor_y - tall * (metres - bottom_m) / (top_m - bottom_m))
		draw_line(Vector2(top.x, floor_y), top, _colours[_stretches[stretch]["surface"]])
		if column > 0:
			var rise_per_km := 0.0 if span <= 0.0 else absf(_metres[sample + 1] - _metres[sample]) / span
			var steep := _rules.driven_slope_deg(rise_per_km) > steep_deg
			draw_line(before, top, STEEP if steep else Color(0.1, 0.1, 0.12), 3.0 if steep else 1.5, true)
		before = top

	for km in _waypoint_km:
		var x := left + width * km / total
		draw_line(Vector2(x, floor_y), Vector2(x, floor_y + 6.0), INK, 2.0)
	if _rig_km >= 0.0:
		var x := left + width * _rig_km / total
		draw_line(Vector2(x, MARGIN.y - 6.0), Vector2(x, floor_y), MARK, 2.0)
		draw_string(_font, Vector2(x + 5.0, MARGIN.y + 6.0), "you are here", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, MARK)
	draw_string(_font, Vector2(6.0, MARGIN.y + 6.0), "%d m" % roundi(highest), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, INK)
	draw_string(_font, Vector2(6.0, floor_y), "%d m" % roundi(lowest), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, INK)
	draw_string(_font, Vector2(left, size.y - 6.0), "0 km", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, DIM)
	draw_string(_font, Vector2(left + width - 120.0, size.y - 6.0), "%d km" % roundi(total), HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 14, DIM)
	draw_string(_font, Vector2(left + width * 0.5 - 200.0, size.y - 6.0), "red line: steeper than %d degrees to drive" % roundi(steep_deg), HORIZONTAL_ALIGNMENT_CENTER, 400.0, 14, STEEP)
