class_name FrontGround
extends RefCounted
## The ground a person on foot stands on: the layer of earth in front of the drive. Left alone, its top
## lies where the driven ground's top does, ruts and all, so feet stand on what the eye sees. Where it has
## been dug it is what the diggings say it is. Nothing done to this layer ever changes the ground the rig
## drives on.

const GRAB := 0.35  # metres to either side that a hand reaches a ladder

var diggings: Diggings
var shoring: Shoring
var _sim: RigSim
var _source: GroundSource


func _init(sim: RigSim, source: GroundSource, soils: SoilTable) -> void:
	_sim = sim
	_source = source
	diggings = Diggings.new(surface, source.stack, soils, Lode.new(source, soils))
	shoring = Shoring.new(diggings, soils)


## Height of the top of the untouched ground at x.
func surface(x: float) -> float:
	var driven := _sim.ground_height(x)
	return _source.height(x) if is_nan(driven) else driven


## Height of the highest place to stand at x.
func top(x: float) -> float:
	var ground := surface(x)
	var column := floori(x / Diggings.CELL)
	if not diggings.touched(column):
		return ground
	var rows := diggings.rows(column)
	var found := floor_between(x, (rows.x - 1) * Diggings.CELL, maxf(ground, (rows.y + 1) * Diggings.CELL))
	return ground if is_nan(found) else found


## Is there earth at this point?
func solid(x: float, y: float) -> bool:
	var cell := Diggings.cell_at(x, y)
	var kept := diggings.kept(cell)
	if kept == 0:
		return y < _untouched_to(cell, surface(x))
	return kept == Diggings.LOOSE


## The highest place to stand at x that is no lower than `low` and no higher than `high`. NAN if there is
## none: the ground is higher than that (a wall) or lower (a drop).
func floor_between(x: float, low: float, high: float) -> float:
	var ground := surface(x)
	var column := floori(x / Diggings.CELL)
	if not diggings.touched(column):
		return ground if ground >= low and ground <= high else NAN
	var row := floori(high / Diggings.CELL)
	var last := floori(low / Diggings.CELL) - 1
	while row >= last:
		var cell := Vector2i(column, row)
		var lid := (row + 1) * Diggings.CELL
		var kept := diggings.kept(cell)
		var found := NAN   # a dug-out cell has nothing to stand on
		if kept == Diggings.LOOSE:
			found = lid
		elif kept == 0:
			found = _untouched_to(cell, ground)
		if found >= lid and _filled_from_below(Vector2i(column, row + 1), ground):
			found = NAN   # no room to stand: there is earth straight above
		if found >= low and found <= high:
			return found
		row -= 1
	return NAN


## Metres of water standing over the point (0 where it is dry).
func water_over(x: float, y: float) -> float:
	for pool in _source.water:
		if x >= pool["from"] and x <= pool["to"]:
			return maxf(pool["level"] - y, 0.0)
	return 0.0


## The x at which to hold a ladder that stands within reach of x at height y. NAN if there is none.
func ladder_near(x: float, y: float) -> float:
	var cell := Diggings.cell_at(x, y)
	for across: int in [0, -1, 1]:
		var at := cell + Vector2i(across, 0)
		var rung := Diggings.middle(at.x)
		if shoring.ladder_in(at) and absf(rung - x) <= GRAB:
			return rung
	return NAN


# How high untouched ground stands in a cell that has not been changed. NAN if there is none in it. The
# thin top of the ground that pokes into the cell above belongs to the cell under it, and goes when that is dug.
func _untouched_to(cell: Vector2i, ground: float) -> float:
	var bottom := cell.y * Diggings.CELL
	if ground <= bottom:
		return NAN
	if ground <= bottom + 0.5 * Diggings.CELL and diggings.kept(cell + Vector2i(0, -1)) != 0:
		return NAN
	return minf(ground, bottom + Diggings.CELL)


# Is there earth at the very bottom of this cell?
func _filled_from_below(cell: Vector2i, ground: float) -> bool:
	var kept := diggings.kept(cell)
	if kept == 0:
		return not is_nan(_untouched_to(cell, ground))
	return kept == Diggings.LOOSE
