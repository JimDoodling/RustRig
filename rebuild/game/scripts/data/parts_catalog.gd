class_name PartsCatalog
extends RefCounted
## Everything a rig can be built from, as written in data/parts.json.

var _data: Dictionary = {}


static func load_file(path: String) -> PartsCatalog:
	var catalog := PartsCatalog.new()
	var data: Variant = JsonFile.read(path)
	if data != null:
		catalog._data = data
	return catalog


func tube_stock(id: String) -> Dictionary:
	return _find("tube_stock", id)


func tyre(id: String) -> Dictionary:
	return _find("tyres", id)


func coilover(id: String) -> Dictionary:
	return _find("coilovers", id)


func axle(id: String) -> Dictionary:
	return _find("axles", id)


func part(id: String) -> Dictionary:
	return _find("parts", id)


func _find(shelf: String, id: String) -> Dictionary:
	var found: Variant = _data.get(shelf, {}).get(id)
	if found == null:
		push_error("No '%s' in %s" % [id, shelf])
		return {}
	return found
