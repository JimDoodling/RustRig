class_name Shoring
extends RefCounted
## The timber that goes in by itself as a person digs: a ladder against every dug face too tall to step up,
## boards and props under every roof of soil, and frames and boards down every narrow shaft through soil.
## All of it is worked out from the shape of the diggings, so it is never saved and never out of date.
## Rock stands by itself and gets ladders only.

const LADDER_FROM := 3    # cells: a face this tall or taller gets a ladder (0.6 m)
const STANDS_OVER := 2    # cells a ladder stands up past the ledge it leads to, to hold while stepping off
const HEADROOM := 9       # cells of room a person needs to stand on a ledge
const PROP_EVERY := 8     # columns between the props of a tunnel (1.6 m)
const PROP_TALLEST := 20  # cells: no prop is longer than this (4 m)
const FRAME_EVERY := 5    # rows between the frames of a shaft (1 m)

var _diggings: Diggings
var _soils: SoilTable
var _ladders: Dictionary[Vector2i, int] = {}   # cell a ladder stands in -> the side its wall is on (-1 or 1)
var _stale: Dictionary[int, bool] = {}         # columns whose ladders must be worked out again


func _init(diggings: Diggings, soils: SoilTable) -> void:
	_diggings = diggings
	_soils = soils
	diggings.changed.connect(_cell_changed)


## Does a ladder stand in this cell?
func ladder_in(cell: Vector2i) -> bool:
	_catch_up()
	return _ladders.has(cell)


## Every ladder between two columns, as runs: [column, lowest row, highest row, side of its wall].
func ladders(from_column: int, to_column: int) -> Array[Array]:
	_catch_up()
	var runs: Array[Array] = []
	for column in range(from_column, to_column + 1):
		if not _diggings.touched(column):
			continue
		var rows := _diggings.rows(column)
		var start := 0
		var side := 0
		for row in range(rows.x, rows.y + 3 + STANDS_OVER):
			var here: int = _ladders.get(Vector2i(column, row), 0)
			if here != side:
				if side != 0:
					runs.append([column, start, row - 1, side])
				start = row
				side = here
	return runs


## The timber between two columns, to draw:
##   boards: [column, row, side] a board on one side of an open cell (side as a step: up (0,1), left (-1,0), right (1,0))
##   props:  [column, lowest row, highest row] a post from floor to roof
##   frames: [row, first column, last column] a frame across a shaft
func timber(from_column: int, to_column: int) -> Dictionary:
	var boards: Array[Array] = []
	var props: Array[Array] = []
	var frames: Array[Array] = []
	for column in range(from_column, to_column + 1):
		if not _diggings.touched(column):
			continue
		var rows := _diggings.rows(column)
		for row in range(rows.x, rows.y + 1):
			var cell := Vector2i(column, row)
			if _diggings.kept(cell) != Diggings.OPEN:
				continue
			if _soft(cell + Vector2i(0, 1)):
				boards.append([column, row, Vector2i(0, 1)])
				if posmod(column, PROP_EVERY) == 0:
					var foot := row
					while row - foot < PROP_TALLEST and _diggings.passable(Vector2i(column, foot - 1)):
						foot -= 1
					if row - foot < PROP_TALLEST:
						props.append([column, foot, row])
			var narrow := _diggings.span(cell) <= Diggings.SHAFT_WIDEST
			if narrow:
				for side: int in [-1, 1]:
					if _soft(cell + Vector2i(side, 0)):
						boards.append([column, row, Vector2i(side, 0)])
			if narrow and posmod(row, FRAME_EVERY) == 0 and not _diggings.passable(cell + Vector2i(-1, 0)):
				var last := column
				while _diggings.passable(Vector2i(last + 1, row)):
					last += 1
				if _frame_fits(row, column, last):
					frames.append([row, column, last])
	return { "boards": boards, "props": props, "frames": frames }


# Is the cell untouched ground that would not stand by itself?
func _soft(cell: Vector2i) -> bool:
	return _diggings.kind(cell) == Diggings.GROUND and not _soils.is_rock(_diggings.soil(cell))


# A frame goes across a shaft where it has a wall of untouched ground to sit against on both sides for
# three rows up, at least one of them soil, and the shaft is open above it.
func _frame_fits(row: int, first: int, last: int) -> bool:
	var soft := false
	for up in 3:
		var left := Vector2i(first - 1, row + up)
		var right := Vector2i(last + 1, row + up)
		if _diggings.kind(left) != Diggings.GROUND or _diggings.kind(right) != Diggings.GROUND:
			return false
		soft = soft or _soft(left) or _soft(right)
	for column in range(first, last + 1):
		if not _diggings.passable(Vector2i(column, row + 1)):
			return false
	return soft


func _cell_changed(cell: Vector2i) -> void:
	for across in range(-1, 2):
		_stale[cell.x + across] = true


func _catch_up() -> void:
	if _stale.is_empty():
		return
	for column: int in _stale:
		_stand_ladders(column)
	_stale.clear()


# Work out the ladders that stand in one column: one against each dug face beside it that runs from a floor
# up to a ledge a person can stand on.
func _stand_ladders(column: int) -> void:
	var low := 0
	var high := -1
	var any := false
	for across in range(-1, 2):
		if _diggings.touched(column + across):
			var rows := _diggings.rows(column + across)
			low = mini(low, rows.x) if any else rows.x
			high = maxi(high, rows.y) if any else rows.y
			any = true
	if not any:
		return
	for row in range(low - 1, high + 2 + STANDS_OVER):
		_ladders.erase(Vector2i(column, row))
	for side: int in [-1, 1]:
		var top := high
		while top >= low:
			var foot := _face_foot(column, top, side)
			if foot > top:
				top -= 1
				continue
			if top - foot + 1 >= LADDER_FROM:
				for row in range(foot, top + 1 + STANDS_OVER):
					_ladders[Vector2i(column, row)] = side
			top = foot - 1


# If `top` is the highest cell of a dug face on this side (a wall with a ledge above it to stand on), the
# row of the cell at the face's foot, standing on a floor. Otherwise a row above `top`.
func _face_foot(column: int, top: int, side: int) -> int:
	var here := Vector2i(column, top)
	var wall := Vector2i(column + side, top)
	if not _diggings.passable(here) or not _diggings.passable(here + Vector2i(0, 1)) or _diggings.kind(wall) != Diggings.GROUND:
		return top + 1
	for up in range(1, HEADROOM + 1):
		if not _diggings.passable(wall + Vector2i(0, up)):
			return top + 1
	var row := top
	while _diggings.passable(Vector2i(column, row - 1)):
		row -= 1
		if _diggings.kind(Vector2i(column + side, row)) != Diggings.GROUND:
			return top + 1   # the wall gives out before the floor: nothing to lean a ladder on
	if _diggings.kept(Vector2i(column, row)) != Diggings.OPEN:
		return top + 1       # a bank nobody dug: the lie of the land
	return row
