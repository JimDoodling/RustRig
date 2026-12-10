class_name SaveSlots
extends RefCounted
## Named saves of the game: the trip on every continent, the continent the map was left on, the rig in the
## garage, the haulage book and the diggings, copied into a folder of their own under user://saves. Loading
## one copies them back (the game then starts again from them). The rigs on the shelf, the tuning files and
## the mods are the player's own work and settings, not part of a save, and are never touched.

const FOLDER := "user://saves"
const INFO := "save_info.json"
const BEFORE_LOADING := "Before loading"   # the game as it stood, kept each time another save is loaded
## The files of the game as it stands, in the user folder. trip_<continent>.json are found as they are.
const FILES := ["trip.json", "pack.json", "rig.json", "haulage.json", "diggings.json"]

var home := "user://"      # where the game keeps the files a save is made of
var folder := FOLDER


func _init(game_home := "user://", saves_folder := FOLDER) -> void:
	home = game_home
	folder = saves_folder


## Every save, newest first: [{ name, folder, saved_at (unix s), about }].
func list() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var dir := DirAccess.open(folder)
	if dir == null:
		return found
	for sub in dir.get_directories():
		var info: Variant = JsonFile.read(folder.path_join(sub).path_join(INFO)) if FileAccess.file_exists(folder.path_join(sub).path_join(INFO)) else null
		if info is Dictionary:
			found.append({ "name": String(info.get("name", sub)), "folder": sub, "saved_at": float(info.get("saved_at", 0.0)), "about": String(info.get("about", "")) })
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["saved_at"] > b["saved_at"])
	return found


## Keep the game as it stands under this name (a save of that name is replaced). `about` is a line the list
## shows (where the trip is, the rig, the money). Gives "" or what went wrong.
func save(save_name: String, about := "") -> String:
	save_name = save_name.strip_edges()
	if save_name == "":
		return "Give the save a name"
	var into := folder.path_join(folder_name(save_name))
	if DirAccess.dir_exists_absolute(into):
		_empty(into)
	elif DirAccess.make_dir_recursive_absolute(into) != OK:
		return "Could not make the folder %s" % ProjectSettings.globalize_path(into)
	for file in _game_files():
		var error := DirAccess.copy_absolute(home.path_join(file), into.path_join(file))
		if error != OK:
			return "Could not copy %s (error %d)" % [file, error]
	var info := FileAccess.open(into.path_join(INFO), FileAccess.WRITE)
	if info == null:
		return "Could not write the save's note"
	info.store_string(JSON.stringify({ "name": save_name, "saved_at": Time.get_unix_time_from_system(), "about": about }, "\t"))
	info.close()
	return ""


## Put a save's files back as the game's own. The game as it stood is kept first as "Before loading".
## Gives "" or what went wrong. The game must start again from the files to use them (main.load_save).
func take(save_folder: String) -> String:
	var from := folder.path_join(save_folder)
	if not FileAccess.file_exists(from.path_join(INFO)):
		return "There is no save there"
	if save_folder != folder_name(BEFORE_LOADING):
		var kept := save(BEFORE_LOADING, "The game as it was just before a save was loaded")
		if kept != "":
			return kept
	for file in _game_files():   # what the save does not have is not left over from the game being left
		DirAccess.remove_absolute(home.path_join(file))
	var dir := DirAccess.open(from)
	for file in dir.get_files():
		if file == INFO:
			continue
		var error := DirAccess.copy_absolute(from.path_join(file), home.path_join(file))
		if error != OK:
			return "Could not copy %s back (error %d)" % [file, error]
	return ""


func drop(save_folder: String) -> void:
	var gone := folder.path_join(save_folder)
	if DirAccess.dir_exists_absolute(gone):
		_empty(gone)
		DirAccess.remove_absolute(gone)


## A save's folder name: its name in lower-case letters, digits and dashes.
static func folder_name(save_name: String) -> String:
	var out := ""
	for c in save_name.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else "-"
	while out.contains("--"):
		out = out.replace("--", "-")
	out = out.trim_prefix("-").trim_suffix("-")
	return out if out != "" else "save"


# The game's own files there are now.
func _game_files() -> PackedStringArray:
	var files := PackedStringArray()
	var dir := DirAccess.open(home)
	if dir == null:
		return files
	for file in dir.get_files():
		if file in FILES or (file.begins_with("trip_") and file.ends_with(".json")):
			files.append(file)
	return files


static func _empty(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file))
