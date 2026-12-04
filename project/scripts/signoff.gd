class_name Signoff
extends Node
## Asset sign-off. In the Asset Studio every image, sound and model has a tick box; everything starts ticked, and an
## asset you untick doesn't load in the game: it comes back blank (a see-through texture of the same size, a silent
## sound, an empty scene), so nothing crashes and you see the game without it. The unticked list lives in
## res://art/signoff.json as {"off": [res paths]}; an asset not named there (a new one too) is signed off.
##
## How it bites: this is an autoload, so before the main scene loads it puts a resource loader at the front of
## Godot's list that claims only the imported files (.ctex, .oggvorbisstr, .scn ...) of unticked assets, read from
## their .import files. Every other load goes on to Godot's own loaders untouched. The Asset Studio itself skips it,
## so you can still see what you unticked.

const FILE := "res://art/signoff.json"
const KINDS := ["image", "audio", "model"]   # what gets a tick box (data and code always load)

static var _off := {}       # res path -> true
static var _loaded := false

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_off = {}
	if not FileAccess.file_exists(FILE):
		return
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if j is Dictionary and j.get("off") is Array:
		for p in j.off:
			_off[String(p)] = true

static func signed(path: String) -> bool:
	_ensure()
	return not _off.has(path)

static func set_signed(path: String, on: bool) -> void:
	_ensure()
	if on:
		_off.erase(path)
	else:
		_off[path] = true
	var list: Array = _off.keys()
	list.sort()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"off": list}, "\t") + "\n")

static func off_list() -> Array:
	_ensure()
	return _off.keys()

static func reload() -> void:
	_loaded = false
	_ensure()

var _loader: BlankLoader = null

func _init() -> void:
	for a in OS.get_cmdline_args():
		if String(a).contains("studio.tscn"):
			return   # the Asset Studio shows every asset, ticked or not
	install()

func install() -> void:
	reload()
	var imported := {}
	for p in _off:
		var cf := ConfigFile.new()
		if cf.load(String(p) + ".import") != OK:
			continue
		for k in cf.get_section_keys("remap") if cf.has_section("remap") else []:
			if String(k).begins_with("path"):
				imported[String(cf.get_value("remap", k))] = String(p)
	if _loader != null:
		ResourceLoader.remove_resource_format_loader(_loader)
		_loader = null
	if imported.is_empty():
		return
	_loader = BlankLoader.new()
	_loader.blank = imported
	ResourceLoader.add_resource_format_loader(_loader, true)
	print("Signoff: %d unticked asset%s left out" % [_off.size(), "" if _off.size() == 1 else "s"])

class BlankLoader extends ResourceFormatLoader:
	var blank := {}   # imported path -> source res path

	func _recognize_path(path: String, _type: StringName) -> bool:
		return blank.has(path)

	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray(["ctex", "oggvorbisstr", "sample", "mp3str", "scn"])

	func _handles_type(_type: StringName) -> bool:
		return true

	func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int):
		var ext := path.get_extension()
		if ext == "ctex":
			# the same size, see-through: layouts that measure the texture still fit
			var real := CompressedTexture2D.new()
			var sz := Vector2i(1, 1)
			if real.load(path) == OK:
				sz = Vector2i(real.get_size())
			var im := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
			var t := ImageTexture.create_from_image(im)
			t.set_size_override(sz)
			return t
		if ext in ["oggvorbisstr", "sample", "mp3str"]:
			return AudioStreamWAV.new()
		if ext == "scn":
			var ps := PackedScene.new()
			ps.pack(Node3D.new())
			return ps
		return ERR_FILE_UNRECOGNIZED
