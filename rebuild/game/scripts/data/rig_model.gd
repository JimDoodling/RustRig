class_name RigModel
extends RefCounted
## A rig as it is saved (data/rigs/*.json) joined with the parts it names. It hands the physics the numbers
## it needs and the views the shapes to draw. It holds no moving state.

const STEEL_SIDES := 2  # every tube in the side view is a pair: one on each side of the rig

var name := ""
var paint := Color.WHITE
var width := 1.4
var drag_area := 1.6
var tube_radius := 0.022
var tube_kg_per_m := 3.0
var nodes: Dictionary[String, Vector2] = {}
var tubes: Array[PackedVector2Array] = []   # [a, b] in the rig's frame
var parts: Array[Dictionary] = []           # { id, def, at: Vector2, flip: bool }
var stations: Array[Dictionary] = []        # the saved station joined with its tyre, coilover and axle
var _driveline: Dictionary = {}
var _catalog: PartsCatalog


static func load_file(path: String, catalog: PartsCatalog) -> RigModel:
	var rig := RigModel.new()
	rig._catalog = catalog
	var data: Variant = JsonFile.read(path)
	if data == null:
		return rig
	if int(data.get("format", 0)) != 1:
		push_error("%s: this build reads rig format 1" % path)
		return rig
	rig.name = data["name"]
	rig.paint = Color(String(data["paint"]))
	rig.width = data["width"]
	rig.drag_area = data["drag_area"]

	var stock := catalog.tube_stock(data["tube_stock"])
	var outside: float = stock["outside_mm"] / 1000.0
	var inside: float = outside - 2.0 * stock["wall_mm"] / 1000.0
	rig.tube_radius = outside / 2.0
	rig.tube_kg_per_m = PI / 4.0 * (outside * outside - inside * inside) * stock["density_kg_m3"]

	for key: String in data["nodes"]:
		rig.nodes[key] = JsonFile.vec(data["nodes"][key])
	for pair: Array in data["tubes"]:
		rig.tubes.append(PackedVector2Array([rig._point(pair[0]), rig._point(pair[1])]))
	for placed: Dictionary in data["parts"]:
		rig.parts.append({
			"id": placed["part"],
			"def": catalog.part(placed["part"]),
			"at": JsonFile.vec(placed["at"]),
			"flip": placed.get("flip", false),
		})
	for saved: Dictionary in data["stations"]:
		var station := saved.duplicate()
		station["hub"] = JsonFile.vec(saved["hub"])
		station["arm_pivot"] = JsonFile.vec(saved["arm_pivot"])
		station["shock_top"] = rig._point(saved["shock_top"])
		station["tyre"] = catalog.tyre(saved["tyre"])
		station["coilover"] = catalog.coilover(saved["coilover"])
		station["axle"] = catalog.axle(saved["axle"])
		rig.stations.append(station)
	rig._driveline = data["driveline"]
	return rig


## Where a placed part sits, or Vector2.INF if the rig has none of it.
func part_position(id: String) -> Vector2:
	for placed in parts:
		if placed["id"] == id:
			return placed["at"]
	return Vector2.INF


func placed_part(id: String) -> Dictionary:
	for placed in parts:
		if placed["id"] == id:
			return placed
	return {}


## The dictionary RigSim.place_rig() takes. Everything in SI units.
func physics_spec() -> Dictionary:
	var spec := { "drag_area": drag_area, "frame_width": width, "tubes": [], "masses": [], "stations": [] }
	for tube in tubes:
		spec["tubes"].append({ "a": tube[0], "b": tube[1], "radius": tube_radius, "kg_per_m": tube_kg_per_m * STEEL_SIDES })
	for key in nodes:  # the cross tube that joins the two sides at each node
		spec["masses"].append({ "at": nodes[key], "mass": width * tube_kg_per_m, "inertia": 0.0 })
	for placed in parts:
		var def: Dictionary = placed["def"]
		var size := JsonFile.vec(def["size"])
		spec["masses"].append({ "at": placed["at"], "mass": def["mass"], "inertia": def["mass"] * size.length_squared() / 12.0 })
	for station in stations:
		spec["stations"].append(_station_spec(station))
	spec["driveline"] = _driveline_spec()
	return spec


func _point(value: Variant) -> Vector2:
	if value is String:
		if not nodes.has(value):
			push_error("Rig '%s' has no node '%s'" % [name, value])
			return Vector2.ZERO
		return nodes[value]
	return JsonFile.vec(value)


func _station_spec(station: Dictionary) -> Dictionary:
	var tyre: Dictionary = station["tyre"]
	var shock: Dictionary = station["coilover"]
	var axle: Dictionary = station["axle"]
	return {
		"hub": station["hub"],
		"arm_pivot": station["arm_pivot"],
		"shock_top": station["shock_top"],
		"shock_on_arm": station["shock_on_arm"],
		"arm_mass": axle["arm_mass"],
		"hub_mass": axle["hub_mass"],
		"brake_torque": axle["brake_nm"],
		"handbrake": station.get("handbrake", false),
		"tyre": {
			"count": 2,
			"radius": tyre["radius"],
			"width": tyre["width"],
			"rim_radius": tyre["rim_radius"],
			"sidewall": tyre["sidewall"],
			"vertical_stiffness": tyre["stiffness_kn_m"] * 1000.0,
			"rated_load": tyre["rated_load_n"],
			"loss_factor": tyre["loss_factor"],
			"lug_depth": tyre["lug_depth"],
			"lug_void": tyre["lug_void"],
			"mass": tyre["mass"],
			"inertia": tyre["inertia_kg_m2"],
		},
		"coilover": {
			"count": 2,
			"spring_rate": station["spring_lower_n_mm"] * 1000.0,
			"tender_rate": station["spring_upper_n_mm"] * 1000.0,
			"crossover_length": station["crossover_length"],
			"free_length": station["free_length"],
			"max_length": shock["extended"],
			"min_length": shock["compressed"],
			"damping_bump": shock["damping_bump_ns_m"],
			"damping_rebound": shock["damping_rebound_ns_m"],
			"bump_stop_length": shock["bump_stop"],
			"bump_stop_rate": shock["bump_stop_kn_m"] * 1000.0,
		},
	}


func _driveline_spec() -> Dictionary:
	var engine: Dictionary = _catalog.part(_driveline["engine"])["engine"]
	var transmission := _catalog.part(_driveline["transmission"])
	var gearbox: Dictionary = transmission["gearbox"]
	var converter: Dictionary = transmission["converter"]
	var transfer: Dictionary = _catalog.part(_driveline["transfer_case"])["transfer"]
	var axles := []
	for station in stations:
		var axle: Dictionary = station["axle"]
		axles.append({
			"final_drive": station["final_drive"],
			"shaft_stiffness": axle["shaft_stiffness_nm_rad"],
			"shaft_damping": axle["shaft_damping_nms_rad"],
			"part_time": station["driven"] == "four_wheel_drive",
		})
	return {
		"engine": {
			"torque": _rpm_curve(engine["torque_nm_at_rpm"], 0),
			"idle": _rad_s(engine["idle_rpm"]),
			"redline": _rad_s(engine["redline_rpm"]),
			"inertia": engine["inertia_kg_m2"],
			"friction_static": engine["friction_nm"],
			"friction_per_rad": engine["friction_nm_per_1000rpm"] / _rad_s(1000.0),
		},
		"converter": {
			"capacity": converter["capacity_at_speed_ratio"],
			"torque_ratio": converter["torque_ratio_at_speed_ratio"],
			"coupling_ratio": converter["coupling_speed_ratio"],
		},
		"gearbox": {
			"ratios": gearbox["ratios"],
			"reverse": gearbox["reverse"],
			"efficiency": gearbox["efficiency"],
			"shift_time": gearbox["shift_time_s"],
			"shift_gap": gearbox["shift_gap_s"],
			"upshift": _rpm_curve(gearbox["upshift_rpm_at_throttle"], 1),
			"downshift": _rpm_curve(gearbox["downshift_rpm_at_throttle"], 1),
		},
		"transfer": { "high": transfer["high"], "low": transfer["low"], "shift_time": transfer["shift_time_s"] },
		"axles": axles,
	}


static func _rad_s(rpm: float) -> float:
	return rpm * TAU / 60.0


## A curve whose column `rpm_column` is in rpm, with that column turned into rad/s.
static func _rpm_curve(points: Array, rpm_column: int) -> Array:
	var out := []
	for point: Array in points:
		var converted := point.duplicate()
		converted[rpm_column] = _rad_s(point[rpm_column])
		out.append(converted)
	return out
