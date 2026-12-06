class_name FrontGround
extends RefCounted
## The ground a person on foot stands on: the layer of earth in front of the drive. Left alone, its top
## lies where the driven ground's top does, ruts and all, so feet stand on what the eye sees. Nothing done
## to this layer ever changes the ground the rig drives on.

var _sim: RigSim
var _source: GroundSource


func _init(sim: RigSim, source: GroundSource) -> void:
	_sim = sim
	_source = source


## Height of the top of the ground at x.
func top(x: float) -> float:
	var driven := _sim.ground_height(x)
	return _source.height(x) if is_nan(driven) else driven


## Is there earth at this point?
func solid(x: float, y: float) -> bool:
	return y < top(x)


## The highest place to stand at x that is no lower than `low` and no higher than `high`. NAN if there is
## none: the ground is higher than that (a wall) or lower (a drop).
func floor_between(x: float, low: float, high: float) -> float:
	var height := top(x)
	return height if height >= low and height <= high else NAN


## Metres of water standing over the point (0 where it is dry).
func water_over(x: float, y: float) -> float:
	for pool in _source.water:
		if x >= pool["from"] and x <= pool["to"]:
			return maxf(pool["level"] - y, 0.0)
	return 0.0
