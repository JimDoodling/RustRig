class_name GroundView
extends Node2D
## Draws the ground, one textured quad per physics chunk. The picture is the physics' own layer data,
## so a rut, a dug hole or a pile of thrown sand shows the moment it exists.

const SHADER := preload("res://shaders/ground.gdshader")
const PATTERNS := { "packed": 0, "blocks": 1, "grains": 2, "wet": 3, "pebbles": 4, "none": 5, "ropes": 6, "clinker": 7 }
const DEPTH_DRAWN := 40.0     # metres of ground drawn below a chunk's lowest point
const HEADROOM := 1.5         # metres above its highest point (room for soil to pile up before a rebuild)
const PATTERN_REPEAT := 512   # chunks before the soil pattern repeats (keeps its numbers small and sharp)
const LAND_FADES_M := 4.0     # metres over which the land's colour fades out of the ground toward where it ends
const LAND_EVERY := 16        # columns between the places the map's colour is read at for a chunk
const MOST_PIECES := 40       # rocks and logs drawn on one chunk at most (shaders/ground.gdshader reads them one by one)
const PIECE_TEXELS := 17
const PIECE_MARKS: Array[String] = ["lichen", "moss", "varnish", "speckle", "bands", "holes", "hollow", "bark"]

var _sim: RigSim
var _space: ViewSpace
var _stream: GroundStream
var _light := PackedVector3Array()
var _dark := PackedVector3Array()
var _style := PackedVector2Array()
var _soft_paler := PackedFloat32Array()   # 1 for a soil whose soft patches are drawn paler, 0 for one whose are drawn darker
var _chunks: Dictionary[int, Dictionary] = {}  # chunk -> { node, texture, base, low, high }


func setup(sim: RigSim, space: ViewSpace, stream: GroundStream, soils: SoilTable) -> void:
	_sim = sim
	_space = space
	_stream = stream
	for look in soils.looks:
		var light := Color(String(look["light"]))
		var dark := Color(String(look["dark"]))
		_light.append(Vector3(light.r, light.g, light.b))
		_dark.append(Vector3(dark.r, dark.g, dark.b))
		_style.append(Vector2(PATTERNS[look["pattern"]], look["grain_m"]))
		_soft_paler.append(1.0 if look.get("soft_patches", "darker") == "paler" else 0.0)
	stream.chunk_loaded.connect(_show_chunk)
	stream.chunk_dropped.connect(_hide_chunk)
	space.origin_moved.connect(_place_all)
	for chunk in stream.loaded_chunks():
		_show_chunk(chunk)


func _process(_delta: float) -> void:
	Prof.start()
	for chunk in _sim.take_changed_chunks():
		if _chunks.has(chunk) and Prof.without != "ruts":
			_refresh(chunk)
	Prof.mark("ruts redrawn")


## What a chunk of ground is drawn from, for a view that must know where its surface is:
## { texture, base (height in metres that the texture's heights are above) }. Empty if the chunk is not shown.
func look_of(chunk: int) -> Dictionary:
	if not _chunks.has(chunk) or _chunks[chunk]["texture"] == null:
		return {}
	return { "texture": _chunks[chunk]["texture"], "base": _chunks[chunk]["base"] }


func _show_chunk(chunk: int) -> void:
	if Prof.without == "new ground":
		return
	var node := MeshInstance2D.new()
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("soil_light", _light)
	material.set_shader_parameter("soil_dark", _dark)
	material.set_shader_parameter("soil_style", _style)
	material.set_shader_parameter("soil_soft_paler", _soft_paler)
	material.set_shader_parameter("column_width", RigSim.column_width())
	node.material = material
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # for a lamp's light on it, which is a smooth picture; the shader reads the chunk's own texels one by one whatever this says
	add_child(node)
	_chunks[chunk] = { "node": node, "texture": null, "base": 0.0, "low": INF, "high": -INF }
	_colour_as_the_land(chunk)
	_lay_pieces(chunk)
	_refresh(chunk)


## The ground has been laid again (retuned from the tuning panel): its top is the land's colour from where it lies now.
func relay() -> void:
	for chunk in _chunks:
		_colour_as_the_land(chunk)
		_lay_pieces(chunk)


# The rocks and logs lying on a chunk, handed to the shader: each its place, its look and its outline.
func _lay_pieces(chunk: int) -> void:
	var material: ShaderMaterial = _chunks[chunk]["node"].material
	var left := chunk * _stream.chunk_width()
	var found := _stream.rubble_between(left - 0.5, left + _stream.chunk_width() + 0.5)
	if found.is_empty():
		material.set_shader_parameter("piece_count", 0)
		return
	var count := mini(found.size(), MOST_PIECES)
	var numbers := PackedFloat32Array()
	numbers.resize(PIECE_TEXELS * 4 * count)
	for n in count:
		var piece: Dictionary = found[n]
		var f := Rubble.family(piece["family"])
		var light := Color(String(f["light"]))
		var dark := Color(String(f["dark"]))
		var jitter: float = 0.9 + 0.2 * piece["seed"]   # no two quite the same colour
		var row := PackedFloat32Array([piece["x"] - left, piece["base"] + piece["foot"], piece["reach"], piece["form"],
				light.r * jitter, light.g * jitter, light.b * jitter, piece["seed"],
				dark.r * jitter, dark.g * jitter, dark.b * jitter, piece["base"]])
		for mark in PIECE_MARKS:
			row.append(float(f.get(mark, 0.0)))
		row.append_array(piece["radii"])
		for k in row.size():
			numbers[n * PIECE_TEXELS * 4 + k] = row[k]
	var image := Image.create_from_data(PIECE_TEXELS, count, false, Image.FORMAT_RGBAF, numbers.to_byte_array())
	material.set_shader_parameter("pieces", ImageTexture.create_from_image(image))
	material.set_shader_parameter("piece_count", count)


# The top of a chunk has the colour the map has for the land there, down from where the ground was laid:
# the shader is given that colour and that height at every column. (A track is on no map: its soils are
# their own colours.)
func _colour_as_the_land(chunk: int) -> void:
	var material: ShaderMaterial = _chunks[chunk]["node"].material
	var laid := _stream.laid_tops(chunk)
	var columns := RigSim.chunk_columns()
	laid = _lay_under_rubble(chunk, laid)
	var first := _stream.land_colour(chunk * _stream.chunk_width())
	if laid.size() < columns or (first.a <= 0.0 and _stream.land_colour((chunk + 1) * _stream.chunk_width()).a <= 0.0 and _stream.land_colour((chunk + 0.5) * _stream.chunk_width()).a <= 0.0):
		material.set_shader_parameter("land_share", 0.0)
		return
	# the map's colour at every LAND_EVERY columns of the chunk, and for LAND_FADES_M to either side of it:
	# where the land's colour ends (at water's edge, on a bed) it fades out toward there, it is not cut off
	var every := LAND_EVERY * RigSim.column_width()
	var beyond := ceili(LAND_FADES_M / every)
	var count := ceili(float(columns) / LAND_EVERY) + 1
	var read: Array[Color] = []
	for n in range(-beyond, count + beyond):
		read.append(first if n == 0 else _stream.land_colour(chunk * _stream.chunk_width() + n * every))
	var numbers := PackedFloat32Array()
	numbers.resize((columns + 1) * 8)
	for k in columns + 1:
		var along := float(k) / LAND_EVERY
		var start := mini(int(along), count - 2)
		var from := read[start + beyond]
		var to := read[start + 1 + beyond]
		var part := along - start
		var at := k * 4
		# where either end has no colour to give, neither has the ground between: -1 says so
		numbers[at] = lerpf(from.r, to.r, part) if from.a > 0.0 and to.a > 0.0 else -1.0
		numbers[at + 1] = lerpf(from.g, to.g, part)
		numbers[at + 2] = lerpf(from.b, to.b, part)
		numbers[at + 3] = laid[mini(k, columns - 1)] - laid[0]
		# the second row: how much of the land's colour the ground takes there, less the nearer it ends
		var to_the_end := INF
		for n in range(start - beyond, start + beyond + 2):
			if read[n + beyond].a <= 0.0:
				to_the_end = minf(to_the_end, absf(n - along) * every)
		numbers[(columns + 1) * 4 + at] = smoothstep(0.0, LAND_FADES_M, to_the_end - every)
	var image := Image.create_from_data(columns + 1, 2, false, Image.FORMAT_RGBAF, numbers.to_byte_array())
	material.set_shader_parameter("land_tint", ImageTexture.create_from_image(image))
	material.set_shader_parameter("land_from", laid[0])
	material.set_shader_parameter("land_share", 1.0)


# The ground as it was laid, under the rocks and logs lying on it: across each, straight from the ground at
# its one end to the ground at its other (so the land's colour runs on under it, not down the cut face).
func _lay_under_rubble(chunk: int, laid: PackedFloat64Array) -> PackedFloat64Array:
	var width := RigSim.column_width()
	var left := chunk * _stream.chunk_width()
	for piece in _stream.rubble_between(left, left + _stream.chunk_width()):
		var first := floori((piece["x"] - piece["half"] - left) / width) - 1
		var last := ceili((piece["x"] + piece["half"] - left) / width) + 1
		var a := clampi(first, 0, laid.size() - 1)
		var b := clampi(last, 0, laid.size() - 1)
		if b - a < 2:
			continue
		for k in range(a + 1, b):
			laid[k] = minf(laid[k], lerpf(laid[a], laid[b], float(k - a) / (b - a)))
	return laid


func _hide_chunk(chunk: int) -> void:
	if _chunks.has(chunk):
		_chunks[chunk]["node"].queue_free()
		_chunks.erase(chunk)


func _refresh(chunk: int) -> void:
	var entry := _chunks[chunk]
	var pixels := _sim.chunk_pixels(chunk)
	if pixels.is_empty():
		return
	var image := Image.create_from_data(pixels["width"], pixels["height"], false, Image.FORMAT_RGBAF, pixels["data"])
	var node: MeshInstance2D = entry["node"]
	if entry["texture"] == null:
		entry["texture"] = ImageTexture.create_from_image(image)
		node.texture = entry["texture"]
	else:
		entry["texture"].update(image)
	# The quad is rebuilt only when the ground has grown or sunk out of it.
	var base: float = pixels["base"]
	if base != entry["base"] or pixels["lowest"] < entry["low"] or pixels["highest"] > entry["high"] - 0.2:
		entry["base"] = base
		entry["low"] = pixels["lowest"]
		entry["high"] = pixels["highest"] + HEADROOM
		node.mesh = _quad(entry["low"] - DEPTH_DRAWN - base, entry["high"] - base)
		var pattern_x := posmod(chunk, PATTERN_REPEAT) * _stream.chunk_width()
		# heights stay small enough (a few km) to hand the shader as they are, so the pattern joins across chunks
		node.material.set_shader_parameter("pattern_origin", Vector2(pattern_x, base))
		_place(chunk)


func _place(chunk: int) -> void:
	var entry := _chunks[chunk]
	entry["node"].position = _space.point(chunk * _stream.chunk_width(), entry["base"])


func _place_all() -> void:
	for chunk in _chunks:
		_place(chunk)


# A rectangle one chunk wide from `bottom` to `top` metres above the chunk's base.
# Its UVs are (column, metres above base), which is what the shader reads.
func _quad(bottom: float, top: float) -> ArrayMesh:
	var columns := float(RigSim.chunk_columns())
	var right := _stream.chunk_width() * ViewSpace.PIXELS_PER_METRE
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([
		Vector2(0.0, -top * ViewSpace.PIXELS_PER_METRE), Vector2(right, -top * ViewSpace.PIXELS_PER_METRE),
		Vector2(right, -bottom * ViewSpace.PIXELS_PER_METRE), Vector2(0.0, -bottom * ViewSpace.PIXELS_PER_METRE)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.0, top), Vector2(columns, top), Vector2(columns, bottom), Vector2(0.0, bottom)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
