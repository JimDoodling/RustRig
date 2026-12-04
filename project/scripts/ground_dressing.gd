class_name GroundDressing
extends Node2D
## Surface dressing on top of the terrain, in world metres (child of the y-flipped world node): grass tufts, dry
## scrub and loose stones along the real ground surface, picked by what the ground is made of there (reeds on mud,
## grass on soil, scrub on sand, dead stalks through snow, pebbles on bare rock, nothing on salt) and the biome. Each terrain chunk's dressing is built once
## into a mesh (triangles with vertex colours); a small vertex shader sways grass tips, so a frame costs almost
## nothing. main calls invalidate(chunk) when a chunk is rebuilt, so digging removes the dressing there.
## Rendering only.

const STEP := 0.1             # metres between surface columns
const CHUNK_W := 8.0          # terrain chunk width in metres (32 cells x 0.25 m)
var main = null
var enabled := true:
	set(v):
		enabled = v
		visible = v
var _chunks := {}             # chunk index -> MeshInstance2D
var _mat: ShaderMaterial

const GRASS := {
	"grassland": [Color("6f7a32"), Color("8a8f3c"), 0.22, 3],
	"forest": [Color("3f5a2a"), Color("566f33"), 0.26, 3],
	"jungle": [Color("3d7a2e"), Color("5d9a38"), 0.34, 4],
	"tundra": [Color("8f977c"), Color("a8ab90"), 0.12, 2],
	"wreck_fields": [Color("6a6a3a"), Color("7d7a44"), 0.14, 1],
}
const SCRUB := ["desert", "salt_flats", "mountains", "volcanic"]
## wet ground (the marsh and swamp backdrops): dense reeds with cattail heads, and shallow puddles in the dips
const WET := {"marsh": [Color("4f6e2a"), Color("8a9a3a"), 0.42, 5], "swamp": [Color("3a5226"), Color("5f7a30"), 0.5, 5]}

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/grass_sway.gdshader")

var _surf := {}               # chunk index -> PackedFloat32Array of column surface heights (NAN = none) it was built on
var _verify := {}             # chunks whose terrain was rebuilt: check their surface before throwing them away

## the terrain chunk was rebuilt. That happens every frame around the rig (fog of the underground being revealed), so
## don't rebuild here: queue a cheap check of the stored surface instead
func invalidate(cx: int) -> void:
	if _chunks.has(cx):
		_verify[cx] = true

## still the same ground? every column's surface point must still be solid with air just above it
func _unchanged(cx: int) -> bool:
	var ys: PackedFloat32Array = _surf.get(cx, PackedFloat32Array())
	var i0 := int(floor(cx * CHUNK_W / STEP))
	for k in ys.size():
		if is_nan(ys[k]):
			continue
		var x := (i0 + k + 0.5) * STEP
		if not main.sim.is_solid(Vector2(x, ys[k] - 0.08)) or main.sim.is_solid(Vector2(x, ys[k] + 0.12)):
			return false
	return true

func _hash(i: int, s: int) -> float:
	var v: float = sin(float(i) * 12.9898 + float(s) * 78.233) * 43758.5453
	return v - floorf(v)

## surface height of column i: walk down from just above the generated surface to the first solid point (NAN: dug)
func _surface(i: int) -> float:
	var x := (i + 0.5) * STEP
	if main.sim.rut_at(x) > 0.03:
		return NAN   # a tyre went over it: the grass is pressed into the rut
	var top: float = main.sim.surface_height(x) + 0.6
	if top - 0.5 < main.sim.water_level(x):
		return NAN   # lake bed: no grass under the water
	var probe := top
	while probe > top - 2.2:
		if main.sim.is_solid(Vector2(x, probe)):
			return probe + 0.04
		probe -= 0.05
	return NAN

func _process(_dt: float) -> void:
	if main == null or not enabled:
		return
	_mat.set_shader_parameter("time", Time.get_ticks_msec() / 1000.0)
	var half_w: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 2.0
	var cam_m: float = main.camera.position.x / main.PPM
	var c0 := int(floor((cam_m - half_w) / CHUNK_W))
	var c1 := int(floor((cam_m + half_w) / CHUNK_W))
	# at most one changed chunk checked a frame; rebuild it only if its ground really changed (dug or built on)
	if not _verify.is_empty():
		var cx: int = _verify.keys()[0]
		_verify.erase(cx)
		if _chunks.has(cx) and not _unchanged(cx):
			_chunks[cx].queue_free()
			_chunks.erase(cx)
	var built := 0
	for cx in range(c0, c1 + 1):
		if not _chunks.has(cx) and built < 2:   # at most two new chunks a frame, like the terrain itself
			_build(cx)
			built += 1
	for cx in _chunks.keys():
		if cx < c0 - 2 or cx > c1 + 2:
			_chunks[cx].queue_free()
			_chunks.erase(cx)
			_surf.erase(cx)
			_verify.erase(cx)

func _build(cx: int) -> void:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()   # uv.y = sway weight (0 at the root, 1 at a grass tip)
	var i0 := int(floor(cx * CHUNK_W / STEP))
	var ys := PackedFloat32Array()
	for i in range(i0, i0 + int(CHUNK_W / STEP)):
		var y := _surface(i)
		ys.append(y)
		if is_nan(y):
			continue
		var x := (i + 0.5) * STEP
		var biome: String = main.sim.biome_at(x)
		var theme: String = SkyView.theme_for(biome, x)
		var gm: String = main.sim.ground_material(Vector2(x, y - 0.14))
		var ground: String = "soil" if gm in ["Topsoil", "Dirt", "Clay", "Permafrost", ""] else ("rock" if not gm in ["Mud", "Snow", "Sand", "Salt crust", "Ice"] else gm)
		if ground == "Ice" or gm == "Tar":
			continue   # a frozen lake or a tar pit: bare
		if ground == "Snow" or ground == "Salt crust":
			# snow: now and then a dead stalk or two pokes through; salt: bare
			if ground == "Snow" and _hash(i, 2) > 0.9:
				for k in 2:
					var bx: float = x + (_hash(i, 10 + k) - 0.5) * STEP
					var h: float = 0.08 + _hash(i, 20 + k) * 0.14
					_tri(verts, cols, uvs, Vector2(bx - 0.01, y - 0.03), Vector2(bx + 0.01, y - 0.03), Vector2(bx + (_hash(i, 30 + k) - 0.5) * 0.1, y + h), Color("5a4c3c"), h * 0.5)
			continue
		if ground == "Mud" or (WET.has(theme) and ground == "soil"):
			var g: Array = WET.get(theme, WET["marsh"])
			# a puddle: a still sheet of water lying on the mud, every so often, a little under a metre long
			if _hash(int(floor(x / 0.9)), 50) > 0.72:
				var wcol := Color(0.26, 0.36, 0.38, 0.85)
				v_quad(verts, cols, uvs, Vector2(x - STEP * 0.5, y - 0.02), Vector2(x + STEP * 0.5, y + 0.035), wcol)
				if _hash(i, 51) > 0.6:
					v_quad(verts, cols, uvs, Vector2(x - STEP * 0.4, y + 0.025), Vector2(x + STEP * 0.4, y + 0.035), Color(0.75, 0.82, 0.8, 0.5))
			else:
				for k in int(_hash(i, 1) * (g[3] + 1)):
					var bx: float = x + (_hash(i, 10 + k) - 0.5) * STEP
					var h: float = g[2] * (0.4 + _hash(i, 20 + k) * 0.85)
					var lean: float = (_hash(i, 30 + k) - 0.5) * 0.16
					var col: Color = (g[0] as Color).lerp(g[1], _hash(i, 40 + k))
					_tri(verts, cols, uvs, Vector2(bx - 0.02, y - 0.03), Vector2(bx + 0.02, y - 0.03), Vector2(bx + lean, y + h), col, h)
					# now and then a cattail: a brown head near the top of a tall reed
					if k == 0 and h > g[2] * 0.95 and _hash(i, 60) > 0.55:
						var hc := Vector2(bx + lean * 0.9, y + h * 0.88)
						v_quad(verts, cols, uvs, hc + Vector2(-0.025, -0.07), hc + Vector2(0.025, 0.07), Color("5a3a22"))
		elif ground == "soil" and GRASS.has(biome):
			var g: Array = GRASS[biome]
			for k in int(_hash(i, 1) * (g[3] + 1)):
				var bx: float = x + (_hash(i, 10 + k) - 0.5) * STEP
				var h: float = g[2] * (0.45 + _hash(i, 20 + k) * 0.75)
				var lean: float = (_hash(i, 30 + k) - 0.5) * 0.12
				var col: Color = (g[0] as Color).lerp(g[1], _hash(i, 40 + k))
				_tri(verts, cols, uvs, Vector2(bx - 0.018, y - 0.03), Vector2(bx + 0.018, y - 0.03), Vector2(bx + lean, y + h), col, h)
		elif (ground == "Sand" and _hash(i, 2) > 0.93) or (ground == "soil" and biome in SCRUB and _hash(i, 2) > 0.86):
			var h := 0.1 + _hash(i, 3) * 0.12
			var col := Color("7a6a48").lerp(Color("5a4a34"), _hash(i, 4))
			for k in 3:
				var a: float = PI * 0.5 + (k - 1) * 0.55 + (_hash(i, 5 + k) - 0.5) * 0.3
				var tip := Vector2(x, y - 0.02) + Vector2.from_angle(a) * h
				_tri(verts, cols, uvs, Vector2(x - 0.012, y - 0.02), Vector2(x + 0.012, y - 0.02), tip, col, 0.0)
		if _hash(i, 7) > (0.8 if ground == "rock" else (0.97 if ground == "Sand" else 0.93)):
			var r := 0.04 + _hash(i, 8) * 0.06
			var sc := Color("8a8580").lerp(Color("5f5a55"), _hash(i, 9))
			_disc(verts, cols, uvs, Vector2(x, y + r * 0.35), r, sc)
			_disc(verts, cols, uvs, Vector2(x - r * 0.25, y + r * 0.6), r * 0.45, sc.lightened(0.18))
	var mi := MeshInstance2D.new()
	mi.material = _mat
	if verts.size() > 0:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mi.mesh = m
	add_child(mi)
	_chunks[cx] = mi
	_surf[cx] = ys

## one blade: a thin triangle whose tip sways (weight grows with blade height)
func _tri(v: PackedVector2Array, c: PackedColorArray, uv: PackedVector2Array, a: Vector2, b: Vector2, tip: Vector2, col: Color, sway: float) -> void:
	v.append_array([a, b, tip])
	c.append_array([col.darkened(0.25), col.darkened(0.25), col])
	uv.append_array([Vector2.ZERO, Vector2.ZERO, Vector2(0, sway / 0.2)])

## a flat rectangle (puddle water, a cattail head): corners lo and hi
func v_quad(v: PackedVector2Array, c: PackedColorArray, uv: PackedVector2Array, lo: Vector2, hi: Vector2, col: Color) -> void:
	v.append_array([lo, Vector2(hi.x, lo.y), hi, lo, hi, Vector2(lo.x, hi.y)])
	for k in 6:
		c.append(col)
		uv.append(Vector2.ZERO)

func _disc(v: PackedVector2Array, c: PackedColorArray, uv: PackedVector2Array, at: Vector2, r: float, col: Color) -> void:
	var n := 8
	for k in n:
		v.append_array([at, at + Vector2.from_angle(TAU * k / n) * r, at + Vector2.from_angle(TAU * (k + 1) / n) * r])
		c.append_array([col, col, col])
		uv.append_array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
