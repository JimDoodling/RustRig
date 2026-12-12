class_name GroundStream
extends RefCounted
## Keeps the physics supplied with ground around a point: chunks ahead and behind are laid in from the
## ground source before they are needed, and far ones are let go.

signal chunk_loaded(chunk: int)
signal chunk_dropped(chunk: int)

const LOAD_REACH := 16   # chunks either side of the focus that are kept ready
const DROP_REACH := 40   # chunks further than this are let go (their ruts go with them)
const KEEP_REACH := 3    # chunks either side of a place that must keep its ground whatever the focus
const NEAR := 3          # chunks either side of the focus that are laid at once if they are missing
const PIECE := 16        # columns of a chunk further off that are worked out in one call

var _sim: RigSim
var _source: GroundSource
var _loaded: Dictionary[int, bool] = {}
var _laid: Dictionary[int, Dictionary] = {}   # each laid chunk's columns as they were laid: { tops, materials, thicknesses }
var _width: float
var _making := {}   # the chunk being worked out a piece at a time: see GroundSource.begin_chunk
var _wet: Array[Dictionary] = []   # the pools the physics has been given (each the source's own, which may spread)


func _init(sim: RigSim, source: GroundSource) -> void:
	_sim = sim
	_source = source
	_width = RigSim.chunk_columns() * RigSim.column_width()
	sim.set_place_seed(source.place_seed & 0x7fffffff)
	_flood()


func chunk_at(x: float) -> int:
	return floori(x / _width)


func chunk_width() -> float:
	return _width


func loaded_chunks() -> Array[int]:
	return _loaded.keys()


## Call with where the player is looking from, every physics step. The ground close by is laid at once if
## it is missing; the ground further off, which is not needed yet, is worked out a piece each call and laid
## when it is whole, so that no frame waits for a whole chunk. With `all_now` everything within reach is laid
## before the call returns. The ground around keep_x (the rig, when the player has walked away from it) is
## never let go.
func update(focus_x: float, keep_x: float = NAN, all_now: bool = false) -> void:
	var centre := chunk_at(focus_x)
	var kept := centre if is_nan(keep_x) else chunk_at(keep_x)
	for chunk: int in _loaded.keys():
		if absi(chunk - centre) > DROP_REACH and absi(chunk - kept) > KEEP_REACH:
			_sim.drop_ground_chunk(chunk)
			_loaded.erase(chunk)
			_laid.erase(chunk)
			chunk_dropped.emit(chunk)
	if kept != centre:
		for chunk in range(kept - KEEP_REACH, kept + KEEP_REACH + 1):
			if not _loaded.has(chunk):
				_lay(_source.chunk_columns(chunk))
	for step in LOAD_REACH + 1:  # nearest first
		for chunk: int in ([centre] if step == 0 else [centre + step, centre - step]):
			if _loaded.has(chunk):
				continue
			if _making.get("chunk") != chunk:
				_making = _source.begin_chunk(chunk)
			var whole := _source.fill_chunk(_making, RigSim.chunk_columns() if all_now or step <= NEAR else PIECE)
			if whole:
				_lay(_making)
				_making = {}
			if not all_now and step > NEAR:
				return   # one piece a call


func _lay(columns: Dictionary) -> void:
	var chunk: int = columns["chunk"]
	_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])
	_wet_chunk(chunk)
	_loaded[chunk] = true
	_laid[chunk] = columns
	chunk_loaded.emit(chunk)


## Lay every loaded chunk again from the source, as it is now. Ruts and holes are gone with the old ground.
func relay() -> void:
	_making = {}
	_source.retuned()
	_flood()
	for chunk: int in _loaded:
		var columns := _source.chunk_columns(chunk)
		_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])
		_laid[chunk] = columns
		_wet_chunk(chunk)


## The ground from x on is other ground than it was (a route changed ahead): every loaded chunk that reaches
## past x is laid again from the source, and the ground before it is left as it lies, ruts and all.
func relay_from(x: float) -> void:
	_making = {}
	_flood()
	for chunk: int in _loaded:
		if (chunk + 1) * _width > x:
			var columns := _source.chunk_columns(chunk)
			_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])
			_laid[chunk] = columns
		_wet_chunk(chunk)


## A laid chunk's column heights as they were laid, whatever has been dug or heaped since. Empty if it is not laid.
func laid_tops(chunk: int) -> PackedFloat64Array:
	return _laid[chunk]["tops"] if _laid.has(chunk) else PackedFloat64Array()


## The colour the map has for the land at x (GroundSource.land_colour).
## The rocks and logs lying on the ground between two x, for whatever draws them.
func rubble_between(from: float, to: float) -> Array[Dictionary]:
	return _source.rubble_between(from, to)


func land_colour(x: float) -> Color:
	return _source.land_colour(clampf(x, _source.near_x(), _source.far_x() - 0.01))


## How far each of `count` columns of the ground, from column `first` on, now stands above (+) or below (-)
## where it was laid: what wheels, the frame and slumping soil have done to it. A column is at x = its
## number times RigSim.column_width(). 0 where no ground is laid.
func changes(first: int, count: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(count)
	var now := _sim.ground_tops(first, count)
	var per := RigSim.chunk_columns()
	var done := 0
	while done < count:
		var column := first + done
		var chunk := floori(float(column) / per)
		var run := mini(count - done, (chunk + 1) * per - column)
		if _laid.has(chunk):
			var laid: PackedFloat64Array = _laid[chunk]["tops"]
			var at := column - chunk * per
			for k in run:
				var top := now[done + k]
				if not is_nan(top):
					out[done + k] = top - laid[at + k]
		done += run
	return out


## The soil a hole's side lays bare at each of those columns, `moved` being what changes() gave for them: the
## soil that lay halfway down the hole when the ground was laid (under a heap, the soil it stands on). 255
## where no ground is laid or nothing has moved.
func soils_bared(first: int, moved: PackedFloat32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(moved.size())
	out.fill(255)
	var per := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	for k in moved.size():
		if moved[k] == 0.0:
			continue
		var chunk := floori(float(first + k) / per)
		if not _laid.has(chunk):
			continue
		var materials: PackedByteArray = _laid[chunk]["materials"]
		var thicknesses: PackedFloat32Array = _laid[chunk]["thicknesses"]
		var slot := (first + k - chunk * per) * layers
		var down := maxf(-0.5 * moved[k], 0.0)
		for layer in layers - 1:
			if down < thicknesses[slot] or materials[slot + 1] == 255:
				break
			down -= thicknesses[slot]
			slot += 1
		out[k] = materials[slot]
	return out


# The water the source has found on a chunk's ground since the drive began (a route's creeks).
func _wet_chunk(chunk: int) -> void:
	for pool in _source.pools_between(chunk * _width, (chunk + 1) * _width):
		if not _given(pool) and not _source.frozen(pool):   # (a frozen pool is ice, laid with the ground)
			_wet.append(pool)
			_sim.add_water(pool["from"], pool["to"], pool["level"])


# The physics is given the water known from the start; what is found later goes in with the ground it lies on.
func _flood() -> void:
	_sim.clear_water()
	_wet.clear()
	for pool in _source.water:
		if _source.frozen(pool):
			continue
		_wet.append(pool)
		_sim.add_water(pool["from"], pool["to"], pool["level"])


## Let the water within `reach` of x lie over ground that has been cut below it since it was laid (see
## GroundSource.tend_pools); `now` gives the height of the ground at x as it is now. True if any pool changed:
## the physics has it already, what draws it must look again.
func tend_water(x: float, reach: float, now: Callable) -> bool:
	# water lies on the ground as dug, less what stands loose in it (GroundSource.water_floor)
	var floor_now := func(at: float) -> float:
		var high: float = now.call(at)
		return high if is_nan(high) else high - (_source.height(at) - _source.water_floor(at))
	if not _source.tend_pools(x - reach, x + reach, floor_now):
		return false
	_sim.clear_water()
	for pool in _wet:
		_sim.add_water(pool["from"], pool["to"], pool["level"])
	return true


func _given(pool: Dictionary) -> bool:
	for had in _wet:
		if is_same(had, pool):
			return true
	return false


## Everything within reach, at once. For the first frame and for tests.
func load_all_around(focus_x: float) -> void:
	update(focus_x, NAN, true)
