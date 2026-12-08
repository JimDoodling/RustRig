class_name ScatterBand
extends Node2D
## The plants, rocks and mounds standing on one band of the land beside the route: the ground between
## one strip of the backdrop and the next strip nearer the eye. The band is cut into cells along the
## route; each cell that has anything standing in it is one batch, drawn in one go (a MultiMesh).
## The backdrop puts the band among its strips so that nearer land hides what stands behind it.

const EVERYWHERE := AABB(Vector3(-1e7, -1e7, -1.0), Vector3(2e7, 2e7, 2.0))   # a batch is never thought off screen

var wide := 16.0   # metres along the route one cell covers
var _cells := {}   # cell number -> its batch, or null where nothing stands
var _square: Mesh


func _init(cell_wide: float, look: ShaderMaterial, square: Mesh) -> void:
	wide = cell_wide
	material = look
	_square = square


func has(index: int) -> bool:
	return _cells.has(index)


## Let go of every cell outside from .. to.
func keep(from: int, to: int) -> void:
	var gone := PackedInt32Array()
	for index: int in _cells:
		if index < from or index > to:
			gone.append(index)
	for index in gone:
		if _cells[index] != null:
			_cells[index].queue_free()
		_cells.erase(index)


## Let go of every cell from `index` on.
func drop_from(index: int) -> void:
	var gone := PackedInt32Array()
	for held: int in _cells:
		if held >= index:
			gone.append(held)
	for held in gone:
		if _cells[held] != null:
			_cells[held].queue_free()
		_cells.erase(held)


## Take what stands in a cell, as ScatterField.cell gives it.
func take(index: int, rows: PackedFloat32Array) -> void:
	if _cells.get(index) != null:
		_cells[index].queue_free()
	if rows.is_empty():
		_cells[index] = null
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.use_custom_data = true
	batch.mesh = _square
	batch.instance_count = rows.size() / ScatterField.ROW
	batch.buffer = rows
	batch.custom_aabb = EVERYWHERE
	var node := MultiMeshInstance2D.new()
	node.multimesh = batch
	node.use_parent_material = true
	add_child(node)
	_cells[index] = node


## Put every cell where it is seen from x along the route: the shader works in metres from the eye.
func place(x: float) -> void:
	for index: int in _cells:
		var node: MultiMeshInstance2D = _cells[index]
		if node != null:
			node.position.x = index * wide - x


## True if anything stands in the cells held.
func holds_any() -> bool:
	return get_child_count() > 0


## Tell the shader where things stand this frame, as the backdrop tells the strip behind this band.
func show_from(strip: Vector4, nearer: Vector4, eye: Vector4, lie: Vector4, screen: Vector2, per_m: float) -> void:
	var look: ShaderMaterial = material
	look.set_shader_parameter("strip", strip)
	look.set_shader_parameter("nearer", nearer)
	look.set_shader_parameter("eye", eye)
	look.set_shader_parameter("lie", lie)
	look.set_shader_parameter("screen", screen)
	look.set_shader_parameter("per_m", per_m)


## How many things stand in one cell; 0 if it is not held.
func standing_in(index: int) -> int:
	var node: MultiMeshInstance2D = _cells.get(index)
	return 0 if node == null else node.multimesh.instance_count


## How many things stand in the cells held.
func standing() -> int:
	var count := 0
	for index: int in _cells:
		if _cells[index] != null:
			count += _cells[index].multimesh.instance_count
	return count
