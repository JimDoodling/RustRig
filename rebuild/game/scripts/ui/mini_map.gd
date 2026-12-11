class_name MiniMap
extends MapView
## The map kept small on the drive's screen: north up, the route drawn on it, and the rig always in the
## middle with an arrow for the way it is heading and its coordinates written along the bottom. Roll the
## wheel over it to see more land or less. Drag bare land on it to look about; "Back to the rig" (or a
## right-click on bare land) brings the rig back to the middle. On a drive whose route can be changed, the mouse changes the
## route ahead of the rig on it (RouteEditing).

signal kept_changed  # how much land it shows was changed

const STARTS_KM := 300.0   # of land across it to begin with
const LEAST_KM := 2.0      # (close enough to put a waypoint to a few metres; a map with coarser pixels stops at MapView.CLOSEST)
const MOST_KM := 4000.0
const ARROW := 13.0        # pixels from the arrow's middle to its tip
const MARK := 6.0          # pixels from the middle of a digging's mark to its points
const GOLD := Color("f2c14e")
const REDRAW_AFTER := 0.3  # pixels the rig moves across it before it is drawn again

var _km_across := STARTS_KM
var _heading := Vector2.RIGHT  # the way the rig is going: (east, north)
var _drawn_at := Vector2(INF, INF)
var _marks: Array[Vector2] = []  # places to mark, as (longitude, latitude): the player's diggings
var _rig_at := Vector2()         # the map pixel the rig is on
var _looking := false            # the map has been dragged off the rig: it stays where it was left
var _press_at := Vector2(INF, INF)   # where the left button went down on bare land, while it is down
var _dragging := false           # the press has become a drag of the map
const BACK := "Back to the rig"


## Show a route on the map. Call once, before follow().
func setup_route(map: MapData, route: Route) -> void:
	setup(map)
	_whole_names_only = true
	shows_contours = false   # (drawn again every few frames as the rig goes: kept to the map screen)
	var open: Array[bool] = []
	open.resize(route.legs())
	show_route(route, open, PackedFloat64Array())


## Let the mouse change the route on this map: see RouteEditing for the three things it is given.
func let_change(route: Route, change_from: Callable, change_to: Callable, takes: Callable) -> RouteEditing:
	editing = RouteEditing.new(self, route, change_from, change_to, takes)
	if not mouse_exited.is_connected(_mouse_left):
		mouse_exited.connect(_mouse_left)
	return editing


## The route shown has been changed: it has other legs.
func route_changed() -> void:
	_blocked_legs.resize(_route.legs())
	_blocked_legs.fill(false)
	queue_redraw()


func _mouse_left() -> void:
	if editing != null and not editing.holding():
		editing.hover(Vector2(-INF, -INF))


## Mark these places on the map, in place of any marked before: (longitude, latitude) each.
func mark(places: Array[Vector2]) -> void:
	_marks = places
	queue_redraw()


## Call every frame with where the rig is: [longitude, latitude, east, north], the last two the way it is going.
func follow(place: PackedFloat64Array) -> void:
	_rig_at = _map.pixel_of(place[0], place[1])
	if not _looking:
		_centre = _rig_at
	if Vector2(place[2], place[3]).length() > 1e-6:   # (standing still it has no heading: the arrow keeps the last, and stays a shape that can be drawn)
		_heading = Vector2(place[2], place[3])
	_set_zoom()
	if (_rig_at * _zoom).distance_to(_drawn_at) > REDRAW_AFTER:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_show_km(_km_across / ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_show_km(_km_across * ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if _looking and _back_box().has_point(event.position):
					look_back()
				else:
					_press_at = event.position
					_dragging = false
					if editing != null:
						editing.press(event.position)
			else:
				if not _dragging and editing != null and _press_at.x < INF:
					editing.release(event.position)
				_press_at = Vector2(INF, INF)
				_dragging = false
		elif event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
			if (editing == null or not editing.right_click(event.position)) and _looking:
				look_back()
		else:
			return
		accept_event()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT and _press_at.x < INF:
			if editing != null and editing.holds_route():
				editing.drag(event.position, event.shift_pressed)
			elif _dragging or event.position.distance_to(_press_at) > DRAG_BEFORE_MOVING:
				if not _dragging and editing != null:
					editing.drop()   # bare land dragged: the map moves, no waypoint is put down
				_dragging = true
				_looking = true
				_centre -= event.relative / _zoom
				_keep_in_view()
				queue_redraw()
		elif editing != null:
			editing.hover(event.position)


func _draw() -> void:
	Prof.start()
	super._draw()
	Prof.mark("mini map drawn")
	if _map == null or _zoom <= 0.0:
		return
	_drawn_at = _rig_at * _zoom
	for place in _marks:   # a digging: a small gold diamond
		var at := _on_screen(_map.pixel_of(place.x, place.y))
		var diamond := PackedVector2Array([at + Vector2(0.0, -MARK), at + Vector2(MARK, 0.0), at + Vector2(0.0, MARK), at + Vector2(-MARK, 0.0)])
		draw_colored_polygon(diamond, GOLD)
		diamond.append(diamond[0])
		draw_polyline(diamond, CASING, 1.5, true)
	# on a screen north is up, so the heading's north runs against y
	var ahead := Vector2(_heading.x, -_heading.y).normalized()
	var across := Vector2(-ahead.y, ahead.x)
	var middle := _on_screen(_rig_at)
	var shape := PackedVector2Array([middle + ahead * ARROW, middle - ahead * ARROW * 0.7 + across * ARROW * 0.65,
			middle - ahead * ARROW * 0.3, middle - ahead * ARROW * 0.7 - across * ARROW * 0.65])
	draw_colored_polygon(shape, INK)
	shape.append(shape[0])
	draw_polyline(shape, CASING, 2.0, true)
	_write(Vector2(8.0, size.y - 9.0), _here(), 14, INK)   # where the rig is
	if _looking:   # looked away: the way back
		var box := _back_box()
		draw_rect(box, CASING)
		draw_rect(box, INK, false, 1.5)
		_write(box.position + Vector2(8.0, 18.0), BACK, 13, INK)
	draw_rect(Rect2(Vector2.ZERO, size), CASING, false, 2.0)


# The whole point of this map is the land around the rig, so its zoom is set by how many km it shows across.
func _fit() -> void:
	if _map == null or size.x <= 0.0 or size.y <= 0.0:
		return
	_set_zoom()
	queue_redraw()


func _set_zoom() -> void:
	var here_lon := _map.lon_of(_centre.x)
	var here_lat := _map.lat_of(_centre.y)
	var km_per_map_pixel := MapData.distance_km(here_lon, here_lat, _map.lon_of(_centre.x + 1.0), here_lat)
	_zoom = minf(size.x * km_per_map_pixel / _km_across, CLOSEST)


# Bottom right, clear of the bar a FloatingPanel lays over the top and of the rig's coordinates along the bottom.
func _scale_ends_at() -> Vector2:
	return Vector2(size.x - 26.0, size.y - 34.0)


func _grid_numbers_from() -> Vector2:
	return Vector2(64.0, 44.0)


# No name over the arrow, the rig's coordinates or the scale.
func _kept_clear() -> Array[Rect2]:
	var middle := _on_screen(_rig_at)
	var ends := _scale_ends_at()
	return [Rect2(middle - Vector2(ARROW, ARROW), Vector2(ARROW, ARROW) * 2.0),
			Rect2(0.0, size.y - 26.0, _font.get_string_size(_here(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14).x + 14.0, 26.0),
			Rect2(ends.x - 130.0, ends.y - 22.0, 156.0, 30.0)]


func _here() -> String:
	return MapData.gps(_map.lon_of(_rig_at.x), _map.lat_of(_rig_at.y), 2)


## Bring the rig back to the middle after the map was dragged away from it.
func look_back() -> void:
	_looking = false
	_centre = _rig_at
	queue_redraw()


# The "Back to the rig" button, top left under the panel's bar.
func _back_box() -> Rect2:
	return Rect2(8.0, 36.0, _font.get_string_size(BACK, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13).x + 16.0, 26.0)


func _show_km(km: float) -> void:
	_km_across = clampf(km, LEAST_KM, MOST_KM)
	_fit()
	kept_changed.emit()


# What a FloatingPanel keeps for this map between drives, and gives back.
func _kept() -> Dictionary:
	return { "km_across": _km_across }


func _take(kept: Dictionary) -> void:
	_km_across = clampf(kept.get("km_across", STARTS_KM), LEAST_KM, MOST_KM)
	_fit()
