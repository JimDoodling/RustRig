class_name RigShelf
extends RefCounted
## The rigs the player has put by: a folder with one rig file for each, named after the rig. The rig on the
## garage floor is not one of them until it is kept here, and taking one down copies it onto the floor,
## so a kept rig changes only when it is kept again under the same name.

var folder: String


func _init(in_folder: String) -> void:
	folder = in_folder


## The names of the rigs kept, in the order of the alphabet.
func names() -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return out   # nothing has been kept yet
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "json":
			var data: Variant = JsonFile.read(folder.path_join(file))
			if data is Dictionary and int(data.get("format", 0)) == RigModel.FORMAT:
				out.append(String(data.get("name", file.get_basename())))
	var sorted := Array(out)
	sorted.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return PackedStringArray(sorted)


func has(rig_name: String) -> bool:
	return FileAccess.file_exists(_file(rig_name))


## Keep `rig` under its own name, in place of any rig kept under that name. False if it could not be written.
func keep(rig: RigModel) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	return rig.save_file(_file(rig.name))


## A kept rig as its file's contents, for RigModel.read; null if none is kept under that name.
func take(rig_name: String) -> Variant:
	if not has(rig_name):
		return null
	var data: Variant = JsonFile.read(_file(rig_name))
	return data if data is Dictionary and int(data.get("format", 0)) == RigModel.FORMAT else null


## Throw a kept rig away. True if it is gone.
func drop(rig_name: String) -> bool:
	return has(rig_name) and DirAccess.remove_absolute(_file(rig_name)) == OK


# A name's file: its letters and digits, so any name a player types is a file name anywhere. Names
# that differ only in their other marks share a file.
func _file(rig_name: String) -> String:
	var plain := ""
	for letter in rig_name.strip_edges().to_lower():
		plain += letter if (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9") else "_"
	return folder.path_join((plain if plain.strip_edges().replace("_", "") != "" else "rig") + ".json")
