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
var _width: float
var _making := {}   # the chunk being worked out a piece at a time: see GroundSource.begin_chunk
var _wet := {}      # the pools the physics has been given, by where each begins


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
	chunk_loaded.emit(chunk)


## Lay every loaded chunk again from the source, as it is now. Ruts and holes are gone with the old ground.
func relay() -> void:
	_making = {}
	_source.retuned()
	_flood()
	for chunk: int in _loaded:
		var columns := _source.chunk_columns(chunk)
		_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])
		_wet_chunk(chunk)


# The water the source has found on a chunk's ground since the drive began (a route's creeks).
func _wet_chunk(chunk: int) -> void:
	for pool in _source.pools_between(chunk * _width, (chunk + 1) * _width):
		if not _wet.has(pool["from"]):
			_wet[pool["from"]] = true
			_sim.add_water(pool["from"], pool["to"], pool["level"])


# The physics is given the water known from the start; what is found later goes in with the ground it lies on.
func _flood() -> void:
	_sim.clear_water()
	_wet.clear()
	for pool in _source.water:
		_wet[pool["from"]] = true
		_sim.add_water(pool["from"], pool["to"], pool["level"])


## Everything within reach, at once. For the first frame and for tests.
func load_all_around(focus_x: float) -> void:
	update(focus_x, NAN, true)
