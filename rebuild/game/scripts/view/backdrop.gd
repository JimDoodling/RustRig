class_name Backdrop
extends Node2D
## The land beside the route, seen behind the drive: strips of the map's real land at a row of distances,
## drawn far to near as one eye would see them. The eye stands back from the drive far enough to take the
## screen in at the view angle, level with the middle of the screen, so the horizon runs across the middle.
## Near the drive the land lies as the driven ground does, hump for hump. How it looks is set in
## data/backdrop.json. The player can have the land start lower than the road's edge: see start_below.
## What grows and lies on the land (Scatter) stands on it band by band, between the strips.

const LOOK := "res://data/backdrop.json"
const FINEST := 16.0        # readings to a map pixel on the nearest strips; the land's shape is no finer
const BANK_EVERY := 2.0     # metres: but a river's bank and the water's edge are cut into it far finer than a map pixel, so by the drive the
const BANK_EVERY_OUT := 0.04  # readings are no further apart than this, and this much more for each metre out (a bank read every 37 m stood water up the bank like a wall)
const ROW := 512            # readings a strip can hold: the width of the shared picture
const GRAIN_REPEAT := 4096.0  # as in the shader
const SHAPES := 8192        # readings of the driven ground's small shapes the picture has room for,
const SHAPE_STEP := 0.1     # metres apart
const SHAPES_SPARE := 32    # readings kept past each end of what is asked for
const WANDER_MOST := 1.25   # as in the shader: the most its two swings can add up to
const MOVED_BEHIND := 14.0  # metres behind the rig and
const MOVED_AHEAD := 10.0   # ahead of it within which its wheels and frame can be moving the ground
const MOVED_MOST := 2.0     # metres: the land follows a hole or a heap no further than this
const MOVED_LEAST := 0.004  # metres: less than this is the ground as it was laid
const MOVED_ROOM_STEP := 0.25  # metres: the strips make room for holes and heaps this much at a time

const RELOOK_AT_ONCE := 14     # when the land changes ahead, this many of the nearest strips read it again at once,
const RELOOK_A_FRAME := 4      # and this many of the rest each frame after: the far land settles over half a second, and no frame waits for all of it

const STARTS_BELOW := "starts_below_m"  # the name of the player's setting in the look and in a tuning file
const STARTS_BELOW_MOST := 30.0          # metres

var haze := Color("dbd1bd")
var starts_below := 0.0   # metres under the road's edge that the land beside it begins
var starts_below_shipped := 0.0
var _land: LandBeside
var _light: LandLight
var _slices: Array[BackdropSlice] = []  # nearest first
var _eye_per_view := 1.2  # metres the eye stands back, for each metre of the drive the screen shows top to bottom
var _numbers := PackedFloat32Array()  # every strip's readings, a row each: what the shared picture is made from
var _picture: ImageTexture
var _stone_numbers := PackedFloat32Array()  # the loose stones at every strip's readings, laid out the same way
var _stone_picture: ImageTexture
var _shapes := PackedFloat32Array()   # the driven ground's small shapes around the eye
var _shapes_first := 0                # the first is at x = _shapes_first * SHAPE_STEP
var _shapes_count := 0                # how many are held
var _shapes_wander := 0.0             # metres a shape can wander along the route for each metre out
var _shapes_picture: ImageTexture
var _moved := PackedFloat32Array()    # at each shape reading, how far the driven ground now lies from where it was laid (m; a hole is under 0)
var _moved_room := 0.0                # metres of room the nearest strips have for that
var _bared := PackedByteArray()       # and the colour of the soil a hole or heap there lays bare (4 bytes; the last is 0 where nothing has moved)
var _bared_picture: ImageTexture
var _ground_changes := Callable()     # the driven ground's changes, column by column: see follow_ground
var _ground_soils := Callable()       # and the soil each lays bare
var _soil_colours := PackedColorArray()
var _shapes_reach := 0.0              # metres out to the last strip that has any of the shapes
var _looked := Vector3.ZERO           # where look_from last looked from (x, y, metres of view); no view = not yet
var _sunk_within := 60.0              # metres out by which land that starts lower is back at its true height
var _rows_stale := false              # every strip's row of the shared picture must be written again
var _scatter: Scatter                 # the plants, rocks and mounds standing on the land; null if there are none
var _relook_from := INF               # the land from here on along the route is other land than the strips hold (land_changed),
var _relook_next := 1 << 30                 # and this strip and those further off have still to read it again


## Lay out the strips for the land beside a route. Without this the backdrop draws nothing.
func setup(land: LandBeside) -> void:
	var look: Variant = JsonFile.read(LOOK)
	if look == null:
		return
	if int(look.get("format", 0)) != 1:
		push_error("%s: this build reads backdrop format 1" % LOOK)
		return
	_land = land
	_light = LandLight.new(look, land.map().north + land.map().south > 0.0)
	haze = _light.haze
	var half_angle := deg_to_rad(look["view_angle_deg"]) * 0.5
	_eye_per_view = 0.5 / tan(half_angle)
	var screen := get_viewport_rect().size
	var across := screen.x / screen.y / _eye_per_view  # metres across the screen for each metre away, far off
	var nearest: float = look["nearest_m"]
	var farthest := land.out_at(look["farthest_km"])
	# The first strip is the land at the drive itself: every other strip is seen against the one nearer, so
	# the land right behind the road is worked out from the road's own height at the place the eye's line
	# crosses it, however steep the road is.
	var outs := PackedFloat64Array([0.0])
	var count: int = look["distances"]
	for n in count:
		outs.append(nearest * pow(farthest / nearest, float(n) / (count - 1)))
	_numbers.resize(ROW * outs.size() * 4)
	_picture = ImageTexture.create_from_image(_image(outs.size()))
	_stone_numbers.resize(ROW * outs.size() * 4 * 3)   # the stones' rows, then the floors', then the floors' colours
	_stone_picture = ImageTexture.create_from_image(_stone_image(outs.size()))
	var flora := Flora.shared(land.map())   # null: nothing is known to grow or lie anywhere
	_shapes.resize(SHAPES)
	_moved.resize(SHAPES)
	_bared.resize(SHAPES * 4)
	_bared_picture = ImageTexture.create_from_image(_bared_image())
	_shapes_wander = look["shapes_wander"]
	_sunk_within = look["starts_below_within_m"]
	starts_below_shipped = look[STARTS_BELOW]
	_shapes_picture = ImageTexture.create_from_image(_shapes_image())
	for out in outs:
		var spacing := maxf(out * across / float(look["skyline_points"]), minf(land.grain / FINEST, maxf(BANK_EVERY, out * BANK_EVERY_OUT)))
		var screenful := (ChaseCamera.MAX_VIEW + ChaseCamera.PULL_BACK_MOST) + out / _eye_per_view  # metres, top to bottom
		var shapes := 1.0 - smoothstep(0.0, look["shapes_reach_m"], out)
		if shapes > 0.0:
			_shapes_reach = out
		var slice := BackdropSlice.new(land, _light, out, spacing, screenful, ROW, _picture, _shapes_picture, shapes, flora, _stone_picture)
		slice.let_shapes_wander(_shapes_wander)
		(slice.material as ShaderMaterial).set_shader_parameter("bared", _bared_picture)
		_slices.append(slice)
	var scatter := Scatter.new()
	if scatter.setup(land, outs, screen, _eye_per_view, _light, _picture, _shapes_picture):
		_scatter = scatter
		_scatter.let_shapes_wander(_shapes_wander)
	for n in range(_slices.size() - 1, -1, -1):  # far ones first, so near ones are drawn over them
		add_child(_slices[n])
		# what stands on the ground between this strip and the next one nearer goes over this strip, under that one
		# (a town's buildings under the plants of the same band: what grows in front of a house hides its foot)
		if _scatter != null and _scatter.town_band(n) != null:
			add_child(_scatter.town_band(n))
		if _scatter != null and _scatter.band(n) != null:
			add_child(_scatter.band(n))
	start_below(starts_below_shipped)
	relay()


## Have the land begin this many metres under the road's edge. It comes back up to its true height going
## out from the road, so hills still stand where they stand; only the land close behind the road is lower,
## out of sight behind it.
func start_below(metres: float) -> void:
	starts_below = clampf(metres, 0.0, STARTS_BELOW_MOST)
	for slice in _slices:
		slice.sink(starts_below * (1.0 - smoothstep(0.0, _sunk_within, slice.out)))
	_rows_stale = true
	if _looked.z > 0.0:
		look_from(_looked.x, _looked.y, _looked.z)


## How many plants, rocks and mounds are standing on the land in view.
func standing() -> int:
	return 0 if _scatter == null else _scatter.standing()


func _exit_tree() -> void:
	if _scatter != null:
		_scatter.finish()   # nothing is left working on another thread


## Take the player's setting from a tuning file, if there is one.
func load_tuning(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JsonFile.read(path)
	if data is Dictionary and data.has(STARTS_BELOW):
		start_below(data[STARTS_BELOW])


func save_tuning(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({
		"about": "How the land behind the drive is drawn, set in the tuning panel. Laid over data/backdrop.json.",
		STARTS_BELOW: starts_below }, "\t"))
	return true


## The driven ground's shapes have been retuned: read them again.
func relay() -> void:
	if _land == null:
		return
	_shapes_count = 0
	_make_room()
	if _looked.z > 0.0:
		look_from(_looked.x, _looked.y, _looked.z)


## The route is about to be changed: nothing on another thread may be reading it meanwhile.
func hold_for_change() -> void:
	if _scatter != null:
		_scatter.finish()


## The land beside the drive is other land from x on (the route was changed there): it is read again, and
## what stands on it worked out again. hold_for_change() was called before the route changed.
func land_changed(from_x: float) -> void:
	if _land == null:
		return
	_relook_from = minf(from_x, _relook_from) if _relook_next < _slices.size() else from_x
	_relook_next = 0
	_relook(RELOOK_AT_ONCE)
	if _scatter != null:
		_scatter.forget_from(from_x)
	relay()


# The next few strips that hold land that has changed let it go, to read it again as they are next looked at.
func _relook(strips: int) -> void:
	var to := mini(_relook_next + strips, _slices.size())
	for n in range(_relook_next, to):
		_slices[n].forget_from(_relook_from)
	_relook_next = to


## The land at the drive's edge follows the driven ground as wheels dig it and heap it: `changes` is asked
## how far each of `count` columns from `first` on now lies from where it was laid (GroundStream.changes),
## `soils` which soil each of them lays bare (GroundStream.soils_bared), drawn in `colours` by soil number.
func follow_ground(changes: Callable, soils: Callable, colours: PackedColorArray) -> void:
	_ground_changes = changes
	_ground_soils = soils
	_soil_colours = colours
	_shapes_count = 0


## Call every frame with where the rig is: the ground about it may have been dug or heaped since the last.
func ground_moved_near(x: float) -> void:
	if _shapes_count == 0 or not _ground_changes.is_valid():
		return
	var from := maxi(floori((x - MOVED_BEHIND) / SHAPE_STEP), _shapes_first)
	var to := mini(ceili((x + MOVED_AHEAD) / SHAPE_STEP), _shapes_first + _shapes_count - 1)
	if to < from:
		return
	var found := _moved_between(from, to)
	var now: PackedFloat32Array = found[0]
	var bared: PackedByteArray = found[1]
	var changed := false
	var at := from - _shapes_first
	for k in now.size():
		if absf(now[k] - _moved[at + k]) > 0.002:
			_moved[at + k] = now[k]
			for part in 4:
				_bared[(at + k) * 4 + part] = bared[k * 4 + part]
			changed = true
	if not changed:
		return
	var most := 0.0
	for k in _shapes_count:
		most = maxf(most, absf(_moved[k]))
	var room := ceilf(most / MOVED_ROOM_STEP) * MOVED_ROOM_STEP
	if room != _moved_room:
		_moved_room = room
		_make_room()
	if Prof.without != "land pictures":
		_shapes_picture.update(_shapes_image())
		_bared_picture.update(_bared_image())


# Every strip stands tall enough for the shapes it has a share of, and is drawn far enough down for the
# strip nearer. The strip at the drive also follows the ground the rig has dug and heaped.
func _make_room() -> void:
	var tallest := _land.tallest_shape()
	var nearer_room := 0.0
	for n in _slices.size():   # nearest first
		_slices[n].leave_below(nearer_room)
		nearer_room = _slices[n].make_room(tallest + (_moved_room if n == 0 else 0.0))


# How far the driven ground lies from where it was laid at each shape reading from `from` to `to`: the
# lowest of the columns about the reading, so the land's edge never stands proud of the rim of a hole.
# With it the colour of the soil laid bare there, 4 bytes a reading.
func _moved_between(from: int, to: int) -> Array:
	var out := PackedFloat32Array()
	out.resize(to - from + 1)
	var bared := PackedByteArray()
	bared.resize(out.size() * 4)
	if not _ground_changes.is_valid():
		return [out, bared]
	var per := maxi(roundi(SHAPE_STEP / RigSim.column_width()), 1)
	var first := from * per - per
	var columns: PackedFloat32Array = _ground_changes.call(first, (to - from) * per + 2 * per + 1)
	var of := PackedInt32Array()   # the column each reading that has moved goes by
	of.resize(out.size())
	var any := false
	for k in out.size():
		var lowest := k * per
		for c in range(k * per + 1, k * per + 2 * per + 1):
			if columns[c] < columns[lowest]:
				lowest = c
		if absf(columns[lowest]) < MOVED_LEAST:
			of[k] = -1
			continue
		out[k] = clampf(columns[lowest], -MOVED_MOST, MOVED_MOST)
		of[k] = lowest
		any = true
	if any and _ground_soils.is_valid():
		var soils: PackedByteArray = _ground_soils.call(first, columns)
		for k in out.size():
			if of[k] >= 0 and soils[of[k]] < _soil_colours.size():
				var colour := _soil_colours[soils[of[k]]]
				bared[k * 4] = colour.r8
				bared[k * 4 + 1] = colour.g8
				bared[k * 4 + 2] = colour.b8
				bared[k * 4 + 3] = 255
	return [out, bared]


## How far back the eye stands, in screen heights: what a slope of one in the sky is on the screen.
func eye_per_view() -> float:
	return _eye_per_view


## Call every frame with where the middle of the screen is on the drive (metres) and how many metres of the
## drive the screen shows from top to bottom.
func look_from(x: float, y: float, view_m: float) -> void:
	if _slices.is_empty():
		return
	_looked = Vector3(x, y, view_m)
	if _relook_next < _slices.size():
		_relook(RELOOK_A_FRAME)
	var screen := get_viewport_rect().size
	var eye := view_m * _eye_per_view
	var half := 0.5 * view_m * screen.x / screen.y
	Prof.start()
	_hold_shapes(x, half * (eye + _shapes_reach) / eye + _shapes_wander * WANDER_MOST * _shapes_reach)
	Prof.mark("land behind: ground shapes")
	if _scatter != null:
		_scatter.look_from(x, half, eye)   # before the strips are told where things stand: a cell that arrives is drawn this frame
	Prof.mark("land behind: plants taken in")
	var shapes_from := _shapes_first * SHAPE_STEP - x
	var heading := _land.place(x, 0.0)
	var sun_along := _light.along(Vector2(heading[2], heading[3]))
	var filled := screen.y  # from here down the screen, nearer land has already covered everything
	var nearer := Vector4(eye, 1.0, 0.0, -1.0)  # the first strip is at the drive: nothing is nearer
	var nearer_shapes := 1.0
	var changed := false
	for n in _slices.size():
		var slice := _slices[n]
		# the ground between this strip and the one behind it is read from both at the same place along the
		# route, so a strip holds as far along as the one behind it is seen
		var reach := half * (eye + _slices[mini(n + 1, _slices.size() - 1)].out) / eye
		Prof.start()
		if slice.hold(x - reach, x + reach) or _rows_stale:
			slice.write_row(_numbers, n * ROW * 4)
			slice.write_stones(_stone_numbers, n * ROW * 4, (_slices.size() + n) * ROW * 4, (2 * _slices.size() + n) * ROW * 4)
			changed = true
		Prof.mark("land behind: strips read")
		var pixels := screen.y / view_m * eye / (eye + slice.out)  # per metre at this distance
		slice.scale = Vector2(pixels, pixels)
		slice.position = Vector2(screen.x * 0.5 + (slice.start_x() - x) * pixels, screen.y * 0.5 + y * pixels)
		var strip := Vector4(eye + slice.out, slice.spacing, x - slice.start_x(), n)
		var eye_at := Vector4(y, eye, fposmod(x, GRAIN_REPEAT), (filled - slice.position.y) / pixels)
		var lie := Vector4(shapes_from, SHAPE_STEP, slice.shapes, nearer_shapes)
		slice.show_from(strip, nearer, eye_at, lie, sun_along)
		if _scatter != null and _scatter.band(n) != null and _scatter.band(n).holds_any():
			_scatter.band(n).show_from(strip, nearer, eye_at, lie, screen, screen.y / view_m)
		if _scatter != null and _scatter.town_band(n) != null and _scatter.town_band(n).holds_any():
			_scatter.town_band(n).show_from(strip, nearer, eye_at, lie, screen, screen.y / view_m)
		Prof.mark("land behind: strips placed")
		nearer = strip
		nearer_shapes = slice.shapes
		filled = minf(filled, slice.position.y - slice.lowest_shaped() * pixels + 1.0)
	_rows_stale = false
	Prof.start()
	if changed and Prof.without != "land pictures":
		_picture.update(_image(_slices.size()))
		_stone_picture.update(_stone_image(_slices.size()))
	Prof.mark("land behind: pictures sent")


# Hold the driven ground's small shapes for `reach` metres either side of x, reading only what is new.
func _hold_shapes(x: float, reach: float) -> void:
	var from := floori((x - reach) / SHAPE_STEP)
	var to := ceili((x + reach) / SHAPE_STEP)
	if from >= _shapes_first and to < _shapes_first + _shapes_count:
		return
	var spare := clampi((SHAPES - (to - from + 1)) / 2, 0, SHAPES_SPARE)
	from -= spare
	to = mini(to + spare, from + SHAPES - 1)
	var kept_from := maxi(from, _shapes_first)               # the readings already held that are still wanted,
	var kept_to := mini(to + 1, _shapes_first + _shapes_count)  # up to but not counting this one
	if kept_to <= kept_from:
		kept_from = to + 1
		kept_to = to + 1
	var shapes := PackedFloat32Array()
	var moved := PackedFloat32Array()
	var bared := PackedByteArray()
	for reading in range(from, kept_from):
		shapes.append(_land.shape(reading * SHAPE_STEP))
	if kept_from > from:
		var found := _moved_between(from, kept_from - 1)
		moved.append_array(found[0])
		bared.append_array(found[1])
	if kept_to > kept_from:
		shapes.append_array(_shapes.slice(kept_from - _shapes_first, kept_to - _shapes_first))
		moved.append_array(_moved.slice(kept_from - _shapes_first, kept_to - _shapes_first))
		bared.append_array(_bared.slice((kept_from - _shapes_first) * 4, (kept_to - _shapes_first) * 4))
	for reading in range(kept_to, to + 1):
		shapes.append(_land.shape(reading * SHAPE_STEP))
	if to >= kept_to:
		var found := _moved_between(kept_to, to)
		moved.append_array(found[0])
		bared.append_array(found[1])
	shapes.resize(SHAPES)
	moved.resize(SHAPES)
	bared.resize(SHAPES * 4)
	_shapes = shapes
	_moved = moved
	_bared = bared
	_shapes_first = from
	_shapes_count = to - from + 1
	if Prof.without != "land pictures":
		_bared_picture.update(_bared_image())
		_shapes_picture.update(_shapes_image())


func _image(rows: int) -> Image:
	return Image.create_from_data(ROW, rows, false, Image.FORMAT_RGBAF, _numbers.to_byte_array())


func _stone_image(rows: int) -> Image:
	return Image.create_from_data(ROW, rows * 3, false, Image.FORMAT_RGBAF, _stone_numbers.to_byte_array())


# Two rows: the driven ground's shapes as it was laid, and under them how far it has been dug or heaped since.
func _shapes_image() -> Image:
	var rows := _shapes.to_byte_array()
	rows.append_array(_moved.to_byte_array())
	return Image.create_from_data(SHAPES, 2, false, Image.FORMAT_RF, rows)


func _bared_image() -> Image:
	return Image.create_from_data(SHAPES, 1, false, Image.FORMAT_RGBA8, _bared)
