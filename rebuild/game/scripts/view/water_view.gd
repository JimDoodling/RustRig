class_name WaterView
extends Node2D
## Standing water: two sheets for each run of water near the eye (GroundSource.water_surface: one surface from
## bank to bank, easing from one pool's level to the next where they meet), from a little over its surface down. One is drawn
## behind the rig (the body of the water) and one over the rig and under the ground, so wheels wade into it and
## the bed hides what is below. What wades in it pushes the water up before it and trails waves and silt
## (shaders/water.gdshader); a few fish live in water deep enough for them. What a wader lets go of as it slows
## or leaves is not lost: it rolls on along the water as swell, off the banks and back, and dies away slowly.

const SHADER := preload("res://shaders/water.gdshader")
const DEPTH_DRAWN := 12.0  # metres down a sheet goes at the most,
const DEPTH_SPARE := 2.0   # and how far below the deepest of the bed near the eye it goes: ruts and diggings go deeper than the bed was
const DEPTH_STEP := 2.0    # metres between the places the bed is sounded for that
const RISE := 0.9          # metres of sheet over the still surface, for what a wader pushes up
const EDGE_PAST := 0.8     # metres a sheet reaches past each end of its pool, its face bent down into the bank (the shader's own number)
const WADERS := 6          # as many things wading as the water answers to (the shader's own number)
const SETTLES := 1.6       # a wader's push dies away this fast when it stops or leaves the water (a share a second)
const PUSH_UP := 0.06       # the shader's own numbers for what a wader piles up and trails: see pushed() there
const PUSH_MOST := 0.36
const WAKE_LONG := 0.64
const SWELL_CELLS := 512   # the swell is kept for this many places about the eye (the shader's own number),
const SWELL_CELL := 0.25   # each this many metres along (and this too)
const SWELL_RUNS := 1.8    # m/s a swell runs along the water: about the square root of g times a third of a metre of water
const SWELL_LASTS := 2.8   # seconds in which a swell loses about two thirds of its height
const SWELL_MOST := 0.45   # metres a swell stands above or below the still surface at the most
const SWELL_STILL := 0.0015   # metres, and m/s a third of it, under which the water is taken to be at rest again
const SWELL_BEHIND := 14.0  # metres behind a wader and
const SWELL_AHEAD := 4.5    # ahead of it over which what it lets go of is handed to the swell
const MOON_SHAFTS := 0.22  # how strong the moon's shafts are, of the sun's
const WATER_BENDS := 1.33  # light into water is bent toward straight down by this (its refractive index)
const FISH_LEAST := 0.45   # metres of water over the bed a fish wants
const FISH_EVERY := 9.0    # about a fish to this many metres of water deep enough for one,
const FISH_MOST := 10      # and never more than this many near the eye,
const FISH_NEAR := 45.0    # which is this far either side of it
const FISH_FLEES := 2.6    # metres from a wader on the move at which a fish darts off,
const FISH_DARTS := 2.4    # and how fast it goes then (m/s)
const FISH_BACK := Color(0.13, 0.15, 0.12)      # a fish's back and fins,
const FISH_BELLY := Color(0.66, 0.67, 0.58)    # and its pale belly
# A fish's outline from the side, nose to the right, one long: its back from nose to tail root, then its belly back to the nose.
const FISH_BODY: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.34, -0.11), Vector2(0.08, -0.15), Vector2(-0.18, -0.1), Vector2(-0.34, -0.035),
		Vector2(-0.34, 0.035), Vector2(-0.18, 0.1), Vector2(0.08, 0.14), Vector2(0.34, 0.09)]
## How water looks by the country it lies in, by the kind of floor the country has (Flora.FLOORS):
## [its colour just under the surface, its colour deep down, how cloudy it is (0 clear to 1 thick with silt)].
## Colours chosen by eye from pictures of such water, not measured.
const OWN_WITHIN := 400.0   # metres along the drive within which a pool's look is the look of the water in the land behind
const OWN_DEEP := 0.05      # looked down on from the bank, water shows this much of its deep colour in its shallow one,
const OWN_LIT := 0.12       # and this much of the light in it: set by eye so the water behind a pool is that pool's colour
const LOOKS := {
	"": ["4daeb8", "14546b", 0.3],        # where nothing is known of the country: clear blue-green
	"litter": ["4fb3ad", "135a5e", 0.25],  # forest and rainforest: clear blue-green
	"needles": ["4fb3ad", "135a5e", 0.25],
	"leaves": ["4fb3ad", "135a5e", 0.25],
	"jungle": ["4fb3ad", "135a5e", 0.25],
	"grass": ["56aeb4", "1a5a68", 0.3],
	"crop": ["6fa59a", "2c5a50", 0.5],
	"moss": ["5aa7b0", "1b4f66", 0.25],    # tundra and bog pools: clear, a little dark
	"mud": ["5f8a4e", "2b4a26", 0.75],     # mangrove and swamp: green and thick
	"sand": ["a9824f", "6b4a26", 0.9],     # desert rivers: brown with silt
	"clay": ["a67a4c", "6a4424", 0.95],
	"salt": ["8fb5ad", "4c7f7c", 0.6],     # brine: milky green
	"grit": ["8f8a5c", "4f4e2e", 0.7],
	"rock": ["2f7fb8", "0a2f66", 0.15],    # canyon and bare rock: deep clear blue
	"lava": ["2f7fb8", "0a2f66", 0.15],    # and the same on lava, smooth or rubble
	"clinker": ["2f7fb8", "0a2f66", 0.15],
	"snow": ["8cc7d6", "2f6f8c", 0.2],     # meltwater: pale and clear
	"flood": ["9c7c52", "5c4328", 0.95],   # flood water, whatever the country: brown and thick with what it carries
}

const REACH := 150.0       # metres either side of the eye within which pools have their sheets,
const LOOK_AGAIN := 25.0   # and how far the eye goes before the pools about it are asked for again

var _space: ViewSpace
var _ground: GroundSource
## The ground water lies on at x as it is now, dug or rutted (GroundSource.water_surface); NAN where none is laid.
var floor_now := Callable()
var _sheets := {}          # the sheets there are, by where each one's pool begins: { pool, sheet (before the rig), far (behind it), deep }
var _looked_from := INF
var _waders: Array[Vector4] = []   # what wades now: where (metres along the ground), how fast, how deep it reaches, how much of a wader it is
var _shafts := Vector2(0.3, 1.0)   # the light through the water (the shader's `shafts`)
## The fish near the eye, each: x, down (metres under the surface), way (1 or -1), pace (m/s), long (m), keeps
## (the share of the water's depth it likes), beat (its tail's), dart (seconds of fright left), turns (seconds
## until it may turn about), seen (0 to 1: it comes up out of the murk), pool.
var _fish: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
## The swell: metres above the still surface and how fast that is changing, for the SWELL_CELLS places about
## the eye. A place keeps its slot as the eye moves (slot = its number along the ground, modulo the count),
## so nothing is shifted: the slot of a place left behind is taken by the one that comes into reach.
var _swell := PackedFloat32Array()
var _swell_goes := PackedFloat32Array()
var _swell_wet := PackedByteArray()   # 1 where water stands at that place
var _swell_mid := 0                   # the place the eye is at
var _swell_known := false             # the places about the eye have been looked at
var _swell_alive := false             # there is swell on the water
var _swell_picture: ImageTexture      # the swell as the shader reads it


func setup(space: ViewSpace, ground: GroundSource) -> void:
	_space = space
	_ground = ground
	space.origin_moved.connect(_place)
	_waders.resize(WADERS)
	_waders.fill(Vector4.ZERO)
	_swell.resize(SWELL_CELLS)
	_swell_goes.resize(SWELL_CELLS)
	_swell_wet.resize(SWELL_CELLS)
	_swell_picture = ImageTexture.create_from_image(Image.create_from_data(SWELL_CELLS, 1, false, Image.FORMAT_RF, _swell.to_byte_array()))


## Show the water about x: call every frame with where the eye is.
func show_about(x: float) -> void:
	if absf(x - _looked_from) < LOOK_AGAIN:
		_swell_about(x)
		return
	_looked_from = x
	var wanted := {}
	for pool in _ground.water_surface(x - REACH, x + REACH, floor_now):
		var key := snappedf(pool["from"], 0.01)
		wanted[key] = true
		if _sheets.has(key) and not (is_equal_approx(_sheets[key]["to"], pool["to"]) and is_equal_approx(_sheets[key]["level"], pool["level"])):
			_sheets[key]["sheet"].queue_free()   # the same water, standing otherwise now
			_sheets[key]["far"].queue_free()
			_sheets.erase(key)
		if not _sheets.has(key):
			_sheets[key] = { "pool": pool, "sheet": _sheet(pool, false), "far": _sheet(pool, true), "deep": 0.0, "to": pool["to"], "level": pool["level"] }
		_sound(_sheets[key], x)
		_stock(pool, x)
	for key: float in _sheets.keys():
		if not wanted.has(key):
			_sheets[key]["sheet"].queue_free()
			_sheets[key]["far"].queue_free()
			_sheets.erase(key)
	for n in range(_fish.size() - 1, -1, -1):
		if absf(_fish[n]["x"] - x) > FISH_NEAR + 2.0 * LOOK_AGAIN or not wanted.has(snappedf(_fish[n]["pool"]["from"], 0.01)):
			_fish.remove_at(n)
	_place()
	_swell_about(x)


## Pools about the eye have spread or fallen (GroundSource.tend_pools): their sheets are fitted to them again.
## The swell on the water is left as it is.
func pools_changed() -> void:
	var eye := _looked_from
	_looked_from = INF
	show_about(eye)   # (water that stands as it stood keeps its sheets)
	var half := SWELL_CELLS >> 1
	for place in range(_swell_mid - half, _swell_mid + half):   # where water stands now, for the swell
		var slot := posmod(place, SWELL_CELLS)
		if _swell_wet[slot] == 0:
			var x := (place + 0.5) * SWELL_CELL
			for key: float in _sheets:
				var pool: Dictionary = _sheets[key]["pool"]
				if x >= pool["from"] and x <= pool["to"] and GroundSource.run_level(pool, x) - _ground.water_floor(x) > 0.02:
					_swell_wet[slot] = 1
	_told_waders()


## The sheets drawn for the water over x: { pool (its run of water), sheet, far, ... }, or nothing.
func sheets_over(x: float) -> Dictionary:
	for key: float in _sheets:
		var run: Dictionary = _sheets[key]["pool"]
		if x >= run["from"] and x <= run["to"]:
			return _sheets[key]
	return {}


## The ground has been laid again: its pools may stand differently.
func forget() -> void:
	for key: float in _sheets:
		_sheets[key]["sheet"].queue_free()
		_sheets[key]["far"].queue_free()
	_sheets.clear()
	_fish.clear()
	queue_redraw()
	_looked_from = INF
	_swell_known = false


## What wades in the water this frame: each a Vector3 of where it is (metres along the ground), how fast it
## goes (m/s) and how deep below the surface it reaches (m); `delta` since the last telling. Call every
## frame, with none when nothing wades: what was pushed up dies away over a moment, it does not vanish.
func waded(by: Array[Vector3], delta: float) -> void:
	var busy := false
	for n in WADERS:
		var was := _waders[n]
		if n < by.size():
			if was.w > 0.0 and absf(by[n].x - was.x) > 1.5:   # another wheel has this place in the count now: the old one's waves are let go whole
				_let_go(was, Vector4.ZERO)
				was.w = 0.0
			_waders[n] = Vector4(by[n].x, lerpf(was.y, by[n].y, minf(4.0 * delta, 1.0)) if was.w > 0.0 else by[n].y, by[n].z, minf(was.w + 3.0 * delta, 1.0))
		else:
			_waders[n] = Vector4(was.x, was.y, was.z, maxf(was.w - SETTLES * delta, 0.0))
		if was.w > 0.0 and _piled(_waders[n]) < _piled(was) - 1e-4:
			_let_go(was, _waders[n])
		busy = busy or _waders[n].w > 0.0 or was.w > 0.0
	if _swell_alive:
		_swell_on(delta)
	if busy:
		_told_waders()


func _told_waders() -> void:
	for key: float in _sheets:
		var told := PackedVector4Array()
		for wader in _waders:
			told.append(Vector4(wader.x - key, wader.y, wader.z, wader.w))
		for which: String in ["sheet", "far"]:
			(_sheets[key][which].material as ShaderMaterial).set_shader_parameter("waders", told)


# How high a wader piles the water before it (the shader's `tall`).
static func _piled(wader: Vector4) -> float:
	return minf(PUSH_UP * wader.y * wader.y, PUSH_MOST) * wader.w if absf(wader.y) >= 0.05 else 0.0


# What a wader makes of the surface `ahead` metres before it: the shader's pushed(), without its chop.
static func _pushed(ahead: float, wader: Vector4) -> float:
	var tall := _piled(wader)
	if tall <= 0.0:
		return 0.0
	var pace := absf(wader.y)
	var bow := exp(-maxf(ahead - 0.45, 0.0) / (0.3 + 0.14 * pace)) * smoothstep(-0.15, 0.45, ahead)
	var behind := maxf(-ahead, 0.0)
	var trail := -0.5 * exp(-behind / (1.6 + 1.3 * pace)) * cos(TAU * behind / clampf(WAKE_LONG * pace * pace, 0.45, 3.2)) * smoothstep(-0.1, 0.5, behind)
	return tall * (bow + trail)


# A wader has slowed, stopped or left the water: the waves it carried a moment ago (`was`) and carries no
# longer (`now`) are handed to the swell where they stand, still running the way it was going.
func _let_go(was: Vector4, now: Vector4) -> void:
	if not _swell_known:
		return
	var way := signf(was.y)
	if signf(now.y) != way:
		now = Vector4.ZERO
	var from := floori((was.x - (SWELL_BEHIND if way > 0.0 else SWELL_AHEAD)) / SWELL_CELL)
	var to := floori((was.x + (SWELL_AHEAD if way > 0.0 else SWELL_BEHIND)) / SWELL_CELL)
	var left := PackedFloat32Array()
	left.resize(to - from + 3)
	for place in range(from - 1, to + 2):
		var ahead := ((place + 0.5) * SWELL_CELL - was.x) * way
		left[place - from + 1] = _pushed(ahead, was) - _pushed(ahead, now)
	var half := SWELL_CELLS >> 1
	for place in range(maxi(from, _swell_mid - half), mini(to, _swell_mid + half - 1) + 1):
		var slot := posmod(place, SWELL_CELLS)
		if _swell_wet[slot] == 0:
			continue
		var k := place - from + 1
		_swell[slot] = clampf(_swell[slot] + left[k], -SWELL_MOST, SWELL_MOST)
		_swell_goes[slot] -= SWELL_RUNS * way * (left[k + 1] - left[k - 1]) / (2.0 * SWELL_CELL)
	_swell_alive = true


# The swell `delta` seconds on: each place is drawn toward the level of the two beside it, so a hump runs on
# as a wave; a bank sends it back; and all of it dies away.
func _swell_on(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	var pull := SWELL_RUNS * SWELL_RUNS / (SWELL_CELL * SWELL_CELL) * dt
	var keeps := exp(-dt / SWELL_LASTS)
	var seam := posmod(_swell_mid + (SWELL_CELLS >> 1), SWELL_CELLS)   # the slot where the far ends of what is kept meet: no wave crosses there
	var last := SWELL_CELLS - 1
	for slot in SWELL_CELLS:
		if _swell_wet[slot] == 0:
			continue
		var here := _swell[slot]
		var before := slot - 1 if slot > 0 else last
		var after := slot + 1 if slot < last else 0
		var low := _swell[before] if _swell_wet[before] == 1 and slot != seam else here
		var high := _swell[after] if _swell_wet[after] == 1 and after != seam else here
		_swell_goes[slot] = (_swell_goes[slot] + pull * (low + high - 2.0 * here)) * keeps
	var most := 0.0
	for slot in SWELL_CELLS:
		if _swell_wet[slot] == 0:
			continue
		var stands := clampf(_swell[slot] + _swell_goes[slot] * dt, -SWELL_MOST, SWELL_MOST)
		_swell[slot] = stands
		most = maxf(most, maxf(absf(stands), 0.3 * absf(_swell_goes[slot])))
	if most < SWELL_STILL:
		_swell.fill(0.0)
		_swell_goes.fill(0.0)
		_swell_alive = false
	_swell_picture.update(Image.create_from_data(SWELL_CELLS, 1, false, Image.FORMAT_RF, _swell.to_byte_array()))


# Keep the swell for the places about the eye at x: those that come into reach start at rest, and are looked
# at for whether water stands there.
func _swell_about(x: float) -> void:
	var mid := floori(x / SWELL_CELL)
	var half := SWELL_CELLS >> 1
	if not _swell_known or absi(mid - _swell_mid) >= SWELL_CELLS:
		_swell_mid = mid
		for place in range(mid - half, mid + half):
			_swell_takes(place)
		_swell_known = true
		if _swell_alive:
			_swell_alive = false
			_swell_picture.update(Image.create_from_data(SWELL_CELLS, 1, false, Image.FORMAT_RF, _swell.to_byte_array()))
		return
	for place in range(_swell_mid + half, mid + half):
		_swell_takes(place)
	for place in range(mid - half, _swell_mid - half):
		_swell_takes(place)
	_swell_mid = mid


func _swell_takes(place: int) -> void:
	var slot := posmod(place, SWELL_CELLS)
	var x := (place + 0.5) * SWELL_CELL
	_swell[slot] = 0.0
	_swell_goes[slot] = 0.0
	_swell_wet[slot] = 0
	for key: float in _sheets:
		var pool: Dictionary = _sheets[key]["pool"]
		if x >= pool["from"] and x <= pool["to"]:
			_swell_wet[slot] = 1 if GroundSource.run_level(pool, x) - _ground.water_floor(x) > 0.02 else 0
			return


## The light there is to come down through the water: the sun's place in the sky (DayClock.sun: east, north,
## up), which side of the screen it stands on (under 0: the left), and how far the night has come on (0 to 1).
## By night the moon, which stands opposite the sun, sends down what light there is.
func lit_by(sun: Vector3, side: float, night: float) -> void:
	var up := absf(sun.z)   # the moon is as high as the sun is low
	var strength := smoothstep(0.0, 0.14, sun.z) if sun.z > 0.0 else MOON_SHAFTS * night * smoothstep(0.0, 0.14, up)
	var lean := tan(asin(sqrt(1.0 - up * up) / WATER_BENDS)) * (-signf(side) if sun.z > 0.0 else signf(side))
	var shafts := Vector2(lean, strength)
	if shafts.is_equal_approx(_shafts):
		return
	_shafts = shafts
	for key: float in _sheets:
		for which: String in ["sheet", "far"]:
			(_sheets[key][which].material as ShaderMaterial).set_shader_parameter("shafts", _shafts)


# Sound the pool's bed near the eye, and let its sheets down as far as the water goes there and a little more:
# what is drawn of a sheet under the ground is drawn for nothing.
func _sound(entry: Dictionary, eye: float) -> void:
	var pool: Dictionary = entry["pool"]
	var deepest := 0.0
	var x := maxf(pool["from"], eye - REACH - LOOK_AGAIN)
	var to := minf(pool["to"], eye + REACH + LOOK_AGAIN)
	while x <= to:
		deepest = maxf(deepest, pool["level"] - _ground.water_floor(x))
		x += DEPTH_STEP
	var deep := minf(snappedf(deepest + DEPTH_SPARE + 0.5, 1.0), DEPTH_DRAWN)
	if is_equal_approx(deep, entry["deep"]):
		return
	entry["deep"] = deep
	# past each end by EDGE_PAST, where the shader bends the face down into the bank: no end shows as a wall
	var near := -EDGE_PAST * ViewSpace.PIXELS_PER_METRE
	var width: float = (pool["to"] - pool["from"] + EDGE_PAST) * ViewSpace.PIXELS_PER_METRE
	var shape := PackedVector2Array([Vector2(near, 0.0), Vector2(width, 0.0), Vector2(width, (RISE + deep) * ViewSpace.PIXELS_PER_METRE), Vector2(near, (RISE + deep) * ViewSpace.PIXELS_PER_METRE)])
	entry["sheet"].polygon = shape
	entry["far"].polygon = shape
	for sheet: Polygon2D in [entry["sheet"], entry["far"]]:
		(sheet.material as ShaderMaterial).set_shader_parameter("long", pool["to"] - pool["from"])


## The colour water about x shows looked down on: that of the pool nearest, as its sheet is drawn (the land
## behind draws its water with it, so the river behind the rig is the river the rig is in).
func own_about(x: float) -> Color:
	var nearest := {}
	var off := INF
	for pool in _ground.pools_between(x - OWN_WITHIN, x + OWN_WITHIN):
		if _ground.frozen(pool):
			continue
		var from_it := maxf(maxf(pool["from"] - x, x - pool["to"]), 0.0)
		if from_it < off:
			off = from_it
			nearest = pool
	var look := _look_of(nearest, 0.5 * (nearest["from"] + nearest["to"]) if not nearest.is_empty() else x)   # as its own sheet has it (_sheet)
	var shallow := Color(String(look[0]))
	var lit := Color(1.0, 0.98, 0.9).lerp(shallow, 0.35)   # the light caught under its surface, as its sheet shows it (water.gdshader)
	var own := shallow.lerp(Color(String(look[1])), OWN_DEEP)
	return Color(own.r + OWN_LIT * lit.r, own.g + OWN_LIT * lit.g, own.b + OWN_LIT * lit.b)


func _look_of(pool: Dictionary, x: float) -> Array:
	return LOOKS["flood"] if pool.get("flood", false) else LOOKS.get(_ground.floor_about(x), LOOKS[""])


func _sheet(pool: Dictionary, far: bool) -> Polygon2D:
	var look := _look_of(pool, 0.5 * (pool["from"] + pool["to"]))
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("shallow", Color(String(look[0])))
	material.set_shader_parameter("deep", Color(String(look[1])))
	material.set_shader_parameter("cloudy", look[2])
	material.set_shader_parameter("per_m", ViewSpace.PIXELS_PER_METRE)
	material.set_shader_parameter("rise", RISE)
	material.set_shader_parameter("far", 1.0 if far else 0.0)
	material.set_shader_parameter("shafts", _shafts)
	material.set_shader_parameter("swell", _swell_picture)
	material.set_shader_parameter("swell_from", fposmod(pool["from"], SWELL_CELLS * SWELL_CELL))
	# its still surface, which eases from one pool's level to the next (GroundSource.water_surface)
	var still: PackedFloat32Array = pool["still"]
	material.set_shader_parameter("still", ImageTexture.create_from_image(Image.create_from_data(still.size(), 1, false, Image.FORMAT_RF, still.to_byte_array())))
	material.set_shader_parameter("still_from", pool["still_from"])
	material.set_shader_parameter("still_cell", GroundSource.RUN_CELL)
	material.set_shader_parameter("still_count", still.size())
	var told := PackedVector4Array()
	for wader in _waders:
		told.append(Vector4(wader.x - pool["from"], wader.y, wader.z, wader.w))
	material.set_shader_parameter("waders", told)
	var sheet := Polygon2D.new()
	sheet.material = material
	if far:
		sheet.z_index = -1   # behind the rig, and all else on the drive
	add_child(sheet)
	return sheet


func _place() -> void:
	for key: float in _sheets:
		var pool: Dictionary = _sheets[key]["pool"]
		_sheets[key]["sheet"].position = _space.point(pool["from"], pool["level"] + RISE)
		_sheets[key]["far"].position = _sheets[key]["sheet"].position


# Put fish in a pool's water near the eye, where it is deep enough for them and there are not yet enough.
func _stock(pool: Dictionary, eye: float) -> void:
	var from := maxf(pool["from"], eye - FISH_NEAR)
	var to := minf(pool["to"], eye + FISH_NEAR)
	var there := 0
	for fish in _fish:
		if fish["pool"] == pool and fish["x"] >= from and fish["x"] <= to:
			there += 1
	for n in int((to - from) / FISH_EVERY) - there:
		if _fish.size() >= FISH_MOST:
			return
		var x := _rng.randf_range(from, to)
		var room: float = GroundSource.run_level(pool, x) - _ground.water_floor(x)
		if room < FISH_LEAST:
			continue
		var keeps := _rng.randf_range(0.15, 0.6)
		_fish.append({ "x": x, "down": keeps * room, "way": 1.0 if _rng.randf() < 0.5 else -1.0, "pace": _rng.randf_range(0.15, 0.5),
				"long": _rng.randf_range(0.22, 0.5), "keeps": keeps, "beat": _rng.randf() * TAU, "dart": 0.0, "turns": _rng.randf_range(2.0, 9.0),
				"seen": 0.0, "pool": pool })


func _process(delta: float) -> void:
	if _fish.is_empty():
		return
	for fish in _fish:
		var pool: Dictionary = fish["pool"]
		fish["seen"] = minf(fish["seen"] + delta / 1.5, 1.0)
		var pace: float = fish["pace"]
		if fish["dart"] > 0.0:
			fish["dart"] -= delta
			pace = maxf(pace, FISH_DARTS * minf(fish["dart"] * 2.0, 1.0))
		else:
			for wader in _waders:
				if wader.w > 0.0 and absf(wader.y) > 0.3 and absf(wader.x - fish["x"]) < FISH_FLEES:
					fish["way"] = 1.0 if fish["x"] >= wader.x else -1.0
					fish["dart"] = _rng.randf_range(0.7, 1.3)
					break
			fish["turns"] -= delta
			if fish["turns"] <= 0.0:
				fish["turns"] = _rng.randf_range(3.0, 10.0)
				if _rng.randf() < 0.5:
					fish["way"] = -fish["way"]
		var next: float = fish["x"] + fish["way"] * pace * delta
		var ahead: float = next + fish["way"] * 0.5
		if ahead < pool["from"] or ahead > pool["to"] or GroundSource.run_level(pool, ahead) - _ground.water_floor(ahead) < 0.8 * FISH_LEAST:
			fish["way"] = -fish["way"]   # the water ends or shoals before it: it turns about
			fish["dart"] = minf(fish["dart"], 0.2)
		else:
			fish["x"] = next
		var room: float = GroundSource.run_level(pool, fish["x"]) - _ground.water_floor(fish["x"])
		fish["beat"] += delta * (3.0 + 9.0 * pace)
		var wants := clampf(fish["keeps"] * room + 0.04 * sin(0.2 * fish["beat"]), 0.1, maxf(room - 0.1, 0.1))
		fish["down"] = lerpf(fish["down"], wants, minf(1.5 * delta, 1.0))
	queue_redraw()


# The fish, under the near sheet of their water: the murk is over them as it is over a wheel.
func _draw() -> void:
	for fish in _fish:
		var size: float = fish["long"] * ViewSpace.PIXELS_PER_METRE
		var wag := 0.07 * sin(fish["beat"])
		draw_set_transform(_space.point(fish["x"], GroundSource.run_level(fish["pool"], fish["x"]) - fish["down"]), 0.0, Vector2(fish["way"] * size, size))
		var back := Color(FISH_BACK, fish["seen"])
		var body := PackedVector2Array(FISH_BODY)
		body[4].y += 0.5 * wag
		body[5].y += 0.5 * wag
		draw_colored_polygon(PackedVector2Array([Vector2(-0.3, 0.5 * wag), Vector2(-0.5, -0.13 + wag), Vector2(-0.45, wag), Vector2(-0.5, 0.13 + wag)]), back)
		draw_colored_polygon(PackedVector2Array([Vector2(0.12, -0.13), Vector2(-0.06, -0.23), Vector2(-0.16, -0.1)]), back)
		draw_colored_polygon(body, back)
		draw_colored_polygon(PackedVector2Array([Vector2(0.46, 0.02), body[5], body[6], body[7], body[8]]), Color(FISH_BELLY, 0.85 * fish["seen"]))
	draw_set_transform(Vector2.ZERO)
