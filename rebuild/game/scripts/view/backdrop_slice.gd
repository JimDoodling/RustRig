class_name BackdropSlice
extends MeshInstance2D
## The land at one distance to the left of the route: a strip from its skyline down, read off the map as
## the drive goes by. Its own units are game metres: x along the route from its first reading, y down from
## the sea's level, so the backdrop only has to move and scale it. The readings also go to the backdrop's
## shared picture, where the strip behind this one looks them up.

const SHADER := preload("res://shaders/backdrop.gdshader")
const SPARE := 8           # readings kept past each end of what is asked for, so most frames read nothing
const SLOPE_OVER := 0.25   # the slope away from the eye is measured over this share of a map pixel
const STONES_WITHIN := 800.0   # metres out: further than this a stone is far too small to see, and none are looked for
const STONE_TINT_LEAST := 0.25 # a stone can be this much darker than the land it lies on,
const STONE_TINT_MOST := 3.0   # or this much lighter
const SHORE_FROM := 0.3        # where the map is this much water (MapData.wet_at) the land begins to come down to it;
const SHORE := MapData.SHORE   # from this much on it is water: level, and nothing lies or grows on it
const ICE := Color(0.62, 0.74, 0.8)   # water frozen over, bare of snow
const WATER := -1.0            # what a reading's share of stones says where it is water
static var _snow_floor := Flora.FLOORS.find("snow")   # the floor lying snow is
static var _leaves_floor := Flora.FLOORS.find("leaves")   # and the floors of fallen leaves and needles
static var _litter_floor := Flora.FLOORS.find("litter")
static var _needles_floor := Flora.FLOORS.find("needles")

var out := 0.0       # game metres to the left of the route
var spacing := 1.0   # game metres between readings
const FLOOR_BLEND_M := 25.0   # game metres over which one kind of floor fades out where another begins
var lowest := 0.0    # the smooth skyline's lowest point among the readings held
var shapes := 0.0    # share of the driven ground's small shapes the land has at this distance, 0..1
var sunk := 0.0      # metres the strip is drawn below where the map has it: see Backdrop.start_below
var _land: LandBeside
var _light: LandLight
var _most := 0       # readings a row of the shared picture has room for
var _lost := 0.0     # share of the land's colour gone to the haze at this distance
var _drop := 0.0     # how far the curve of the earth has dropped the land at this distance
var _depth := 0.0    # how far below its skyline the strip's mesh goes (the shader then sets its real lower edge)
var _room := 0.0     # how far above its smooth skyline the mesh stands, for the shapes the shader adds
var _first := 0      # the first reading held is at x = _first * spacing
var _heights := PackedFloat32Array()  # as seen
var _back := PackedFloat32Array()     # rise per metre going away from the eye
var _ground := PackedColorArray()     # the land's own colour
var _heading := PackedVector2Array()  # the way the route runs past each reading (east, north)
var _lit := PackedColorArray()        # the colour each reading shows
var _stony := PackedColorArray()      # r: the share of the ground under loose stones, or WATER; g, b, a: their colour over the land's own
var _floor := PackedColorArray()      # r: the kind of floor the country has there (Flora.FLOORS); g: how strongly
var _floor_tint := PackedColorArray() # its things' colour over the land's own
var _flora: Flora                     # says where stones lie; null if nothing does


func _init(land: LandBeside, light: LandLight, out_m: float, spacing_m: float, depth_m: float, most: int, look: Texture2D, lie: Texture2D, shapes_share: float, flora: Flora, stones: Texture2D) -> void:
	_land = land
	_light = light
	out = out_m
	spacing = spacing_m
	_depth = depth_m
	_most = most
	shapes = shapes_share
	_lost = light.hazed(land.real_km(out))
	_drop = land.drop(out)
	_flora = flora if out <= STONES_WITHIN else null
	var shader_material := ShaderMaterial.new()
	shader_material.shader = SHADER
	shader_material.set_shader_parameter("land", look)
	shader_material.set_shader_parameter("shapes", lie)
	shader_material.set_shader_parameter("stones", stones)
	shader_material.set_shader_parameter("haze_per_m", 1.0 / land.out_at(light.haze_km))
	shader_material.set_shader_parameter("shade", light.shade)
	material = shader_material
	mesh = ArrayMesh.new()


## Where the first reading held is, along the route.
func start_x() -> float:
	return _first * spacing


## Hold readings from x0 to x1 along the route at least. Reads the map only where it has not been read.
## True if the readings changed.
func hold(x0: float, x1: float) -> bool:
	var from := floori(x0 / spacing)
	var to := ceili(x1 / spacing)
	if from >= _first and to < _first + _heights.size():
		return false
	var spare := clampi((_most - (to - from + 1)) / 2, 0, SPARE)
	from -= spare
	to = mini(to + spare, from + _most - 1)
	var count := to - from + 1
	var heights := PackedFloat32Array()
	var back := PackedFloat32Array()
	var ground := PackedColorArray()
	var heading := PackedVector2Array()
	var stony := PackedColorArray()
	var grows := PackedFloat32Array()
	heights.resize(count)
	back.resize(count)
	ground.resize(count)
	heading.resize(count)
	stony.resize(count)
	var lies := PackedColorArray()
	var lies_tint := PackedColorArray()
	lies.resize(count)
	lies_tint.resize(count)
	grows.resize(Flora.LOOK_ROOM)
	var step := _land.grain * SLOPE_OVER
	for k in count:
		var had := from + k - _first
		if had >= 0 and had < _heights.size():
			heights[k] = _heights[had]
			back[k] = _back[had]
			ground[k] = _ground[had]
			heading[k] = _heading[had]
			stony[k] = _stony[had]
			lies[k] = _floor[had]
			lies_tint[k] = _floor_tint[had]
			continue
		var x := (from + k) * spacing
		var at := _land.place(x, out)
		var beyond := _land.place(x, out + step)
		var height := _land.height(at[0], at[1])
		var rises := (_land.height(beyond[0], beyond[1]) - height) / step
		var wet := _land.wet(at[0], at[1])
		if wet > SHORE_FROM:
			# water stands level: the land comes down to it at its edge, and from there on it is the water's own height
			var is_water := smoothstep(SHORE_FROM, SHORE, wet)
			height = lerpf(height, _land.water_level(at[0], at[1], x, out), is_water)
			rises *= 1.0 - is_water
		heights[k] = height - _drop
		back[k] = rises
		ground[k] = _land.bank_colour(at[0], at[1]) if wet > 0.0 and wet < SHORE else _land.colour(at[0], at[1])
		var season := _land.season(at[0], at[1], height) if wet < SHORE else Vector2.ZERO   # snow whitens the land, the wet season darkens it
		var iced := false
		if wet >= SHORE:   # water frozen over is ice, with what snow has fallen lying on it: land to look at, level
			var on := _land.on_things(at[0], at[1], height)
			iced = on.y >= RouteGround.FREEZES
			if iced:
				ground[k] = ICE.lerp(Color.WHITE, clampf(on.x * 1.5, 0.0, 0.9))
		if season != Vector2.ZERO:
			ground[k] = Seasons.dressed(ground[k], season)
		heading[k] = Vector2(at[2], at[3])
		var stand := _flora.look(at[0], at[1], grows) if _flora != null and wet < SHORE else -1
		stony[k] = _stones_of(stand, ground[k]) if wet < SHORE else Color(0.0, 1.0, 1.0, 1.0) if iced else Color(WATER, 1.0, 1.0, 1.0)
		lies[k] = Color(_flora.floor_kind[stand], _flora.floor_much[stand], 0.0) if stand >= 0 else Color(0.0, 0.0, 0.0)
		lies_tint[k] = _over(_flora.floor_colour[stand], ground[k]) if stand >= 0 else Color.WHITE
		if stand >= 0:
			_what_lies(lies, lies_tint, k, stand, at, height, ground[k])
		if season.x >= 0.5:   # under snow the floor is snow, not the country's own litter and grass
			lies[k] = Color(_snow_floor, maxf(lies[k].g, season.x), 0.0)
			lies_tint[k] = Color.WHITE
	_first = from
	_heights = heights
	_back = back
	_ground = ground
	_heading = heading
	_stony = stony
	_floor = lies
	_floor_tint = lies_tint
	_build()
	return true


## The land from x on along the route is other land than it was: the readings there are let go, and
## hold() reads them again.
func forget_from(x: float) -> void:
	var kept := clampi(floori((x - _land.bends_before(out)) / spacing) - _first, 0, _heights.size())
	if kept == _heights.size():
		return
	_heights.resize(kept)
	_back.resize(kept)
	_ground.resize(kept)
	_heading.resize(kept)
	_stony.resize(kept)
	_floor.resize(kept)
	_floor_tint.resize(kept)


# The loose stones a stand has on its ground: how much of it they cover, and their colour as a share of
# the land's own (so the land's light and haze fall on them too). stand: -1 for none.
func _stones_of(stand: int, land_colour: Color) -> Color:
	if stand < 0 or _flora.stone_cover[stand] <= 0.0:
		return Color(0.0, 1.0, 1.0, 1.0)
	var over := _over(_flora.stone_colour[stand], land_colour)
	return Color(_flora.stone_cover[stand], over.r, over.g, over.b)


# A thing's colour as a share of the colour of the land it lies on.
static func _over(thing: Color, land_colour: Color) -> Color:
	return Color(clampf(thing.r / maxf(land_colour.r, 0.02), STONE_TINT_LEAST, STONE_TINT_MOST),
			clampf(thing.g / maxf(land_colour.g, 0.02), STONE_TINT_LEAST, STONE_TINT_MOST),
			clampf(thing.b / maxf(land_colour.b, 0.02), STONE_TINT_LEAST, STONE_TINT_MOST))


## Draw the strip this many metres lower than the map has it.
func sink(by: float) -> void:
	if by == sunk:
		return
	sunk = by
	if not _heights.is_empty():
		_build()


## Put the readings in a row of the shared picture's numbers, starting at `at`: height, then colour.
func write_row(numbers: PackedFloat32Array, at: int) -> void:
	for k in _heights.size():
		var colour := _lit[k]
		numbers[at] = _heights[k] - sunk
		numbers[at + 1] = colour.r
		numbers[at + 2] = colour.g
		numbers[at + 3] = colour.b
		at += 4


# What has fallen from the stand's own trees on its floor (Flora.stand_shed, stand_needles): under broadleaves
# with conifers among them, needles among the leaves, and under conifers with broadleaves, leaves among the needles
# (lies.b); and in autumn, under the trees that shed their leaves, more leaves and fresh, in their autumn colour.
func _what_lies(lies: PackedColorArray, lies_tint: PackedColorArray, k: int, stand: int, at: PackedFloat64Array, height: float, land: Color) -> void:
	var kind := int(lies[k].r)
	if kind == _leaves_floor or kind == _litter_floor:
		lies[k].b = _flora.stand_needles[stand]
		var fresh := _land.fallen(at[0], at[1], height) * _flora.stand_shed[stand]
		if fresh > 0.01:
			lies[k].g = minf(1.0, lies[k].g * (1.0 + 0.8 * fresh) + 0.25 * fresh)
			lies_tint[k] = lies_tint[k].lerp(_over(_flora.stand_autumn[stand], land), 0.7 * fresh)
	elif kind == _needles_floor:
		lies[k].b = _flora.stand_shed[stand]


## Put the stones at each reading in a row of the shared stones picture's numbers, starting at `at`, and
## the floor and its colour in the rows starting at `floor_at` and `tint_at`.
func write_stones(numbers: PackedFloat32Array, at: int, floor_at: int, tint_at: int) -> void:
	for k in _stony.size():
		var stony := _stony[k]
		numbers[at] = stony.r
		numbers[at + 1] = stony.g
		numbers[at + 2] = stony.b
		numbers[at + 3] = stony.a
		numbers[floor_at] = _floor[k].r
		numbers[floor_at + 1] = _floor[k].g * _floor_edge(k)
		numbers[floor_at + 2] = _floor[k].b
		numbers[tint_at] = _floor_tint[k].r
		numbers[tint_at + 1] = _floor_tint[k].g
		numbers[tint_at + 2] = _floor_tint[k].b
		at += 4
		floor_at += 4
		tint_at += 4


# Where the country's floor changes kind (leaf litter to sand, say), each floor fades out toward the edge over
# FLOOR_BLEND_M, so one runs into the next through the land's own colour, not along a hard line (Jim's F2 of
# 2026-12-11 4:35 PM, "blend the transition in biomes"). 1 away from any edge.
func _floor_edge(k: int) -> float:
	var kind := int(_floor[k].r + 0.5)
	var reach := mini(ceili(FLOOR_BLEND_M / spacing), 24)
	for d in range(1, reach + 1):
		for side in [k - d, k + d]:
			if side >= 0 and side < _floor.size() and int(_floor[side].r + 0.5) != kind:
				return smoothstep(0.0, 1.0, (float(d) - 0.5) / reach)
	return 1.0


## How far the driven ground's shapes can wander along the route for each metre out from the drive.
func let_shapes_wander(per_metre: float) -> void:
	var shader_material: ShaderMaterial = material
	shader_material.set_shader_parameter("wander", per_metre)


## Tell the shader where things stand this frame: see shaders/backdrop.gdshader.
func show_from(strip: Vector4, nearer: Vector4, eye: Vector4, lie: Vector4, sun_along: float) -> void:
	var shader_material: ShaderMaterial = material
	shader_material.set_shader_parameter("strip", strip)
	shader_material.set_shader_parameter("nearer", nearer)
	shader_material.set_shader_parameter("eye", eye)
	shader_material.set_shader_parameter("lie", lie)
	shader_material.set_shader_parameter("sun_along", sun_along)


## Leave room above the smooth skyline for shapes that can stand `tallest` high where they are whole. Gives the room left.
func make_room(tallest: float) -> float:
	_room = tallest * shapes
	if not _heights.is_empty():
		_build()
	return _room


## The next strip nearer the eye can lie this far under its smooth skyline: this strip is drawn down to there.
func leave_below(metres: float) -> void:
	var shader_material: ShaderMaterial = material
	shader_material.set_shader_parameter("below", metres)


## The lowest the true skyline can be among the readings held.
func lowest_shaped() -> float:
	return lowest - _room


func _build() -> void:
	var count := _heights.size()
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.resize(count * 2)
	uvs.resize(count * 2)
	indices.resize((count - 1) * 6)
	_lit.resize(count)
	lowest = INF
	for k in count:
		lowest = minf(lowest, _heights[k] - sunk)
	for k in count:
		var before := maxi(k - 1, 0)
		var after := mini(k + 1, count - 1)
		var along := (_heights[after] - _heights[before]) / ((after - before) * spacing)
		_lit[k] = _light.lit(_ground[k], along, _back[k], _heading[k], _lost)
		var height := _heights[k] - sunk
		vertices[k * 2] = Vector2(k * spacing, -height - _room)
		vertices[k * 2 + 1] = Vector2(k * spacing, _depth - lowest)
		uvs[k * 2] = Vector2(height, 0.0)
		uvs[k * 2 + 1] = Vector2(height, 1.0)
	for k in count - 1:
		var corner := k * 2
		var at := k * 6
		indices[at] = corner
		indices[at + 1] = corner + 2
		indices[at + 2] = corner + 1
		indices[at + 3] = corner + 1
		indices[at + 4] = corner + 2
		indices[at + 5] = corner + 3
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var strip: ArrayMesh = mesh
	strip.clear_surfaces()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
