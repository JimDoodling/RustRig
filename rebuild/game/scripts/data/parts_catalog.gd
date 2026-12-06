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


func rim(id: String) -> Dictionary:
	return _find("rims", id)


## How big the art maker's tyre and rim pictures are, and how much of each is margin.
func wheel_art() -> Dictionary:
	return _data.get("wheel_art", {})


func coilover(id: String) -> Dictionary:
	return _find("coilovers", id)


func axle(id: String) -> Dictionary:
	return _find("axles", id)


func part(id: String) -> Dictionary:
	return _find("parts", id)


func prop_shaft() -> Dictionary:
	return _data.get("prop_shaft", {})


func has(shelf: String, id: String) -> bool:
	return _data.get(shelf, {}).has(id)


## The ids on one shelf ("tyres", "rims", "coilovers", "axles", "parts"...), in the order they are written.
func ids(shelf: String) -> PackedStringArray:
	return PackedStringArray(_data.get(shelf, {}).keys())


## The parts a builder can pick up and place, in the order they are written.
func placeable() -> PackedStringArray:
	var out := PackedStringArray()
	for id in ids("parts"):
		if not part(id).get("fitted_only", false):
			out.append(id)
	return out


## What is written for `id` on a shelf.
func entry(shelf: String, id: String) -> Dictionary:
	return _find(shelf, id)


func _find(shelf: String, id: String) -> Dictionary:
	var found: Variant = _data.get(shelf, {}).get(id)
	if found == null:
		push_error("No '%s' in %s" % [id, shelf])
		return {}
	return found
