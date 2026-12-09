class_name RagdollView
extends Node2D
## The picture of the driver as a body with joints, in the seat or gone limp: one painted piece for each bone
## (art/driver_body, made from a free 3D person dressed and painted like the walker), each laid along its
## bone. Far limbs go behind the body in shade, near limbs in front.

const ART := "res://art/driver_body/"
const PIECES := "res://data/driver_body.json"
const FAR := Color(0.74, 0.72, 0.7)   # how much light a far limb keeps
## [piece, from point, to point, far], drawn in this order (back to front)
const ORDER: Array = [
	["upper_arm", Ragdoll.SHOULDER, Ragdoll.ELBOW_FAR, true], ["forearm", Ragdoll.ELBOW_FAR, Ragdoll.HAND_FAR, true],
	["thigh", Ragdoll.HIP, Ragdoll.KNEE_FAR, true], ["shin", Ragdoll.KNEE_FAR, Ragdoll.FOOT_FAR, true],
	["head", Ragdoll.SHOULDER, Ragdoll.HEAD, false], ["torso", Ragdoll.SHOULDER, Ragdoll.HIP, false],
	["thigh", Ragdoll.HIP, Ragdoll.KNEE, false], ["shin", Ragdoll.KNEE, Ragdoll.FOOT, false],
	["upper_arm", Ragdoll.SHOULDER, Ragdoll.ELBOW, false], ["forearm", Ragdoll.ELBOW, Ragdoll.HAND, false],
]

static var _pieces: Dictionary = {}   # piece name: { texture, from, to (pixels in its picture) }

var _bones: Array[Node2D] = []   # one turning holder for each entry of ORDER, with the piece's picture in it
var _tool: Node2D                # the pick in the hands, between the far arm and the near; hidden unless held
const TOOL_BEFORE := 8           # the entry of ORDER the tool is drawn just behind (the near upper arm)


func _init() -> void:
	if _pieces.is_empty():
		var made: Dictionary = JsonFile.read(PIECES)
		for name: String in made["parts"]:   # the body's pieces and the pick
			var piece: Dictionary = made["parts"][name]
			_pieces[name] = { "texture": load(ART + name + ".png"), "from": JsonFile.vec(piece["from"]), "to": JsonFile.vec(piece["to"]) }
	for i in ORDER.size():
		var entry: Array = ORDER[i]
		if i == TOOL_BEFORE:
			_tool = _holder("pick")
			_tool.visible = false
			add_child(_tool)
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
	for i in ORDER.size():
		var entry: Array = ORDER[i]
		var piece: Dictionary = _pieces[entry[0]]
		var a: Vector2 = to_pixels * points[entry[1]]
		var b: Vector2 = to_pixels * points[entry[2]]
		_lay(_bones[i], piece, a, b, facing)
	# the tool, if held: points [11] and [12] are the end of its handle and its head
	_tool.visible = points.size() > Ragdoll.FOOT_FAR + 2
	if _tool.visible:
		_lay(_tool, _pieces["pick"], to_pixels * points[Ragdoll.FOOT_FAR + 1], to_pixels * points[Ragdoll.FOOT_FAR + 2], facing)


# Lay a piece from pixel a to pixel b.
static func _lay(holder: Node2D, piece: Dictionary, a: Vector2, b: Vector2, facing: float) -> void:
	var long := (piece["to"] - piece["from"]).length() as float
	var scale_by := a.distance_to(b) / maxf(long, 1e-3)
	holder.position = a
	holder.rotation = (b - a).angle()
	# a body facing -x is its own mirror image across each bone
	holder.scale = Vector2(scale_by, scale_by * (1.0 if facing > 0.0 else -1.0))
