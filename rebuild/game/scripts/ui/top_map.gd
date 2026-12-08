class_name TopMap
extends Control
## The ground behind and ahead of the rig, seen from the side in a strip: how high it is, what it is made of,
## the water in its dips, where the drive ends, and the rig. Roll the wheel over it to see further ahead or
## less far. It reads the untouched ground from its source a little at a time as the rig moves.

signal kept_changed  # how far it shows was changed

const STARTS_M := 600.0    # metres of ground in the strip to begin with
const LEAST_M := 100.0
const MOST_M := 20000.0
const ZOOM_STEP := 1.25
const BEHIND := 0.2        # share of the strip that is behind the rig
const COLUMN := 3.0        # screen pixels to a reading of the ground
const MARGIN := Vector2(10.0, 8.0)
const LABELS := 18.0       # pixels along the bottom for the distances
const LEAST_RANGE := 6.0   # metres of height the strip always spans, so flat ground is drawn flat
const HEADROOM := 0.12     # share of that span left clear above the highest ground
const SETTLE := 3.0        # how fast the strip's heights settle to the ground in view, per second
const SKIN := 0.3          # metres: a soil lying thinner than this over another (the gravel on a washout's bed) does not colour its column
const INK := Color(0.93, 0.9, 0.84)
const DIM := Color(0.93, 0.9, 0.84, 0.55)
const OUTLINE := Color(0.08, 0.08, 0.1)
const WATER := Color(0.25, 0.5, 0.72, 0.8)
const RIG := Color(1.0, 0.86, 0.3)
const TICKS: Array[float] = [10.0, 20.0, 50.0, 100.0, 200.0, 500.0, 1000.0, 2000.0, 5000.0]

var _ground: GroundSource
var _colours: Array[Color] = []  # by soil, at the top of the ground,
var _deep: Array[Color] = []     # and at the strip's floor
var _corners := PackedInt32Array()   # which points make each column's two triangles
var _font: Font = ThemeDB.fallback_font
var _span := STARTS_M   # metres of ground in the strip
var _step := 1.0        # metres between readings
var _first := 0         # the first reading held is at x = _first * _step
var _heights := PackedFloat32Array()
var _soils := PackedInt32Array()
var _x := 0.0           # the rig
var _y := 0.0
var _low := 0.0         # the heights at the strip's bottom and top, settling
var _high := LEAST_RANGE
var _settled := false
var _drawn_at := INF


func _ready() -> void:
	clip_contents = true
	resized.connect(_start_again)


func setup(ground: GroundSource, soils: SoilTable) -> void:
	_ground = ground
	_colours.clear()
	_deep.clear()
	for look: Dictionary in soils.looks:
		_colours.append(Color(String(look["light"])))
		_deep.append(_colours[-1].darkened(0.45))
	_start_again()


## Call every frame with where the rig is, in metres.
func follow(x: float, y: float, delta: float) -> void:
	if _ground == null or not is_visible_in_tree():
		return
	_x = x
	_y = y
	var changed := _hold(x - BEHIND * _span, x + (1.0 - BEHIND) * _span)
	var lowest := y
	var highest := y
	for height in _heights:
		lowest = minf(lowest, height)
		highest = maxf(highest, height)
	var spare := maxf(LEAST_RANGE - (highest - lowest), 0.0) * 0.5
	lowest -= spare
	highest += spare + HEADROOM * (highest - lowest)
	var ease := 1.0 if not _settled else 1.0 - exp(-SETTLE * delta)
	_settled = true
	var moved := absf(lowest - _low) + absf(highest - _high) > 0.002 * (_high - _low)
	_low = lerpf(_low, lowest, ease)
	_high = lerpf(_high, highest, ease)
	if changed or moved or absf(x - _drawn_at) * COLUMN / _step > 0.5:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_show_metres(_span / ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_show_metres(_span * ZOOM_STEP)
		else:
			return
		accept_event()


func _draw() -> void:
	draw_style_box(PanelKit.BOX, Rect2(Vector2.ZERO, size))
	if _ground == null or _heights.size() < 2:
		return
	Prof.start()
	_drawn_at = _x
	var floor_y := size.y - MARGIN.y - LABELS
	var from_x := _x - BEHIND * _span
	var top := PackedVector2Array()
	top.resize(_heights.size())
	for k in _heights.size():
		top[k] = Vector2(_across((_first + k) * _step, from_x), _up(_heights[k], floor_y))
	# the ground as one lot of triangles, a column to each reading: sent in one go, hundreds of small drawings would cost a millisecond a frame
	var count := _heights.size()
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	points.resize((count - 1) * 4)
	colours.resize((count - 1) * 4)
	for k in count - 1:
		var soil := _soils[k]
		points[k * 4] = top[k]
		points[k * 4 + 1] = top[k + 1]
		points[k * 4 + 2] = Vector2(top[k + 1].x, floor_y)
		points[k * 4 + 3] = Vector2(top[k].x, floor_y)
		colours[k * 4] = _colours[soil]
		colours[k * 4 + 1] = _colours[soil]
		colours[k * 4 + 2] = _deep[soil]
		colours[k * 4 + 3] = _deep[soil]
	if _corners.size() != (count - 1) * 6:
		_corners.resize((count - 1) * 6)
		for k in count - 1:
			for corner in 6:
				_corners[k * 6 + corner] = k * 4 + [0, 1, 2, 0, 2, 3][corner]
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _corners, points, colours)
	for pool in _ground.pools_between(from_x, from_x + _span):
		_draw_water(pool, top, from_x, floor_y)
	draw_polyline(top, OUTLINE, 1.5, true)

	if _ground.end_x >= from_x and _ground.end_x <= from_x + _span:
		var end := _across(_ground.end_x, from_x)
		draw_line(Vector2(end, MARGIN.y), Vector2(end, floor_y), INK, 2.0)
		draw_string(_font, Vector2(end - 64.0, MARGIN.y + 12.0), "end", HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 13, INK)
	_draw_distances(from_x, floor_y)
	var rig := Vector2(_across(_x, from_x), _up(_y, floor_y))
	draw_circle(rig, 6.0, OUTLINE)
	draw_circle(rig, 4.0, RIG)
	Prof.mark("strip at the top drawn")


# A pool lies level from bank to bank: draw it over the ground that is below it.
func _draw_water(pool: Dictionary, top: PackedVector2Array, from_x: float, floor_y: float) -> void:
	var level := _up(pool["level"], floor_y)
	var left := _across(pool["from"], from_x)
	var right := _across(pool["to"], from_x)
	for k in top.size() - 1:
		if top[k + 1].x < left or top[k].x > right or (top[k].y <= level and top[k + 1].y <= level):
			continue
		draw_primitive(PackedVector2Array([Vector2(top[k].x, level), Vector2(top[k + 1].x, level),
				Vector2(top[k + 1].x, maxf(top[k + 1].y, level)), Vector2(top[k].x, maxf(top[k].y, level))]),
				PackedColorArray([WATER, WATER, WATER, WATER]), PackedVector2Array())


# Marks along the bottom at round distances from the rig, the ones ahead named.
func _draw_distances(from_x: float, floor_y: float) -> void:
	var every: float = TICKS[TICKS.size() - 1]
	for tick in TICKS:
		if tick * (size.x - 2.0 * MARGIN.x) / _span >= 70.0:
			every = tick
			break
	var n := ceili(-BEHIND * _span / every)
	while n * every <= (1.0 - BEHIND) * _span:
		var x := _across(_x + n * every, from_x)
		draw_line(Vector2(x, floor_y), Vector2(x, floor_y + 4.0), DIM, 1.5)
		if n > 0:
			var metres := n * every
			var words := "%d m" % roundi(metres) if metres < 1000.0 else ("%.1f km" % (metres / 1000.0)).replace(".0", "")
			draw_string(_font, Vector2(x - 40.0, size.y - MARGIN.y + 1.0), words, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 12, DIM)
		n += 1


func _across(x: float, from_x: float) -> float:
	return MARGIN.x + (x - from_x) / _span * (size.x - 2.0 * MARGIN.x)


func _up(height: float, floor_y: float) -> float:
	return floor_y - (height - _low) / (_high - _low) * (floor_y - MARGIN.y)


# Hold readings of the ground from x0 to x1 at least, reading only where it has not been read. True if any were.
func _hold(x0: float, x1: float) -> bool:
	var from := floori(x0 / _step)
	var to := ceili(x1 / _step)
	if from >= _first and to < _first + _heights.size():
		return false
	var heights := PackedFloat32Array()
	var soils := PackedInt32Array()
	heights.resize(to - from + 1)
	soils.resize(to - from + 1)
	for k in heights.size():
		var had := from + k - _first
		if had >= 0 and had < _heights.size():
			heights[k] = _heights[had]
			soils[k] = _soils[had]
			continue
		var x := (from + k) * _step
		var height := _ground.height(x)
		var stack := _ground.stack(x, height)
		heights[k] = height
		soils[k] = 0 if stack.is_empty() else int(stack[1 if stack.size() > 1 and stack[0][1] < SKIN else 0][0])
	_first = from
	_heights = heights
	_soils = soils
	return true


## The ground has been changed (a route changed ahead): it is read again.
func relay() -> void:
	_start_again()


# The strip's size or how far it shows has changed: every reading is at a new place.
func _start_again() -> void:
	_step = _span / maxf((size.x - 2.0 * MARGIN.x) / COLUMN, 8.0)
	_heights.clear()
	_soils.clear()
	_settled = false
	queue_redraw()


func _show_metres(metres: float) -> void:
	_span = clampf(metres, LEAST_M, MOST_M)
	_start_again()
	kept_changed.emit()


# What a FloatingPanel keeps for this strip between drives, and gives back.
func _kept() -> Dictionary:
	return { "metres": _span }


func _take(kept: Dictionary) -> void:
	_span = clampf(kept.get("metres", STARTS_M), LEAST_M, MOST_M)
	_start_again()
