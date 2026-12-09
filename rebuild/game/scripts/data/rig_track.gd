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
const LEAST_TENSION := 1500.0   # N: even a slack belt is this stiff across a span (as the physics has it)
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
		if x > lo and x < hi and model.stations[i].get("pod", "") == "":   # (a station on track pods runs on its own)
			on.append(i)
	var links := model.track_links if model.track_links != "" else model.catalog.ids("track_links")[0]
	return {
		"sprocket": sprocket["at"], "sprocket_radius": sprocket["radius"],
		"idler": idler["at"], "idler_radius": idler["radius"],
		"rollers": rollers, "roller_radius": roller_radius,
		"stations": on, "links": links, "link": model.catalog.entry("track_links", links),
		"arm_pivot": model.track_arm_pivot, "adjuster": model.track_adjuster,   # from the idler; INF: the usual place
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


## The outside of the belt round discs as discs() gives them, anticlockwise, pulled straight round them all.
static func loop_round(around: Array) -> PackedVector2Array:
	return PackedVector2Array(_hull(around)[0])


## The hull round the discs and, for each corner, the disc it lies on: [Array[Vector2], Array[int]].
static func _hull(around: Array) -> Array:
	var points: Array[Vector2] = []
	var on: Array[int] = []
	for d in around.size():
		var disc: Array = around[d]
		for j in DISC_POINTS:
			points.append(disc[0] + Vector2.from_angle(TAU * (j + 0.5) / DISC_POINTS) * float(disc[1]))
			on.append(d)
	var order := range(points.size())
	order.sort_custom(func(a: int, b: int) -> bool: return points[a].x < points[b].x or (points[a].x == points[b].x and points[a].y < points[b].y))
	var hull: Array[int] = []
	for i: int in order:
		while hull.size() >= 2 and (points[hull[-1]] - points[hull[-2]]).cross(points[i] - points[hull[-2]]) <= 0.0:
			hull.pop_back()
		hull.append(i)
	var lower := hull.size() + 1
	for k in range(order.size() - 2, -1, -1):
		var i: int = order[k]
		while hull.size() >= lower and (points[hull[-1]] - points[hull[-2]]).cross(points[i] - points[hull[-2]]) <= 0.0:
			hull.pop_back()
		hull.append(i)
	hull.pop_back()
	var out: Array[Vector2] = []
	var owners: Array[int] = []
	for i in hull:
		out.append(points[i])
		owners.append(on[i])
	return [out, owners]


## The belt as it lies: the hull, with the top run hung on its own weight between the wheels that hold it up, as
## the physics hangs it (Rig::track_drape): by w s^2 / (8 T) over a span s, so the slacker the track is set the
## deeper it sags onto the return rollers under it. tension: one track's pull in N; kg_per_m: one track's links.
static func draped(around: Array, tension: float, kg_per_m: float) -> PackedVector2Array:
	var h := _hull(around)
	var loop: Array[Vector2] = h[0]
	var owner: Array[int] = h[1]
	var m := loop.size()
	if m < 3 or around.size() < 2:
		return PackedVector2Array(loop)
	var w := kg_per_m * 9.81
	var pull := maxf(LEAST_TENSION, tension)
	var c: Array[Vector2] = []
	var r: Array[float] = []
	for disc: Array in around:
		c.append(disc[0])
		r.append(float(disc[1]))
	var R := 0 if c[0].x >= c[1].x else 1
	var L := 1 - R
	var r_last := -1
	for i in m:
		if owner[i] == R and owner[(i + 1) % m] != R:
			r_last = i
	if r_last < 0:
		return PackedVector2Array(loop)
	var top := 0
	var l_first := -1
	for k in range(1, m):
		var i := (r_last + k) % m
		if owner[i] == L:
			l_first = i
			break
		if owner[i] == R:
			return PackedVector2Array(loop)
		top += 1
	if l_first < 0:
		return PackedVector2Array(loop)
	var span := func(a: int, b: int) -> Dictionary:
		var d := c[b] - c[a]
		var th := d.angle() - acos(clampf((r[a] - r[b]) / maxf(1e-6, d.length()), -1.0, 1.0))
		var n := Vector2.from_angle(th)
		var sp := { "p1": c[a] + n * r[a], "p2": c[b] + n * r[b], "sag": 0.0, "a1": th, "a2": th }
		for it in 3:
			var s: float = (sp["p2"] - sp["p1"]).length()
			sp["sag"] = minf(0.45 * s, w * s * s / (8.0 * pull))
			var lean := atan(4.0 * float(sp["sag"]) / maxf(1e-6, s))
			sp["a1"] = th + lean
			sp["a2"] = th - lean
			sp["p1"] = c[a] + Vector2.from_angle(sp["a1"]) * r[a]
			sp["p2"] = c[b] + Vector2.from_angle(sp["a2"]) * r[b]
		return sp
	var holds: Array[int] = [R, L]
	var used: Array[bool] = []
	used.resize(around.size())
	used.fill(false)
	used[R] = true
	used[L] = true
	for round_ in around.size():
		var best := -1
		var at := 0
		var deepest := 1e-4
		for k in holds.size() - 1:
			var sp: Dictionary = span.call(holds[k], holds[k + 1])
			var p1: Vector2 = sp["p1"]
			var p2: Vector2 = sp["p2"]
			for d in around.size():
				if used[d] or absf(p2.x - p1.x) < 1e-6 or c[d].x <= minf(p1.x, p2.x) or c[d].x >= maxf(p1.x, p2.x):
					continue
				var u := (c[d].x - p1.x) / (p2.x - p1.x)
				var y := p1.y + (p2.y - p1.y) * u - 4.0 * float(sp["sag"]) * u * (1.0 - u)
				if c[d].y + r[d] - y > deepest:
					deepest = c[d].y + r[d] - y
					best = d
					at = k + 1
		if best < 0:
			break
		holds.insert(at, best)
		used[best] = true
	var spans: Array[Dictionary] = []
	for k in holds.size() - 1:
		spans.append(span.call(holds[k], holds[k + 1]))
	var ahead := func(from: float, to: float) -> float: return fposmod(to - from, TAU)
	var kept: Array[Vector2] = []
	var own: Array[int] = []
	for k in m - top:
		kept.append(loop[(l_first + k) % m])
		own.append(owner[(l_first + k) % m])
	var leaves: float = spans[0]["a1"]
	var lands: float = spans[-1]["a2"]
	var first := 0
	var last := kept.size()
	while first + 1 < last and own[first] == L and float(ahead.call(lands, (kept[first] - c[L]).angle())) > PI:
		first += 1
	while last > first + 1 and own[last - 1] == R and float(ahead.call((kept[last - 1] - c[R]).angle(), leaves)) > PI:
		last -= 1
	var run: Array[Vector2] = kept.slice(first, last)
	var by: Array[int] = own.slice(first, last)
	var put := func(p: Vector2, d: int) -> void:
		if run.is_empty() or run[-1].distance_to(p) >= 1e-6:
			run.append(p)
			by.append(d)
	var arc := func(d: int, from: float, to: float, last_too: bool) -> void:
		var turn: float = ahead.call(from, to)
		if turn > PI:
			return
		var steps := maxi(1, ceili(turn / (TAU / DISC_POINTS)))
		for j in range(1, steps + 1 if last_too else steps):
			put.call(c[d] + Vector2.from_angle(from + turn * j / steps) * r[d], d)
	if by[-1] == R:
		arc.call(R, (run[-1] - c[R]).angle(), leaves, true)
	for k in spans.size():
		var sp: Dictionary = spans[k]
		var p1: Vector2 = sp["p1"]
		var p2: Vector2 = sp["p2"]
		put.call(p1, holds[k])
		for j in range(1, 10):
			var u := j / 10.0
			put.call(p1.lerp(p2, u) - Vector2(0.0, 4.0 * float(sp["sag"]) * u * (1.0 - u)), holds[k] if u < 0.5 else holds[k + 1])   # y up, as the physics
		put.call(p2, holds[k + 1])
		if k + 1 < spans.size():
			arc.call(holds[k + 1], sp["a2"], spans[k + 1]["a1"], true)
	if by[0] == L:
		arc.call(L, lands, (run[0] - c[L]).angle(), false)
	return PackedVector2Array(run)


## The outside of the belt with the rig standing as drawn, in its own frame, its top run hanging as the tension
## set lets it. Empty with no track.
static func loop(model: RigModel) -> PackedVector2Array:
	var track := of(model)
	if track.is_empty():
		return PackedVector2Array()
	return draped(discs(model, track), (model.track_tension_kn - SNUG_KN) * 1000.0, float(track["link"]["kg_per_m"]))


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
		"idler_way": idler_way(track),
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
	var pivot := idler + _arm_pivot(track)
	var length := maxf(0.05, pivot.distance_to(idler))
	var hub := idler + idler_way(track) * recoil
	hub = pivot + (hub - pivot).normalized() * length   # the arm swings: the idler goes round the pivot
	var pushes := pivot.lerp(hub, 0.55)
	var bracket := idler + _adjuster(track) if track.get("adjuster", Vector2.INF) != Vector2.INF else pivot.lerp(idler, 0.55) + toward * (r + 0.35)
	return { "pivot": pivot, "hub": hub, "pushes": pushes, "bracket": bracket }


## Where the idler's arm hangs from, from the idler: as placed in the garage, else above it.
static func _arm_pivot(track: Dictionary) -> Vector2:
	var placed: Vector2 = track.get("arm_pivot", Vector2.INF)
	if placed != Vector2.INF:
		return placed
	var toward: Vector2 = (track["sprocket"] - track["idler"]).normalized()
	return Vector2(0.0, float(track["idler_radius"]) + 0.22) + toward * 0.05


static func _adjuster(track: Dictionary) -> Vector2:
	return track["adjuster"]


## The way the idler goes as its arm swings back (a unit vector, rig frame): square to the arm, toward the sprocket.
static func idler_way(track: Dictionary) -> Vector2:
	var arm := -_arm_pivot(track)   # from the pivot to the idler
	var way := arm.orthogonal().normalized()
	if way.dot(track["sprocket"] - track["idler"]) < 0.0:
		way = -way
	return way


## Where the arm's pivot and the adjuster's mount stand in the garage (rig frame), to be dragged.
static func arm_handles(track: Dictionary) -> Dictionary:
	var arm := idler_arm(track)
	return { "pivot": arm["pivot"], "adjuster": arm["bracket"] }


## Why a track came off, for the driver, with what would help: thrown (else a pin sheared), and the slack (m) or the
## pull (N) the physics gave for it.
static func why_off(model: RigModel, thrown: bool, how_much: float) -> String:
	if not thrown:
		return "A pin sheared at %.0f kN: the track was pulled too hard (a lot of power in low range, or set very tight). Set Tracks stronger in the Damage panel (T) if it goes too easily" % (how_much / 1000.0)
	var why := "It ran %.0f cm slack" % (how_much * 100.0)
	var track := of(model)
	var tyred := 0
	for i: int in track.get("stations", PackedInt32Array()):
		if not model.tyre_of(i).get("road_wheel", false):
			tyred += 1
	if model.track_tension_kn < SNUG_KN:
		why += ", set below snug (%d kN)" % roundi(model.track_tension_kn)
	if tyred > 0:
		why += ", over ordinary tyres that rise far into it"
	return why + ". In the garage's Wheels & tracks tab, Track tension tightens it and Fit road wheels puts road wheels under it; Tracks in the Damage panel (T) keeps it on longer"
