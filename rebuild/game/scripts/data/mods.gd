class_name Mods
extends RefCounted
## What other people have made for the game, and what the player has made to hand on. A mod is a folder:
##   <folder>/mod.json    { format, id ("maker.name"), name, author, version, about, game (the build it was made with) }
##   <folder>/preview.png a picture of it, for whoever looks through mods (not needed)
##   <folder>/rigs/*.json rigs, as the garage saves them
## Mods are looked for in the folders given to `read`: the `mods` folder beside the game and, when the game
## is on Steam, the folders Steam puts Workshop items in. A mod holds data and pictures and nothing that
## runs: no script, scene or pack in a mod folder is ever opened. Each file is checked before it is used
## (RigFile), and a mod or a file that does not pass is turned away with its reason in plain words
## (`refused`), never a crash.

const FORMAT := 1
const FOLDER := "mods"
const FILE := "mod.json"
const PREVIEW := "preview.png"
const RIGS := "rigs"
const MOD_FILE_BYTES_MOST := 64 * 1024
const MODS_MOST := 2000          # folders looked at in one place
const RIGS_MOST := 200           # in one mod
const TEXT_MOST := 80            # letters in a mod's name, maker or version
const ABOUT_MOST := 2000

## The mods that passed: { id, name, author, version, about, game, folder, rigs: [{ name, file, left_off }] }.
var found: Array[Dictionary] = []
## What was turned away: { what (a folder or a file), why }.
var refused: Array[Dictionary] = []


## Look through `folders` for mods. Rigs are checked against `catalog`. A folder that is not there yet is
## no fault. Of two mods with one id, the first found is kept.
static func read(folders: PackedStringArray, catalog: PartsCatalog) -> Mods:
	var mods := Mods.new()
	for folder in folders:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		var inside := Array(DirAccess.get_directories_at(folder))
		inside.sort()
		for sub: String in inside.slice(0, MODS_MOST):
			mods._read_mod(folder.path_join(sub), catalog)
	return mods


## Every rig the mods hold: { name, by (its maker), mod (the mod's id), file, left_off }, in the order of
## the alphabet.
func rigs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mod in found:
		for rig: Dictionary in mod["rigs"]:
			out.append({ "name": rig["name"], "by": mod["author"], "mod": mod["id"], "file": rig["file"], "left_off": rig["left_off"] })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["name"].naturalnocasecmp_to(b["name"]) < 0)
	return out


## A mod's rig as its file's contents, checked again and as built, for RigModel.read; null if the file has
## gone or no longer passes.
static func take_rig(file: String, catalog: PartsCatalog) -> Variant:
	var data: Variant = _read_json(file, RigFile.BYTES_MOST)
	return RigFile.as_built(data) if RigFile.faults(data, catalog).is_empty() else null


## The mod with this id, or {}.
func mod(id: String) -> Dictionary:
	for one in found:
		if one["id"] == id:
			return one
	return {}


## One line for a report of how the game stands: the mods in use and how many were turned away.
func summary() -> String:
	if found.is_empty() and refused.is_empty():
		return "none"
	var names := PackedStringArray()
	for one in found:
		names.append("%s %s" % [one["id"], one["version"]])
	return ", ".join(names) + ("" if refused.is_empty() else " (%d turned away)" % refused.size())


## Make a mod of one rig in `mods_folder`, to hand on: the rig as built, under its maker's name, with a
## picture if there is one. A mod the same maker shared under the same rig name before is replaced.
## Returns { ok, said, folder, id }.
static func share_rig(rig: RigModel, maker: String, mods_folder: String, picture: Image, game_build: String) -> Dictionary:
	var author := maker.strip_edges().left(TEXT_MOST)
	if author == "":
		return { "ok": false, "said": "Type your name in \"Made by\" first, so people know whose rig it is." }
	var id := "%s.%s" % [plain(author), plain(rig.name)]
	var folder := mods_folder.path_join(id)
	var existing: Variant = _read_json(folder.path_join(FILE), MOD_FILE_BYTES_MOST) if FileAccess.file_exists(folder.path_join(FILE)) else null
	var version := int(String(existing.get("version", "0"))) + 1 if existing is Dictionary else 1
	if DirAccess.make_dir_recursive_absolute(folder.path_join(RIGS)) != OK:
		return { "ok": false, "said": "Could not make the folder %s." % folder }
	var about := { "format": FORMAT, "id": id, "name": rig.name, "author": author, "version": str(version), "about": "A rig built in the RustRig garage.", "game": game_build }
	var mod_file := FileAccess.open(folder.path_join(FILE), FileAccess.WRITE)
	if mod_file == null or not rig.as_built().save_file(folder.path_join(RIGS).path_join(plain(rig.name) + ".json")):
		return { "ok": false, "said": "Could not write the mod in %s." % folder }
	mod_file.store_string(JSON.stringify(about, "\t"))
	if picture != null and not picture.is_empty():
		picture.save_png(folder.path_join(PREVIEW))
	return { "ok": true, "folder": folder, "id": id, "said": "Shared: the folder \"%s\" in your mods folder is the rig, ready to hand on.%s" % [id, " (version %d)" % version if version > 1 else ""] }


## Text as part of a mod's id or a file's name: its letters and digits in lower case, the rest as "_".
static func plain(text: String) -> String:
	var out := ""
	for letter in text.strip_edges().to_lower():
		out += letter if (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.trim_prefix("_").trim_suffix("_")
	return out.left(40) if out != "" else "x"


## Whether text is a mod's id: "maker.name", each side of the one dot lower-case letters, digits and "_".
static func is_id(text: String) -> bool:
	var sides := text.split(".")
	return sides.size() == 2 and sides[0] != "" and sides[1] != "" and plain(sides[0]) == sides[0] and plain(sides[1]) == sides[1]


func _read_mod(folder: String, catalog: PartsCatalog) -> void:
	var file := folder.path_join(FILE)
	if not FileAccess.file_exists(file):
		return   # a folder that is no mod: nothing to say
	var data: Variant = _read_json(file, MOD_FILE_BYTES_MOST)
	var why := _mod_fault(data)
	if why == "" and not mod(data["id"]).is_empty():
		why = "there is another mod with the same id (%s) in %s" % [data["id"], mod(data["id"])["folder"]]
	if why != "":
		refused.append({ "what": folder, "why": why })
		return
	var one := { "id": data["id"], "name": data["name"], "author": data.get("author", "unknown"), "version": data.get("version", "1"),
			"about": data.get("about", ""), "game": data.get("game", ""), "folder": folder, "rigs": [] }
	var rigs_in := folder.path_join(RIGS)
	if DirAccess.dir_exists_absolute(rigs_in):
		var files := Array(DirAccess.get_files_at(rigs_in))
		files.sort()
		for name: String in files:
			if name.get_extension().to_lower() != "json":
				continue
			if one["rigs"].size() >= RIGS_MOST:
				refused.append({ "what": rigs_in, "why": "it holds more than %d rigs; the rest are left out" % RIGS_MOST })
				break
			var rig_file := rigs_in.path_join(name)
			var rig: Variant = _read_json(rig_file, RigFile.BYTES_MOST)
			var faults := RigFile.faults(rig, catalog) if rig != null else PackedStringArray(["it cannot be read, or is over %d KB" % (RigFile.BYTES_MOST / 1024)])
			if not faults.is_empty():
				refused.append({ "what": rig_file, "why": "; ".join(faults) })
				continue
			one["rigs"].append({ "name": String(rig.get("name", name.get_basename())), "file": rig_file, "left_off": RigFile.left_off(rig, catalog) })
	found.append(one)


# What is wrong with a mod.json's contents ("" if nothing).
static func _mod_fault(data: Variant) -> String:
	if not (data is Dictionary):
		return "its %s cannot be read" % FILE
	if not (data.get("format") is float or data.get("format") is int) or int(data["format"]) != FORMAT:
		return "it is a kind of mod this game does not read (it reads format %d); it may need a newer game" % FORMAT
	if not (data.get("id") is String and is_id(data["id"])):
		return "its id is not of the form maker.name in lower-case letters, digits and _"
	if not (data.get("name") is String and data["name"].strip_edges() != "" and data["name"].length() <= TEXT_MOST):
		return "it has no name, or one over %d letters" % TEXT_MOST
	for key: String in ["author", "version", "game"]:
		if data.has(key) and not (data[key] is String and data[key].length() <= TEXT_MOST):
			return "its %s is not a short piece of text" % key
	if data.has("about") and not (data["about"] is String and data["about"].length() <= ABOUT_MOST):
		return "what it says about itself is not text of at most %d letters" % ABOUT_MOST
	return ""


# A JSON file's contents, or null if it is missing, too big or broken. Says nothing: the caller gives the reason.
static func _read_json(path: String, bytes_most: int) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > bytes_most:
		return null
	var json := JSON.new()
	return json.data if json.parse(file.get_as_text()) == OK else null
