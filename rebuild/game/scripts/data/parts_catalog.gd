class_name PartsCatalog
extends RefCounted
## Everything a rig can be built from, as written in data/parts.json.

var _data: Dictionary = {}


static func load_file(path: String) -> PartsCatalog:
	var catalog := PartsCatalog.new()
	var data: Variant = JsonFile.read(path)
	if data != null:
		catalog._data = data
		for shelf: Variant in data.values():
			if shelf is Dictionary:
				for id: String in shelf:
					_fill_in(shelf, id)
	return catalog


# A part written as "like" another is that other part with its own lines laid over it.
static func _fill_in(shelf: Dictionary, id: String) -> void:
	if not (shelf[id] is Dictionary and shelf[id].has("like")):
		return
	var own: Dictionary = shelf[id]
	var like: String = own["like"]
	own.erase("like")
	if not shelf.has(like):
		push_error("'%s' is written as like '%s', which is not there" % [id, like])
		return
	_fill_in(shelf, like)
	shelf[id] = _laid_over(shelf[like], own)


static func _laid_over(under: Dictionary, over: Dictionary) -> Dictionary:
	var out := under.duplicate(true)
	for key: String in over:
		out[key] = _laid_over(out[key], over[key]) if over[key] is Dictionary and out.get(key) is Dictionary else over[key]
	return out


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


## The most an engine makes, read off its full-throttle torque curve: { hp, hp_rpm, nm, nm_rpm }.
static func engine_peaks(engine: Dictionary) -> Dictionary:
	var out := { "hp": 0.0, "hp_rpm": 0.0, "nm": 0.0, "nm_rpm": 0.0 }
	for point: Array in engine["torque_nm_at_rpm"]:
		var hp: float = point[1] * point[0] * TAU / 60.0 / 745.7
		if hp > out["hp"]:
			out["hp"] = hp
			out["hp_rpm"] = point[0]
		if point[1] > out["nm"]:
			out["nm"] = point[1]
			out["nm_rpm"] = point[0]
	return out


func prop_shaft() -> Dictionary:
	return _data.get("prop_shaft", {})


## What breaks short of a bent frame and what mending it takes (see its own "about").
func breaking() -> Dictionary:
	return _data.get("breaking", {})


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


## Put a part on the shelf that is another part with its own lines laid over it, as "like" does in the file.
func add_like(id: String, like: String, over: Dictionary) -> void:
	_data["parts"][id] = _laid_over(part(like), over)


## Put a part on the shelf that is written nowhere: one made in the game (CarriedRig).
func add_part(id: String, def: Dictionary) -> void:
	_data["parts"][id] = def


## Put a part on any shelf ("tyres", "coilovers", "parts"...): one a mod added (ModParts).
func put(shelf: String, id: String, def: Dictionary) -> void:
	if not (_data.get(shelf) is Dictionary):
		_data[shelf] = {}
	_data[shelf][id] = def


## What is written for `id` on a shelf.
func entry(shelf: String, id: String) -> Dictionary:
	return _find(shelf, id)


func _find(shelf: String, id: String) -> Dictionary:
	var found: Variant = _data.get(shelf, {}).get(id)
	if found == null:
		push_error("No '%s' in %s" % [id, shelf])
		return {}
	return found
