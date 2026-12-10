class_name RagdollView
extends CanvasGroup
## The picture of the driver as a body with joints, in the seat or gone limp: one painted piece for each bone
## (art/driver_body, made from a free 3D person dressed and painted like the walker), each laid along its
## bone. Far limbs go behind the body in shade, near limbs in front. The pieces are drawn as one group with
## one thick outline round the whole body (shaders/body_outline.gdshader), so the joints show no seams.

const ART := "res://art/driver_body/"
const PIECES := "res://data/driver_body.json"
const FAR := Color(0.84, 0.82, 0.8)   # how much light a far limb keeps
const OUTLINE_M := 0.0                 # metres of dark outline round the body (Jim 2026-12-10: none)
static var _outline: Shader
## [piece, from point, to point, far], drawn in this order (back to front): the piece below a joint goes under
## the one above it, whose rounded end covers the joint
const ORDER: Array = [
	["forearm", Ragdoll.ELBOW_FAR, Ragdoll.HAND_FAR, true], ["upper_arm", Ragdoll.SHOULDER, Ragdoll.ELBOW_FAR, true],
	["shin", Ragdoll.KNEE_FAR, Ragdoll.FOOT_FAR, true], ["thigh", Ragdoll.HIP, Ragdoll.KNEE_FAR, true],
	["head", Ragdoll.SHOULDER, Ragdoll.HEAD, false], ["torso", Ragdoll.SHOULDER, Ragdoll.HIP, false],
	["shin", Ragdoll.KNEE, Ragdoll.FOOT, false], ["thigh", Ragdoll.HIP, Ragdoll.KNEE, false],
	["forearm", Ragdoll.ELBOW, Ragdoll.HAND, false], ["upper_arm", Ragdoll.SHOULDER, Ragdoll.ELBOW, false],
]

static var _pieces: Dictionary = {}   # piece name: { texture, from, to (pixels in its picture) }

var _bones: Array[Node2D] = []   # one turning holder for each entry of ORDER, with the piece's picture in it
var _tools: Dictionary = {}      # the tools that can be in the hands (pick, shovel), drawn between the far arm and the near
var tool := "pick"               # which of them points [11] and [12] hold, if they are given
const TOOL_BEFORE := 8           # the entry of ORDER the tool is drawn just behind (the near arm)


func _init() -> void:
	if _outline == null:
		_outline = load("res://shaders/body_outline.gdshader")
	if OUTLINE_M > 0.0:
		var ink := ShaderMaterial.new()
		ink.shader = _outline
		material = ink
	if _pieces.is_empty():
		var made: Dictionary = JsonFile.read(PIECES)
		for name: String in made["parts"]:   # the body's pieces and the pick
			var piece: Dictionary = made["parts"][name]
			_pieces[name] = { "texture": load(ART + name + ".png"), "from": JsonFile.vec(piece["from"]), "to": JsonFile.vec(piece["to"]) }
	for i in ORDER.size():
		var entry: Array = ORDER[i]
		if i == TOOL_BEFORE:
			for name: String in ["pick", "shovel"]:
				_tools[name] = _holder(name)
				_tools[name].visible = false
				add_child(_tools[name])
		var holder := _holder(entry[0])
		if entry[3]:
			holder.modulate = FAR
		add_child(holder)
		_bones.append(holder)


# A holder whose +x runs along the piece's bone from its first end, with the piece's picture in it turned to match.
func _holder(name: String) -> Node2D:
	var piece: Dictionary = _pieces[name]
	var from: Vector2 = piece["from"]
	var along: Vector2 = piece["to"] - from
	var picture := Sprite2D.new()
	picture.texture = piece["texture"]
	picture.centered = false
	picture.rotation = -along.angle()
	picture.position = -from.rotated(-along.angle())
	var holder := Node2D.new()
	holder.add_child(picture)
	return holder


## The body gone limp, out in the world.
func show_ragdoll(body: Ragdoll, space: ViewSpace) -> void:
	show_points(body.at, body.facing, body.size, Transform2D(0.0, Vector2(1.0, -1.0) * ViewSpace.PIXELS_PER_METRE, 0.0, space.point(0.0, 0.0) - position))
	visible = true


## A body from its points: metres, y up, which `to_pixels` places in this node's own pixels. facing: 1 if the
## chest faces +x. size is not needed: each piece is stretched to its bone, and the bones are already sized.
func show_points(points: Array[Vector2], facing: float, _size: float, to_pixels: Transform2D) -> void:
	var on_screen := absf(get_global_transform_with_canvas().get_scale().x) * to_pixels.get_scale().x if is_inside_tree() else 0.0
	var px := maxf(1.0, OUTLINE_M * on_screen * (_size if _size > 0.0 else 1.0))
	if material != null:
		(material as ShaderMaterial).set_shader_parameter("width", px)
	fit_margin = px + 2.0
	for i in ORDER.size():
		var entry: Array = ORDER[i]
		var piece: Dictionary = _pieces[entry[0]]
		var a: Vector2 = to_pixels * points[entry[1]]
		var b: Vector2 = to_pixels * points[entry[2]]
		if entry[0] == "head":   # the head keeps the size the torso is drawn at (the neck bone is shorter than the model's)
			var torso: Dictionary = _pieces["torso"]
			var grown := (to_pixels * points[Ragdoll.SHOULDER]).distance_to(to_pixels * points[Ragdoll.HIP]) / maxf((torso["to"] - torso["from"]).length(), 1e-3)
			b = a + (b - a).normalized() * (piece["to"] - piece["from"]).length() * grown
		_lay(_bones[i], piece, a, b, facing)
	# the tool, if held: points [11] and [12] are the end of its handle and its head
	for name: String in _tools:
		var held: Node2D = _tools[name]
		held.visible = name == tool and points.size() > Ragdoll.FOOT_FAR + 2
		if held.visible:
			_lay(held, _pieces[name], to_pixels * points[Ragdoll.FOOT_FAR + 1], to_pixels * points[Ragdoll.FOOT_FAR + 2], facing)


# Lay a piece from pixel a to pixel b.
static func _lay(holder: Node2D, piece: Dictionary, a: Vector2, b: Vector2, facing: float) -> void:
	var long := (piece["to"] - piece["from"]).length() as float
	var scale_by := a.distance_to(b) / maxf(long, 1e-3)
	holder.position = a
	holder.rotation = (b - a).angle()
	# a body facing -x is its own mirror image across each bone
	holder.scale = Vector2(scale_by, scale_by * (1.0 if facing > 0.0 else -1.0))
