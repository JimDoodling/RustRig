class_name PartArt
## Makes the picture of a part: its sprite at its real size (painted and rusted if the rig says so), a plate
## drawn as a bar, or a wheel put together from its tyre and its rim.

const ART := "res://art/parts/"
const WHEELS := "res://art/wheels/"
const PLATE := Color(0.55, 0.57, 0.6)


## The picture of one fitted part (as RigModel.fitted() lists them), placed where the part is in the rig's
## frame. null if the part has no picture.
static func of(piece: Dictionary) -> Node2D:
	var def: Dictionary = piece["def"]
	if CarriedRig.is_one(def):
		return CarriedRig.picture(piece)
	if def.has("whip"):   # a whip antenna, which bends as the rig is thrown about
		var whip := WhipAntenna.new()
		whip.setup(piece["at"] + RigModel.mirrored(JsonFile.vec(def["whip"]["base"]), piece["flip"]), def["whip"]["long"])
		return whip
	if def.has("towbar"):   # a towbar, pinned to the vehicle's nose and pointed at the ball
		var bar := TowbarArt.new()
		bar.setup(piece["at"] + RigModel.mirrored(JsonFile.vec(def["towbar"]["pin"]), piece["flip"]), def["towbar"]["long"], def["towbar"]["long"] > 1.3)
		return bar
	if def.has("track"):   # a wheel of a crawler track, drawn so it can turn as the belt runs
		var wheel := TrackWheelArt.new()
		wheel.part_id = piece["id"]
		wheel.setup(def["track"]["role"], def["track"]["radius"])
		wheel.position = ViewSpace.local(piece["at"])
		return wheel
	if def.has("sprite"):
		var picture := sprite(def["sprite"], piece["flip"])
		picture.position = ViewSpace.local(piece["at"])
		var path := ART + String(def["sprite"]["file"]).get_basename()
		if Finish.has(path) and (piece.get("paint", "") != "" or piece.get("wear", 0.0) > 0.0):
			Finish.dress(picture, path, def["sprite"]["px_per_m"])
			Finish.coat(picture, piece.get("paint", ""), piece.get("wear", 0.0))
		return picture
	if def.get("plate", false):
		var size := JsonFile.vec(def["size"])
		var plate := Line2D.new()
		plate.points = PackedVector2Array([ViewSpace.local(piece["at"] - Vector2(size.x / 2.0, 0.0)), ViewSpace.local(piece["at"] + Vector2(size.x / 2.0, 0.0))])
		plate.width = maxf(2.0, size.y * ViewSpace.PIXELS_PER_METRE)
		plate.default_color = PLATE
		return plate
	return null


## A wheel: the tyre at its real size with the rim sized to fit it, both turning about the node's position.
## `art` is the parts list's wheel_art (how big the pictures are); `rim_paint` is "" for bare metal;
## `rim_wear` is how far the rim has gone to rust, 0 to 1.
static func wheel(tyre_id: String, tyre: Dictionary, rim_id: String, rim_paint: String, art: Dictionary, rim_wear := 0.0, grip := "") -> Node2D:
	var made := Node2D.new()
	var tyre_per_m: float = (art["tyre_px"] / 2.0 - art["tyre_margin"]) / tyre["radius"]
	var rubber := Finish.sprite(WHEELS + "tyre_" + String(tyre.get("art_of", tyre_id)), "", tyre_per_m)
	rubber.scale = Vector2.ONE * ViewSpace.PIXELS_PER_METRE / tyre_per_m
	made.add_child(rubber)
	if grip != "":
		var over := GripArt.new()
		over.setup(grip, tyre["radius"], tyre["sidewall"])
		made.add_child(over)
	var rim_per_m: float = (art["rim_px"] / 2.0 - art["rim_margin"]) / (tyre["rim_radius"] + art["rim_lip_m"])
	var metal := Finish.sprite(WHEELS + "rim_" + rim_id, rim_paint, rim_per_m)
	metal.scale = Vector2.ONE * ViewSpace.PIXELS_PER_METRE / rim_per_m
	Finish.coat(metal, rim_paint, rim_wear)
	made.add_child(metal)
	return made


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
