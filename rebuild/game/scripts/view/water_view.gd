class_name WaterView
extends Node2D
## Standing water: one sheet per pool, from its surface down. It is drawn over the rig and under the
## ground, so wheels wade into it and the bed hides what is below.

const SHADER := preload("res://shaders/water.gdshader")
const DEPTH_DRAWN := 6.0  # metres

var _space: ViewSpace
var _pools: Array[Dictionary] = []
var _sheets: Array[Polygon2D] = []


func setup(space: ViewSpace, pools: Array[Dictionary]) -> void:
	_space = space
	_pools = pools
	var material := ShaderMaterial.new()
	material.shader = SHADER
	for pool in pools:
		var width: float = (pool["to"] - pool["from"]) * ViewSpace.PIXELS_PER_METRE
		var sheet := Polygon2D.new()
		sheet.polygon = PackedVector2Array([Vector2.ZERO, Vector2(width, 0.0), Vector2(width, DEPTH_DRAWN * ViewSpace.PIXELS_PER_METRE), Vector2(0.0, DEPTH_DRAWN * ViewSpace.PIXELS_PER_METRE)])
		sheet.uv = PackedVector2Array([Vector2.ZERO, Vector2(pool["to"] - pool["from"], 0.0), Vector2(pool["to"] - pool["from"], DEPTH_DRAWN), Vector2(0.0, DEPTH_DRAWN)])
		sheet.material = material
		add_child(sheet)
		_sheets.append(sheet)
	space.origin_moved.connect(_place)
	_place()


func _place() -> void:
	for i in _pools.size():
		_sheets[i].position = _space.point(_pools[i]["from"], _pools[i]["level"])
