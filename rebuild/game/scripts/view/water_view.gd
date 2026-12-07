class_name WaterView
extends Node2D
## Standing water: one sheet per pool, from its surface down. It is drawn over the rig and under the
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
	"snow": ["8cc7d6", "2f6f8c", 0.2],     # meltwater: pale and clear
}

var _space: ViewSpace
var _pools: Array[Dictionary] = []
var _sheets: Array[Polygon2D] = []


## pools: GroundSource.water. floors: for each pool, the kind of floor the country about it has (a name in Flora.FLOORS).
func setup(space: ViewSpace, pools: Array[Dictionary], floors: PackedStringArray = PackedStringArray()) -> void:
	_space = space
	_pools = pools
	for n in pools.size():
		var pool := pools[n]
		var look: Array = LOOKS.get(floors[n] if n < floors.size() else "", LOOKS[""])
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
		_sheets.append(sheet)
	space.origin_moved.connect(_place)
	_place()


func _place() -> void:
	for i in _pools.size():
		_sheets[i].position = _space.point(_pools[i]["from"], _pools[i]["level"])
