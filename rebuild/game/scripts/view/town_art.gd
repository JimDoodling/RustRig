class_name TownArt
extends RefCounted
## The pictures of a set of town buildings (data/towns/<set>.json and .pictures, painted by
## rebuild/artmaker/towns.py and packed by tools/pack_towns.gd), laid out for shaders/scatter.gdshader
## exactly as FloraArt lays out the plants: one sheet, four pixels of numbers for each picture.

const FOLDER := "res://data/towns"
const ROWS := 4
const GLOW := "_glow.pictures"   # beside a set's pictures: the light each gives off at night

var names := PackedStringArray()     # a picture's number is its place here
var wide := PackedFloat32Array()     # metres across the building as painted
var deep := PackedFloat32Array()     # metres it runs back from its front
var tall := PackedFloat32Array()     # metres from its foot to its top
var sheet: TextureLayered
var glow: TextureLayered           # null if the set has no lights
var numbers: ImageTexture

static var _kept := {}


## The pictures of a set, read once and kept. Null if they could not be read.
static func shared(set_name: String) -> TownArt:
	if not _kept.has(set_name):
		var art := TownArt.new()
		_kept[set_name] = art if art._read(set_name) else null
	return _kept[set_name]


## A picture's number, or -1.
func picture(name: String) -> int:
	return names.find(name)


func _read(set_name: String) -> bool:
	var list: Variant = JsonFile.read(FOLDER.path_join(set_name + ".json"))
	if list == null:
		return false
	var cell: Array = list["cell"]
	var rows := PackedFloat32Array()
	for row: Dictionary in list["pictures"]:
		var per_m: float = row["per_m"]
		names.append(row["name"])
		wide.append(row["wide_m"])
		deep.append(row["deep_m"])
		tall.append((float(row["ground"]) - float(row["top"])) / per_m)
		# the foot is the building's own width as painted, so it is set on the lowest ground under all of it
		var half: float = float(row["wide_m"]) * per_m * 0.5
		rows.append_array(PackedFloat32Array([
			per_m, row["x"], row["ground"], row["layer"],
			row["left"], row["top"], row["right"], row["bottom"],
			0.0, cell[0], cell[1], 0.0,
			float(row["x"]) - half, float(row["x"]) + half, 0.0, 0.0]))
	var total := names.size()
	var laid := PackedFloat32Array()
	laid.resize(total * ROWS * 4)
	for n in total:
		for row in ROWS:
			for part in 4:
				laid[(row * total + n) * 4 + part] = rows[(n * ROWS + row) * 4 + part]
	numbers = ImageTexture.create_from_image(Image.create_from_data(total, ROWS, false, Image.FORMAT_RGBAF, laid.to_byte_array()))
	sheet = PackedPictures.layers(FOLDER.path_join(set_name + ".pictures"))
	if sheet == null:
		push_error("%s: the town pictures are missing (tools/pack_towns.gd)" % set_name)
		return false
	var glow_path := FOLDER.path_join(set_name + GLOW)
	if FileAccess.file_exists(glow_path):
		glow = PackedPictures.layers(glow_path)
	return true
