class_name MapLayers
extends RefCounted
## Which names the maps show: one switch for each group of MapNames.GROUPS, one for the lines of
## latitude and longitude, and one for the contour lines (heights). Every map on screen shares these and is drawn again when one is changed; they
## are kept between runs.

signal changed

static var save_path := "user://map_layers.json"   # a test keeps its own

var groups: Array[bool] = []
var grid := false
var contours := true

static var _only: MapLayers


static func shared() -> MapLayers:
	if _only == null:
		_only = MapLayers.new()
		_only.groups.resize(MapNames.GROUPS.size())
		_only.groups.fill(true)
		if FileAccess.file_exists(save_path):
			var kept: Variant = JsonFile.read(save_path)
			if kept is Dictionary:
				for n in _only.groups.size():
					_only.groups[n] = kept.get(MapNames.GROUPS[n], true)
				_only.grid = kept.get("Grid", false)
				_only.contours = kept.get("Contours", true)
	return _only


func show_group(group: int, on: bool) -> void:
	groups[group] = on
	_keep()


func show_grid(on: bool) -> void:
	grid = on
	_keep()


func show_contours(on: bool) -> void:
	contours = on
	_keep()


func _keep() -> void:
	var kept := { "Grid": grid, "Contours": contours }
	for n in groups.size():
		kept[MapNames.GROUPS[n]] = groups[n]
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(kept, "\t") + "\n")
	changed.emit()
