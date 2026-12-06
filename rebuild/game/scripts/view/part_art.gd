class_name PartArt
## Makes the picture of a part: its sprite at its real size, or a plate drawn as a bar.

const ART := "res://art/parts/"
const PLATE := Color(0.55, 0.57, 0.6)


## The picture of one fitted part (as RigModel.fitted() lists them), placed where the part is in the rig's
## frame. null if the part has no picture.
static func of(piece: Dictionary) -> Node2D:
	var def: Dictionary = piece["def"]
	if def.has("sprite"):
		var picture := sprite(def["sprite"], piece["flip"])
		picture.position = ViewSpace.local(piece["at"])
		return picture
	if def.get("plate", false):
		var size := JsonFile.vec(def["size"])
		var plate := Line2D.new()
		plate.points = PackedVector2Array([ViewSpace.local(piece["at"] - Vector2(size.x / 2.0, 0.0)), ViewSpace.local(piece["at"] + Vector2(size.x / 2.0, 0.0))])
		plate.width = maxf(2.0, size.y * ViewSpace.PIXELS_PER_METRE)
		plate.default_color = PLATE
		return plate
	return null


## A sprite scaled to its real size with its pivot pixel on the node's position.
static func sprite(art: Dictionary, flip: bool) -> Sprite2D:
	var made := Sprite2D.new()
	made.texture = load(ART + art["file"])
	made.centered = false
	var pivot := JsonFile.vec(art["pivot"])
	if flip:
		made.flip_h = true
		pivot.x = made.texture.get_width() - pivot.x
	made.offset = -pivot
	made.scale = Vector2.ONE * ViewSpace.PIXELS_PER_METRE / art["px_per_m"]
	return made
