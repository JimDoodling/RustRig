class_name StudioIndex
extends RefCounted
## What the Asset Studio knows about the project's files: every asset under res://art, res://audio and res://shaders,
## and the Blender sources in ../art_source; every JSON file under res://art loaded once, so an asset's settings can
## be found wherever a JSON entry names it (library.json, skins.json, weapon_rigs.json, raiders.json, presets,
## driver/meta.json ...), edited in place and written back (a .bak copy is kept the first time).

const ROOTS := ["res://art", "res://audio", "res://shaders", "res://scenes"]
const IMAGE := ["png", "jpg", "jpeg", "webp", "svg"]
const AUDIO := ["ogg", "wav", "mp3"]
const MODEL := ["blend", "glb", "gltf", "obj", "fbx"]

var files: Array = []          # {path, abs, name, dir, ext, kind}
var json := {}                 # res path -> parsed data
var json_dirty := {}           # res path -> true when edited and not saved

static func kind_of(ext: String) -> String:
	ext = ext.to_lower()
	if ext in IMAGE: return "image"
	if ext in AUDIO: return "audio"
	if ext in MODEL: return "model"
	if ext == "json": return "data"
	if ext in ["gdshader", "tscn", "tres", "gd"]: return "code"
	return "other"

static func abs_path(p: String) -> String:
	return ProjectSettings.globalize_path(p) if p.begins_with("res://") else p

func source_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../art_source").simplify_path()

func scan() -> void:
	files.clear()
	# JSON you have edited but not saved survives a rescan (it is not reloaded from disk)
	var keep := {}
	for jp in json_dirty:
		if json.has(jp): keep[jp] = json[jp]
	json.clear()
	for r in ROOTS:
		_walk(r)
	var src := source_dir()
	if DirAccess.dir_exists_absolute(src):
		_walk(src)
	for f in files:
		if f.kind == "data" and String(f.path).begins_with("res://art"):
			if keep.has(f.path):
				json[f.path] = keep[f.path]; continue
			var j = JSON.parse_string(FileAccess.get_file_as_string(f.path))
			if j != null:
				json[f.path] = j

func _walk(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if n.begins_with(".") or n.ends_with(".import") or n.ends_with(".uid") or n.ends_with(".bak.png") or n == "_trash":
			n = d.get_next(); continue
		var p := dir.path_join(n)
		if d.current_is_dir():
			_walk(p)
		else:
			files.append({"path": p, "abs": abs_path(p), "name": n, "dir": dir, "ext": n.get_extension().to_lower(), "kind": kind_of(n.get_extension())})
		n = d.get_next()

func dirs() -> Array:
	var out := {}
	for f in files:
		out[f.dir] = true
	var ks := out.keys(); ks.sort()
	return ks

var _texts := {}             # res path -> lines, of every script / scene / shader / project file (for "used by")

func _load_texts() -> void:
	if not _texts.is_empty(): return
	for f in files:
		if f.kind == "code" or (f.kind == "data" and not String(f.path).begins_with("res://art")):
			_texts[f.path] = FileAccess.get_file_as_string(f.path).split("\n")
	for extra in ["res://scripts", "res://data"]:
		_walk_text(extra)
	_texts["res://project.godot"] = FileAccess.get_file_as_string("res://project.godot").split("\n")
	# the studio's own scripts and the tests are not the game's use of an asset
	for k in _texts.keys():
		if String(k).contains("/studio/") or String(k).begins_with("res://tests"):
			_texts.erase(k)

func _walk_text(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null: return
	for fn in d.get_files():
		if fn.get_extension() in ["gd", "json", "tscn", "gdshader", "cfg"]:
			var p := dir.path_join(fn)
			if not _texts.has(p): _texts[p] = FileAccess.get_file_as_string(p).split("\n")
	for sub in d.get_directories():
		_walk_text(dir.path_join(sub))

## the words a script might use to load this asset: its file name, its stem, and the stem without a trailing frame
## number or backdrop layer (_far / _mid / _near) when that is still distinctive
static func search_terms(f: Dictionary) -> Array:
	var nm := String(f.name); var stem := nm.get_basename()
	var out := [[nm, "exact"]]
	if stem.length() >= 5: out.append([stem, "name"])
	# code that builds the file name from its folder (art/driver/ + "%s_%d.png" ...)
	if String(f.path).begins_with("res://"):
		var folder := String(f.dir).trim_prefix("res://") + "/"
		if folder.count("/") >= 2: out.append([folder, "folder"])
	var base := RegEx.create_from_string("^(.*?)(_\\d+|_far|_mid|_near|_\\d+_\\d+)$").search(stem)
	if base != null and base.get_string(1).length() >= 4:
		out.append([base.get_string(1) + "_", "family"])     # "walk_" (as in "walk_%d"), not every word "walk"
	return out

## every line in the project's scripts, scenes and data that mentions the asset: [{file, line, text, how}]
func usages(f: Dictionary, limit := 200) -> Array:
	_load_texts()
	var out: Array = []
	var seen := {}
	for term in search_terms(f):
		for p in _texts:
			var lines: PackedStringArray = _texts[p]
			for i in lines.size():
				if lines[i].contains(term[0]) and not seen.has("%s:%d" % [p, i]):
					seen["%s:%d" % [p, i]] = true
					out.append({"file": p, "line": i + 1, "text": lines[i].strip_edges().left(160), "how": term[1]})
					if out.size() >= limit: return out
	return out

## every JSON entry that names this file: [{json, keys (path inside the JSON), node (the Dictionary or Array holding it)}]
func refs(f: Dictionary) -> Array:
	var out: Array = []
	var nm: String = f.name
	for jp in json:
		var rel := String(f.path).trim_prefix(String(jp).get_base_dir() + "/")
		_find(json[jp], nm, rel, [], jp, out, null, [])
	return out

func _find(v, nm: String, rel: String, keys: Array, jp: String, out: Array, parent, pkeys: Array) -> void:
	if v is Dictionary:
		for k in v:
			_find(v[k], nm, rel, keys + [k], jp, out, v, keys)
	elif v is Array:
		for i in v.size():
			_find(v[i], nm, rel, keys + [i], jp, out, v, keys)
	elif v is String and (v == nm or v == rel or String(v).ends_with("/" + nm)):
		# the entry holding the reference is what gets shown (its id, size, rect, stats ...)
		out.append({"json": jp, "keys": pkeys, "node": parent})

static func get_at(root, keys: Array):
	var v = root
	for k in keys:
		v = v[k]
	return v

func set_value(jp: String, keys: Array, value) -> void:
	var parent = get_at(json[jp], keys.slice(0, keys.size() - 1))
	parent[keys[keys.size() - 1]] = value
	json_dirty[jp] = true

func save_json(jp: String) -> Error:
	var e := write_json(abs_path(jp), json[jp])
	if e == OK: json_dirty.erase(jp)
	return e

## whole-number floats back to ints (JSON parsing turns every number into a float; 6.0 would be written for 6)
static func _ints(v):
	if v is Dictionary:
		var o := {}
		for k in v: o[k] = _ints(v[k])
		return o
	if v is Array:
		return v.map(func(x): return _ints(x))
	if v is float and is_finite(v) and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	return v

## write JSON safely: keys kept in their order, whole numbers as ints, written to a temporary file and moved into
## place (a crash can't leave half a file); the first save keeps the original as <file>.bak
static func write_json(ap: String, data) -> Error:
	if FileAccess.file_exists(ap) and not FileAccess.file_exists(ap + ".bak"):
		DirAccess.copy_absolute(ap, ap + ".bak")
	var tmp := ap + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(_ints(data), " ", false, true))
	var err := f.get_error()
	f.close()
	if err != OK:
		DirAccess.remove_absolute(tmp); return err
	if FileAccess.file_exists(ap): DirAccess.remove_absolute(ap)
	return DirAccess.rename_absolute(tmp, ap)

## the import settings Godot keeps beside an asset (<file>.import), as a ConfigFile, or null
static func import_cfg(f: Dictionary) -> ConfigFile:
	var p := String(f.abs) + ".import"
	if not FileAccess.file_exists(p):
		return null
	var c := ConfigFile.new()
	return c if c.load(p) == OK else null
