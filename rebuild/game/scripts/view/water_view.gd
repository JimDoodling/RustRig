class_name WaterView
extends Node2D
## Standing water: two sheets for each pool near the eye, from a little over its surface down. One is drawn
## behind the rig (the body of the water) and one over the rig and under the ground, so wheels wade into it and
## the bed hides what is below. What wades in it pushes the water up before it and trails waves and silt
## (shaders/water.gdshader); a few fish live in water deep enough for them.

const SHADER := preload("res://shaders/water.gdshader")
const DEPTH_DRAWN := 12.0  # metres down a sheet goes at the most,
const DEPTH_SPARE := 2.0   # and how far below the deepest of the bed near the eye it goes: ruts and diggings go deeper than the bed was
const DEPTH_STEP := 2.0    # metres between the places the bed is sounded for that
const RISE := 0.6          # metres of sheet over the still surface, for what a wader pushes up
const WADERS := 6          # as many things wading as the water answers to (the shader's own number)
const SETTLES := 1.6       # a wader's push dies away this fast when it stops or leaves the water (a share a second)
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
const LOOKS := {
	"": ["4daeb8", "14546b", 0.3],        # where nothing is known of the country: clear blue-green
	"litter": ["4fb3ad", "135a5e", 0.25],  # forest and rainforest: clear blue-green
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
var _sheets := {}          # the sheets there are, by where each one's pool begins: { pool, sheet (before the rig), far (behind it), deep }
var _looked_from := INF
var _waders: Array[Vector4] = []   # what wades now: where (metres along the ground), how fast, how deep it reaches, how much of a wader it is
var _shafts := Vector2(0.3, 1.0)   # the light through the water (the shader's `shafts`)
## The fish near the eye, each: x, down (metres under the surface), way (1 or -1), pace (m/s), long (m), keeps
## (the share of the water's depth it likes), beat (its tail's), dart (seconds of fright left), turns (seconds
## until it may turn about), seen (0 to 1: it comes up out of the murk), pool.
var _fish: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func setup(space: ViewSpace, ground: GroundSource) -> void:
	_space = space
	_ground = ground
	space.origin_moved.connect(_place)
	_waders.resize(WADERS)
	_waders.fill(Vector4.ZERO)


## Show the water about x: call every frame with where the eye is.
func show_about(x: float) -> void:
	if absf(x - _looked_from) < LOOK_AGAIN:
		return
	_looked_from = x
	var wanted := {}
	for pool in _ground.pools_between(x - REACH, x + REACH):
		wanted[pool["from"]] = true
		if not _sheets.has(pool["from"]):
			_sheets[pool["from"]] = { "pool": pool, "sheet": _sheet(pool, false), "far": _sheet(pool, true), "deep": 0.0 }
		_sound(_sheets[pool["from"]], x)
		_stock(pool, x)
	for key: float in _sheets.keys():
		if not wanted.has(key):
			_sheets[key]["sheet"].queue_free()
			_sheets[key]["far"].queue_free()
			_sheets.erase(key)
	for n in range(_fish.size() - 1, -1, -1):
		if absf(_fish[n]["x"] - x) > FISH_NEAR + 2.0 * LOOK_AGAIN or not wanted.has(_fish[n]["pool"]["from"]):
			_fish.remove_at(n)
	_place()


## The ground has been laid again: its pools may stand differently.
func forget() -> void:
	for key: float in _sheets:
		_sheets[key]["sheet"].queue_free()
		_sheets[key]["far"].queue_free()
	_sheets.clear()
	_fish.clear()
	queue_redraw()
	_looked_from = INF


## What wades in the water this frame: each a Vector3 of where it is (metres along the ground), how fast it
## goes (m/s) and how deep below the surface it reaches (m); `delta` since the last telling. Call every
## frame, with none when nothing wades: what was pushed up dies away over a moment, it does not vanish.
func waded(by: Array[Vector3], delta: float) -> void:
	var busy := false
	for n in WADERS:
		var was := _waders[n]
		if n < by.size():
			_waders[n] = Vector4(by[n].x, lerpf(was.y, by[n].y, minf(4.0 * delta, 1.0)) if was.w > 0.0 else by[n].y, by[n].z, minf(was.w + 3.0 * delta, 1.0))
		else:
			_waders[n] = Vector4(was.x, was.y, was.z, maxf(was.w - SETTLES * delta, 0.0))
		busy = busy or _waders[n].w > 0.0 or was.w > 0.0
	if not busy:
		return
	for key: float in _sheets:
		var told := PackedVector4Array()
		for wader in _waders:
			told.append(Vector4(wader.x - key, wader.y, wader.z, wader.w))
		for which: String in ["sheet", "far"]:
			(_sheets[key][which].material as ShaderMaterial).set_shader_parameter("waders", told)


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
		deepest = maxf(deepest, pool["level"] - _ground.height(x))
		x += DEPTH_STEP
	var deep := minf(snappedf(deepest + DEPTH_SPARE + 0.5, 1.0), DEPTH_DRAWN)
	if is_equal_approx(deep, entry["deep"]):
		return
	entry["deep"] = deep
	var width: float = (pool["to"] - pool["from"]) * ViewSpace.PIXELS_PER_METRE
	var shape := PackedVector2Array([Vector2.ZERO, Vector2(width, 0.0), Vector2(width, (RISE + deep) * ViewSpace.PIXELS_PER_METRE), Vector2(0.0, (RISE + deep) * ViewSpace.PIXELS_PER_METRE)])
	entry["sheet"].polygon = shape
	entry["far"].polygon = shape


func _sheet(pool: Dictionary, far: bool) -> Polygon2D:
	var look: Array = LOOKS["flood"] if pool.get("flood", false) else LOOKS.get(_ground.floor_about(0.5 * (pool["from"] + pool["to"])), LOOKS[""])
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("shallow", Color(String(look[0])))
	material.set_shader_parameter("deep", Color(String(look[1])))
	material.set_shader_parameter("cloudy", look[2])
	material.set_shader_parameter("per_m", ViewSpace.PIXELS_PER_METRE)
	material.set_shader_parameter("rise", RISE)
	material.set_shader_parameter("far", 1.0 if far else 0.0)
	material.set_shader_parameter("shafts", _shafts)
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
		var room: float = pool["level"] - _ground.height(x)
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
		if ahead < pool["from"] or ahead > pool["to"] or pool["level"] - _ground.height(ahead) < 0.8 * FISH_LEAST:
			fish["way"] = -fish["way"]   # the water ends or shoals before it: it turns about
			fish["dart"] = minf(fish["dart"], 0.2)
		else:
			fish["x"] = next
		var room: float = pool["level"] - _ground.height(fish["x"])
		fish["beat"] += delta * (3.0 + 9.0 * pace)
		var wants := clampf(fish["keeps"] * room + 0.04 * sin(0.2 * fish["beat"]), 0.1, maxf(room - 0.1, 0.1))
		fish["down"] = lerpf(fish["down"], wants, minf(1.5 * delta, 1.0))
	queue_redraw()


# The fish, under the near sheet of their water: the murk is over them as it is over a wheel.
func _draw() -> void:
	for fish in _fish:
		var size: float = fish["long"] * ViewSpace.PIXELS_PER_METRE
		var wag := 0.07 * sin(fish["beat"])
		draw_set_transform(_space.point(fish["x"], fish["pool"]["level"] - fish["down"]), 0.0, Vector2(fish["way"] * size, size))
		var back := Color(FISH_BACK, fish["seen"])
		var body := PackedVector2Array(FISH_BODY)
		body[4].y += 0.5 * wag
		body[5].y += 0.5 * wag
		draw_colored_polygon(PackedVector2Array([Vector2(-0.3, 0.5 * wag), Vector2(-0.5, -0.13 + wag), Vector2(-0.45, wag), Vector2(-0.5, 0.13 + wag)]), back)
		draw_colored_polygon(PackedVector2Array([Vector2(0.12, -0.13), Vector2(-0.06, -0.23), Vector2(-0.16, -0.1)]), back)
		draw_colored_polygon(body, back)
		draw_colored_polygon(PackedVector2Array([Vector2(0.46, 0.02), body[5], body[6], body[7], body[8]]), Color(FISH_BELLY, 0.85 * fish["seen"]))
	draw_set_transform(Vector2.ZERO)
