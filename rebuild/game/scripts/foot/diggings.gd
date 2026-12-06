class_name Diggings
extends RefCounted
## The earth in front of the drive where a person has dug it: a grid of cells. Only cells that have been
## changed are kept; every other cell is untouched ground below the surface and air above it. A dug cell is
## open, or holds loose dirt. Loose dirt falls and lies no steeper than its soil does in a heap; untouched
## ground beside an open pit stands no steeper than its soil stands. Roofs hold: every tunnel is timbered.
## Nothing here changes the ground the rig drives on.

signal changed(cell: Vector2i)

enum { AIR, GROUND, OPEN, LOOSE }  # AIR and GROUND are never kept: they are what an unchanged cell is

const CELL := 0.2          # metres
const KIND := 3            # the bits of a kept cell that say OPEN or LOOSE; the rest is the loose dirt in it
const SOIL := 15           # dirt is a number: its soil in these bits, and above them what it holds (see Lode)
const HOLDS_AT := 4
const SLIDE_REACH := 6     # cells to the side that dirt can roll in one go
const STEP_FORGIVEN := 0.7 # cells: a slope made of whole cells is this much rougher than the angle it stands for
const SHAFT_WIDEST := 10   # cells: a hole no wider than this is timbered, and its walls stand whatever the soil

var _cells: Dictionary[Vector2i, int] = {}
var _rows: Dictionary[int, Vector2i] = {}     # column -> lowest and highest row ever changed in it
var _restless: Dictionary[Vector2i, bool] = {}  # cells that may have to move
var _surface: Callable   # height of the untouched ground's top at x
var _stack: Callable     # the soils under x, as GroundSource.stack gives them
var _lode: Lode
var _lie: PackedFloat32Array = []    # per soil: metres up per metre along that loose dirt lies at
var _stand: PackedFloat32Array = []  # per soil: the same for untouched ground; INF for rock


func _init(surface: Callable, stack: Callable, soils: SoilTable, lode: Lode) -> void:
	_surface = surface
	_stack = stack
	_lode = lode
	for soil in soils.ids.size():
		_lie.append(tan(deg_to_rad(soils.value(soil, "loose_repose_deg"))))
		_stand.append(INF if soils.is_rock(soil) else tan(deg_to_rad(soils.value(soil, "repose_deg"))))


static func cell_at(x: float, y: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(y / CELL))


## The middle of a column or a row of cells, in metres. (Kept as two numbers: a place far along a route is
## too big a number for a Vector2 to hold to the centimetre.)
static func middle(column_or_row: int) -> float:
	return (column_or_row + 0.5) * CELL


## What is in the cell.
func kind(cell: Vector2i) -> int:
	var kept: int = _cells.get(cell, 0)
	if kept != 0:
		return kept & KIND
	return GROUND if _starts_as_ground(cell) else AIR


## What a changed cell holds (OPEN or LOOSE), or 0 if the cell has not been changed.
func kept(cell: Vector2i) -> int:
	return _cells.get(cell, 0) & KIND


## Can dirt fall through the cell, and a person be in it?
func passable(cell: Vector2i) -> bool:
	var kept: int = _cells.get(cell, 0)
	if kept != 0:
		return kept & KIND == OPEN
	return not _starts_as_ground(cell)


## The soil of the dirt in the cell, loose or untouched. -1 for a cell with none.
func soil(cell: Vector2i) -> int:
	var kept: int = _cells.get(cell, 0)
	if kept & KIND == LOOSE:
		return kept >> 2 & SOIL
	if kept != 0 or not _starts_as_ground(cell):
		return -1
	var top: float = _surface.call(middle(cell.x))
	var down := top - middle(cell.y)
	var layers: Array = _stack.call(middle(cell.x), top)
	for layer: Array in layers:
		if layer.size() < 2 or down < layer[1]:
			return layer[0]
		down -= layer[1]
	return layers[-1][0]


## What the cell holds (see Lode): loose dirt holds what it held when it was ground, and a dug-out cell
## shows in the wall behind it what was dug out of it.
func holds(cell: Vector2i) -> int:
	var kept: int = _cells.get(cell, 0)
	if kept & KIND == LOOSE:
		return kept >> (2 + HOLDS_AT)
	return _lode.holds(cell) if kept != 0 or _starts_as_ground(cell) else 0


## Has anything in this column of cells been changed?
func touched(column: int) -> bool:
	return _rows.has(column)


## The lowest and highest row ever changed in the column, as (x: lowest, y: highest).
func rows(column: int) -> Vector2i:
	return _rows[column]


## Every column that has been changed.
func columns() -> Array[int]:
	return _rows.keys()


## Break a cell of untouched ground loose, where it is. False if it is not untouched ground.
func dig(cell: Vector2i) -> bool:
	if _cells.has(cell) or not _starts_as_ground(cell):
		return false
	_keep(cell, LOOSE | (soil(cell) | _lode.holds(cell) << HOLDS_AT) << 2)
	return true


## Lift the loose dirt out of a cell. Gives the dirt, or -1 if there was none.
func take(cell: Vector2i) -> int:
	var kept: int = _cells.get(cell, 0)
	if kept & KIND != LOOSE:
		return -1
	_empty(cell)
	return kept >> 2


## Put loose dirt in an empty cell. False if the cell is not empty.
func put(cell: Vector2i, dirt: int) -> bool:
	if not passable(cell):
		return false
	_keep(cell, LOOSE | dirt << 2)
	return true


## Let whatever is not at rest move, up to `most` cells of it. Gives how many moved; 0 means all is still.
func settle(most: int = 64) -> int:
	var moved := 0
	var cells := _restless.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for cell: Vector2i in cells:
		_restless.erase(cell)
		var kept: int = _cells.get(cell, 0)
		if kept & KIND == LOOSE:
			var to := _rest(cell)
			if to == cell:
				to = _roll(cell, _lie[kept >> 2 & SOIL])
			if to != cell:
				_empty(cell)
				_keep(to, kept)
				moved += 1
		elif kept == 0 and _starts_as_ground(cell) and _ravels(cell):
			moved += 1
		if moved >= most:
			break
	return moved


## Is anything still on the move?
func restless() -> bool:
	return not _restless.is_empty()


## How many cells across the hole is at this cell's level, wall to wall. More than `most` reads as most + 1.
func span(cell: Vector2i, most: int = SHAFT_WIDEST) -> int:
	var wide := 1
	for side: int in [-1, 1]:
		var at := cell + Vector2i(side, 0)
		while wide <= most and passable(at):
			wide += 1
			at.x += side
	return wide


## Is there nothing but air and dug-out cells from here up?
func open_to_sky(cell: Vector2i) -> bool:
	var at := cell
	var top := floori(float(_surface.call(middle(cell.x))) / CELL) + 1
	if _rows.has(cell.x):
		top = maxi(top, _rows[cell.x].y + 1)
	while at.y <= top:
		if not passable(at):
			return false
		at.y += 1
	return true


## Everything that has been changed, to save: rows of [column, row, what].
func to_rows() -> Array:
	var out := []
	for cell: Vector2i in _cells:
		out.append([cell.x, cell.y, _cells[cell]])
	return out


## Take in saved rows, moved by `shift` cells. They are laid as they were left: at rest.
func add_rows(saved: Array, shift: Vector2i) -> void:
	for row: Array in saved:
		_store(Vector2i(int(row[0]), int(row[1])) + shift, int(row[2]))


func _starts_as_ground(cell: Vector2i) -> bool:
	return middle(cell.y) < float(_surface.call(middle(cell.x)))


func _keep(cell: Vector2i, what: int) -> void:
	_store(cell, what)
	_stir(cell)


func _store(cell: Vector2i, what: int) -> void:
	_cells[cell] = what
	var span_now: Vector2i = _rows.get(cell.x, Vector2i(cell.y, cell.y))
	_rows[cell.x] = Vector2i(mini(span_now.x, cell.y), maxi(span_now.y, cell.y))
	changed.emit(cell)


# Whatever was in the cell is gone: it is a dug-out cell now, or plain air if it is above the ground.
func _empty(cell: Vector2i) -> void:
	if _starts_as_ground(cell):
		_keep(cell, OPEN)
	else:
		_cells.erase(cell)
		_stir(cell)
		changed.emit(cell)


# A change here may set its neighbours moving: the dirt above, and dirt or banks to either side.
func _stir(cell: Vector2i) -> void:
	for across in range(-SLIDE_REACH, SLIDE_REACH + 1):
		for up in range(-1, SLIDE_REACH + 2):
			_restless[cell + Vector2i(across, up)] = true


# The most cells one column's top may stand above the top of a column `across` cells away, on a slope of
# `lie` metres up per metre along. Dirt that would come to rest that far down or further does not stay.
func _steepest(across: int, lie: float) -> int:
	return maxi(1, floori(across * lie + STEP_FORGIVEN))


# Where loose dirt in this cell comes to rest if it falls straight down.
func _rest(cell: Vector2i) -> Vector2i:
	var at := cell
	while passable(at + Vector2i(0, -1)):
		at.y -= 1
	return at


# Where dirt lying in this cell rolls to, if the heap it is on is steeper than `lie`; the cell itself if not.
func _roll(cell: Vector2i, lie: float) -> Vector2i:
	var first := 1 if (cell.x + cell.y) & 1 == 0 else -1   # no lean to one side
	for side: int in [first, -first]:
		for across in range(1, SLIDE_REACH + 1):
			var beside := cell + Vector2i(side * across, 0)
			if not passable(beside):
				break
			var rest := _rest(beside)
			if cell.y - rest.y >= _steepest(across, lie):
				return rest
	return cell


# The top of a bank of untouched ground beside an open pit crumbles in if the bank is steeper than its soil
# stands. True if it did.
func _ravels(cell: Vector2i) -> bool:
	if not passable(cell + Vector2i(0, 1)):
		return false
	for side: int in [-1, 1]:
		var beside := cell + Vector2i(side, 0)
		if kept(beside) != OPEN or not open_to_sky(beside) or span(beside) <= SHAFT_WIDEST:
			continue
		var soil_here := soil(cell)
		var stand := _stand[soil_here]
		if is_inf(stand):
			return false
		for across in range(1, SLIDE_REACH + 1):
			var over := cell + Vector2i(side * across, 0)
			if not passable(over):
				break
			var rest := _rest(over)
			if cell.y - rest.y >= _steepest(across, stand):
				var dirt := soil_here | _lode.holds(cell) << HOLDS_AT
				_keep(cell, OPEN)
				_keep(rest, LOOSE | dirt << 2)
				return true
	return false
