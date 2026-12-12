extends SceneTree
## Test: the map screen's map. The route is changed by dragging its end, a waypoint and its line; a drag on
## bare land moves the map; it zooms far closer than it did; contour lines are worked out from the heights
## and drawn; the picture is drawn through its sharpening shader.
## godot --headless --path rebuild/game -s tests/map_check.gd      (exit code 0 = all passed)

const LAYERS := "user://map_check_map_layers.json"
const ALICE := [133.88, -23.70]
const TENNANT := [134.19, -19.65]

var _failed := 0
var _frames := 0
var _planner: RoutePlanner
var _view: MapView
var _trip := Trip.new()
var _map: MapData


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LAYERS))
	MapLayers.save_path = LAYERS
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	_map = MapData.load_pack("australia")
	var rules := RouteRules.load_file("res://data/route_ground.json", soils)
	_planner = RoutePlanner.new()
	_planner.size = Vector2(1920.0, 1080.0)
	_planner.setup(_map, rules, soils, _trip, "user://map_check_scale.json")
	root.add_child(_planner)
	_view = _planner._view


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		_check(_planner.lay_route([ALICE, TENNANT]) == "", "a route is laid from Alice Springs to Tennant Creek")
		_view.look_at_place((ALICE[0] + TENNANT[0]) * 0.5, (ALICE[1] + TENNANT[1]) * 0.5, 6.0)
	if _frames == 5:
		_the_end_is_dragged()
		_the_line_is_dragged()
		_a_waypoint_is_taken_out()
		_bare_land_moves_the_map()
		_a_click_still_adds()
		_it_zooms_close()
		_a_place_is_found()
		_the_rig_is_dragged_along()
	if _frames == 6:
		_view.look_at_place(ALICE[0], ALICE[1], 40.0)
		_view.queue_redraw()
	if _frames >= 8 and _frames < 400 and (_view._contours.lines.is_empty() or _view._contours.step != maxi(1, floori(MapContours.CELL_PX / _view._zoom))):
		return false   # the contour lines are worked out on another thread
	if _frames >= 8:
		_contours_are_found()
		_contours_drawn_once()
		_contours_by_hand()
		_the_mini_map_drags()
		_the_picture_is_sharpened()
		_a_finer_picture_close_up()
		print("map_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		_view._contours.finish()
		quit(1 if _failed > 0 else 0)
	return false


# The map search finds a town by part of its name and goes there; a random place is land a rig could drive.
func _a_place_is_found() -> void:
	var names := _map.names()
	var found := names.find("alice")
	_check(not found.is_empty() and names.words[found[0]] == "Alice Springs", "typing \"alice\" finds Alice Springs first (%s)" % (names.words[found[0]] if not found.is_empty() else "nothing"))
	_check(names.find("springs").size() > 1 and names.find("zzqx").is_empty() and names.find(" ").is_empty(), "part of a name finds every name it is in; nonsense finds nothing")
	_planner._search.text = "tennant"
	_planner._search_typed("tennant")
	_check(_planner._found.item_count > 0, "the names found are listed under the box (%d)" % _planner._found.item_count)
	_planner._go_to_name(0)
	var middle := _view.centre_place()
	_check(absf(middle[0] - TENNANT[0]) < 0.2 and absf(middle[1] - TENNANT[1]) < 0.2 and not _view.pinned().is_empty(), "picking one brings it to the middle of the map, pinned (%.2f, %.2f)" % [middle[0], middle[1]])
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var all_land := true
	for n in 20:
		var place := _planner.random_place(dice)
		all_land = all_land and not place.is_empty() and _planner._takes_waypoint(place[0], place[1])
	_check(all_land, "a random place is always land a rig could be driven on")
	_planner._random_place()
	_check(not _view.pinned().is_empty() and _view.pinned() != PackedFloat64Array(middle), "the Random place button goes somewhere else and pins it")
	_view.look_at_place((ALICE[0] + TENNANT[0]) * 0.5, (ALICE[1] + TENNANT[1]) * 0.5, 6.0)


# Under way, the rig is dragged along the route to skip a stretch: the trip goes on from there, the route is as
# it was, and none of it is counted as driven.
func _the_rig_is_dragged_along() -> void:
	_trip.at_km = 5.0
	_planner.show_trip()
	var length := _trip.route.length_km()
	var rows := _trip.route.to_rows()
	var rig := _view._rig
	_check(not rig.is_empty(), "under way, the rig shows on the route")
	var on_screen := _view.place_on_screen(rig[0], rig[1])
	var target := _trip.route.place_at(0.6 * length)
	var to := _view.place_on_screen(target[0] + 0.05, target[1])   # a little off the line: it keeps to the route
	_drag(on_screen + Vector2(3.0, 2.0), to)
	_check(absf(_trip.at_km - 0.6 * length) < 0.03 * length, "dragging the rig takes it along the route to where it was let go (%.0f km of %.0f, wanted %.0f)" % [_trip.at_km, length, 0.6 * length])
	_check(_trip.route.to_rows() == rows and is_equal_approx(_trip.route.length_km(), length), "and the route is left as it was")
	var book := HaulageBook.new()
	book.burn(1.0, 2.0, "diesel", 2500.0)
	_check(book.metres_driven == 2500.0 and book.milestones() == 2, "what is truly driven is counted apart, a milestone each 1000 m (%d m, %d)" % [roundi(book.metres_driven), book.milestones()])
	_trip.at_km = 0.0
	_planner.show_trip()


# North America has a picture twice as fine, in sheets read on a worker thread as they are wanted.
func _a_finer_picture_close_up() -> void:
	var america := MapData.load_pack("north_america")
	var fine := america.fine_picture()
	_check(fine != null and fine.width == america.width * 2 and fine.height == america.height * 2, "North America has a picture twice as fine")
	if fine == null:
		return
	var at := Vector2i(5, 9)   # central Texas: land
	_check(fine.texture(at) == null and fine.busy(), "a sheet of it is read when first asked for, not waited for")
	var waited := 0
	while not fine.take_read() and waited < 400:
		OS.delay_msec(10)
		waited += 1
	var sheet := fine.texture(at)
	_check(sheet != null and sheet.get_size() == Vector2(fine.sheet + 2 * fine.border, fine.sheet + 2 * fine.border) and not fine.busy(),
			"and comes in a moment later, with a border of the sheets about it (%s, %d ms)" % [sheet.get_size() if sheet != null else "none", waited * 10])
	var sea := Vector2i(8, 0)   # the Pacific off Mexico
	fine.texture(sea)
	waited = 0
	while fine.busy() and waited < 400:
		fine.take_read()
		OS.delay_msec(10)
		waited += 1
	_check(fine.texture(sea) == null and not fine.busy(), "open sea has no sheet: the picture shows there")
	for row in fine.rows():
		for column in fine.columns():
			fine.texture(Vector2i(row, column))
	waited = 0
	while fine.busy() and waited < 6000:
		fine.take_read()
		OS.delay_msec(10)
		waited += 1
	_check(fine._held.size() <= FinePicture.MOST, "no more than %d sheets are held, however many are asked for (%d)" % [FinePicture.MOST, fine._held.size()])
	fine.finish()


func _press(at: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down and button == MOUSE_BUTTON_LEFT else 0
	_view._gui_input(event)


func _move(to: Vector2, from: Vector2, held: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.relative = to - from
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	_view._gui_input(event)


func _drag(from: Vector2, to: Vector2) -> void:
	_press(from, MOUSE_BUTTON_LEFT, true)
	var at := from
	for n in 6:
		var next := from.lerp(to, (n + 1) / 6.0)
		_move(next, at, true)
		at = next
	_press(to, MOUSE_BUTTON_LEFT, false)


func _the_end_is_dragged() -> void:
	var route := _trip.route
	var end := _view.place_on_screen(route.lons[1], route.lats[1])
	var to := end + Vector2(60.0, 40.0)
	var centre := _view._centre
	_drag(end, to)
	var now := _view.place_on_screen(route.lons[1], route.lats[1])
	_check(route.waypoints() == 2 and now.distance_to(to) < 1.5 and _view._centre == centre,
			"dragging the route's end moves the end with the mouse (%.1f px off), and not the map" % now.distance_to(to))
	var start := _view.place_on_screen(route.lons[0], route.lats[0])
	_drag(start, start + Vector2(-30.0, 10.0))
	_check(_view.place_on_screen(route.lons[0], route.lats[0]).distance_to(start + Vector2(-30.0, 10.0)) < 1.5, "and so does its start")


func _the_line_is_dragged() -> void:
	var route := _trip.route
	var a := _view.place_on_screen(route.lons[0], route.lats[0])
	var b := _view.place_on_screen(route.lons[1], route.lats[1])
	var middle := a.lerp(b, 0.5)
	var on := route.place_at(route.length_km() * 0.5)
	middle = _view.place_on_screen(on[0], on[1])
	var to := middle + Vector2(80.0, 0.0)
	var long_was := route.length_km()
	_drag(middle, to)
	_check(route.waypoints() == 3 and _view.place_on_screen(route.lons[1], route.lats[1]).distance_to(to) < 1.5 and route.is_bent(0) and route.is_bent(1)
			and route.length_km() > long_was, "dragging the route's line makes a waypoint there that goes with the mouse, the route bending through it")
	_check(_view.editing.chosen == 1, "and its knobs show")


func _a_waypoint_is_taken_out() -> void:
	var route := _trip.route
	var middle := _view.place_on_screen(route.lons[1], route.lats[1])
	var backs := [0]
	_planner._view.back_requested.connect(func() -> void: backs[0] += 1)
	_press(middle, MOUSE_BUTTON_RIGHT, true)
	_press(middle, MOUSE_BUTTON_RIGHT, false)
	_check(route.waypoints() == 2, "right-clicking a waypoint takes it out (%d left)" % route.waypoints())
	_check(backs[0] == 0, "and the last place is not taken back as well")


func _bare_land_moves_the_map() -> void:
	var route := _trip.route
	var rows_were := route.to_rows()
	var centre := _view._centre
	var from := Vector2(300.0, 300.0)
	_drag(from, from + Vector2(100.0, 50.0))
	_check(route.to_rows() == rows_were and _view._centre.distance_to(centre - Vector2(100.0, 50.0) / _view._zoom) < 0.01,
			"a drag on bare land moves the map and leaves the route alone")


func _a_click_still_adds() -> void:
	var route := _trip.route
	var end := _view.place_on_screen(route.lons[1], route.lats[1])
	var at := end + Vector2(150.0, -120.0)
	_press(at, MOUSE_BUTTON_LEFT, true)
	_press(at, MOUSE_BUTTON_LEFT, false)
	_check(route.waypoints() == 3 and _view.place_on_screen(route.lons[2], route.lats[2]).distance_to(at) < 1.5, "a click on the land carries the route on to there")
	_planner._take_back()
	_check(route.waypoints() == 2, "and Take back takes that back")


func _it_zooms_close() -> void:
	for n in 60:
		_press(Vector2(960.0, 540.0), MOUSE_BUTTON_WHEEL_UP, true)
	var metres := _view.km_per_pixel() * 1000.0
	_check(is_equal_approx(_view._zoom, MapView.CLOSEST) and metres < 15.0, "the map zooms in to about %d m to a screen pixel (it stopped at 80 m)" % roundi(metres))


func _contours_are_found() -> void:
	var c := _view._contours
	_check(c.lines.size() > 20 and c.interval > 0.0, "contour lines are worked out about Alice Springs (%d lines, every %d m)" % [c.lines.size(), c.interval])
	var worst := 0.0
	var checked := 0
	for n in range(0, c.lines.size(), maxi(1, c.lines.size() / 40)):
		var line := c.lines[n]
		var p := line[line.size() / 2]
		var h := _map.height_at(_map.lon_of(p.x), _map.lat_of(p.y))
		worst = maxf(worst, absf(h - c.heights[n]))
		checked += 1
	_check(checked > 10 and worst < c.interval * 1.5, "each lies at its own height on the map (worst %.0f m off, of %d checked, lines every %d m)" % [worst, checked, c.interval])
	_check(_view.contour_interval() == c.interval, "the map says how far apart they are")
	var index := 0
	for n in c.index:
		index += n
	_check(index > 0 and index < c.lines.size(), "every fifth (or so) is an index line (%d of %d)" % [index, c.lines.size()])


func _contours_drawn_once() -> void:
	_view._draw()   # (as the next frame would)
	var drawn := _view._contours_drawn
	var labels := _view._contour_labels.duplicate(true)
	var centre := _view._centre
	_view._centre += Vector2(3.0, 2.0)   # a short move: the same lines serve
	_view._draw()
	_check(drawn == _view._contours.version and _view._contours_drawn == drawn and _view._contour_labels == labels and not labels.is_empty(),
			"moving the map hands the contour lines over again only when there are new ones; their heights stay where they were on the land (%d written)" % labels.size())
	_view._centre = centre


func _the_mini_map_drags() -> void:
	var mini := MiniMap.new()
	mini.size = Vector2(400.0, 400.0)
	root.add_child(mini)
	mini.setup_route(_map, _trip.route)
	mini.follow(PackedFloat64Array([ALICE[0], ALICE[1], 1.0, 0.0]))
	var was := mini._centre
	var view := _view
	_view = mini
	_drag(Vector2(200.0, 250.0), Vector2(260.0, 290.0))
	_view = view
	_check(mini._looking and mini._centre.distance_to(was - Vector2(60.0, 40.0) / mini._zoom) < 0.01, "a drag on the mini map moves it off the rig")
	var left_at := mini._centre
	mini.follow(PackedFloat64Array([ALICE[0] + 0.01, ALICE[1], 1.0, 0.0]))
	print("    left at ", left_at, " now ", mini._centre, " rig ", mini._rig_at, " was ", was)
	_check(mini._centre.distance_to(left_at) < 0.01 and mini._rig_at.x > was.x, "and it stays where it was left as the rig goes on")
	var back := mini._back_box().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = back
	press.pressed = true
	mini._gui_input(press)
	_check(not mini._looking and mini._centre == mini._rig_at, "Back to the rig brings the rig to the middle again")
	mini.queue_free()


func _contours_by_hand() -> void:
	# a cone: rings, closed, each round the top at its own distance
	var found := MapContours.find(_map, Rect2(4500.0, 3300.0, 60.0, 60.0), 1)
	var rings := 0
	for line: PackedVector2Array in found["lines"]:
		if line.size() > 3 and line[0] == line[line.size() - 1]:
			rings += 1
	_check((found["lines"] as Array).size() > 0, "contours are found over a patch of the map (%d lines, %d closed rings)" % [(found["lines"] as Array).size(), rings])
	# New Zealand's Alps from far out: lines kept few enough to draw (they froze the game, Jim's 11:15 AM report)
	var nz := MapData.load_pack("new_zealand")
	var at := nz.pixel_of(169.1, -45.0)
	var t := Time.get_ticks_msec()
	var alps := MapContours.find(nz, Rect2(at - Vector2(2400.0, 1360.0), Vector2(4860.0, 2730.0)), 6)
	var points := 0
	for line: PackedVector2Array in alps["lines"]:
		points += line.size()
	_check(points > 1000 and points < 250000 and Time.get_ticks_msec() - t < 5000,
			"over New Zealand's Alps the lines are few enough to draw (%d points, every %d m, %d ms)" % [points, alps["interval"], Time.get_ticks_msec() - t])
	var sea := MapContours.find(_map, Rect2(100.0, 6400.0, 40.0, 40.0), 1)
	_check((sea["lines"] as Array).is_empty(), "and none over the sea")


func _the_picture_is_sharpened() -> void:
	_check(_view._picture_look != null and _view._picture_look.shader == MapView.PICTURE_SHADER and float(_view._picture_look.get_shader_parameter("zoom")) > 4.0,
			"the picture is drawn through the sharpening shader, which knows how close it is looked at")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok    %s" % what)
	else:
		_failed += 1
		print("  FAIL  %s" % what)
