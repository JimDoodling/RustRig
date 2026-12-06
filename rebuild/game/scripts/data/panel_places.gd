class_name PanelPlaces
extends RefCounted
## Where the player left each panel on the drive's screen, and how they left it, kept in one small file so
## it is the same on the next drive. What is kept for a panel is up to the panel.

const FORMAT := 1

var _path := ""
var _places := {}  # by panel id


static func load_saved(path: String) -> PanelPlaces:
	var places := PanelPlaces.new()
	places._path = path
	if not FileAccess.file_exists(path):
		return places
	var data: Variant = JsonFile.read(path)
	if data == null:
		return places
	if int(data.get("format", 0)) != FORMAT:
		push_error("%s: this build reads panel format %d" % [path, FORMAT])
		return places
	places._places = data["panels"]
	return places


## What was kept for a panel; empty if it has never been moved.
func of(id: String) -> Dictionary:
	return _places.get(id, {})


## Keep this for a panel, and write the file.
func keep(id: String, place: Dictionary) -> void:
	_places[id] = place
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % _path)
		return
	file.store_string(JSON.stringify({ "format": FORMAT, "panels": _places }, "\t", false, true))
