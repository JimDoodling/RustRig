class_name RigFile
## Looks over a rig file that someone else made before the game trusts it. A rig the game wrote itself is
## read as it stands (RigModel.read); one that came in a mod is checked here first, line by line, so that a
## file that is broken, or was made to break the game, is turned away with a plain reason. Nothing in a
## rig file is ever run: it is numbers and names, and this makes sure they are no more than that.

const BYTES_MOST := 2 * 1024 * 1024   # a rig of 40 parts is about 15 KB
const NAME_MOST := 60
const NODES_MOST := 800
const TUBES_MOST := 2000
const PARTS_MOST := 500
const STATIONS_MOST := 12
const PANELS_MOST := 300
const POINTS_MOST := 400     # round one panel
const STICKERS_MOST := 60    # on one panel
const BENDS_MOST := 24       # in one shaft
const REACH := 80.0          # metres from the rig's own origin that anything in it may lie


## What is wrong with a rig file's contents: empty if the game can read it. A rig that only names parts
## this game does not have is not wrong (they are left off: see `left_off`).
## `carried`: the rig is one carried on another (a placed part's "rig"), and may carry none itself.
## `towed`: how far down a chain of trailers the rig is (0: it is no trailer). A trailer may carry a rig, and tow
## another, as far as RigHitch.MOST_TOWED in all.
static func faults(data: Variant, catalog: PartsCatalog, carried: bool = false, towed: int = 0) -> PackedStringArray:
	var out := PackedStringArray()
	if not (data is Dictionary):
		return PackedStringArray(["it is not a rig file"])
	if not _is_number(data.get("format")) or int(data["format"]) != RigModel.FORMAT:
		return PackedStringArray(["it is a kind of rig file this game does not read (it reads format %d)" % RigModel.FORMAT])
	for key: String in ["name", "paint", "transfer_case", "tube_stock"]:
		if data.has(key) and not (data[key] is String and data[key].length() <= NAME_MOST):
			out.append("its %s is not a short piece of text" % key)
	for key: String in ["rust", "width", "drag_area"]:
		if data.has(key) and not _is_number(data[key]):
			out.append("its %s is not a number" % key)
	if data.get("tube_stock") is String and not catalog.has("tube_stock", data["tube_stock"]):
		out.append("its frame is of a tube this game does not have (%s)" % data["tube_stock"])
	if _is_number(data.get("width")) and (data["width"] < 0.5 or data["width"] > 5.0):
		out.append("its width is not that of a rig")

	var nodes: Variant = data.get("nodes", {})
	if not (nodes is Dictionary) or nodes.size() > NODES_MOST:
		out.append("its frame joints are not a list of at most %d" % NODES_MOST)
		nodes = {}
	for key: Variant in nodes:
		if not (key is String and _is_point(nodes[key])):
			out.append("a frame joint is not a place")
			break
	if not _rows(data.get("tubes", []), TUBES_MOST, func(pair: Variant) -> bool:
			return pair is Array and pair.size() == 2 and pair[0] is String and pair[1] is String):
		out.append("its tubes are not a list of pairs of joints, at most %d" % TUBES_MOST)

	if not _rows(data.get("parts", []), PARTS_MOST, func(placed: Variant) -> bool:
			return (placed is Dictionary and placed.get("part") is String and _is_point(placed.get("at"))
					and placed.get("flip", false) is bool and placed.get("paint", "") is String and _is_number(placed.get("wear", 0.0))
					and _rows(placed.get("upgrades", []), 40, func(id: Variant) -> bool: return id is String))):
		out.append("its parts are not a list of parts and their places, at most %d" % PARTS_MOST)
	else:
		for placed: Dictionary in data.get("parts", []):   # a rig carried on this one (CarriedRig) is a rig file in itself
			if placed.has("rig") and (carried or not faults(placed["rig"], catalog, true).is_empty()):
				out.append("a rig it carries carries a rig itself" if carried else "a rig it carries is not a rig the game can read")
				break

	if data.has("trailer") and (carried or towed >= RigHitch.MOST_TOWED or not faults(data["trailer"], catalog, false, towed + 1).is_empty()):   # a rig it tows (RigHitch) is a rig file in itself
		out.append("a rig it carries tows a trailer" if carried else ("it tows more than %d trailers in a row" % RigHitch.MOST_TOWED if towed >= RigHitch.MOST_TOWED else "the trailer it tows is not a rig the game can read"))

	if not _rows(data.get("stations", []), STATIONS_MOST, func(saved: Variant) -> bool: return _is_station(saved, nodes)):
		out.append("its wheels are not a list of at most %d pairs, each with its axle, tyre, coilover and places" % STATIONS_MOST)

	if not _rows(data.get("panels", []), PANELS_MOST, _is_panel):
		out.append("its panels are not a list of outlines, at most %d" % PANELS_MOST)
	return out


## How many of a rig file's parts and pairs of wheels this game has no part for. They are left off when it
## is read. Only for contents that have no `faults`.
static func left_off(data: Dictionary, catalog: PartsCatalog) -> int:
	var count := 0
	for placed: Dictionary in data.get("parts", []):
		if not catalog.has("parts", placed["part"]) and not placed.has("rig"):   # (a carried rig's part is made when the rig is read)
			count += 1
	for saved: Dictionary in data.get("stations", []):
		if not (catalog.has("axles", saved["axle"]) and catalog.has("tyres", saved["tyre"]) and catalog.has("coilovers", saved["coilover"])):
			count += 1
	return count


## A rig file's contents with what does not travel taken out: the bends, breakages and wear of one
## player's drive. What is left is the rig as built. Only for contents that have no `faults`.
static func as_built(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	out.erase("damage")
	return out


static func _is_station(saved: Variant, nodes: Dictionary) -> bool:
	if not (saved is Dictionary):
		return false
	for key: String in ["axle", "tyre", "coilover"]:
		if not (saved.get(key) is String):
			return false
	for key: String in ["rim", "rim_paint", "grip"]:
		if not (saved.get(key, "") is String):
			return false
	for key: String in ["rim_wear", "final_drive", "handbrake_nm", "shock_on_arm", "ride_hz"]:
		if saved.has(key) and not _is_number(saved[key]):
			return false
	if not (saved.get("handbrake", false) is bool and _is_point(saved.get("hub"))):
		return false
	for key: String in ["arm_pivot", "shock_top"]:   # a place, or the name of a frame joint
		var at: Variant = saved.get(key)
		if not (_is_point(at) or (at is String and nodes.has(at))):
			return false
	return not saved.has("shaft") or _rows(saved["shaft"], BENDS_MOST, _is_point)


static func _is_panel(saved: Variant) -> bool:
	if not (saved is Dictionary and _rows(saved.get("points", []), POINTS_MOST, _is_point)):
		return false
	if not (saved.get("stock", "") is String and saved.get("paint", "") is String and _is_number(saved.get("wear", 0.0)) and saved.get("behind", false) is bool):
		return false
	return _rows(saved.get("stickers", []), STICKERS_MOST, func(stuck: Variant) -> bool:
		return (stuck is Dictionary and stuck.get("art", "") is String and _is_point(stuck.get("at", [0, 0]))
				and _is_number(stuck.get("size", 0.3)) and _is_number(stuck.get("turn", 0.0)) and stuck.get("colour", "") is String))


# A list of no more than `most` rows, every one of which passes.
static func _rows(list: Variant, most: int, passes: Callable) -> bool:
	if not (list is Array) or list.size() > most:
		return false
	for row: Variant in list:
		if not passes.call(row):
			return false
	return true


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


# [x, y] in metres, within reach of the rig.
static func _is_point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _is_number(value[0]) and _is_number(value[1]) and absf(value[0]) <= REACH and absf(value[1]) <= REACH
