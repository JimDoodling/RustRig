class_name RigWeights
extends RefCounted
## What a rig weighs and where: every lump of mass that rides on the frame (parts, panels, shafts), and how the weight comes down
## on each axle when the rig stands on level ground.

const G := 9.81
const STEEL_SIDES := 2      # every tube drawn side-on is a pair, one each side of the rig
const WHEELS_PER_AXLE := 2

var lumps: Array[Dictionary] = []  # { at, mass, inertia }: parts, panels, cross tubes and prop shafts
var frame_mass := 0.0              # kg on the springs: tubes and lumps
var mass := 0.0                    # kg, everything
var centre := Vector2.ZERO         # centre of mass of everything, standing as drawn
var loads := PackedFloat64Array()  # N the ground carries under each station
var freight := 0.0                 # kg of what is weighed that is a load taken on (Loading), not the rig's own


## with_freight false: the rig as it left the garage, without the load it has been given to carry.
func _init(model: RigModel, driveline: RigDriveline, with_freight := true) -> void:
	var moment := Vector2.ZERO
	var kg_per_m := model.tube_kg_per_m()
	for i in model.tubes.size():
		var ends := model.tube_ends(i)
		var tube_mass := ends[0].distance_to(ends[1]) * kg_per_m * STEEL_SIDES
		frame_mass += tube_mass
		moment += (ends[0] + ends[1]) / 2.0 * tube_mass
	for key in model.nodes:  # the cross tube that joins the two sides at each node
		lumps.append({ "at": model.nodes[key], "mass": model.width * kg_per_m, "inertia": 0.0 })
	for piece in model.fitted():
		var part_mass: float = piece["def"]["mass"]
		if piece["def"].get("freight", false):
			if not with_freight:
				continue
			freight += part_mass
		# (a carried rig's weight is centred where that rig's own is, not in the middle of the room it takes)
		var centred: Vector2 = piece["at"] + (RigModel.mirrored(JsonFile.vec(piece["def"]["mass_at"]), piece["flip"]) if piece["def"].has("mass_at") else Vector2.ZERO)
		lumps.append({ "at": centred, "mass": part_mass, "inertia": part_mass * JsonFile.vec(piece["def"]["size"]).length_squared() / 12.0 })
	for i in model.panels.size():
		var outline: PackedVector2Array = model.panels[i]["points"]
		var across := Rect2(outline[0], Vector2.ZERO)
		for point in outline:
			across = across.expand(point)
		lumps.append({ "at": model.panel_centre(i), "mass": model.panel_mass(i), "inertia": model.panel_mass(i) * across.size.length_squared() / 12.0 })
	var belt := RigTrack.loop(model)   # the crawler track's links, spread round the loop
	if not belt.is_empty():
		var links := RigTrack.links_mass(model)
		var middle := Vector2.ZERO
		var across := Rect2(belt[0], Vector2.ZERO)
		for point in belt:
			middle += point / belt.size()
			across = across.expand(point)
		lumps.append({ "at": middle, "mass": links, "inertia": links * across.size.length_squared() / 12.0 })
	var shaft := model.catalog.prop_shaft()
	for drawn in driveline.shafts:
		var path: PackedVector2Array = drawn["path"]
		for k in path.size() - 1:
			lumps.append({ "at": (path[k] + path[k + 1]) / 2.0, "mass": path[k].distance_to(path[k + 1]) * shaft["kg_per_m"], "inertia": 0.0 })
		for joint in path:
			lumps.append({ "at": joint, "mass": shaft["joint_kg"], "inertia": 0.0 })
	for lump in lumps:
		frame_mass += lump["mass"]
		moment += lump["at"] * lump["mass"]
	mass = frame_mass
	for i in model.stations.size():
		var station := model.stations[i]
		var arm_mass: float = model.axle_of(i)["arm_mass"]
		mass += arm_mass + wheel_end(model, i)
		moment += (station["arm_pivot"] + station["hub"]) / 2.0 * arm_mass + station["hub"] * wheel_end(model, i)
	centre = moment / mass if mass > 0.0 else Vector2.ZERO
	_share_out(model)


## kg at a station's hub: the wheels, the axle housing and the brakes.
static func wheel_end(model: RigModel, station: int) -> float:
	return model.wheel_mass(station) * WHEELS_PER_AXLE + model.axle_of(station)["hub_mass"]


## The share of the rig's weight a station carries, 0..1.
func share(station: int) -> float:
	return loads[station] / (mass * G) if mass > 0.0 else 0.0


# Two axles carry what balances the rig. More than two share it out as a stiff beam on equal springs would:
# the load changes in a straight line from tail to nose.
func _share_out(model: RigModel) -> void:
	var count := model.stations.size()
	loads.resize(count)
	if count == 0:
		return
	var weight := mass * G
	var sum_x := 0.0
	var sum_xx := 0.0
	for station in model.stations:
		sum_x += station["hub"].x
		sum_xx += station["hub"].x * station["hub"].x
	var spread := count * sum_xx - sum_x * sum_x
	for i in count:
		if spread < 1e-6:
			loads[i] = weight / count
		else:
			var level := weight * (sum_xx - sum_x * centre.x) / spread
			var slope := weight * (count * centre.x - sum_x) / spread
			loads[i] = maxf(0.0, level + slope * model.stations[i]["hub"].x)
