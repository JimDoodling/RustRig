class_name MapView
extends Control
## The map on screen. Drag to move it, roll the wheel to zoom, click to pick a place, right-click to take
## the last pick back. It draws the route and the named places over the picture; it decides nothing.

signal place_clicked(lon: float, lat: float)
signal back_requested
signal pointed_at(lon: float, lat: float)

const INK := Color(0.98, 0.96, 0.9)
const CASING := Color(0.08, 0.08, 0.1, 0.85)
const ROUTE := Color(1.0, 0.86, 0.3)
const BLOCKED := Color(0.95, 0.25, 0.18)
const BEYOND := Color(0.086, 0.204, 0.361)  # past the edge of the map: the picture's deep sea
const TICK_EVERY := 26.0          # screen pixels between the ticks on the side of the route the drive looks out to
const TICK_LENGTH := 9.0
const DRAG_BEFORE_MOVING := 6.0   # pixels the mouse travels before a press is a drag and not a click
const ZOOM_STEP := 1.25
const CLOSEST := 6.0              # screen pixels per map pixel at the closest zoom
const RANKS_BY_ZOOM := [[1.6, 3], [3.0, 4], [6.0, 6]]  # zoom (1 = whole map in view): smallest place rank named

var _map: MapData
var _picture: Texture2D
var _font: Font = ThemeDB.fallback_font
var _zoom := 0.0          # screen pixels per map pixel; 0 until the first layout
var _centre := Vector2()  # the map pixel in the middle of the view
var _route: Route
var _blocked_legs: Array[bool] = []
var _rig := PackedFloat64Array()  # [lon, lat] of the rig, or empty
var _pressed_at := Vector2()
var _moving := false


func setup(map: MapData) -> void:
	_map = map
	_picture = map.picture()
	_centre = Vector2(map.width, map.height) * 0.5
	clip_contents = true
	resized.connect(_fit)
	_fit()


## What to draw over the map: the route, which of its legs cannot be driven, and where the rig is ([] if nowhere).
func show_route(route: Route, blocked_legs: Array[bool], rig: PackedFloat64Array) -> void:
	_route = route
	_blocked_legs = blocked_legs
	_rig = rig
	queue_redraw()


## Bring a place to the middle of the view.
func look_at_place(lon: float, lat: float, zoom_in: float = 1.0) -> void:
	_centre = _map.pixel_of(lon, lat)
	_zoom = clampf(_whole_map_zoom() * zoom_in, _whole_map_zoom(), CLOSEST)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_about(event.position, ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_about(event.position, 1.0 / ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressed_at = event.position
				_moving = false
			elif not _moving:
				var pixel := _map_pixel(event.position)
				var lon := _map.lon_of(pixel.x)
				var lat := _map.lat_of(pixel.y)
				if _map.contains(lon, lat):
					place_clicked.emit(lon, lat)
		elif event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
			back_requested.emit()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _moving or event.position.distance_to(_pressed_at) > DRAG_BEFORE_MOVING:
				_moving = true
				_centre -= event.relative / _zoom
				_keep_in_view()
				queue_redraw()
		var pixel := _map_pixel(event.position)
		pointed_at.emit(_map.lon_of(pixel.x), _map.lat_of(pixel.y))


func _draw() -> void:
	if _map == null or _zoom <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BEYOND)
	draw_texture_rect(_picture, Rect2(_on_screen(Vector2.ZERO), Vector2(_map.width, _map.height) * _zoom), false)
	_draw_places()
	if _route != null:
		_draw_route()
	_draw_scale()


func _draw_places() -> void:
	var closeness := _zoom / _whole_map_zoom()
	var smallest := 99
	for row: Array in RANKS_BY_ZOOM:
		if closeness < row[0]:
			smallest = row[1]
			break
	var view := Rect2(Vector2.ZERO, size).grow(40.0)
	for place: Dictionary in _map.places:
		if place["rank"] > smallest:
			continue
		var at := _on_screen(_map.pixel_of(place["lon"], place["lat"]))
		if not view.has_point(at):
			continue
		draw_circle(at, 4.0, CASING)
		draw_circle(at, 2.5, INK)
		var text_at := at + Vector2(8.0, 5.0)
		draw_string_outline(_font, text_at, place["name"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, 5, CASING)
		draw_string(_font, text_at, place["name"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, INK)


func _draw_route() -> void:
	var points := PackedVector2Array()
	for n in _route.waypoints():
		points.append(_on_screen(_map.pixel_of(_route.lons[n], _route.lats[n])))
	for leg in points.size() - 1:
		draw_line(points[leg], points[leg + 1], CASING, 7.0, true)
		_draw_ticks(points[leg], points[leg + 1], CASING, 5.0, 1.5)
	for leg in points.size() - 1:
		var colour := BLOCKED if _blocked_legs[leg] else ROUTE
		draw_line(points[leg], points[leg + 1], colour, 3.5, true)
		_draw_ticks(points[leg], points[leg + 1], colour, 2.0, 0.0)
	for n in points.size():
		draw_circle(points[n], 8.0 if n == 0 else 6.0, CASING)
		draw_circle(points[n], 5.5 if n == 0 else 4.0, INK if n == 0 else ROUTE)
	if not _rig.is_empty():
		var at := _on_screen(_map.pixel_of(_rig[0], _rig[1]))
		draw_circle(at, 12.0, CASING, false, 5.0, true)
		draw_circle(at, 12.0, INK, false, 2.5, true)


# Ticks along one leg on the side the drive looks out to: the left of the way it is going.
func _draw_ticks(from: Vector2, to: Vector2, colour: Color, width: float, longer: float) -> void:
	var length := from.distance_to(to)
	if length < TICK_EVERY:
		return
	var along := (to - from) / length
	var left := Vector2(along.y, -along.x)  # on a screen, where y runs down
	var count := floori(length / TICK_EVERY)
	var view := Rect2(Vector2.ZERO, size).grow(TICK_LENGTH)
	for n in count:
		var at := from + along * (length - (count - 1) * TICK_EVERY) * 0.5 + along * n * TICK_EVERY
		if view.has_point(at):
			draw_line(at, at + left * (TICK_LENGTH + longer), colour, width, true)


# A bar of a round number of kilometres, top right.
func _draw_scale() -> void:
	var km_per_pixel := MapData.distance_km(_map.lon_of(_centre.x), _map.lat_of(_centre.y), _map.lon_of(_centre.x + 1.0), _map.lat_of(_centre.y)) / _zoom
	var km := 1.0
	for round_km: float in [1000.0, 500.0, 200.0, 100.0, 50.0, 20.0, 10.0, 5.0, 2.0]:
		km = round_km
		if round_km / km_per_pixel < minf(220.0, size.x * 0.45):
			break
	var length := km / km_per_pixel
	var right := _scale_ends_at()
	draw_line(right - Vector2(length, 0.0), right, CASING, 6.0)
	draw_line(right - Vector2(length, 0.0), right, INK, 2.5)
	var text := "%d km" % roundi(km)
	draw_string_outline(_font, right - Vector2(length, 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, 5, CASING)
	draw_string(_font, right - Vector2(length, 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, INK)


# The right-hand end of the scale bar.
func _scale_ends_at() -> Vector2:
	return Vector2(size.x - 24.0, 44.0)


func _on_screen(map_pixel: Vector2) -> Vector2:
	return size * 0.5 + (map_pixel - _centre) * _zoom


func _map_pixel(on_screen: Vector2) -> Vector2:
	return _centre + (on_screen - size * 0.5) / _zoom


func _whole_map_zoom() -> float:
	return minf(size.x / _map.width, size.y / _map.height)


func _zoom_about(on_screen: Vector2, by: float) -> void:
	var held := _map_pixel(on_screen)
	_zoom = clampf(_zoom * by, _whole_map_zoom(), CLOSEST)
	_centre = held - (on_screen - size * 0.5) / _zoom  # the place under the mouse stays under it
	_keep_in_view()
	queue_redraw()


func _keep_in_view() -> void:
	_centre = _centre.clamp(Vector2.ZERO, Vector2(_map.width, _map.height))


func _fit() -> void:
	if _map == null or size.x <= 0.0 or size.y <= 0.0:
		return
	_zoom = _whole_map_zoom() if _zoom <= 0.0 else clampf(_zoom, _whole_map_zoom(), CLOSEST)
	queue_redraw()
