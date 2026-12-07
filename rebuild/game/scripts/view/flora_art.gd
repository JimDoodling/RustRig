class_name FloraArt
extends RefCounted
## The pictures of plants, rocks and mounds that are scattered over the land, and how each one stands:
## which sheet it is on, how many pixels there are to a metre of the real thing, where its foot is.
## Each continent has its own, in its map's folder: the sheets (flora_T.pictures and so on, see
## PackedPictures) and their list (sprites.json), made by rebuild/artmaker and tools/pack_pictures.gd.
## A map that grows another's plants keeps no copy of them: its list is only { "uses": that pack's folder }.

const LIST := "sprites.json"   # in the map's folder
const USES := "uses"           # in a list that has no pictures of its own: the pack whose pictures it uses
const SHEETS: Array[String] = ["T", "W", "M", "S"]   # the order the shader knows them in
const ROWS := 4   # pixels of numbers for each picture: see shaders/scatter.gdshader

var kinds := PackedStringArray()   # every kind of thing there are pictures of; a kind's number is its place here
var first := PackedInt32Array()    # a kind's first picture,
var count := PackedInt32Array()    # and how many it has
var forms := PackedInt32Array()    # and how many forms they take turns at: pictures this many apart are of one form (two stumps, say)
var tall := PackedFloat32Array()   # how high a kind stands (m), as painted, averaged over its pictures
var wide := PackedFloat32Array()   # and how wide
var sheets: Array[TextureLayered] = []
var numbers: ImageTexture          # how every picture stands, for the shader
var total := 0                     # pictures in all

var list_path := ""                # the list this was read from

static var _only: FloraArt


## The art a list names, read once and kept until another list is asked for. Null if it could not be read.
static func shared(path: String) -> FloraArt:
	if _only == null or _only.list_path != path:
		var art := FloraArt.new()
		art.list_path = path
		_only = art if art._read() else null
	return _only


static func forget() -> void:
	_only = null


## A kind's number, or -1 if there are no pictures of it.
func kind_of(name: String) -> int:
	return kinds.find(name)


func _read() -> bool:
	var list: Variant = JsonFile.read(list_path)
	var folder := list_path.get_base_dir()   # where the sheets are
	if list != null and list.has(USES):   # another pack's pictures: its folder is beside this one
		folder = folder.get_base_dir().path_join(String(list[USES]))
		list = JsonFile.read(folder.path_join(LIST))
		if list != null and list.has(USES):
			push_error("%s: uses the pictures of %s, which has none of its own" % [list_path, folder])
			return false
	if list == null:
		return false
	if int(list.get("format", 0)) != 1:
		push_error("%s: this build reads plant picture format 1" % list_path)
		return false
	var plants: Dictionary = list["plants"]
	var names := plants.keys()
	names.sort()
	var rows := PackedFloat32Array()
	for name: String in names:
		var pictures: Array = plants[name]["pictures"]
		if pictures.is_empty():
			continue
		kinds.append(name)
		first.append(total)
		count.append(pictures.size())
		forms.append(int(plants[name].get("forms", 0)))
		var height := 0.0
		var width := 0.0
		for picture: Dictionary in pictures:
			var sheet: Dictionary = list["sheets"][picture["sheet"]]
			var per_m: float = picture["per_m"]
			var foot: Array = picture.get("foot", [picture["left"], picture["right"]])
			height += (picture["ground"] - picture["top"]) / per_m
			width += (picture["right"] - picture["left"]) / per_m
			rows.append_array(PackedFloat32Array([
				per_m, picture["x"], picture["ground"], picture["layer"],
				picture["left"], picture["top"], picture["right"], picture["bottom"],
				SHEETS.find(picture["sheet"]), sheet["cell"][0], sheet["cell"][1], plants[name]["sway"],
				foot[0], foot[1], plants[name].get("lies", 0), 0.0]))
			total += 1
		tall.append(height / pictures.size())
		wide.append(width / pictures.size())
	# the shader wants a column for each picture, its pixels one under another
	var laid := PackedFloat32Array()
	laid.resize(total * ROWS * 4)
	for picture in total:
		for row in ROWS:
			for part in 4:
				laid[(row * total + picture) * 4 + part] = rows[(picture * ROWS + row) * 4 + part]
	numbers = ImageTexture.create_from_image(Image.create_from_data(total, ROWS, false, Image.FORMAT_RGBAF, laid.to_byte_array()))
	for letter in SHEETS:
		var sheet: TextureLayered = PackedPictures.layers(folder.path_join(list["sheets"][letter]["file"]))
		if sheet == null:
			push_error("%s: the sheet %s is missing" % [list_path, list["sheets"][letter]["file"]])
			return false
		sheets.append(sheet)
	return true
