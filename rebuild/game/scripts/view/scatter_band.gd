class_name ScatterBand
extends Node2D
## The plants, rocks and mounds standing on one band of the land beside the route: the ground between
## one strip of the backdrop and the next strip nearer the eye. The band is cut into cells along the
## route; each cell that has anything standing in it is one batch, drawn in one go (a MultiMesh).
## The backdrop puts the band among its strips so that nearer land hides what stands behind it.

const LAYERED_WITHIN_M := 40.0   # only bands nearer than this are drawn in layers: further out a plant is small and
                                 # its neighbours hardly overlap, and each layer is one more batch to draw a cell in
const LAYERS := 2   # how many steps far to near the things of a band are drawn in (see _init)
const EVERYWHERE := AABB(Vector3(-1e7, -1e7, -1.0), Vector3(2e7, 2e7, 2.0))   # a batch is never thought off screen

var wide := 16.0   # metres along the route one cell covers
var _cells := {}   # cell number -> its batches, one for each layer with anything in it (empty where nothing stands)
var _square: Mesh
var _layers: Array[Node2D] = []   # far to near: each cell's things go in the layer of how far back they stand
var _near_out := 0.0              # metres out from the route to this band's near edge,
var _far_out := 0.0               # and to its far edge (both 0: one layer, as for buildings)


## near_out, far_out: how far out from the route the band reaches. A big tree's crown reaches over the cells
## beside its own, and a cell is drawn whole, so the things in a band are drawn in LAYERS by how far back
## they stand, every cell's far ones before any cell's near ones: no shrub further back is drawn over a
## nearer tree's crown from the next cell (Jim's F2 of 2026-12-11 4:26 PM, "this orange tree is layered wrong").
func _init(cell_wide: float, look: ShaderMaterial, square: Mesh, near_out: float = 0.0, far_out: float = 0.0) -> void:
	wide = cell_wide
	material = look
	_square = square
	_near_out = near_out
	_far_out = far_out
	for n in (LAYERS if far_out > near_out and near_out < LAYERED_WITHIN_M else 1):
		var layer := Node2D.new()
		layer.use_parent_material = true
		add_child(layer)
		_layers.append(layer)


func has(index: int) -> bool:
	return _cells.has(index)


## Let go of every cell outside from .. to.
func keep(from: int, to: int) -> void:
	var gone := PackedInt32Array()
	for index: int in _cells:
		if index < from or index > to:
			gone.append(index)
	for index in gone:
		_free(index)


## Let go of every cell from `index` on.
func drop_from(index: int) -> void:
	var gone := PackedInt32Array()
	for held: int in _cells:
		if held >= index:
			gone.append(held)
	for held in gone:
		_free(held)


func _free(index: int) -> void:
	for node: MultiMeshInstance2D in _cells[index]:
		node.queue_free()
	_cells.erase(index)


## Take what stands in a cell, as ScatterField.cell gives it (sorted far to near).
func take(index: int, rows: PackedFloat32Array) -> void:
	if _cells.has(index):
		_free(index)
	var batches: Array[MultiMeshInstance2D] = []
	_cells[index] = batches
	var count := rows.size() / ScatterField.ROW
	var from := 0
	for layer in _layers.size():
		# the first row past this layer, by halving (the rows run far to near): no walk over every row
		var to := from
		var past := count
		while to < past:
			var middle := (to + past) / 2
			if _layer_of(rows[middle * ScatterField.ROW + 7]) <= layer:
				to = middle + 1
			else:
				past = middle
		if to > from:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_2D
			batch.use_custom_data = true
			batch.mesh = _square
			batch.instance_count = to - from
			batch.buffer = rows.slice(from * ScatterField.ROW, to * ScatterField.ROW)
			batch.custom_aabb = EVERYWHERE
			var node := MultiMeshInstance2D.new()
			node.multimesh = batch
			node.use_parent_material = true
			_layers[layer].add_child(node)
			batches.append(node)
		from = to
	if from < count:   # (not sorted as expected: the rest in the nearest layer)
		push_warning("ScatterBand: a cell's things were not sorted far to near")


# The layer (0 the furthest back) of a thing standing `out` metres from the route.
func _layer_of(out: float) -> int:
	if _layers.size() == 1:
		return 0
	return clampi(int((_far_out - out) / (_far_out - _near_out) * LAYERS), 0, LAYERS - 1)


## Put every cell where it is seen from x along the route: the shader works in metres from the eye.
func place(x: float) -> void:
	for index: int in _cells:
		for node: MultiMeshInstance2D in _cells[index]:
			node.position.x = index * wide - x


## True if anything stands in the cells held.
func holds_any() -> bool:
	for index: int in _cells:
		if not _cells[index].is_empty():
			return true
	return false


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
	var count := 0
	for node: MultiMeshInstance2D in _cells.get(index, []):
		count += node.multimesh.instance_count
	return count


## How many things stand in the cells held.
func standing() -> int:
	var count := 0
	for index: int in _cells:
		count += standing_in(index)
	return count
