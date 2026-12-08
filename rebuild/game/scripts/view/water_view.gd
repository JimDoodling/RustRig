class_name WaterView
extends Node2D
## Standing water: a sheet for each pool near the eye, from its surface down. It is drawn over the rig and under the
## ground, so wheels wade into it and the bed hides what is below.

const SHADER := preload("res://shaders/water.gdshader")
const DEPTH_DRAWN := 12.0  # metres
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
var _sheets := {}          # the sheets there are, by where each one's pool begins: { pool, sheet }
var _looked_from := INF


func setup(space: ViewSpace, ground: GroundSource) -> void:
	_space = space
	_ground = ground
	space.origin_moved.connect(_place)


## Show the water about x: call every frame with where the eye is.
func show_about(x: float) -> void:
	if absf(x - _looked_from) < LOOK_AGAIN:
		return
	_looked_from = x
	var wanted := {}
	for pool in _ground.pools_between(x - REACH, x + REACH):
		wanted[pool["from"]] = true
		if not _sheets.has(pool["from"]):
			_sheets[pool["from"]] = { "pool": pool, "sheet": _sheet(pool) }
	for key: float in _sheets.keys():
		if not wanted.has(key):
			_sheets[key]["sheet"].queue_free()
			_sheets.erase(key)
	_place()


## The ground has been laid again: its pools may stand differently.
func forget() -> void:
	for key: float in _sheets:
		_sheets[key]["sheet"].queue_free()
	_sheets.clear()
	_looked_from = INF


func _sheet(pool: Dictionary) -> Polygon2D:
	var look: Array = LOOKS["flood"] if pool.get("flood", false) else LOOKS.get(_ground.floor_about(0.5 * (pool["from"] + pool["to"])), LOOKS[""])
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("shallow", Color(String(look[0])))
	material.set_shader_parameter("deep", Color(String(look[1])))
	material.set_shader_parameter("cloudy", look[2])
	material.set_shader_parameter("per_m", ViewSpace.PIXELS_PER_METRE)
	var width: float = (pool["to"] - pool["from"]) * ViewSpace.PIXELS_PER_METRE
	var sheet := Polygon2D.new()
	sheet.polygon = PackedVector2Array([Vector2.ZERO, Vector2(width, 0.0), Vector2(width, DEPTH_DRAWN * ViewSpace.PIXELS_PER_METRE), Vector2(0.0, DEPTH_DRAWN * ViewSpace.PIXELS_PER_METRE)])
	sheet.material = material
	add_child(sheet)
	return sheet


func _place() -> void:
	for key: float in _sheets:
		var pool: Dictionary = _sheets[key]["pool"]
		_sheets[key]["sheet"].position = _space.point(pool["from"], pool["level"])
