class_name TrackPods
## Track pods: a triangle of track bolted to a wheel station's hub in place of its tyres (the track_pods shelf in
## parts.json). The hub's sprocket sits at the top of each pod and drives a rubber band round the pod's corner
## idlers and bogie wheels; the pod turns about the hub, held level by an anti-torque arm to the frame. A station
## with a pod keeps the tyres and rims it had, to go back to when the pods come off.

const SHELF := "track_pods"
const PAINTED := "res://art/parts/tracks/"


## The pods on the shelf, in the order they are written.
static func ids(catalog: PartsCatalog) -> PackedStringArray:
	var out := PackedStringArray()
	for id in catalog.ids(SHELF):
		if id != "about":
			out.append(id)
	return out


## The pod a station has, or {} for tyres.
static func of(model: RigModel, station: int) -> Dictionary:
	var id: String = model.stations[station].get("pod", "")
	if id == "" or not model.catalog.has(SHELF, id):
		return {}
	return model.catalog.entry(SHELF, id)


## How high the hub stands over flat ground with the pod level under it: down to the bottom of its lowest wheel
## and through the band.
static func hub_height(pod: Dictionary) -> float:
	var lowest := 0.0
	for wheel: Array in pod["wheels"]:
		lowest = minf(lowest, float(wheel[1]) - float(wheel[2]))
	return -lowest + float(pod["belt"]["thickness"])


## The pod as the rest of the rig sees a station's wheels: a "tyre" as tall as the hub stands, as wide as its
## band, as heavy as its sprocket. (RigModel.tyre_of gives this for a station with pods.)
static func as_tyre(pod: Dictionary) -> Dictionary:
	var belt: Dictionary = pod["belt"]
	return {
		"name": pod["name"], "about": pod.get("about", ""), "pod": true,
		"radius": hub_height(pod), "width": belt["width"], "rim_radius": float(pod["sprocket_radius"]) * 0.8, "sidewall": 0.05,
		"stiffness_kn_m": 3000, "rated_load_n": 40000, "loss_factor": 0.08, "lug_depth": belt["grouser"], "lug_void": belt["grouser_void"],
		"mass": pod["sprocket_kg"], "inertia_kg_m2": 0.5 * float(pod["sprocket_kg"]) * pow(float(pod["sprocket_radius"]), 2.0),
	}


## kg at a station's hub on each side with pods: the pod and its sprocket.
static func side_mass(pod: Dictionary) -> float:
	return float(pod["pod_kg"]) + float(pod["sprocket_kg"])


## The pod's wheels as RigTrack.discs gives a track's, in the pod's own frame (the hub at 0, the pod level):
## [centre, radius to the outside of the band], the sprocket first, then the idlers and bogie wheels.
static func discs(pod: Dictionary) -> Array:
	var thick: float = pod["belt"]["thickness"]
	var out := [[Vector2.ZERO, float(pod["sprocket_radius"]) + thick]]
	for wheel: Array in pod["wheels"]:
		out.append([Vector2(wheel[0], wheel[1]), float(wheel[2]) + thick])
	return out


## The outside of the band with the pod level, in its own frame (metres, y up).
static func loop(pod: Dictionary) -> PackedVector2Array:
	return RigTrack.loop_round(discs(pod))


## A station's "pod" entry of the physics' rig spec (RigSim.place_rig).
static func spec(pod: Dictionary) -> Dictionary:
	var belt: Dictionary = pod["belt"]
	var wheels := []
	var radii := []
	for wheel: Array in pod["wheels"]:
		wheels.append(Vector2(wheel[0], wheel[1]))
		radii.append(float(wheel[2]))
	return {
		"sprocket_radius": pod["sprocket_radius"], "wheels": wheels, "radii": radii,
		"mass": pod["pod_kg"], "inertia": pod["inertia_kg_m2"],
		"hold": pod["hold_nm_rad"], "hold_damping": pod["hold_damping"], "swing": deg_to_rad(pod["swing_deg"]),
		"belt": {
			"count": RigWeights.WHEELS_PER_AXLE, "width": belt["width"], "thickness": belt["thickness"], "pitch": belt["pitch"],
			"kg_per_m": belt["kg_per_m"], "grouser": belt["grouser"], "grouser_void": belt["grouser_void"], "rubber": belt["rubber"],
			"pad_stiffness": 8e6, "tension": float(belt["tension_kn"]) * 1000.0, "give": float(belt["give_kn_m"]) * 1000.0,
			"loss": belt["loss"], "loss_per_tension": belt["loss_per_tension"],
		},
	}


## Where the top left of the pod's painted frame picture is from the hub, metres (y up), the pod level: as
## artmaker/make_track_art.py lays it out, 0.06 m and the sprocket's radius beyond the wheels' axles and the hub.
static func frame_corner(pod: Dictionary) -> Vector2:
	var margin := 0.06 + float(pod["sprocket_radius"])
	var left := 0.0
	var top := 0.0
	for wheel: Array in pod["wheels"]:
		left = minf(left, float(wheel[0]))
		top = maxf(top, float(wheel[1]))
	return Vector2(left - margin, top + margin)


## The band as a track_links entry (for TrackArt), with the pod's id as its picture's name.
static func link(pod: Dictionary) -> Dictionary:
	var belt: Dictionary = pod["belt"]
	return { "pitch": belt["pitch"], "thickness": belt["thickness"], "grouser": belt["grouser"], "guide": belt["guide"], "rubber": belt["rubber"] }


## Put pods on a station (or take them off with ""), the hub raised or lowered so the bottom of what it stands on
## stays where it was.
static func fit(model: RigModel, station: int, id: String) -> void:
	var was: float = model.tyre_of(station)["radius"]
	model.stations[station]["pod"] = id
	model.stations[station]["hub"] = model.stations[station]["hub"] + Vector2(0.0, model.tyre_of(station)["radius"] - was)
