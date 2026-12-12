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
## How a soil differs from place to place along a drive, in patches PATCH_LENGTH metres long. Set by feel in
## soils.json, like any other value there.
const STRENGTH_VARIES := "strength_varies_pct"  # how far its firmness and grip swing, soft patch to hard (in the physics)
const BUMPS_VARY := "bumps_vary_pct"            # how far the height of its bumps and humps swings, smooth stretch to rough
const PATCH_LENGTH := "patch_length_m"
## What the lie of the ground is made from: when one of these changes, the ground must be laid again.
const LIE: Array[String] = [BUMPS, BUMP_SPACING, HUMPS, BUMPS_VARY, PATCH_LENGTH]
const LIE_SEED := 0x2545f491   # stirred into a place's seed, so its rough stretches are not its hard patches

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


## The colour each soil shows where it is laid bare and seen from far enough off that its pattern is lost:
## midway between its light and its dark, by soil number.
func bared_colours() -> PackedColorArray:
	var colours := PackedColorArray()
	for look in looks:
		colours.append(Color(String(look["light"])).lerp(Color(String(look["dark"])), 0.5))
	return colours


func index_of(id: String) -> int:
	var at := ids.find(id)
	if at < 0:
		push_error("Unknown soil '%s'" % id)
	return at


func is_rock(soil: int) -> bool:
	return _book[soil].get("rigid", false)


## Whether the tuning panel has this soil: a barge's deck is steel, not ground, and is not tuned.
func is_tuned(soil: int) -> bool:
	return _book[soil].get("tuned", true)


## Whether a soil is found on a continent at all (its `only_in`, if it has one, names the packs it is found
## in): the lavas are Hawaii's, and Australia has no snow.
func found_in(soil: int, pack: String) -> bool:
	return not _book[soil].has("only_in") or pack in _book[soil]["only_in"]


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
## place_seed says which stretch of country this is (GroundSource.place_seed), so its smooth stretches and
## rough ones lie where they lay the last time.
func shaped(soil: int, detail: TerrainDetail, x: float, with_bumps: bool = true, place_seed: int = 0) -> float:
	var rough := roughness(soil, x, place_seed)
	return detail.height(x, rough * value(soil, BUMPS) if with_bumps else 0.0, value(soil, BUMP_SPACING), rough * value(soil, HUMPS), value(soil, HUMPS))   # a dune keeps its shape: see TerrainDetail.height


## How tall this soil's bumps and humps stand at x against their set height: under 1 on a smooth stretch,
## over 1 on a rough one, and 1 everywhere if they are set not to vary. The patches are laid as the physics
## lays a soil's soft and hard ones, but are not the same patches: rough ground is no softer than smooth.
func roughness(soil: int, x: float, place_seed: int) -> float:
	var by := value(soil, BUMPS_VARY) / 100.0
	if by <= 0.0:
		return 1.0
	return RigSim.swing(by, RigSim.patch_noise(x, value(soil, PATCH_LENGTH), ((place_seed ^ LIE_SEED) + 7919 * soil) & 0x7fffffff))


## The tallest roughness() can make this soil's bumps and humps.
func roughest(soil: int) -> float:
	return 1.0 + value(soil, BUMPS_VARY) / 100.0


## Every soil the same everywhere and its bumps the same height all along, for measuring one thing at a time.
func stop_varying() -> void:
	for soil in ids.size():
		_tuned[soil][STRENGTH_VARIES] = 0.0
		_tuned[soil][BUMPS_VARY] = 0.0
	changed.emit()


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


## How wet the weather has made the ground (Weather.wet), 0 dry to 1 soaked: rubber grips less on it.
var wet := 0.0
# How much grip rubber keeps on soaked ground, by the soil: rock gets slick in the rain, soft ground less so
# (its grip is mostly in the soil's own shear). Rough figures for tyres on wet against dry stone: about two thirds.
const WET_GRIP_ROCK := 0.65
const WET_GRIP_SOFT := 0.85


## Rows for RigSim.set_soils(), in SI units.
func physics_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for soil in ids.size():
		var row := {
			"id": ids[soil],
			"rigid": is_rock(soil),
			"rubber_mu": value(soil, "rubber_grip") * lerpf(1.0, WET_GRIP_ROCK if is_rock(soil) else WET_GRIP_SOFT, wet),
			"density": value(soil, "density_kg_m3"),
			"varies_by": value(soil, STRENGTH_VARIES) / 100.0,
			"varies_over": value(soil, PATCH_LENGTH),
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
			# fresh snow pressed down under a wheel becomes packed snow (soils.json packs_into, packs_after_m)
			var into := ids.find(String(_book[soil].get("packs_into", "")))
			if into >= 0:
				row["packs_into"] = into
				row["packs_after"] = value(soil, "packs_after_m")
		rows.append(row)
	return rows
