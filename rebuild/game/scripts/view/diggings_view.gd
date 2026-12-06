class_name DiggingsView
extends Node2D
## Draws the diggings over the ground's cut face: one quad per chunk of ground that has been dug in, its
## picture one texel per cell of the dig grid. Redrawn only where and when a cell changes.

const SHADER := preload("res://shaders/diggings.gdshader")
const CELLS := 64   # cells across one chunk of ground

var _front: FrontGround
var _space: ViewSpace
var _ground: GroundView
var _light := PackedVector3Array()
var _dark := PackedVector3Array()
var _chunks: Dictionary[int, Dictionary] = {}  # chunk -> { node, texture, low (the row its bottom edge is at) }
var _stale: Dictionary[int, bool] = {}

@onready var timber: ShoringView = $Timber


func setup(front: FrontGround, space: ViewSpace, ground: GroundView, soils: SoilTable) -> void:
	_front = front
	_space = space
	_ground = ground
	for look in soils.looks:
		var light := Color(String(look["light"]))
		var dark := Color(String(look["dark"]))
		_light.append(Vector3(light.r, light.g, light.b))
		_dark.append(Vector3(dark.r, dark.g, dark.b))
	timber.setup(front.shoring, space)
	front.diggings.changed.connect(_cell_changed)
	space.origin_moved.connect(_place_all)
	for column in front.diggings.columns():   # diggings that were here before the drive began
		_stale[floori(float(column) / CELLS)] = true


## The chunks of ground that have diggings drawn in them.
func chunks() -> Array[int]:
	return _chunks.keys()


func _cell_changed(cell: Vector2i) -> void:
	for across in range(-1, 2):   # a cell at a chunk's edge is in its neighbour's border too
		_stale[floori(float(cell.x + across) / CELLS)] = true


func _process(_delta: float) -> void:
	if not _stale.is_empty():
		for chunk: int in _stale:
			_redraw(chunk)
		_stale.clear()
		timber.show_columns(_columns_drawn())
	# the wall behind is cut off at the driven ground's surface, which is that chunk's to know
	for chunk in _chunks:
		var entry := _chunks[chunk]
		var look := _ground.look_of(chunk)
		var node: MeshInstance2D = entry["node"]
		node.visible = not look.is_empty()
		if node.visible:
			node.material.set_shader_parameter("ground", look["texture"])
			node.material.set_shader_parameter("bottom", entry["low"] * Diggings.CELL - look["base"])


func _columns_drawn() -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	for chunk in _chunks:
		spans.append(Vector2i(chunk * CELLS, chunk * CELLS + CELLS - 1))
	return spans


func _redraw(chunk: int) -> void:
	var diggings := _front.diggings
	var first := chunk * CELLS - 1   # the column of the texture's left border
	var low := 0
	var high := 0
	var any := false
	for column in range(first, first + CELLS + 2):
		if diggings.touched(column):
			var rows := diggings.rows(column)
			low = mini(low, rows.x) if any else rows.x
			high = maxi(high, rows.y) if any else rows.y
			any = true
	if not any:
		return
	low -= 1    # a border below
	high += 2   # the thin top of the ground above a dug cell, and a border
	var image := Image.create_empty(CELLS + 2, high - low + 1, false, Image.FORMAT_RGBA8)
	for column in range(first, first + CELLS + 2):
		if not diggings.touched(column):
			continue
		var rows := diggings.rows(column)
		var ground := _front.surface(Diggings.middle(column))
		for row in range(rows.x - 1, rows.y + 2):
			var cell := Vector2i(column, row)
			var kept := diggings.kept(cell)
			var texel := Color(0.0, 0.0, 0.0)
			if kept == Diggings.OPEN:
				texel.r = 1.0
			elif kept == Diggings.LOOSE:
				texel.g = 1.0
				texel.b = diggings.soil(cell) / 255.0
			elif diggings.kept(cell + Vector2i(0, -1)) != 0 and ground > row * Diggings.CELL:
				texel.r = 1.0   # the thin top of the ground went with the cell under it
			elif diggings.kept(cell + Vector2i(0, 1)) == Diggings.LOOSE and ground < (row + 1) * Diggings.CELL:
				texel.g = 1.0   # dirt lying on the ground lies on it, not a little above it
				texel.b = diggings.soil(cell + Vector2i(0, 1)) / 255.0
			image.set_pixel(column - first, row - low, texel)
	if not _chunks.has(chunk):
		var made := MeshInstance2D.new()
		var material := ShaderMaterial.new()
		material.shader = SHADER
		material.set_shader_parameter("soil_light", _light)
		material.set_shader_parameter("soil_dark", _dark)
		material.set_shader_parameter("cell", Diggings.CELL)
		material.set_shader_parameter("column_width", RigSim.column_width())
		made.material = material
		made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(made)
		move_child(made, 0)   # under the timber
		_chunks[chunk] = { "node": made, "texture": null, "low": low, "rows": 0 }
	var entry := _chunks[chunk]
	var node: MeshInstance2D = entry["node"]
	if entry["texture"] == null or entry["rows"] != image.get_height() or entry["low"] != low:
		entry["texture"] = ImageTexture.create_from_image(image)
		entry["rows"] = image.get_height()
		entry["low"] = low
		node.texture = entry["texture"]
		node.mesh = _quad(image.get_height())
		node.material.set_shader_parameter("pattern_origin", Vector2(posmod(chunk, 512) * CELLS * Diggings.CELL, low * Diggings.CELL))
		_place(chunk)
	else:
		entry["texture"].update(image)


func _place(chunk: int) -> void:
	var entry := _chunks[chunk]
	entry["node"].position = _space.point((chunk * CELLS - 1) * Diggings.CELL, entry["low"] * Diggings.CELL)


func _place_all() -> void:
	for chunk in _chunks:
		_place(chunk)
	timber.queue_redraw()


# A rectangle over the chunk's own cells (the border is left out), `rows` texels tall with its borders.
# Its UVs are in cells from the texture's bottom-left corner.
func _quad(rows: int) -> ArrayMesh:
	var px := Diggings.CELL * ViewSpace.PIXELS_PER_METRE
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([
		Vector2(px, -(rows - 1) * px), Vector2((CELLS + 1) * px, -(rows - 1) * px), Vector2((CELLS + 1) * px, -px), Vector2(px, -px)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(1.0, rows - 1.0), Vector2(CELLS + 1.0, rows - 1.0), Vector2(CELLS + 1.0, 1.0), Vector2(1.0, 1.0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
