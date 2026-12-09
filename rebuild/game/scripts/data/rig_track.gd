class_name RigTrack
## A rig's crawler track, worked out from its parts: a drive sprocket and an idler bolted to the frame, the
## return rollers, and every wheel station whose hub lies between the sprocket and the idler (the road
## wheels). The belt, chosen from the track_links shelf, wraps round the outside of them all. With no
## sprocket or no idler there is no track, and the wheels are wheels. Side on, one track stands for the
## pair, one each side of the rig.

const MOST_TENSION_KN := 60.0
## Below this on the adjuster the track is not snug at all: it sags on the frame and the physics is given the shortfall as slack.
const SNUG_KN := 8.0
const COUNT := 2            # tracks, one each side
const DISC_POINTS := 28     # corners laid round each wheel when the loop is worked out (as the physics does)


## The track's wheels and belt: { sprocket, sprocket_radius, idler, idler_radius, rollers (rig frame),
## roller_radius, stations (the road wheels), links (its id), link (its entry) }. Empty with no track.
static func of(model: RigModel) -> Dictionary:
	var sprocket := {}
	var idler := {}
	var rollers := PackedVector2Array()
	var roller_radius := 0.09
	for placed in model.parts:
		var def := model.catalog.part(placed["part"])
		if not def.has("track"):
			continue
		match String(def["track"]["role"]):
			"sprocket":
				sprocket = { "at": placed["at"], "radius": float(def["track"]["radius"]) }
			"idler":
				idler = { "at": placed["at"], "radius": float(def["track"]["radius"]) }
			"roller":
				rollers.append(placed["at"])
				roller_radius = float(def["track"]["radius"])
	if sprocket.is_empty() or idler.is_empty():
		return {}
	var lo := minf(sprocket["at"].x, idler["at"].x)
	var hi := maxf(sprocket["at"].x, idler["at"].x)
	var on := PackedInt32Array()
	for i in model.stations.size():
		var x: float = model.stations[i]["hub"].x
		if x > lo and x < hi:
			on.append(i)
	var links := model.track_links if model.track_links != "" else model.catalog.ids("track_links")[0]
	return {
		"sprocket": sprocket["at"], "sprocket_radius": sprocket["radius"],
		"idler": idler["at"], "idler_radius": idler["radius"],
		"rollers": rollers, "roller_radius": roller_radius,
		"stations": on, "links": links, "link": model.catalog.entry("track_links", links),
	}


## The track's parts that are on the rig, whether or not they make a track yet: { sprocket, idler, rollers }
## (counts), for the garage to say what is missing.
static func parts_on(model: RigModel) -> Dictionary:
	var out := { "sprocket": 0, "idler": 0, "roller": 0 }
	for placed in model.parts:
		var def := model.catalog.part(placed["part"])
		if def.has("track"):
			out[String(def["track"]["role"])] += 1
	return out


## The wheels the belt goes round, standing as drawn: [centre, radius to the outside of the belt] each, the
## sprocket first, then the idler, the rollers and the road wheels.
static func discs(model: RigModel, track: Dictionary) -> Array:
	var thick: float = track["link"]["thickness"]
	var out := [[track["sprocket"], track["sprocket_radius"] + thick], [track["idler"], track["idler_radius"] + thick]]
	for roller: Vector2 in track["rollers"]:
		out.append([roller, track["roller_radius"] + thick])
	for i: int in track["stations"]:
		out.append([model.stations[i]["hub"], model.tyre_of(i)["radius"] + thick])
	return out


## The outside of the belt round discs as discs() gives them, anticlockwise.
static func loop_round(around: Array) -> PackedVector2Array:
	var points: Array[Vector2] = []
	for disc: Array in around:
		for j in DISC_POINTS:
			points.append(disc[0] + Vector2.from_angle(TAU * (j + 0.5) / DISC_POINTS) * float(disc[1]))
	points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var hull: Array[Vector2] = []
	for p in points:
		while hull.size() >= 2 and (hull[-1] - hull[-2]).cross(p - hull[-2]) <= 0.0:
			hull.pop_back()
		hull.append(p)
	var lower := hull.size() + 1
	for k in range(points.size() - 2, -1, -1):
		var p := points[k]
		while hull.size() >= lower and (hull[-1] - hull[-2]).cross(p - hull[-2]) <= 0.0:
			hull.pop_back()
		hull.append(p)
	hull.pop_back()
	return PackedVector2Array(hull)


## The outside of the belt with the rig standing as drawn, in its own frame. Empty with no track.
static func loop(model: RigModel) -> PackedVector2Array:
	var track := of(model)
	return PackedVector2Array() if track.is_empty() else loop_round(discs(model, track))


static func length(around: PackedVector2Array) -> float:
	var sum := 0.0
	for k in around.size():
		sum += around[k].distance_to(around[(k + 1) % around.size()])
	return sum


## kg of both tracks' links.
static func links_mass(model: RigModel) -> float:
	var track := of(model)
	if track.is_empty():
		return 0.0
	return length(loop_round(discs(model, track))) * float(track["link"]["kg_per_m"]) * COUNT


## How many links make one track.
static func link_count(model: RigModel) -> int:
	var track := of(model)
	if track.is_empty():
		return 0
	return ceili(length(loop_round(discs(model, track))) / float(track["link"]["pitch"]))


## The track entry of the physics' rig spec (RigSim.place_rig), or empty with no track.
static func spec(model: RigModel) -> Dictionary:
	var track := of(model)
	if track.is_empty():
		return {}
	var link: Dictionary = track["link"]
	var rollers := []
	for roller: Vector2 in track["rollers"]:
		rollers.append(roller)
	return {
		"stations": Array(track["stations"]),
		"sprocket": track["sprocket"], "sprocket_radius": track["sprocket_radius"],
		"idler": track["idler"], "idler_radius": track["idler_radius"],
		"rollers": rollers, "roller_radius": track["roller_radius"],
		"count": COUNT,
		"width": link["width"], "thickness": link["thickness"], "pitch": link["pitch"], "kg_per_m": link["kg_per_m"],
		"grouser": link["grouser"], "grouser_void": link["grouser_void"], "rubber": link["rubber"],
		"strength": float(link["strength_kn"]) * 1000.0, "loose_limit": link["loose_limit_m"], "loss": link["loss"],
		"tension": (model.track_tension_kn - SNUG_KN) * 1000.0,
		"off": model.track_off != "",
	}


## What the tension slider shows.
static func tension_words(kn: float) -> String:
	if kn < SNUG_KN:
		return "%d kN, sagging" % roundi(kn)
	return "%d kN" % roundi(kn)


## The idler's arm and adjuster as they are drawn, metres in the rig's frame, with the idler pushed back toward the
## sprocket by recoil (metres, as the physics reads it): the arm hangs from a pivot above the idler and swings, the
## adjuster pushes on it from the sprocket's side. Empty with no track.
static func idler_arm(track: Dictionary, recoil := 0.0) -> Dictionary:
	if track.is_empty():
		return {}
	var idler: Vector2 = track["idler"]
	var toward: Vector2 = (track["sprocket"] - idler).normalized()
	var r: float = track["idler_radius"]
	var up := Vector2(0.0, 1.0)
	var length := r + 0.22
	var pivot := idler + up * length + toward * 0.05
	var hub := idler + toward * recoil
	hub = pivot + (hub - pivot).normalized() * length   # the arm swings: the idler goes round the pivot
	var pushes := pivot.lerp(hub, 0.55)
	var rest_pushes := pivot.lerp(pivot + (idler - pivot).normalized() * length, 0.55)
	return { "pivot": pivot, "hub": hub, "pushes": pushes, "bracket": rest_pushes + toward * (r + 0.35) }
