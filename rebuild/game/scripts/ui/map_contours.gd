class_name MapContours
extends RefCounted
## Contour lines (lines of equal height) for the part of a map in view, worked out from the map's heights
## on another thread and kept as smooth lines in map pixels, so the view can draw them as clean lines at
## any zoom. Every fifth line is an index line, drawn heavier and written with its height. How far apart
## the lines are is chosen from how much the land in view rises and falls: flat country gets lines every
## few metres, ranges every hundred or more.

signal ready   # a new set of lines has been worked out

const CELL_PX := 5.0          # screen pixels across a cell of the grid the lines are found on (no finer than the map's pixels)
const MARGIN := 0.5           # the lines are worked out this share of the view further each way, so a short drag needs none
const STEPS: Array[float] = [2.0, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0]
const LEVELS_IN_VIEW := 22.0  # about this many lines from the lowest to the highest ground in view
const STEEP_SHARE := 0.9      # the slopes this share of the land in view is no steeper than,
const CELLS_APART := 1.5      # have lines at least this many cells apart (about 8 screen pixels)
const MOST_CROSSINGS := 40000  # cells crossed by lines at most: lines further apart than that (a picture card chokes on millions of points)
const INDEX_EVERY := { 25.0: 4, 250.0: 4, 500.0: 2, 1000.0: 2 }   # every so many lines is an index line, at a round height (5 if not said)
const SMOOTHING := 2          # times each line is rounded off (Chaikin's corner cutting)

var lines: Array[PackedVector2Array] = []   # each a line in map pixels
var heights := PackedFloat32Array()         # its height in metres
var index := PackedByteArray()              # 1 for an index line
var interval := 0.0                         # metres between the lines; 0 until some are worked out
var area := Rect2()                         # the map pixels the lines were worked out for
var step := 0                               # map pixels to a cell of their grid
var version := 0                            # counts the sets of lines handed over

var _map: MapData
var _task := -1
var _asked := {}       # what the task at work was asked for
var _found := {}       # what it found, handed over on the main thread
var _lock := Mutex.new()


func _init(map: MapData) -> void:
	_map = map


## The part of the map in view (map pixels) at `zoom` screen pixels to a map pixel. Starts working the
## lines out afresh if those there are do not cover it, or were found on a grid too coarse or too fine.
func want(view: Rect2, zoom: float) -> void:
	_take_found()
	var cell := maxi(1, floori(CELL_PX / zoom))
	var whole := Rect2(0.0, 0.0, _map.width, _map.height)
	view = view.intersection(whole)
	if view.size.x <= 0.0 or view.size.y <= 0.0:
		return
	if step == cell and area.encloses(view):
		return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return   # asked again when it is done
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_take_found()
		if step == cell and area.encloses(view):
			return
	var wanted := view.grow_individual(view.size.x * MARGIN, view.size.y * MARGIN, view.size.x * MARGIN, view.size.y * MARGIN).intersection(whole)
	_asked = { "area": Rect2(Vector2(floorf(wanted.position.x), floorf(wanted.position.y)), Vector2(ceilf(wanted.size.x), ceilf(wanted.size.y))), "step": cell }
	_task = WorkerThreadPool.add_task(_work.bind(_asked.duplicate()), false, "contour lines")


## Wait for any work under way (before the map is let go).
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_take_found()


## Hand over what the thread found, if it has; true if there was something new.
func _take_found() -> bool:
	_lock.lock()
	var found := _found
	_found = {}
	_lock.unlock()
	if found.is_empty():
		return false
	lines = found["lines"]
	heights = found["heights"]
	index = found["index"]
	interval = found["interval"]
	area = found["area"]
	step = found["step"]
	version += 1
	return true


func _work(asked: Dictionary) -> void:
	var found := find(_map, asked["area"], asked["step"])
	_lock.lock()
	_found = found
	_lock.unlock()
	call_deferred("_announce")


func _announce() -> void:
	if _take_found():
		ready.emit()


## The lines over `area` of the map (map pixels), the heights read every `cell` map pixels: { lines,
## heights, index, interval, area, step }. Works on any thread.
static func find(map: MapData, area: Rect2, cell: int) -> Dictionary:
	var x0 := int(area.position.x)
	var y0 := int(area.position.y)
	var nx := int(area.size.x) / cell + 1
	var ny := int(area.size.y) / cell + 1
	var grid := PackedFloat32Array()
	grid.resize(nx * ny)
	var low := INF
	var high := -INF
	for y in ny:
		var j := y0 + y * cell
		for x in nx:
			var h := map._metres_at(x0 + x * cell, j)
			grid[y * nx + x] = h
			low = minf(low, h)
			high = maxf(high, h)
	var found_lines: Array[PackedVector2Array] = []
	var out := { "lines": found_lines, "heights": PackedFloat32Array(), "index": PackedByteArray(),
			"interval": 0.0, "area": area, "step": cell }
	low = maxf(low, 0.0)   # nothing is drawn under the sea
	if high <= low:
		return out
	# On steep land (an island's mountains) lines that many apart would run together: no closer than
	# CELLS_APART cells across most of the slopes in view.
	var rises := PackedFloat32Array()
	for y in range(0, ny - 1, 2):
		for x in range(0, nx - 1, 2):
			var h := grid[y * nx + x]
			if h > 0.0:
				rises.append(maxf(absf(grid[y * nx + x + 1] - h), absf(grid[(y + 1) * nx + x] - h)))
	var steep := 0.0
	if not rises.is_empty():
		rises.sort()
		steep = rises[int(rises.size() * STEEP_SHARE)]
	var interval := STEPS[STEPS.size() - 1]
	for s in STEPS:
		if (high - low) / s <= LEVELS_IN_VIEW and s >= steep * CELLS_APART and _crossed_cells(grid, nx, ny, s) <= MOST_CROSSINGS:
			interval = s
			break
	out["interval"] = interval
	var first := maxi(1, ceili(low / interval))
	var last := floori(high / interval)
	if last < first:
		return out
	# Where each level crosses the edges of the cells. An edge is named by a number: across (x, y)-(x+1, y)
	# is 2 * (y * nx + x), down (x, y)-(x, y+1) one more. Each level's crossings are joined into lines.
	var by_level := {}   # level -> { edge -> [the edges it joins to] }
	for y in ny - 1:
		for x in nx - 1:
			var at := y * nx + x
			var a := grid[at]
			var b := grid[at + 1]
			var c := grid[at + nx + 1]
			var d := grid[at + nx]
			var least := minf(minf(a, b), minf(c, d))
			var most := maxf(maxf(a, b), maxf(c, d))
			var from := maxi(first, ceili(least / interval))
			var to := mini(last, floori(most / interval))
			for level in range(from, to + 1):
				var h := level * interval
				var case := (1 if a >= h else 0) | (2 if b >= h else 0) | (4 if c >= h else 0) | (8 if d >= h else 0)
				if case == 0 or case == 15:
					continue
				var top := 2 * at
				var right := 2 * (at + 1) + 1
				var bottom := 2 * (at + nx)
				var left := 2 * at + 1
				var pairs: Array[int] = []
				match case:
					1, 14: pairs = [left, top]
					2, 13: pairs = [top, right]
					3, 12: pairs = [left, right]
					4, 11: pairs = [right, bottom]
					6, 9: pairs = [top, bottom]
					7, 8: pairs = [left, bottom]
					5, 10:   # a saddle: the middle says which way round
						var middle_high := (a + b + c + d) * 0.25 >= h
						if (case == 5) == middle_high:
							pairs = [left, bottom, top, right]
						else:
							pairs = [left, top, right, bottom]
				if not by_level.has(level):
					by_level[level] = {}
				var joins: Dictionary = by_level[level]
				for p in range(0, pairs.size(), 2):
					_join(joins, pairs[p], pairs[p + 1])
					_join(joins, pairs[p + 1], pairs[p])
	var index_every: int = INDEX_EVERY.get(interval, 5)
	var found_heights := PackedFloat32Array()
	var found_index := PackedByteArray()
	for level: int in by_level:
		var h := level * interval
		var joins: Dictionary = by_level[level]
		var done := {}
		# open lines first (from an edge with one join: the edge of the grid), then the closed rings left
		for open_first in [true, false]:
			for start: int in joins:
				if done.has(start) or (open_first and (joins[start] as Array).size() != 1):
					continue
				var line := _trace(start, joins, done, grid, nx, h, x0, y0, cell)
				if line.is_empty():
					continue
				found_lines.append(line)
				found_heights.append(h)
				found_index.append(1 if level % index_every == 0 else 0)
	out["heights"] = found_heights
	out["index"] = found_index
	return out


# How many times the cells of the grid are crossed by lines `interval` apart (above the sea): what the
# lines would cost to draw.
static func _crossed_cells(grid: PackedFloat32Array, nx: int, ny: int, interval: float) -> int:
	var count := 0
	for y in ny - 1:
		for x in nx - 1:
			var at := y * nx + x
			var a := grid[at]
			var b := grid[at + 1]
			var c := grid[at + nx + 1]
			var d := grid[at + nx]
			var most := maxf(maxf(a, b), maxf(c, d))
			if most < interval:
				continue
			var least := maxf(minf(minf(a, b), minf(c, d)), 0.0)
			count += floori(most / interval) - ceili(least / interval) + 1
	return count


static func _join(joins: Dictionary, edge: int, other: int) -> void:
	if joins.has(edge):
		(joins[edge] as Array).append(other)
	else:
		joins[edge] = [other]


# The line through the crossings joined to `start`, rounded off; empty if it is too short to draw.
static func _trace(start: int, joins: Dictionary, done: Dictionary, grid: PackedFloat32Array, nx: int, h: float,
		x0: int, y0: int, cell: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	var edge := start
	var before := -1
	while edge >= 0 and not done.has(edge):
		done[edge] = true
		line.append(_crossing(edge, grid, nx, h, x0, y0, cell))
		var next := -1
		for other: int in joins[edge]:
			if other != before and not done.has(other):
				next = other
				break
		if next < 0:   # a ring comes back to where it began
			for other: int in joins[edge]:
				if other == start and line.size() > 2:
					line.append(line[0])
					break
		before = edge
		edge = next
	if line.size() < 3:
		return PackedVector2Array()
	var smooth := line
	var closed := line[0] == line[line.size() - 1]
	for n in SMOOTHING:
		smooth = _rounded(smooth, closed)
	return smooth


# Where on its edge the level is crossed, in map pixels.
static func _crossing(edge: int, grid: PackedFloat32Array, nx: int, h: float, x0: int, y0: int, cell: int) -> Vector2:
	var at := edge >> 1
	var down := edge & 1
	var other := at + (nx if down == 1 else 1)
	var a := grid[at]
	var b := grid[other]
	var t := 0.5 if is_equal_approx(a, b) else clampf((h - a) / (b - a), 0.0, 1.0)
	var x := at % nx
	var y := at / nx
	var p := Vector2(x, y) + (Vector2(0.0, t) if down == 1 else Vector2(t, 0.0))
	return Vector2(x0, y0) + p * cell + Vector2(0.5, 0.5)   # (a map pixel's height is at its middle)


# One round of Chaikin's corner cutting: each corner is cut a quarter of the way along both sides.
static func _rounded(line: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := line.size()
	if not closed:
		out.append(line[0])
	for i in n - 1:
		var a := line[i]
		var b := line[i + 1]
		out.append(a.lerp(b, 0.25))
		out.append(a.lerp(b, 0.75))
	if closed:
		out.append(out[0])
	else:
		out.append(line[n - 1])
	return out
