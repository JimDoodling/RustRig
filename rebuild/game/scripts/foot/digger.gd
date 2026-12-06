class_name Digger
extends RefCounted
## A person's hands and tools at the diggings. One hand breaks untouched ground loose where the player
## points (a shovel in soil, a pick in rock); the other lifts loose dirt on the shovel and throws it where
## the player points next. Arms and throws are a real person's; the pace of the work is the soil's dig_s.

const SHOULDER := 1.4     # metres above the feet that the arms work from
const REACH := 2.0        # metres from the shoulder that a long-handled tool reaches: an arm and most of a shovel
const THROW := 3.0        # metres from the shoulder that a shovelful can be thrown
const THROW_SPEED := 6.0  # m/s a thrown shovelful travels
const SIGHT_STEP := 0.05  # metres between looks along the line from the shoulder

var face := Vector2i.ZERO   # the nearest cell of earth along the line pointed, if has_face
var has_face := false
var gap := Vector2i.ZERO    # the last empty cell along that line: where a throw lands
var load := -1              # the dirt on the shovel (see Diggings.SOIL); -1 when it is empty
var breaking := false       # at work on untouched ground this moment
var with_pick := false      # and it is rock, so the tool is the pick
var done := 0.0             # share of the work on the cell being broken that is done
var thrown: Array[Dictionary] = []  # shovelfuls in the air: { x, y (where it left the shovel), to (cell), dirt, gone (share of the way) }
var _diggings: Diggings
var _dig_s: PackedFloat32Array = []
var _rock: Array[bool] = []
var _at_work_on := Vector2i.ZERO


func _init(diggings: Diggings, soils: SoilTable) -> void:
	_diggings = diggings
	for soil in soils.ids.size():
		_dig_s.append(soils.value(soil, "dig_s"))
		_rock.append(soils.is_rock(soil))


## Work for delta seconds. feet: where the person stands. point: where the player points, in the world.
## dig: the breaking hand is at work. shovel: the shovel is held out (lifts on going out, throws on coming back).
func step(feet_x: float, feet_y: float, point_x: float, point_y: float, dig: bool, shovel: bool, delta: float) -> void:
	var shoulder_y := feet_y + SHOULDER
	_look(feet_x, shoulder_y, Vector2(point_x - feet_x, point_y - shoulder_y), THROW if load >= 0 else REACH)
	breaking = false
	if load >= 0:
		if not shovel:
			thrown.append({ "x": feet_x, "y": shoulder_y, "to": gap, "dirt": load, "gone": 0.0 })
			load = -1
	elif shovel and has_face and _diggings.kept(face) == Diggings.LOOSE:
		load = _diggings.take(face)
	elif dig and has_face and _diggings.kind(face) == Diggings.GROUND:
		if face != _at_work_on:
			_at_work_on = face
			done = 0.0
		var soil := _diggings.soil(face)
		breaking = true
		with_pick = _rock[soil]
		done += delta / _dig_s[soil]
		if done >= 1.0:
			_diggings.dig(face)
			done = 0.0
	if not breaking:
		done = 0.0
	_fly(delta)


## Where a thrown shovelful is now, in metres from where it left the shovel. It flies in an arc.
static func flight(clod: Dictionary) -> Vector2:
	var to: Vector2i = clod["to"]
	var whole := Vector2(Diggings.middle(to.x) - clod["x"], Diggings.middle(to.y) - clod["y"])
	var gone: float = clod["gone"]
	return whole * gone + Vector2(0.0, 0.15 * whole.length() * 4.0 * gone * (1.0 - gone))


# Follow the line from the shoulder toward the point, as far as `reach`, to the first earth in the way.
func _look(x: float, y: float, toward: Vector2, reach: float) -> void:
	var far := minf(toward.length(), reach)
	var way := toward.normalized()
	has_face = false
	gap = Diggings.cell_at(x, y)
	var gone := 0.0
	while gone <= far:
		var cell := Diggings.cell_at(x + way.x * gone, y + way.y * gone)
		if not _diggings.passable(cell):
			face = cell
			has_face = true
			return
		gap = cell
		gone += SIGHT_STEP


func _fly(delta: float) -> void:
	for clod in thrown:
		var to: Vector2i = clod["to"]
		var far := Vector2(Diggings.middle(to.x) - clod["x"], Diggings.middle(to.y) - clod["y"]).length()
		clod["gone"] += THROW_SPEED * delta / maxf(far, 0.1)
		if clod["gone"] >= 1.0:
			while not _diggings.passable(to):
				to.y += 1   # something has filled the place meanwhile: it lands on top
			_diggings.put(to, clod["dirt"])
	thrown = thrown.filter(func(clod: Dictionary) -> bool: return clod["gone"] < 1.0)
