class_name GroundSource
extends RefCounted
## Somewhere to drive, seen from the side. A ground source knows the height of the untouched ground and what
## it is made of at any distance along it; the physics is filled from it chunk by chunk. A hand-laid track
## and a route across the map are both ground sources.

var start_x := 0.0
var end_x := INF  # where the drive finishes, if it does
var water: Array[Dictionary] = []  # { from, to, level }: the pools known from the start, in order along the ground
var rivers: Array[RiverCrossing] = []  # the rivers a barge crosses, in order along the drive
## Which stretch of country this is. Each soil's soft and hard patches, and its smooth and rough stretches,
## are laid from it: the same number lays the same ground every time.
var place_seed := 0


## Height of the untouched ground at x.
func height(_x: float) -> float:
	return 0.0


## The soils under x, top first, as [soil number, thickness] pairs. The last one goes down for ever.
func stack(_x: float, _top: float) -> Array:
	return []


## The colour the map has for the land at x, which the top of the driven ground takes (GroundView). Its
## alpha is 0 where there is none to take: on a track, which is on no map, and on water.
func land_colour(_x: float) -> Color:
	return Color(0.0, 0.0, 0.0, 0.0)


## From where to where there is ground at all, in metres along it.
func near_x() -> float:
	return -INF


func far_x() -> float:
	return INF


## The pools of water that reach between two x, in order. A source may find more of them as the drive goes
## than `water` holds (a route's creeks), so whatever draws or wades in water asks here, by place.
func pools_between(from: float, to: float) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for pool in water:
		if pool["to"] >= from and pool["from"] <= to:
			found.append(pool)
	return found


## The pool of water over x: { from, to, level }, or nothing where the ground is dry.
func pool_at(x: float) -> Dictionary:
	for pool in pools_between(x, x):
		return pool
	return {}


## The kind of floor the country has about x (a name in Flora.FLOORS; "" where it is not known): water is
## drawn clear or silty by it.
func floor_about(_x: float) -> String:
	return ""


## The ground's shape has been retuned: whatever was worked out from its heights is forgotten.
func retuned() -> void:
	pass


## The surface an obstacle of the player's (Obstacles) from `from` to `to` would lie wholly on, by its id;
## "" if it cannot lie there (water, the meeting of two surfaces, ground that takes none).
## The continent this ground lies on, by its pack's name; "" for ground on no map.
func pack() -> String:
	return ""


func obstacle_fits(_from: float, _to: float) -> String:
	return ""


## The player's obstacles that reach between two x, in order (Obstacles.Run.between).
func obstacles_between(_from: float, _to: float) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none


## Somewhere a rig can be set down at or near x: x itself, but for open river, where it is the nearer bank.
func set_down_at(x: float) -> float:
	for river in rivers:
		if river.wet(x):
			return river.ashore(x)
	return x


## A few words on where x is, for the driver.
func place_name(_x: float) -> String:
	return ""


## One line on how the drive is going at x.
func progress(x: float) -> String:
	return place_name(x)


## Where x is on the map and the way the drive runs there: [longitude, latitude, east, north]. Empty where
## the ground is nowhere on a map.
func on_map(_x: float) -> PackedFloat64Array:
	return PackedFloat64Array()


## Where x is in the world, in a form that can be saved and found again on another drive: on a map,
## { lon, lat }. Empty for ground that is nowhere that lasts.
func place_of(_x: float) -> Dictionary:
	return {}


## The x at which a saved place lies on this ground. NAN if it is not on it.
func x_of(_place: Dictionary) -> float:
	return NAN


## The land to the left of the drive, for the backdrop; null where there is none to show.
func beside() -> LandBeside:
	return null


## One physics chunk of untouched ground, in the arrays RigSim.set_ground_chunk() takes.
func chunk_columns(chunk: int) -> Dictionary:
	var work := begin_chunk(chunk)
	fill_chunk(work, RigSim.chunk_columns())
	return work


## The same chunk a piece at a time, so that no frame waits for a whole one: begin_chunk(), then fill_chunk()
## with how many more columns to work out, until it says the chunk is whole.
func begin_chunk(chunk: int) -> Dictionary:
	var columns := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	var tops := PackedFloat64Array()
	var materials := PackedByteArray()
	var thicknesses := PackedFloat32Array()
	tops.resize(columns)
	materials.resize(columns * layers)
	materials.fill(255)
	thicknesses.resize(columns * layers)
	return { "chunk": chunk, "made": 0, "tops": tops, "materials": materials, "thicknesses": thicknesses }


func fill_chunk(work: Dictionary, more: int) -> bool:
	var columns := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	var column_width := RigSim.column_width()
	var chunk: int = work["chunk"]
	var from: int = work["made"]
	var to := mini(from + more, columns)
	var tops: PackedFloat64Array = work["tops"]   # packed arrays are handed out as copies: they are put back below
	var materials: PackedByteArray = work["materials"]
	var thicknesses: PackedFloat32Array = work["thicknesses"]
	for k in range(from, to):
		var x := (float(chunk) * columns + k) * column_width
		var top := height(x)
		tops[k] = top
		var soils := stack(x, top)
		for slot in mini(soils.size(), layers):
			materials[k * layers + slot] = soils[slot][0]
			thicknesses[k * layers + slot] = soils[slot][1] if slot < soils.size() - 1 else 0.0
	work["tops"] = tops
	work["materials"] = materials
	work["thicknesses"] = thicknesses
	work["made"] = to
	return to >= columns
