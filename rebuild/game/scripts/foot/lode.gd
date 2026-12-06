class_name Lode
extends RefCounted
## What the ground holds, cell by cell: the same answer every time for the same spot on the same ground.
## Shaped as the real things are. Gold is in quartz reefs that dip through the rock, pinch and swell, and
## carry their gold in shoots; and in the wash, old creek gravel lying on the bedrock under the soil. Opal is
## a thin seam at one level, in patches, with now and then some colour. Copper is in lodes with a rusty cap
## where they come up to the top of the rock. Iron is in bands through the rock itself.
## How much of each there is to find depends on where on the map the ground is (see GroundSource.richness).

enum { GOLD, OPAL, COPPER, IRON }
const MINERALS: Array[String] = ["gold", "opal", "copper", "iron"]
## What a cell holds is five amounts, each 0 to 15, in one number: use these to take it apart.
enum { QUARTZ_AT = 0, GOLD_AT = 4, OPAL_AT = 8, COPPER_AT = 12, IRON_AT = 16 }

const REEF_EVERY := 45.0     # metres along: at most one quartz reef in each stretch this long
const BARREN_REEFS := 0.12   # share of stretches that have a reef even where there is no gold: quartz is not gold
const REEF_LEAN := 0.6       # metres a reef may run along for each metre down, either way
const LODE_EVERY := 70.0     # the same for copper lodes
const CAP_DEEP := 2.5        # metres into the rock that a copper lode is rusted to an iron cap
const WASH_THICK := 0.4      # metres of wash on the bedrock
const LEAD_LONG := 25.0      # metres: the size of the old creek beds that hold wash
const BAND_THICK := 0.9      # metres: the size of the iron bands
const OPAL_PALE := 0.15      # the opal amount that only says "the level is just under here": pale sandstone
const OPAL_POTCH := 0.5      # common opal, no colour
const SAME_RICHNESS := 64    # columns that share one look at how rich the ground is

var _source: GroundSource
var _rock: Array[bool] = []
var _columns: Dictionary[int, Vector2] = {}            # column -> (height of the untouched ground, metres down to rock)
var _rich: Dictionary[int, PackedFloat32Array] = {}    # run of columns -> richness
var _held: Dictionary[Vector2i, int] = {}              # cells already worked out


func _init(source: GroundSource, soils: SoilTable) -> void:
	_source = source
	for soil in soils.ids.size():
		_rock.append(soils.is_rock(soil))


## One of the five amounts in what a cell holds, as 0 to 1.
static func amount(holds: int, at: int) -> float:
	return ((holds >> at) & 15) / 15.0


## What the untouched ground in a cell holds.
func holds(cell: Vector2i) -> int:
	if not _held.has(cell):
		_held[cell] = _work_out(cell)
	return _held[cell]


func _work_out(cell: Vector2i) -> int:
	var x := Diggings.middle(cell.x)
	if not _columns.has(cell.x):
		_columns[cell.x] = Vector2(_source.height(x), _down_to_rock(x))
	var run := floori(float(cell.x) / SAME_RICHNESS)
	if not _rich.has(run):
		_rich[run] = _source.richness(Diggings.middle(run * SAME_RICHNESS + SAME_RICHNESS / 2))
	var rich := _rich[run]
	var depth := _columns[cell.x].x - Diggings.middle(cell.y)
	if depth <= 0.0:
		return 0
	var into_rock := depth - _columns[cell.x].y   # negative in the soil over the rock
	var quartz := 0.0
	var gold := 0.0
	var opal := 0.0
	var copper := 0.0
	var iron := 0.0
	if into_rock < 0.0:
		if into_rock > -WASH_THICK and rich[GOLD] > 0.0:
			gold = rich[GOLD] * smoothstep(0.55, 0.75, _wave(x / LEAD_LONG, 11)) * (0.4 + 0.6 * _wave(x / 3.0, 12))
		return _pack(0.0, gold, 0.0, 0.0, 0.0)
	# quartz reefs: a reef leans as it goes down, so the ones that start in the stretches either side count too
	for n in range(floori(x / REEF_EVERY) - 1, floori(x / REEF_EVERY) + 2):
		if _rand(n, 1) >= BARREN_REEFS + (1.0 - BARREN_REEFS) * rich[GOLD]:
			continue
		var middle := (n + 0.2 + 0.6 * _rand(n, 2)) * REEF_EVERY + (_rand(n, 3) - 0.5) * 2.0 * REEF_LEAN * depth + 1.5 * (_wave(depth / 9.0, 20 + n) - 0.5)
		var wide := (0.25 + 0.5 * _rand(n, 4)) * clampf(2.2 * _wave(depth / 6.0, 40 + n) - 0.5, 0.0, 1.3)
		var share := _share(x, middle, wide)
		if share > quartz:
			quartz = share
			gold = rich[GOLD] * smoothstep(0.45, 0.8, _wave(depth / 4.0, 60 + n)) * (0.5 + 0.5 * _rand(n, 5))
	# copper lodes: wider, and only where there is copper
	for n in range(floori(x / LODE_EVERY) - 1, floori(x / LODE_EVERY) + 2):
		if _rand(n, 6) >= rich[COPPER]:
			continue
		var middle := (n + 0.2 + 0.6 * _rand(n, 7)) * LODE_EVERY + (_rand(n, 8) - 0.5) * 2.0 * REEF_LEAN * depth + 2.0 * (_wave(depth / 11.0, 120 + n) - 0.5)
		var wide := (0.6 + 1.2 * _rand(n, 9)) * clampf(2.0 * _wave(depth / 8.0, 140 + n) - 0.3, 0.0, 1.3)
		var share := _share(x, middle, wide)
		if share <= 0.0:
			continue
		if into_rock < CAP_DEEP:
			iron = maxf(iron, 0.8 * share)
			copper = maxf(copper, 0.2 * rich[COPPER] * share)
		else:
			copper = maxf(copper, rich[COPPER] * share * (0.5 + 0.5 * _wave(depth / 5.0, 160 + n)))
	if rich[IRON] > 0.0:
		iron = maxf(iron, rich[IRON] * smoothstep(0.45, 0.6, _wave((depth + 0.12 * x) / BAND_THICK, 70)))
	if rich[OPAL] > 0.0:
		var level := 2.0 + 10.0 * _wave(x / 300.0, 80) + 1.2 * (_wave(x / 12.0, 81) - 0.5)   # metres into the rock
		var above := level - into_rock
		if absf(above) <= 0.5 * Diggings.CELL:
			if _wave(x / 6.0, 82) > 0.5:
				opal = 1.0 if _rand(cell.x, 83) < 0.35 * rich[OPAL] else OPAL_POTCH
		elif above > 0.0 and above < 1.0:
			opal = OPAL_PALE
	return _pack(quartz, gold if quartz > 0.0 else 0.0, opal, copper, iron)


# The share of a cell's width that a band `wide` metres across, centred at `middle`, covers.
func _share(x: float, middle: float, wide: float) -> float:
	var half := 0.5 * Diggings.CELL
	return clampf((minf(x + half, middle + 0.5 * wide) - maxf(x - half, middle - 0.5 * wide)) / Diggings.CELL, 0.0, 1.0)


func _down_to_rock(x: float) -> float:
	var down := 0.0
	for layer: Array in _source.stack(x, _source.height(x)):
		if _rock[layer[0]]:
			return down
		down += layer[1] if layer.size() > 1 else 0.0
	return INF   # no rock under here


static func _pack(quartz: float, gold: float, opal: float, copper: float, iron: float) -> int:
	return _sixteenths(quartz) << QUARTZ_AT | _sixteenths(gold) << GOLD_AT | _sixteenths(opal) << OPAL_AT | _sixteenths(copper) << COPPER_AT | _sixteenths(iron) << IRON_AT


# An amount as 0 to 15. Any at all counts as 1: a trace is still there to be found.
static func _sixteenths(amount_0_1: float) -> int:
	return 0 if amount_0_1 <= 0.0 else clampi(roundi(amount_0_1 * 15.0), 1, 15)


# A number from 0 to 1 that is always the same for the same n and salt.
static func _rand(n: int, salt: int) -> float:
	var v := (n * 374761393 + salt * 668265263) & 0xFFFFFFFF
	v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((v ^ (v >> 16)) & 0xFFFFFF) / float(0x1000000)


# The same, changing smoothly as t goes by: one new value for every 1 that t moves.
static func _wave(t: float, salt: int) -> float:
	var whole := floori(t)
	var part := t - whole
	part = part * part * (3.0 - 2.0 * part)
	return lerpf(_rand(whole, salt), _rand(whole + 1, salt), part)
