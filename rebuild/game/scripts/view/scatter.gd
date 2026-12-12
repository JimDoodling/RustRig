class_name Scatter
extends RefCounted
## The plants, rocks and mounds standing on the land behind the drive. It keeps a ScatterBand for every
## band of the land that anything can be seen on, and as the drive goes by has the cells coming into view
## worked out (on other threads, so the drive never waits for them) and lets go of those left behind.

const SHADER := preload("res://shaders/scatter.gdshader")
const EVERYDAY_VIEW := 10.0   # metres of the drive the screen shows top to bottom at an everyday zoom
const SPARE := 0.3            # cells are made this share of the view beyond each side of the screen,
const SPARE_M := 30.0         # and this many metres more, so the widest tree is whole before it shows
const TIDIED := -1            # in place of a task's number once the task has been waited for
const LEAD_S := 4.0           # cells ahead of the drive are asked for this many seconds of travel early, so that
const LEAD_MOST := 600.0      # (up to so many metres) each is made and standing before it reaches the screen's edge
const PACE_EASES := 0.1       # how quickly the pace the screen moves at is taken up (a share a frame)

var field: ScatterField
var town: TownPlan                    # the towns beside the route and where their buildings stand
var _bands: Array[ScatterBand] = []   # by band number; null where nothing can be seen
var _town_bands: Array[ScatterBand] = []   # the buildings standing on each band, by band number; null where none do
var _town_look: ShaderMaterial        # how they are drawn: as the plants are, from the town's own pictures
var _land: LandBeside
var _flora: Flora
var _asked := {}                      # Vector2i(band, cell) -> the task working it out
var _finished: Array = []             # [band, cell, rows] from the other threads
var _lock := Mutex.new()
var _from := PackedInt32Array()       # by band number: the cells wanted now run from this
var _to := PackedInt32Array()         # to this
var _x := 0.0                         # where along the route the last look was from
var _pace := 0.0                      # metres along the route the screen moves a frame, smoothed (+ going forward)
var _begun := false


## Make ready for the land beside a route. `strips` are the backdrop's distances, nearest first.
## False if the plants could not be read: then nothing is drawn.
## `readings` and `shapes` are the backdrop's own pictures of how the land lies, so the plants stand on it.
func setup(land: LandBeside, strips: PackedFloat64Array, screen: Vector2, eye_per_view: float, light: LandLight, readings: Texture2D, shapes: Texture2D) -> bool:
	var flora := Flora.shared(land.map())
	if flora == null:
		return false
	field = ScatterField.new(land, flora, strips, screen.y * eye_per_view, EVERYDAY_VIEW * eye_per_view)
	_land = land
	_flora = flora
	var square := _unit_square()
	_bands.resize(strips.size())
	_town_bands.resize(strips.size())
	_from.resize(strips.size())
	_to.resize(strips.size())
	for number in range(1, strips.size()):
		if not field.band_shows(number):
			continue
		var look := ShaderMaterial.new()
		look.shader = SHADER
		look.set_shader_parameter("sheet_t", flora.art.sheets[0])
		look.set_shader_parameter("sheet_w", flora.art.sheets[1])
		look.set_shader_parameter("sheet_m", flora.art.sheets[2])
		look.set_shader_parameter("sheet_s", flora.art.sheets[3])
		look.set_shader_parameter("pictures", flora.art.numbers)
		look.set_shader_parameter("land", readings)
		look.set_shader_parameter("shapes", shapes)
		look.set_shader_parameter("haze", Vector3(light.haze.r, light.haze.g, light.haze.b))
		look.set_shader_parameter("haze_per_m", 1.0 / land.out_at(light.haze_km))
		look.set_shader_parameter("wind", field.wind)
		look.set_shader_parameter("sink_most", field.sink_most)
		_bands[number] = ScatterBand.new(field.widths[number], look, square, field.outs[number - 1] if number > 0 else 0.0, field.outs[number])
	_lay_out_towns(readings, shapes, light, square)
	return true


## The band of buildings that lies between strip `number` and the strip nearer than it, or null.
func town_band(number: int) -> ScatterBand:
	return _town_bands[number] if number < _town_bands.size() else null


# Find the towns beside the route and stand their buildings on the bands. A town's buildings on one band
# are one batch, placed from a whole metre near the town's middle, so the numbers in it stay small. Every
# band gets its batch holder at the start, so that the backdrop has them all among its strips even when a
# change to the route later brings a town into view.
func _lay_out_towns(readings: Texture2D, shapes: Texture2D, light: LandLight, square: Mesh) -> void:
	town = TownPlan.lay_out(_land, _flora)
	field.town = null if town.is_empty() else town
	if town.art == null:
		return
	if _town_look == null:
		_town_look = ShaderMaterial.new()
		_town_look.shader = SHADER
		for sheet_name in ["sheet_t", "sheet_w", "sheet_m", "sheet_s"]:
			_town_look.set_shader_parameter(sheet_name, town.art.sheet)
		_town_look.set_shader_parameter("pictures", town.art.numbers)
		if town.art.glow != null:
			_town_look.set_shader_parameter("glow_sheet", town.art.glow)
			_town_look.set_shader_parameter("glows", 1.0)
		_town_look.set_shader_parameter("land", readings)
		_town_look.set_shader_parameter("shapes", shapes)
		_town_look.set_shader_parameter("haze", Vector3(light.haze.r, light.haze.g, light.haze.b))
		_town_look.set_shader_parameter("haze_per_m", 1.0 / _land.out_at(light.haze_km))
		_town_look.set_shader_parameter("wind", 0.0)
		_town_look.set_shader_parameter("sink_most", 0.0)
		for number in range(1, _town_bands.size()):
			# each band its own copy of the look: the backdrop tells each band where its strips stand
			_town_bands[number] = ScatterBand.new(1.0, _town_look.duplicate(), square)
	var rows := {}   # Vector2i(band, the metre its batch is placed from) -> its rows
	for building in town.buildings:
		var number := _band_of(float(building["out"]))
		if number < 1:
			continue
		var from := Vector2i(number, roundi(float(town.town_near(building["x"], 1e9)["x"])))
		if not rows.has(from):
			rows[from] = PackedFloat32Array()
		rows[from].append_array(PackedFloat32Array([1.0, 0.0, 0.0, float(building["x"]) - from.y, building["picture"], 0.0, 0.0,
				building["out"], 1.0, 1.0, 1.0, 0.0]))
	for key: Vector2i in rows:
		_town_bands[key.x].take(key.y, rows[key])
	for town_band in _town_bands:
		if town_band != null:
			town_band.place(_x)


# The band a thing `out` from the route stands on: between strip n - 1 and strip n.
func _band_of(out: float) -> int:
	for number in range(1, field.outs.size()):
		if out < field.outs[number]:
			return number
	return -1


## The band that lies between strip `number` and the strip nearer than it, or null.
func band(number: int) -> ScatterBand:
	return _bands[number] if number < _bands.size() else null


## How far the driven ground's shapes can wander: as the backdrop's strips are told.
func let_shapes_wander(per_metre: float) -> void:
	for strip_band in _bands + _town_bands:
		if strip_band != null:
			(strip_band.material as ShaderMaterial).set_shader_parameter("wander", per_metre)


## Call every frame: the middle of the screen is at x along the route, the screen shows `half` metres of
## the drive either side of it, and the eye stands `eye` metres back.
func look_from(x: float, half: float, eye: float) -> void:
	# (a jump, as when the rig is set down somewhere else, is no pace)
	if _begun and absf(x - _x) < 50.0:
		_pace = lerpf(_pace, x - _x, PACE_EASES)
	var ahead := clampf(_pace * 60.0 * LEAD_S, -LEAD_MOST, LEAD_MOST)   # (frames are about a 60th of a second)
	_x = x
	for town_band in _town_bands:
		if town_band != null:
			town_band.place(x)
	if Prof.without == "new plants" and _begun:
		for strip_band in _bands:
			if strip_band != null:
				strip_band.place(x)
		return
	for number in _bands.size():
		var strip_band := _bands[number]
		if strip_band == null:
			continue
		var reach := half * (eye + field.outs[number]) / eye * (1.0 + SPARE) + SPARE_M
		var from := floori((x - reach + minf(ahead, 0.0)) / strip_band.wide)
		var to := floori((x + reach + maxf(ahead, 0.0)) / strip_band.wide)
		_from[number] = from - 1   # a cell just out of reach is kept a while: the drive may turn back
		_to[number] = to + 1
		strip_band.keep(from - 1, to + 1)
		for index in range(from, to + 1):
			var key := Vector2i(number, index)
			if not strip_band.has(index) and not _asked.has(key):
				# the first look waits for its cells, so they get every thread; later ones must not slow the drive
				_asked[key] = WorkerThreadPool.add_task(_work_out.bind(number, index), not _begun, "Plants beside the route")
	if not _begun:
		_begun = true
		finish()   # the first look has everything standing
		return
	_take_finished()


## Wait for every cell asked for and take it. Call before letting go of this, too.
func finish() -> void:
	for key: Vector2i in _asked:
		WorkerThreadPool.wait_for_task_completion(_asked[key])
		_asked[key] = TIDIED
	_take_finished()


## The land from x on along the route is other land than it was (the route was changed there): what stands
## on it is let go, and worked out again as it is looked at. finish() must have been called before the
## land changed, so that no other thread was reading it meanwhile.
func forget_from(x: float) -> void:
	finish()
	field.forget()
	# the towns are found again along the changed route
	if _town_look != null:
		for town_band in _town_bands:
			if town_band != null:
				town_band.drop_from(-(1 << 40))
		_lay_out_towns(null, null, null, null)
	for number in _bands.size():
		var strip_band := _bands[number]
		if strip_band != null:
			# (the land a band stands on goes by the way the route heads, which a change bends from some way before it)
			strip_band.drop_from(floori((x - field.bends_before(number) - SPARE_M) / strip_band.wide))


## How many things are standing, in all the cells held.
func standing() -> int:
	var count := 0
	for strip_band in _bands:
		if strip_band != null:
			count += strip_band.standing()
	return count


## How many are standing on each band, by band number.
func standing_by_band() -> PackedInt32Array:
	var counts := PackedInt32Array()
	for strip_band in _bands:
		counts.append(0 if strip_band == null else strip_band.standing())
	return counts


# On another thread.
func _work_out(number: int, index: int) -> void:
	var rows := field.cell(number, index)
	_lock.lock()
	_finished.append([number, index, rows])
	_lock.unlock()


func _take_finished() -> void:
	_lock.lock()
	var finished := _finished
	_finished = []
	_lock.unlock()
	for cell: Array in finished:
		var key := Vector2i(cell[0], cell[1])
		if _asked[key] != TIDIED:
			WorkerThreadPool.wait_for_task_completion(_asked[key])   # it is done: this only tidies it away
		_asked.erase(key)
		var strip_band := _bands[cell[0]]
		if not strip_band.has(cell[1]) and cell[1] >= _from[cell[0]] and cell[1] <= _to[cell[0]]:
			strip_band.take(cell[1], cell[2])
	for strip_band in _bands:
		if strip_band != null:
			strip_band.place(_x)


static func _unit_square() -> Mesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 2, 1, 3])
	var square := ArrayMesh.new()
	square.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return square
