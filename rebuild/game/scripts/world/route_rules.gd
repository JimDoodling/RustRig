class_name RouteRules
extends RefCounted
## How a route across the map becomes ground to drive: the scale of the drive and what each surface on the
## map lays down (data/route_ground.json, with a continent's own ground.json laid over it), and how the
## pack draws its soils.

const RIVER_ROOM := 6.0   # metres: the land beside shows a river's level water this far from the map's own height there, and no further
const FLOOD_WADE_M := 0.6 # game metres of flood water over the map's ground from which it is too deep to wade: open water, as a river is

var game_m_per_real_km := 150.0
var height_scale := 1.4
var water := 0.0               # how wet the times are: -1 the worst drought, 0 as the map has it, 1 the worst flood (MapData.use_water)
var blend_m := 6.0             # two surfaces meet over this distance
var ford_depth_m := 0.5        # how far a water crossing's bed lies below its banks
var ford_bank_m := 8.0         # run of each bank down to the bed
var shortest_stretch_m := 30.0 # a shorter sliver of a surface is taken into its neighbour
var soils: SoilTable
var looks := {}                # how this pack draws soils that it draws its own way: see SoilTable.use_looks
var soil_order := PackedInt32Array()  # soil numbers, top of the ground first
var surfaces: Array[Dictionary] = []  # { id, name, drivable, ford, thickness (per soil in soil_order), top_soil, detail }


## The rules in `path`; `own_path`, if there is such a file, is a continent's own ground: each surface it
## names takes the place of the one with the same id (see MapData.beside).
static func load_file(path: String, soils: SoilTable, own_path: String = "") -> RouteRules:
	var rules := RouteRules.new()
	rules.soils = soils
	var data: Variant = JsonFile.read(path)
	if data == null:
		return rules
	if int(data.get("format", 0)) != 1:
		push_error("%s: this build reads route ground format 1" % path)
		return rules
	var rows: Array = data["surfaces"].duplicate()
	if own_path != "" and FileAccess.file_exists(own_path):
		var own: Variant = JsonFile.read(own_path)
		if own != null and int(own.get("format", 0)) == 1:
			for row: Dictionary in own["surfaces"]:
				var place := rows.size()
				for n in rows.size():
					if rows[n]["id"] == row["id"]:
						place = n
				if place == rows.size():
					rows.append(row)
				else:
					rows[place] = row
		elif own != null:
			push_error("%s: this build reads route ground format 1" % own_path)
	rules.game_m_per_real_km = data["game_m_per_real_km"]
	rules.height_scale = data["height_scale"]
	if own_path != "" and FileAccess.file_exists(own_path):   # a continent may have its own two scales
		var scales: Variant = JsonFile.read(own_path)
		if scales != null:
			rules.game_m_per_real_km = scales.get("game_m_per_real_km", rules.game_m_per_real_km)
			rules.height_scale = scales.get("height_scale", rules.height_scale)
	rules.blend_m = data["blend_m"]
	rules.ford_depth_m = data["ford_depth_m"]
	rules.ford_bank_m = data["ford_bank_m"]
	rules.shortest_stretch_m = data["shortest_stretch_m"]
	if own_path != "" and FileAccess.file_exists(own_path):   # and its own looks for the soils, and shortest stretch
		var pack: Variant = JsonFile.read(own_path)
		if pack != null:
			rules.looks = pack.get("looks", {})
			rules.shortest_stretch_m = pack.get("shortest_stretch_m", rules.shortest_stretch_m)
	for id: String in data["soil_order"]:
		rules.soil_order.append(soils.index_of(id))
	var bedrock := rules.soil_order[rules.soil_order.size() - 1]
	for row: Dictionary in rows:
		var thickness := PackedFloat32Array()
		thickness.resize(rules.soil_order.size())
		var layers: Array = row["layers"]
		for i in layers.size():
			var soil := soils.index_of(layers[i]["soil"])
			var place := rules.soil_order.find(soil)
			if place < 0:
				push_error("%s: surface '%s' uses a soil that is not in soil_order" % [path, row["id"]])
			elif i < layers.size() - 1:
				thickness[place] = layers[i]["thickness"]
			elif soil != bedrock:
				push_error("%s: the last layer of surface '%s' must be the last soil in soil_order" % [path, row["id"]])
		rules.surfaces.append({
			"id": row["id"], "name": row["name"], "drivable": row.get("drivable", true), "ford": row.get("ford", false),
			"thickness": thickness, "top_soil": soils.index_of(layers[0]["soil"]), "detail": row["detail"],
		})
	return rules


## The two scales can be tuned from the map screen; a tuning file keeps what differs from the data file.
func load_tuning(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JsonFile.read(path)
	if data == null:
		return
	game_m_per_real_km = data.get("game_m_per_real_km", game_m_per_real_km)
	height_scale = data.get("height_scale", height_scale)
	water = clampf(data.get("water", water), -1.0, 1.0)


## Tell a map how wet the times are, as these rules have it.
func wet(map: MapData) -> void:
	map.use_water(water, FLOOD_WADE_M / height_scale)


func save_tuning(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({
		"about": "The scale of the drive and how wet the times are (water: -1 the worst drought, 0 as the map has it, 1 the worst flood), set on the map screen. Laid over data/route_ground.json.",
		"game_m_per_real_km": game_m_per_real_km, "height_scale": height_scale, "water": water }, "\t"))
	return true


## How steep a real slope (metres of rise per kilometre) is to drive, in degrees.
func driven_slope_deg(rise_m_per_km: float) -> float:
	return rad_to_deg(atan(rise_m_per_km * height_scale / game_m_per_real_km))


## The furthest any surface's small shapes can put the ground above or below the map's smooth height, as tuned now.
func tallest_shape() -> float:
	var most := 0.0
	for surface in surfaces:
		var soil: int = surface["top_soil"]
		var rough := soils.roughest(soil)   # its roughest stretch
		var reach := TerrainDetail.tallest(surface["detail"], rough * soils.value(soil, SoilTable.BUMPS), rough * soils.value(soil, SoilTable.HUMPS), soils.value(soil, SoilTable.HUMPS))
		most = maxf(most, reach + (ford_depth_m if surface["ford"] else 0.0))
		if surface["ford"] and surface["drivable"]:
			most = maxf(most, RIVER_ROOM)
	return most + Obstacles.shared().tallest()   # the player's own obstacles lie over the ground's shapes


## The rule for each value of a map's surface map, in the map's order.
func for_map(map: MapData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in map.surface_names:
		var found := {}
		for surface in surfaces:
			if surface["id"] == id:
				found = surface
		if found.is_empty():
			push_error("No rule for the map surface '%s'" % id)
		out.append(found)
	return out
