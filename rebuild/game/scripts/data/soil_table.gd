class_name SoilTable
extends RefCounted
## The ground materials. data/soils.json holds each soil's measured values; a tuning file can change any of
## them without touching the measurements, and can make the small shapes of ground with this soil on top
## rougher or smoother. This class hands the physics the result in SI units and the ground shader each
## soil's look. A soil's place in the list is the number the physics and the shader know it by.
## A soil is the same to drive on everywhere, but a map pack may draw it its own way (use_looks).

signal changed

const FIRMNESS := "firmness"  # not a measurement: a multiplier on the soil's two bearing-strength values
## The shape of ground that has this soil on top (see TerrainDetail). Not measurements either: multipliers
## on what the track or the route's rules lay down.
const BUMPS := "bumps"                # how tall the small shapes are
const BUMP_SPACING := "bump_spacing"  # how long the small shapes are
const HUMPS := "humps"                # how tall the large shapes are
const SHAPE: Array[String] = [BUMPS, BUMP_SPACING, HUMPS]

var ids: PackedStringArray = []
var names: PackedStringArray = []
var looks: Array[Dictionary] = []     # how each soil is drawn now: { light, dark, pattern, grain_m }
var _own_looks: Array[Dictionary] = []   # as soils.json draws them, whatever pack is in play
var _book: Array[Dictionary] = []    # as measured
var _tuned: Array[Dictionary] = []   # what differs from the book, per soil


static func load_file(path: String) -> SoilTable:
	var table := SoilTable.new()
	var data: Variant = JsonFile.read(path)
	if data == null:
		return table
	for soil: Dictionary in data["soils"]:
		table.ids.append(soil["id"])
		table.names.append(soil["name"])
		table.looks.append(soil["look"])
		table._own_looks.append(soil["look"])
		table._book.append(soil)
		table._tuned.append({})
	return table


## Draw the soils as a map pack has them: `pack_looks` is { soil id: what differs in its look }, the
## "looks" of the pack's ground.json (Hawaii's beach sand is pale coral, not Australia's orange). A soil it
## does not name is drawn as soils.json has it, so this also undoes the looks of the pack before; with
## nothing, every soil is its own again. Whatever draws soil reads `looks` when a drive or the map screen
## is set up, so call this before that.
func use_looks(pack_looks: Dictionary = {}) -> void:
	for soil in ids.size():
		looks[soil] = _own_looks[soil]
	for id: String in pack_looks:
		var soil := ids.find(id)
		if soil < 0:
			if id != "about":
				push_error("A pack gives a look to the soil '%s', which there is not" % id)
			continue
		var look := _own_looks[soil].duplicate()
		look.merge(pack_looks[id], true)
		looks[soil] = look


func index_of(id: String) -> int:
	var at := ids.find(id)
	if at < 0:
		push_error("Unknown soil '%s'" % id)
	return at


func is_rock(soil: int) -> bool:
	return _book[soil].get("rigid", false)


func book_value(soil: int, key: String) -> float:
	return 1.0 if key == FIRMNESS or key in SHAPE else float(_book[soil].get(key, 0.0))


func value(soil: int, key: String) -> float:
	return _tuned[soil].get(key, book_value(soil, key))


func set_value(soil: int, key: String, to: float) -> void:
	if is_equal_approx(to, book_value(soil, key)):
		_tuned[soil].erase(key)
	else:
		_tuned[soil][key] = to
	changed.emit()


func reset(soil: int) -> void:
	_tuned[soil].clear()
	changed.emit()


## Small shapes of the ground at x where this soil is on top, from the shapes its track or route lays down.
## Without its bumps, only the humps are left: the shapes long enough to carry on into the land beside.
func shaped(soil: int, detail: TerrainDetail, x: float, with_bumps: bool = true) -> float:
	return detail.height(x, value(soil, BUMPS) if with_bumps else 0.0, value(soil, BUMP_SPACING), value(soil, HUMPS))


## Lay a tuning file's values over the book. A missing file is not an error: there is just no tuning.
func load_tuning(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JsonFile.read(path)
	if data == null:
		return
	for id: String in data.get("soils", {}):
		var soil := ids.find(id)
		if soil >= 0:
			_tuned[soil].merge(data["soils"][id], true)
	changed.emit()


func save_tuning(path: String) -> bool:
	var soils := {}
	for soil in ids.size():
		if not _tuned[soil].is_empty():
			soils[ids[soil]] = _tuned[soil]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({ "about": "Values that differ from the measured ones in soils.json.", "soils": soils }, "\t"))
	return true


## Rows for RigSim.set_soils(), in SI units.
func physics_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for soil in ids.size():
		var row := {
			"id": ids[soil],
			"rigid": is_rock(soil),
			"rubber_mu": value(soil, "rubber_grip"),
			"density": value(soil, "density_kg_m3"),
		}
		if not row["rigid"]:
			var firmness := value(soil, FIRMNESS)
			row["n"] = value(soil, "n")
			row["kc"] = value(soil, "kc_kn") * 1000.0 * firmness
			row["kphi"] = value(soil, "kphi_kn") * 1000.0 * firmness
			row["cohesion"] = value(soil, "cohesion_kpa") * 1000.0
			row["tan_phi"] = tan(deg_to_rad(value(soil, "friction_angle_deg")))
			row["shear_k"] = value(soil, "shear_modulus_mm") / 1000.0
			row["repose_tan"] = tan(deg_to_rad(value(soil, "repose_deg")))
			row["tread_fill"] = value(soil, "tread_fill")
		rows.append(row)
	return rows
