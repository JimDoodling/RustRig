class_name MapView
extends Control
## The map on screen. Drag to move it, roll the wheel to zoom, click to pick a place, right-click to take
## the last pick back. Where it is given a hand to change the route with (`editing`), a press on the route,
## a waypoint or a knob drags that instead of the map. Over the picture it draws the route, where the rig is with its coordinates, and the
## GPS layer: the names of places (those groups of them that MapLayers has switched on, more of them the
## closer the map is looked at), the lines of the rivers, the lines of latitude and longitude, and contour
## lines worked out from the heights (MapContours). The picture is drawn through a shader that keeps it
## crisp, and free of little squares, close up (map_picture.gdshader). It decides nothing.

signal place_clicked(lon: float, lat: float)
signal back_requested
signal pointed_at(lon: float, lat: float)
signal zoomed_out_far   # the wheel rolled out while the whole map was already in view: the globe is wanted

const INK := Color(0.98, 0.96, 0.9)
const CASING := Color(0.08, 0.08, 0.1, 0.85)
const ROUTE := Color(1.0, 0.86, 0.3)
const BLOCKED := Color(0.95, 0.25, 0.18)
const FLAG := Color(0.45, 1.0, 0.6)
const PIN := Color(1.0, 0.42, 0.3)
const FINE_FROM := 1.2   # screen pixels to a map pixel from which the finer picture is shown, where the map has one
const RIG_GRAB := 16.0   # screen pixels from the rig marker that a press takes hold of it
const BEYOND := Color(0.086, 0.204, 0.361)  # past the edge of the map: the picture's deep sea
const TICK_EVERY := 26.0          # screen pixels between the ticks on the side of the route the drive looks out to
const TICK_LENGTH := 9.0
const DRAG_BEFORE_MOVING := 6.0   # pixels the mouse travels before a press is a drag and not a click
const ZOOM_STEP := 1.25
const CLOSEST := 48.0             # screen pixels per map pixel at the closest zoom (about 10 m to a screen pixel on a 500 m map)
const WATER := Color(0.66, 0.85, 1.0)
const RIVER := Color(0.42, 0.66, 0.9, 0.85)
const HIGH := Color(1.0, 0.87, 0.64)
const COUNTRY := Color(0.97, 0.93, 0.78)
const SHORE := Color(0.88, 0.93, 0.98)
const WILD := Color(0.62, 0.93, 0.5)
const GRID := Color(1.0, 1.0, 1.0, 0.22)
# How each kind of name is written: letter size, colour, and its mark (a dot of this many pixels across;
# 0 none, the name then sits on the place itself; under 0 a peak's triangle, a landmark's diamond or a wild place's star).
const STYLE := { "capital": [18, INK, 5.0], "city": [16, INK, 4.0], "town": [14, INK, 3.0],
		"peak": [13, HIGH, -1.0], "landmark": [13, HIGH, -2.0], "range": [14, HIGH, 0.0],
		"river": [13, WATER, 0.0], "lake": [13, WATER, 0.0], "desert": [14, COUNTRY, 0.0], "country": [14, COUNTRY, 0.0],
		"cape": [13, SHORE, 2.0], "island": [13, SHORE, 0.0], "sea": [14, WATER, 0.0], "wild": [13, WILD, -3.0] }
const MOST_NAMES := 160           # written at once
const RIVERS_EARLY := 1.0         # a river's line shows this much further out than its name
const GRID_STEPS: Array[float] = [10.0, 5.0, 2.0, 1.0, 0.5, 0.25, 0.1]   # degrees between the lines of the grid
const GRID_APART := 110.0         # screen pixels: the lines are never closer
const BENT_PIECES := 48           # straight lines a leg of the route that bends is drawn as
const CONTOUR := Color(0.33, 0.2, 0.09, 0.62)
const CONTOUR_INDEX := Color(0.28, 0.15, 0.05, 0.8)
const CONTOUR_LABEL := Color(0.3, 0.17, 0.06)
const CONTOUR_PAPER := Color(0.97, 0.92, 0.8, 0.85)
const CONTOURS_FROM := 2.0        # contour lines show from this many times closer than the whole map
const CONTOUR_LABEL_EVERY := 420.0   # screen pixels of index line to each height written on it
const PICTURE_SHADER := preload("res://shaders/map_picture.gdshader")

var _map: MapData
var _picture: Texture2D
var _font: Font = ThemeDB.fallback_font
var _zoom := 0.0          # screen pixels per map pixel; 0 until the first layout
var _centre := Vector2()  # the map pixel in the middle of the view
var _route: Route
var _instead: Route               # drawn in place of the route for the time being: a change being made to it (show_instead)
var editing: RouteEditing         # the hand that changes the route with the mouse, where the route can be changed; else null
var _blocked_legs: Array[bool] = []
var _rig := PackedFloat64Array()  # [lon, lat] of the rig, or empty
var _flag := PackedFloat64Array() # [lon, lat] of a place flagged (where a load is bound), or empty
var _flag_words := ""
var _pin := PackedFloat64Array()  # [lon, lat] of a place found (map search, a random place), or empty
var _pin_words := ""
var _pressed_at := Vector2()
var _moving := false
var _names: MapNames
var _layers := MapLayers.shared()
var _name_widths := PackedFloat32Array()  # how wide each name is written: worked out when first wanted
var _written: Array[Rect2] = []           # where the names were written when last drawn
var _shown := PackedInt32Array()          # which names those were, as places in MapNames' lists
var _whole_names_only := false          # leave out a name that would run off the edge
var _contours: MapContours
var shows_contours := true        # whether this map draws contour lines where MapLayers has them on
var _backing := RID()             # drawn behind the rest: the sea beyond the map,
var _ground := RID()              # and the picture, through its shader
var _picture_look: ShaderMaterial
var _fine_items: Array[RID] = []   # the finer picture's sheets in view, one canvas item each (each its own material: the shader reads its sheet)
var _fine_looks: Array[ShaderMaterial] = []
var _contour_item := RID()        # the contour lines, between the picture and the rest
var _contours_drawn := -1         # which set of lines it holds,
var _contours_zoom := 0.0         # and for which zoom
var _thin_pieces := PackedVector2Array()
var _index_pieces := PackedVector2Array()
var _contour_labels: Array = []   # [map pixel, turn, words, width] each
var rig_drag := Callable()        # (lon, lat, done) -> [lon, lat] where the rig would go along the route, or empty: the rig
                                  # marker can be dragged along the route (no distance is counted for it); invalid: it cannot
var _rig_held := false            # the left button went down on the rig: the drag moves it along the route
var _route_held := false          # the left button went down on a part of the route: the drag is the route's


func setup(map: MapData) -> void:
	if _contours != null:
		_contours.finish()
	_map = map
	_pin = PackedFloat64Array()   # (a place found on the last map is not on this one)
	_picture = map.picture()
	_names = map.names()
	_contours = MapContours.new(map)
	_contours_drawn = -1
	_contours.ready.connect(queue_redraw)
	if not _ground.is_valid():
		_backing = RenderingServer.canvas_item_create()
		_ground = RenderingServer.canvas_item_create()
		_contour_item = RenderingServer.canvas_item_create()
		for item in [_backing, _ground, _contour_item]:
			RenderingServer.canvas_item_set_parent(item, get_canvas_item())
			RenderingServer.canvas_item_set_draw_behind_parent(item, true)
		_picture_look = ShaderMaterial.new()
		_picture_look.shader = PICTURE_SHADER
		RenderingServer.canvas_item_set_material(_ground, _picture_look.get_rid())
		for n in 3:
			RenderingServer.canvas_item_set_draw_index([_backing, _ground, _contour_item][n], [0, 1, 3][n])   # the finer sheets go between the picture and the contours
	_picture_look.set_shader_parameter("picture", _picture)
	_name_widths.resize(_names.words.size())
	_name_widths.fill(-1.0)
	if not _layers.changed.is_connected(queue_redraw):
		_layers.changed.connect(queue_redraw)
	_centre = Vector2(map.width, map.height) * 0.5
	_zoom = 0.0   # the whole of this map, until told where to look
	_route = null
	_rig = PackedFloat64Array()
	clip_contents = true
	if not resized.is_connected(_fit):
		resized.connect(_fit)
	_fit()


## What to draw over the map: the route, which of its legs cannot be driven, and where the rig is ([] if nowhere).
func show_route(route: Route, blocked_legs: Array[bool], rig: PackedFloat64Array) -> void:
	_route = route
	_blocked_legs = blocked_legs
	_rig = rig
	queue_redraw()


## Draw another route in place of the one shown, for the time being: a copy of it that is being changed.
## null goes back to the route shown.
func show_instead(route: Route) -> void:
	_instead = route
	queue_redraw()


## Flag a place on the map with a few words beside it: where the load in hand is bound. No words: no flag.
func flag(lon: float, lat: float, words: String) -> void:
	_flag = PackedFloat64Array([lon, lat]) if words != "" else PackedFloat64Array()
	_flag_words = words
	queue_redraw()


## Pin a place found on the map (by the search, or a random place), with its name beside it. No words: no pin.
func pin(lon: float, lat: float, words: String) -> void:
	_pin = PackedFloat64Array([lon, lat]) if words != "" else PackedFloat64Array()
	_pin_words = words
	queue_redraw()


## The place pinned: [lon, lat], or empty.
func pinned() -> PackedFloat64Array:
	return _pin


## Bring a place to the middle of the view.
func look_at_place(lon: float, lat: float, zoom_in: float = 1.0) -> void:
	_centre = _map.pixel_of(lon, lat)
	_zoom = clampf(_whole_map_zoom() * zoom_in, _whole_map_zoom(), CLOSEST)
	queue_redraw()


## The place in the middle of the view: [lon, lat].
func centre_place() -> PackedFloat64Array:
	if _map == null:
		return PackedFloat64Array()
	return PackedFloat64Array([_map.lon_of(_centre.x), _map.lat_of(_centre.y)])


## Bring a box of the map into view, all of it, with a little room round it.
func look_at_box(west: float, east: float, north: float, south: float) -> void:
	var a := _map.pixel_of(west, north)
	var b := _map.pixel_of(east, south)
	_centre = (a + b) * 0.5
	var span := (b - a).abs() * 1.6 + Vector2(4.0, 4.0)
	if size.x > 0.0 and size.y > 0.0:
		_zoom = clampf(minf(size.x / span.x, size.y / span.y), _whole_map_zoom(), CLOSEST)
	_keep_in_view()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _contours != null:
			_contours.finish()
		for item in _fine_items:
			RenderingServer.free_rid(item)
		if _ground.is_valid():
			RenderingServer.free_rid(_ground)
			RenderingServer.free_rid(_backing)
			RenderingServer.free_rid(_contour_item)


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
				_route_held = false
				_rig_held = rig_drag.is_valid() and not _rig.is_empty() and event.position.distance_to(_on_screen(_map.pixel_of(_rig[0], _rig[1]))) <= RIG_GRAB
				if _rig_held:
					pass
				elif editing != null:
					editing.press(event.position)
					_route_held = editing.holds_route()
					if not _route_held:
						editing.drop()   # bare land: the press moves the map, or is a click
			elif _rig_held:
				_rig_held = false
				_drag_rig(event.position, true)
			elif _route_held:
				_route_held = false
				editing.release(event.position)
			elif not _moving:
				var pixel := _map_pixel(event.position)
				var lon := _map.lon_of(pixel.x)
				var lat := _map.lat_of(pixel.y)
				if _map.contains(lon, lat):
					place_clicked.emit(lon, lat)
		elif event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
			if editing == null or not editing.right_click(event.position):
				back_requested.emit()
	elif event is InputEventMouseMotion:
		if _rig_held and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag_rig(event.position, false)
		elif _route_held and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			editing.drag(event.position, event.shift_pressed)
		elif event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _moving or event.position.distance_to(_pressed_at) > DRAG_BEFORE_MOVING:
				_moving = true
				_centre -= event.relative / _zoom
				_keep_in_view()
				queue_redraw()
		elif editing != null:
			editing.hover(event.position)
		var pixel := _map_pixel(event.position)
		pointed_at.emit(_map.lon_of(pixel.x), _map.lat_of(pixel.y))


func _draw() -> void:
	if _map == null or _zoom <= 0.0:
		return
	_draw_picture()
	if shows_contours and _layers.contours and _zoom >= _whole_map_zoom() * CONTOURS_FROM:
		_draw_contours()
	elif _contour_item.is_valid():
		RenderingServer.canvas_item_set_visible(_contour_item, false)
	if _layers.grid:
		_draw_grid()
	if _layers.groups[MapNames.GROUP_OF["river"]]:
		_draw_rivers()
	if _route != null:
		_draw_route()
		if editing != null:
			editing.draw()
	_draw_names()
	if not _flag.is_empty():
		var at := _on_screen(_map.pixel_of(_flag[0], _flag[1]))
		draw_circle(at, 9.0, CASING, false, 6.0, true)
		draw_circle(at, 9.0, FLAG, false, 3.0, true)
		_write(at + Vector2(16.0, 30.0), _flag_words, 15, FLAG)
	if not _pin.is_empty():
		var at := _on_screen(_map.pixel_of(_pin[0], _pin[1]))
		var head := at + Vector2(0.0, -26.0)
		draw_line(at, head, CASING, 5.0, true)
		draw_line(at, head, INK, 2.5, true)
		draw_circle(head, 7.0, CASING, true, -1.0, true)
		draw_circle(head, 5.0, PIN, true, -1.0, true)
		draw_circle(at, 3.0, INK, true, -1.0, true)
		_write(head + Vector2(12.0, 6.0), _pin_words, 16, INK)
	if not _rig.is_empty():
		_draw_rig()
	_draw_scale()


# The sea beyond the map and the picture, on the two canvas items drawn behind this one: the picture's
# shader must not touch the lines and words drawn over it.
func _draw_picture() -> void:
	RenderingServer.canvas_item_clear(_backing)
	RenderingServer.canvas_item_clear(_ground)
	RenderingServer.canvas_item_add_rect(_backing, Rect2(Vector2.ZERO, size), BEYOND)
	# only the part of the picture in view is drawn, so the shader works on no more than the screen
	var whole := Rect2(Vector2.ZERO, Vector2(_map.width, _map.height))
	var seen := Rect2(_map_pixel(Vector2.ZERO), size / _zoom).grow(2.0).intersection(whole)
	if seen.size.x <= 0.0 or seen.size.y <= 0.0:
		return
	var picture_size := _picture.get_size()
	var to_picture := picture_size / whole.size
	_picture_look.set_shader_parameter("zoom", _zoom / to_picture.x)
	RenderingServer.canvas_item_add_texture_rect_region(_ground, Rect2(_on_screen(seen.position), seen.size * _zoom), _picture.get_rid(),
			Rect2(seen.position * to_picture, seen.size * to_picture))
	_draw_fine(seen)


# Close up, the finer picture's sheets over the picture, where they have been read (the picture shows until then).
func _draw_fine(seen: Rect2) -> void:
	var fine := _map.fine_picture()
	var used := 0
	if fine != null and _zoom >= FINE_FROM:
		var per := float(fine.width) / _map.width   # finer pixels to a map pixel
		var span := fine.sheets_under(Rect2(seen.position * per, seen.size * per))
		for row in range(span[0].x, span[1].x + 1):
			for column in range(span[0].y, span[1].y + 1):
				var at := Vector2i(row, column)
				var picture := fine.texture(at)
				if picture == null:
					continue
				var own := fine.own(at)
				var shown := Rect2(own.position / per, own.size / per).intersection(seen)
				if shown.size.x <= 0.0 or shown.size.y <= 0.0:
					continue
				if used == _fine_items.size():
					var item := RenderingServer.canvas_item_create()
					RenderingServer.canvas_item_set_parent(item, get_canvas_item())
					RenderingServer.canvas_item_set_draw_behind_parent(item, true)
					RenderingServer.canvas_item_set_draw_index(item, 2)
					var look := ShaderMaterial.new()
					look.shader = PICTURE_SHADER
					RenderingServer.canvas_item_set_material(item, look.get_rid())
					_fine_items.append(item)
					_fine_looks.append(look)
				var item := _fine_items[used]
				RenderingServer.canvas_item_clear(item)
				RenderingServer.canvas_item_set_visible(item, true)
				_fine_looks[used].set_shader_parameter("picture", picture)
				_fine_looks[used].set_shader_parameter("zoom", _zoom / per)
				var region := Rect2((shown.position * per - own.position) + fine.inset(at), shown.size * per)
				RenderingServer.canvas_item_add_texture_rect_region(item, Rect2(_on_screen(shown.position), shown.size * _zoom), picture.get_rid(), region)
				used += 1
	for n in range(used, _fine_items.size()):
		RenderingServer.canvas_item_set_visible(_fine_items[n], false)
	set_process(fine != null and fine.busy())


func _process(_delta: float) -> void:
	var fine := _map.fine_picture() if _map != null else null
	if fine == null:
		set_process(false)
		return
	if fine.take_read():
		queue_redraw()
	elif not fine.busy():
		set_process(false)


# The contour lines in view, as clean lines; index lines heavier, with their heights written along them.
# The lines are handed to a canvas item of their own once for each set of them and each zoom, and only
# moved after that, so a map that is moved or drawn again for any other reason costs nothing for them.
func _draw_contours() -> void:
	var view := Rect2(_map_pixel(Vector2.ZERO), size / _zoom)
	_contours.want(view, _zoom)
	if _contours.lines.is_empty():
		RenderingServer.canvas_item_set_visible(_contour_item, false)
		return
	if _contours.version != _contours_drawn or _zoom != _contours_zoom:
		if _contours.version != _contours_drawn:
			_contour_pieces()
		_contours_drawn = _contours.version
		_contours_zoom = _zoom
		RenderingServer.canvas_item_clear(_contour_item)
		if _thin_pieces.size() >= 2:
			RenderingServer.canvas_item_add_multiline(_contour_item, _thin_pieces, [CONTOUR], 1.0 / _zoom, true)
		if _index_pieces.size() >= 2:
			RenderingServer.canvas_item_add_multiline(_contour_item, _index_pieces, [CONTOUR_INDEX], 1.8 / _zoom, true)
		_place_contour_labels()
	RenderingServer.canvas_item_set_visible(_contour_item, true)
	RenderingServer.canvas_item_set_transform(_contour_item, Transform2D(0.0, Vector2(_zoom, _zoom), 0.0, size * 0.5 - _centre * _zoom))
	# the heights, along the index lines: upright, turned to lie along the line; each keeps its place on the land
	var screen := Rect2(Vector2.ZERO, size).grow(-30.0)
	for label in _contour_labels:
		var at := _on_screen(label[0])
		if not screen.has_point(at):
			continue
		var words: String = label[2]
		var wide: float = label[3]
		draw_set_transform(at, label[1], Vector2.ONE)
		draw_rect(Rect2(-wide * 0.5 - 3.0, -7.0, wide + 6.0, 13.0), CONTOUR_PAPER)
		draw_string(_font, Vector2(-wide * 0.5, 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, CONTOUR_LABEL)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# The lines as pairs of points, thin ones and index ones apart: two draws for all of them.
func _contour_pieces() -> void:
	_thin_pieces = PackedVector2Array()
	_index_pieces = PackedVector2Array()
	var lines := _contours.lines
	for n in lines.size():
		var line := lines[n]
		var pieces := PackedVector2Array()
		pieces.resize((line.size() - 1) * 2)
		for p in line.size() - 1:
			pieces[2 * p] = line[p]
			pieces[2 * p + 1] = line[p + 1]
		if _contours.index[n] == 1:
			_index_pieces.append_array(pieces)
		else:
			_thin_pieces.append_array(pieces)


# Where the heights are written, in map pixels: along each index line every so far, none near another.
func _place_contour_labels() -> void:
	_contour_labels.clear()
	var every := CONTOUR_LABEL_EVERY / _zoom
	var apart := 90.0 / _zoom
	var taken: Array[Vector2] = []
	var lines := _contours.lines
	for n in lines.size():
		if _contours.index[n] != 1:
			continue
		var line := lines[n]
		var words := "%d m" % roundi(_contours.heights[n])
		var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11).x
		var gone := every * 0.5
		for p in line.size() - 1:
			var a := line[p]
			var b := line[p + 1]
			gone += a.distance_to(b)
			if gone < every:
				continue
			var along := b - a
			if along.x < 0.0:
				along = -along
			var turn := along.angle()
			if absf(turn) > 1.2:
				continue   # (too steep to read)
			var crowded := false
			for other in taken:
				if other.distance_to(a) < apart:
					crowded = true
					break
			if crowded:
				continue
			gone = 0.0
			taken.append(a)
			_contour_labels.append([a, turn, words, wide])


## Metres between the contour lines drawn now; 0 if none are.
func contour_interval() -> float:
	if _contours == null or not shows_contours or not _layers.contours or _zoom < _whole_map_zoom() * CONTOURS_FROM:
		return 0.0
	return _contours.interval


# The names, the first to show first; one that would lie over a name already written is left out.
func _draw_names() -> void:
	_written.clear()
	_shown.clear()
	_written.append_array(_kept_clear())
	var kept := _written.size()
	var closeness := maxf(_zoom / MapNames.WHOLE_MAP, 1.0)   # the first names always show
	var view := Rect2(Vector2.ZERO, size).grow(40.0)
	for n in _names.names_in(Rect2(_map_pixel(view.position), view.size / _zoom), closeness):
		if _written.size() - kept >= MOST_NAMES:
			break
		if not _layers.groups[_names.group[n]]:
			continue
		var at := _on_screen(_names.at[n])
		if not view.has_point(at):
			continue
		var style: Array = STYLE[_names.kind[n]]
		var letters: int = style[0]
		var mark: float = style[2]
		if _name_widths[n] < 0.0:
			_name_widths[n] = _font.get_string_size(_names.words[n], HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x
		var wide := _name_widths[n]
		var text_at := at + (Vector2(-wide * 0.5, letters * 0.35) if mark == 0.0 else Vector2(absf(mark) + 6.0, letters * 0.35))
		var box := Rect2(text_at.x - 4.0, text_at.y - letters, wide + 8.0, letters + 6.0)
		if mark != 0.0:
			box = box.expand(at - Vector2(6.0, 0.0))
		var clear := not _whole_names_only or Rect2(Vector2.ZERO, size).encloses(box)
		for other in _written:
			if other.intersects(box):
				clear = false
				break
		if not clear:
			continue
		_written.append(box)
		_shown.append(n)
		if mark > 0.0:
			draw_circle(at, mark + 1.5, CASING)
			draw_circle(at, mark, style[1])
		elif mark < 0.0:
			var shape := PackedVector2Array([at + Vector2(0.0, -6.0), at + Vector2(5.5, 4.0), at + Vector2(-5.5, 4.0)]) if mark == -1.0 \
					else PackedVector2Array([at + Vector2(0.0, -5.5), at + Vector2(5.5, 0.0), at + Vector2(0.0, 5.5), at + Vector2(-5.5, 0.0)]) if mark == -2.0 \
					else _star(at)
			draw_colored_polygon(shape, style[1])
			shape.append(shape[0])
			draw_polyline(shape, CASING, 1.5, true)
		_write(text_at, _names.words[n], letters, style[1])


# A wild place's mark: a five-pointed star.
static func _star(at: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for n in 10:
		points.append(at + Vector2.from_angle(-PI / 2.0 + n * PI / 5.0) * (7.0 if n % 2 == 0 else 3.0))
	return points


## The line on why it is known of the wild place whose name or mark is under a point of the view, as
## last drawn; empty if there is none.
func why_under(on_screen: Vector2) -> String:
	var first := _written.size() - _shown.size()   # the parts kept clear come before the names
	for k in _shown.size():
		if _names.why[_shown[k]] != "" and _written[first + k].has_point(on_screen):
			return _names.why[_shown[k]]
	return ""


func _write(at: Vector2, words: String, letters: int, colour: Color) -> void:
	draw_string_outline(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, 5, CASING)
	draw_string(_font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, colour)


# The lines of the rivers, the big ones from furthest out. They are kept in map pixels and the whole
# drawing is moved and stretched to fit, so nothing is worked out a point at a time.
func _draw_rivers() -> void:
	var closeness := maxf(_zoom / MapNames.WHOLE_MAP, 1.0) + RIVERS_EARLY
	var view := Rect2(_map_pixel(Vector2.ZERO), size / _zoom)
	draw_set_transform(size * 0.5 - _centre * _zoom, 0.0, Vector2(_zoom, _zoom))
	for n in _names.rivers_in(view, closeness):
		draw_polyline(_names.rivers[n], RIVER, (2.4 if _names.river_level[n] < 3.0 else 1.6) / _zoom)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Lines of latitude and longitude, as many as keep GRID_APART apart, each with its number at the edge.
func _draw_grid() -> void:
	var per_degree := _map.width / (_map.east - _map.west) * _zoom
	var step := GRID_STEPS[0]
	for finer in GRID_STEPS:
		if finer * per_degree < GRID_APART:
			break
		step = finer
	var corner := _map_pixel(Vector2.ZERO)
	var far_corner := _map_pixel(size)
	var west := maxf(_map.lon_of(corner.x), _map.west)
	var east := minf(_map.lon_of(far_corner.x), _map.east)
	var north := minf(_map.lat_of(corner.y), _map.north)
	var south := maxf(_map.lat_of(far_corner.y), _map.south)
	var top := _on_screen(_map.pixel_of(west, north))
	var bottom := _on_screen(_map.pixel_of(east, south))
	for n in range(ceili(west / step), floori(east / step) + 1):
		var x := _on_screen(_map.pixel_of(n * step, north)).x
		draw_line(Vector2(x, top.y), Vector2(x, bottom.y), GRID, 1.0)
		_write(Vector2(x + 4.0, maxf(top.y, 0.0) + _grid_numbers_from().y), _degrees(n * step, step, "E", "W"), 12, INK)
	for n in range(ceili(south / step), floori(north / step) + 1):
		var y := _on_screen(_map.pixel_of(west, n * step)).y
		draw_line(Vector2(top.x, y), Vector2(bottom.x, y), GRID, 1.0)
		_write(Vector2(minf(bottom.x, size.x) - _grid_numbers_from().x, y - 4.0), _degrees(n * step, step, "N", "S"), 12, INK)


# How far in from the right-hand edge and down from the top the grid's numbers are written.
func _grid_numbers_from() -> Vector2:
	return Vector2(64.0, 16.0)


static func _degrees(degrees: float, step: float, above: String, below: String) -> String:
	var side := below if degrees < 0.0 else above
	var whole := floori(absf(degrees) + 1e-6)
	if step >= 1.0:
		return "%d°%s" % [whole, side]
	return "%d°%02d'%s" % [whole, roundi((absf(degrees) - whole) * 60.0), side]


func _draw_route() -> void:
	var route := _instead if _instead != null else _route
	var points := PackedVector2Array()
	for n in route.waypoints():
		points.append(place_on_screen(route.lons[n], route.lats[n]))
	var bent: Array[PackedVector2Array] = []   # a leg that bends, as the line it is drawn as; empty for a straight one
	for leg in points.size() - 1:
		var line := PackedVector2Array()
		if route.is_bent(leg):
			var places := route.leg_line(leg, BENT_PIECES)
			for n in range(0, places.size(), 2):
				line.append(place_on_screen(places[n], places[n + 1]))
		bent.append(line)
	for leg in points.size() - 1:
		if bent[leg].is_empty():
			draw_line(points[leg], points[leg + 1], CASING, 7.0, true)
			_draw_ticks(points[leg], points[leg + 1], CASING, 5.0, 1.5)
		else:
			draw_polyline(bent[leg], CASING, 7.0, true)
			_draw_ticks_along(bent[leg], CASING, 5.0, 1.5)
	for leg in points.size() - 1:
		var colour := BLOCKED if leg < _blocked_legs.size() and _blocked_legs[leg] else ROUTE
		if bent[leg].is_empty():
			draw_line(points[leg], points[leg + 1], colour, 3.5, true)
			_draw_ticks(points[leg], points[leg + 1], colour, 2.0, 0.0)
		else:
			draw_polyline(bent[leg], colour, 3.5, true)
			_draw_ticks_along(bent[leg], colour, 2.0, 0.0)
	for n in points.size():
		if n > 0 and n == points.size() - 1:   # the end: a chequered square, to tell it from the waypoints
			var box := Rect2(points[n] - Vector2(7.0, 7.0), Vector2(14.0, 14.0))
			draw_rect(box.grow(2.0), CASING)
			draw_rect(box, INK)
			for q in 4:
				if q == 0 or q == 3:
					draw_rect(Rect2(box.position + Vector2(q % 2, q / 2) * 7.0, Vector2(7.0, 7.0)), CASING)
			continue
		draw_circle(points[n], 8.0 if n == 0 else 6.0, CASING)
		draw_circle(points[n], 5.5 if n == 0 else 4.0, INK if n == 0 else ROUTE)


# Where the rig is: a ring, and its coordinates beside it.
# The rig dragged along the route to the place nearest the mouse; let go (done), it stays there.
func _drag_rig(on_screen: Vector2, done: bool) -> void:
	var pixel := _map_pixel(on_screen)
	var place: PackedFloat64Array = rig_drag.call(_map.lon_of(pixel.x), _map.lat_of(pixel.y), done)
	if not place.is_empty():
		_rig = place
	queue_redraw()


func _draw_rig() -> void:
	var at := _on_screen(_map.pixel_of(_rig[0], _rig[1]))
	draw_circle(at, 12.0, CASING, false, 5.0, true)
	draw_circle(at, 12.0, INK, false, 2.5, true)
	_write(at + Vector2(18.0, -8.0), _rig_words(), 15, ROUTE)


func _rig_words() -> String:
	return "Rig  " + MapData.gps(_rig[0], _rig[1])


# Parts of the map no name may be written over.
func _kept_clear() -> Array[Rect2]:
	var kept: Array[Rect2] = []
	if not _rig.is_empty():
		var at := _on_screen(_map.pixel_of(_rig[0], _rig[1]))
		var wide := _font.get_string_size(_rig_words(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
		kept.append(Rect2(at.x - 16.0, at.y - 24.0, wide + 38.0, 40.0))
	return kept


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


# The same ticks along a leg that bends, drawn as a line through `points`.
func _draw_ticks_along(points: PackedVector2Array, colour: Color, width: float, longer: float) -> void:
	var length := 0.0
	for n in points.size() - 1:
		length += points[n].distance_to(points[n + 1])
	if length < TICK_EVERY:
		return
	var count := floori(length / TICK_EVERY)
	var next := (length - (count - 1) * TICK_EVERY) * 0.5   # how far along the line the next tick is
	var view := Rect2(Vector2.ZERO, size).grow(TICK_LENGTH)
	var gone := 0.0
	for n in points.size() - 1:
		var piece := points[n].distance_to(points[n + 1])
		while piece > 0.0 and next <= gone + piece and count > 0:
			var along := (points[n + 1] - points[n]) / piece
			var at := points[n] + along * (next - gone)
			if view.has_point(at):
				draw_line(at, at + Vector2(along.y, -along.x) * (TICK_LENGTH + longer), colour, width, true)
			next += TICK_EVERY
			count -= 1
		gone += piece


# A bar of a round number of kilometres, top right.
func _draw_scale() -> void:
	var km_per_pixel := MapData.distance_km(_map.lon_of(_centre.x), _map.lat_of(_centre.y), _map.lon_of(_centre.x + 1.0), _map.lat_of(_centre.y)) / _zoom
	var km := 1.0
	for round_km: float in [1000.0, 500.0, 200.0, 100.0, 50.0, 20.0, 10.0, 5.0, 2.0, 1.0, 0.5, 0.2, 0.1]:
		km = round_km
		if round_km / km_per_pixel < minf(220.0, size.x * 0.45):
			break
	var length := km / km_per_pixel
	var right := _scale_ends_at()
	draw_line(right - Vector2(length, 0.0), right, CASING, 6.0)
	draw_line(right - Vector2(length, 0.0), right, INK, 2.5)
	var text := "%d km" % roundi(km) if km >= 1.0 else "%d m" % roundi(km * 1000.0)
	draw_string_outline(_font, right - Vector2(length, 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, 5, CASING)
	draw_string(_font, right - Vector2(length, 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, INK)
	var every := contour_interval()
	if every > 0.0:
		var words := "Contours every %d m" % roundi(every)
		var wide := _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13).x
		draw_string_outline(_font, right + Vector2(-wide, 22.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, 5, CASING)
		draw_string(_font, right + Vector2(-wide, 22.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, INK)


# The right-hand end of the scale bar.
func _scale_ends_at() -> Vector2:
	return Vector2(size.x - 24.0, 44.0)


## Where a place on the map is in the view.
func place_on_screen(lon: float, lat: float) -> Vector2:
	return _on_screen(_map.pixel_of(lon, lat))


## The place on the map under a point of the view: [longitude, latitude].
func place_under(on_screen: Vector2) -> PackedFloat64Array:
	var pixel := _map_pixel(on_screen)
	return PackedFloat64Array([_map.lon_of(pixel.x), _map.lat_of(pixel.y)])


## Kilometres of the map to a pixel of the view, about its middle.
func km_per_pixel() -> float:
	return MapData.distance_km(_map.lon_of(_centre.x), _map.lat_of(_centre.y), _map.lon_of(_centre.x + 1.0), _map.lat_of(_centre.y)) / _zoom


func _on_screen(map_pixel: Vector2) -> Vector2:
	return size * 0.5 + (map_pixel - _centre) * _zoom


func _map_pixel(on_screen: Vector2) -> Vector2:
	return _centre + (on_screen - size * 0.5) / _zoom


func _whole_map_zoom() -> float:
	return minf(size.x / _map.width, size.y / _map.height)


func _zoom_about(on_screen: Vector2, by: float) -> void:
	if by < 1.0 and _zoom <= _whole_map_zoom() * 1.001:
		zoomed_out_far.emit()
		return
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
