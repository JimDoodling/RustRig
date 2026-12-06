class_name GroundSource
extends RefCounted
## Somewhere to drive, seen from the side. A ground source knows the height of the untouched ground and what
## it is made of at any distance along it; the physics is filled from it chunk by chunk. A hand-laid track
## and a route across the map are both ground sources.

var start_x := 0.0
var end_x := INF  # where the drive finishes, if it does
var water: Array[Dictionary] = []  # { from, to, level }


## Height of the untouched ground at x.
func height(_x: float) -> float:
	return 0.0


## The soils under x, top first, as [soil number, thickness] pairs. The last one goes down for ever.
func stack(_x: float, _top: float) -> Array:
	return []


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


## How rich the ground at x is in each mineral, 0 to 1, in the order of Lode.MINERALS.
func richness(_x: float) -> PackedFloat32Array:
	var none := PackedFloat32Array()
	none.resize(Lode.MINERALS.size())
	return none


## The land to the left of the drive, for the backdrop; null where there is none to show.
func beside() -> LandBeside:
	return null


## One physics chunk of untouched ground, in the arrays RigSim.set_ground_chunk() takes.
func chunk_columns(chunk: int) -> Dictionary:
	var columns := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	var column_width := RigSim.column_width()
	var tops := PackedFloat64Array()
	var materials := PackedByteArray()
	var thicknesses := PackedFloat32Array()
	tops.resize(columns)
	materials.resize(columns * layers)
	materials.fill(255)
	thicknesses.resize(columns * layers)
	for k in columns:
		var x := (float(chunk) * columns + k) * column_width
		var top := height(x)
		tops[k] = top
		var soils := stack(x, top)
		for slot in mini(soils.size(), layers):
			materials[k * layers + slot] = soils[slot][0]
			thicknesses[k * layers + slot] = soils[slot][1] if slot < soils.size() - 1 else 0.0
	return { "tops": tops, "materials": materials, "thicknesses": thicknesses }
