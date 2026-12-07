class_name GroundStream
extends RefCounted
## Keeps the physics supplied with ground around a point: chunks ahead and behind are laid in from the
## ground source before they are needed, and far ones are let go.

signal chunk_loaded(chunk: int)
signal chunk_dropped(chunk: int)

const LOAD_REACH := 16   # chunks either side of the focus that are kept ready
const DROP_REACH := 40   # chunks further than this are let go (their ruts go with them)
const KEEP_REACH := 3    # chunks either side of a place that must keep its ground whatever the focus

var _sim: RigSim
var _source: GroundSource
var _loaded: Dictionary[int, bool] = {}
var _width: float


func _init(sim: RigSim, source: GroundSource) -> void:
	_sim = sim
	_source = source
	_width = RigSim.chunk_columns() * RigSim.column_width()
	sim.set_place_seed(source.place_seed & 0x7fffffff)
	for pool in source.water:
		sim.add_water(pool["from"], pool["to"], pool["level"])


func chunk_at(x: float) -> int:
	return floori(x / _width)


func chunk_width() -> float:
	return _width


func loaded_chunks() -> Array[int]:
	return _loaded.keys()


## Call with where the player is looking from. Loads at most `budget` new chunks per call so a frame never
## stalls. The ground around keep_x (the rig, when the player has walked away from it) is never let go.
func update(focus_x: float, budget: int = 1, keep_x: float = NAN) -> void:
	var centre := chunk_at(focus_x)
	var kept := centre if is_nan(keep_x) else chunk_at(keep_x)
	for chunk: int in _loaded.keys():
		if absi(chunk - centre) > DROP_REACH and absi(chunk - kept) > KEEP_REACH:
			_sim.drop_ground_chunk(chunk)
			_loaded.erase(chunk)
			chunk_dropped.emit(chunk)
	for step in LOAD_REACH + 1:  # nearest first
		for chunk: int in ([centre] if step == 0 else [centre + step, centre - step]):
			if _loaded.has(chunk):
				continue
			var columns := _source.chunk_columns(chunk)
			_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])
			_loaded[chunk] = true
			chunk_loaded.emit(chunk)
			budget -= 1
			if budget <= 0:
				return
	if kept != centre:
		for chunk in range(kept - KEEP_REACH, kept + KEEP_REACH + 1):
			if not _loaded.has(chunk):
				var columns := _source.chunk_columns(chunk)
				_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])
				_loaded[chunk] = true
				chunk_loaded.emit(chunk)


## Lay every loaded chunk again from the source, as it is now. Ruts and holes are gone with the old ground.
func relay() -> void:
	for chunk: int in _loaded:
		var columns := _source.chunk_columns(chunk)
		_sim.set_ground_chunk(chunk, columns["tops"], columns["materials"], columns["thicknesses"])


## Everything within reach, at once. For the first frame and for tests.
func load_all_around(focus_x: float) -> void:
	update(focus_x, 1 << 20)
