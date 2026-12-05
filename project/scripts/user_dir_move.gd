class_name UserDirMove
## The game was called IRONROAD before it was RustRig. Godot keeps saves and settings in a folder named after the
## game (%APPDATA%/Godot/app_userdata/<name>), so the rename gave it a new, empty one. The first time RustRig starts,
## this copies everything from the old IRONROAD folder across (saves, settings, key bindings, panel layouts), unless
## the new folder already has a save. The old folder is left as it was.

const OLD_NAME := "IRONROAD"
const MARK := "user://.moved_from_ironroad"

static func run() -> void:
	_copy_old_dir()
	_rename_saves()

static func _copy_old_dir() -> void:
	if FileAccess.file_exists(MARK):
		return
	var new_dir: String = OS.get_user_data_dir()
	var old_dir: String = new_dir.get_base_dir().path_join(OLD_NAME)
	if old_dir != new_dir and DirAccess.dir_exists_absolute(old_dir) and not FileAccess.file_exists("user://rustrig_save.dat") \
			and not FileAccess.file_exists("user://ironroad_save.dat"):
		_copy(old_dir, new_dir)
		print("RustRig: copied saves and settings from ", old_dir)
	var f := FileAccess.open(MARK, FileAccess.WRITE)
	if f != null:
		f.store_string("1")

static func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for n in DirAccess.get_files_at(from):
		if not FileAccess.file_exists(to.path_join(n)):
			DirAccess.copy_absolute(from.path_join(n), to.path_join(n))
	for d in DirAccess.get_directories_at(from):
		_copy(from.path_join(d), to.path_join(d))

## Save files used to be named ironroad_*.dat (ironroad_save.dat and the test copies). Rename each to rustrig_*.dat,
## unless a RustRig file of that name is already there, so old saves keep loading.
static func _rename_saves() -> void:
	var dir := OS.get_user_data_dir()
	for n in DirAccess.get_files_at(dir):
		if n.begins_with("ironroad_") and n.ends_with(".dat"):
			var to := "rustrig_" + n.substr(9)
			if not FileAccess.file_exists(dir.path_join(to)):
				DirAccess.rename_absolute(dir.path_join(n), dir.path_join(to))
