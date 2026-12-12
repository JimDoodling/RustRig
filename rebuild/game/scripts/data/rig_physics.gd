class_name RigPhysics
## Turns a rig into what the physics needs to build it (RigSim.place_rig), and says where its moving pieces
## are when it stands as drawn. Everything in SI units. Give it a rig with only what is held on it
## (RigCheck.held_copy): it builds whatever it is given.


static func spec(model: RigModel) -> Dictionary:
	# a bent rig still has the springs and the weights it was built with: only its shape is as it now lies
	var built := model if model.straight.is_empty() else model.as_built()
	var driveline := RigDriveline.new(built)
	var weights := RigWeights.new(built, driveline)
	# the springs were fitted to the rig as it left the garage, not to a load it has since been given: it squats under one
	var sprung_for := weights if weights.freight == 0.0 else RigWeights.new(built, driveline, false)
	var out := { "drag_area": model.drag_area, "frame_width": model.width, "tubes": [], "masses": weights.lumps, "stations": [] }
	var radius := model.tube_radius()
	var kg_per_m := model.tube_kg_per_m() * RigWeights.STEEL_SIDES
	for i in model.tubes.size():
		var ends := model.tube_ends(i)
		out["tubes"].append({ "a": ends[0], "b": ends[1], "radius": radius, "kg_per_m": kg_per_m })
	for i in model.stations.size():
		out["stations"].append(_station(model, built, i, sprung_for))
	out["driveline"] = _driveline(built, driveline)
	for i in model.stations.size():   # a shaft that has snapped, or that the bent frame has pulled out of line, turns nothing
		out["driveline"]["axles"][i]["connected"] = out["driveline"]["axles"][i]["connected"] and not model.stations[i]["shaft_out"] and not model.stations[i]["snapped"]
	var winch := RigWinch.of(model)
	if not winch.is_empty():
		out["winch"] = RigWinch.spec(winch)
	var track := RigTrack.spec(model)
	if not track.is_empty():
		out["track"] = track
	return out


## The shape of a rig's frame alone, as RigSim.reshape_rig takes it: [its tubes' ends, each station's arm
## pivot and coilover top].
static func shape(model: RigModel) -> Array[PackedFloat64Array]:
	var tubes := PackedFloat64Array()
	for i in model.tubes.size():
		var ends := model.tube_ends(i)
		tubes.append_array([ends[0].x, ends[0].y, ends[1].x, ends[1].y])
	var mounts := PackedFloat64Array()
	for station in model.stations:
		mounts.append_array([station["arm_pivot"].x, station["arm_pivot"].y, station["shock_top"].x, station["shock_top"].y])
	return [tubes, mounts]


## The same list RigSim.rig_bodies() gives, for the rig standing as drawn with its frame at (0, 0).
static func design_pose(model: RigModel) -> PackedFloat64Array:
	var out := PackedFloat64Array([0.0, 0.0, 0.0])
	for i in model.stations.size():
		var s := model.stations[i]
		var bottom := model.shock_bottom(i)
		out.append_array([s["arm_pivot"].x, s["arm_pivot"].y, 0.0, s["hub"].x, s["hub"].y, 0.0, bottom.x, bottom.y, s["shock_top"].x, s["shock_top"].y])
	return out


# built: the same rig before anything bent it, which is what its springs were fitted to.
static func _station(model: RigModel, built: RigModel, index: int, weights: RigWeights) -> Dictionary:
	var station := model.stations[index]
	var tyre := model.tyre_of(index)
	var axle := model.axle_of(index)
	var breaking := model.catalog.breaking()
	var coilover := SpringFit.coilover(built, index, weights)
	# driven onto its stop harder than this, a coilover loses its oil: so much more than first brings it metal to metal
	coilover["blow_force"] = breaking.get("coilover_past_its_stop", 0.0) * (_spring_force(coilover, coilover["min_length"]) + coilover["bump_stop_rate"] * coilover["bump_stop_length"])
	var pod := TrackPods.of(model, index)
	var out := {
		"flats": station["flats"],
		"blown": station["blown"],
		"hub": station["hub"],
		"arm_pivot": station["arm_pivot"],
		"shock_top": station["shock_top"],
		"shock_on_arm": station["shock_on_arm"],
		"arm_mass": axle["arm_mass"],
		"hub_mass": axle["hub_mass"],
		"brake_torque": axle["brake_nm"],
		"handbrake_torque": station["handbrake_nm"],
		"tyre": {
			"count": RigWeights.WHEELS_PER_AXLE,
			"radius": tyre["radius"],
			"width": tyre["width"],
			"rim_radius": tyre["rim_radius"],
			"sidewall": tyre["sidewall"],
			"vertical_stiffness": tyre["stiffness_kn_m"] * 1000.0,
			"rated_load": tyre["rated_load_n"],
			"loss_factor": tyre["loss_factor"],
			"lug_depth": tyre["lug_depth"] + float(model.grip_of(index).get("lug_add", 0.0)),
			"grip_floor": float(model.grip_of(index).get("grip_floor", 0.0)),
			"lug_void": tyre["lug_void"],
			"mass": model.wheel_mass(index),
			"inertia": model.wheel_inertia(index),
			"pinch_load": tyre.get("pinch_load_n", breaking.get("pinch_per_rated_load", 0.0) * tyre["rated_load_n"]),
		},
		"coilover": coilover,
	}
	if not pod.is_empty():   # pods on the hub: its "tyre" is the sprocket, and the pod (frame and band) is its own body
		out["pod"] = TrackPods.spec(pod)
		out["tyre"]["mass"] = pod["sprocket_kg"]
	return out


static func _driveline(model: RigModel, driveline: RigDriveline) -> Dictionary:
	var axles := []
	for i in model.stations.size():
		var axle := model.axle_of(i)
		var shaft := driveline.shaft_to(i)
		axles.append({
			"final_drive": model.stations[i]["final_drive"],
			"shaft_stiffness": axle["shaft_stiffness_nm_rad"],
			"shaft_damping": axle["shaft_damping_nms_rad"],
			# gears at the hubs come after the shafts: the same shafts stand so many times the twist at the wheels
			"shaft_strength": axle.get("shaft_strength_nm", 0.0) * model.catalog.entry("axle_gears", model.gears_of(i)).get("at_the_hubs", 1.0),
			"connected": not shaft.is_empty(),
			"part_time": shaft.get("part_time", false),
		})
	var out := { "has_engine": not driveline.engine.is_empty(), "has_gearbox": not driveline.gearbox.is_empty(), "axles": axles }
	if not driveline.engine.is_empty():
		var engine: Dictionary = driveline.engine["def"]["engine"]
		out["engine"] = {
			"torque": _rpm_curve(engine["torque_nm_at_rpm"], 0),
			"idle": _rad_s(engine["idle_rpm"]),
			"redline": _rad_s(engine["redline_rpm"]),
			"inertia": engine["inertia_kg_m2"],
			"friction_static": engine["friction_nm"],
			"friction_per_rad": engine["friction_nm_per_1000rpm"] / _rad_s(1000.0),
		}
	if not driveline.gearbox.is_empty():
		var gearbox: Dictionary = driveline.gearbox["def"]["gearbox"]
		var converter: Dictionary = driveline.gearbox["def"]["converter"]
		out["converter"] = {
			"capacity": converter["capacity_at_speed_ratio"],
			"torque_ratio": converter["torque_ratio_at_speed_ratio"],
			"coupling_ratio": converter["coupling_speed_ratio"],
		}
		out["gearbox"] = {
			"ratios": gearbox["ratios"],
			"reverse": gearbox["reverse"],
			"efficiency": gearbox["efficiency"],
			"shift_time": gearbox["shift_time_s"],
			"shift_gap": gearbox["shift_gap_s"],
			"upshift": _rpm_curve(gearbox["upshift_rpm_at_throttle"], 1),
			"downshift": _rpm_curve(gearbox["downshift_rpm_at_throttle"], 1),
		}
		if not driveline.engine.is_empty():  # an engine built to rev higher has its gearbox set to change later
			var engine: Dictionary = driveline.engine["def"]["engine"]
			var higher: float = engine["redline_rpm"] / engine.get("stock_redline_rpm", engine["redline_rpm"])
			for curve: String in ["upshift", "downshift"]:
				for point: Array in out["gearbox"][curve]:
					point[1] *= higher
	if driveline.has_transfer_case():
		var transfer: Dictionary = driveline.transfer["def"]["transfer"]
		out["transfer"] = { "high": transfer["high"], "low": transfer["low"], "crawl": transfer.get("crawl", 0.0), "shift_time": transfer["shift_time_s"] }
	else:  # one shaft straight from the gearbox: one ratio, and no low range to change to
		out["transfer"] = { "high": 1.0, "low": 1.0, "shift_time": 0.5 }
	return out


# The spring force of one coilover at a length, as the physics works it out (rig_spec.h): two springs
# stacked work together until the crossover, then the main one alone.
static func _spring_force(coilover: Dictionary, length: float) -> float:
	if length >= coilover["free_length"]:
		return 0.0
	var both: float = coilover["spring_rate"] * coilover["tender_rate"] / (coilover["spring_rate"] + coilover["tender_rate"])
	if length >= coilover["crossover_length"]:
		return both * (coilover["free_length"] - length)
	return both * (coilover["free_length"] - coilover["crossover_length"]) + coilover["spring_rate"] * (coilover["crossover_length"] - length)


static func _rad_s(rpm: float) -> float:
	return rpm * TAU / 60.0


# A curve whose column `rpm_column` is in rpm, with that column turned into rad/s.
static func _rpm_curve(points: Array, rpm_column: int) -> Array:
	var out := []
	for point: Array in points:
		var converted := point.duplicate()
		converted[rpm_column] = _rad_s(point[rpm_column])
		out.append(converted)
	return out
