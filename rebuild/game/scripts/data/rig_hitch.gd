class_name RigHitch
## A rig towed behind another: the hitch it hangs on, and what the physics is told of the pair.
## The towing rig carries a hitch part (a tow ball, a swivel hitch, a pintle hook: parts.json "hitch"); the rig
## towed is any rig file, kept whole in the towing rig's file ("trailer"), as a carried rig is. It hangs by its
## coupling part if it has one, else by the front-most end of its frame. A towed rig is pulled, never driven:
## its engine, if it has one, is out of gear. Its brakes work with the towing rig's pedal only if it carries
## electric trailer brakes; it stands on its own handbrake when let off the hitch, and on its jockey wheel if
## it has one.

const PARKED_NM := 3000.0   # N m: a towed rig's handbrake, let off the hitch, if it has none of its own
const READY_MADE := ["box_trailer", "offroad_camper", "tandem_flatdeck"]   # in data/rigs/trailers
const READY_MADE_AT := "res://data/rigs/trailers/%s.json"
const MOST_TOWED := 6        # trailers in a row behind a rig, at most
const NEW_TRAILER := "res://data/rigs/trailers/new_trailer.json"   # the bare trailer a new one is built from


## The trailers that come with the game: [{ name, data }].
static func ready_made() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in READY_MADE:
		var data: Variant = JsonFile.read(READY_MADE_AT % id)
		if data is Dictionary:
			out.append({ "name": data.get("name", id), "data": data })
	return out


## The towed rig's file as the towing rig keeps it: a rig the game can read. It may carry a rig (which carries
## and tows nothing), and tow another trailer in its turn, as far as MOST_TOWED in a row. {} for anything else.
static func readable(data: Variant, catalog: PartsCatalog) -> Dictionary:
	if not data is Dictionary:
		return {}
	var plain: Dictionary = data.duplicate(true)
	return plain if RigFile.faults(plain, catalog, false, 1).is_empty() else {}


## The trailers behind a rig, in a row: the first on the rig's hitch, each next on a hitch on the one in front
## of it. [{ rig (as built: RigModel), hitch (of the one in front, in its frame: see of) }]; a trailer whose one
## in front has no hitch to hang it on stays in the yard, and so does every one behind it.
static func train(model: RigModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var front := model
	while out.size() < MOST_TOWED:
		var hitch := of(front)
		var behind := towed(front) if not hitch.is_empty() else null
		if behind == null:
			break
		out.append({ "rig": behind, "hitch": hitch })
		front = behind
	return out


## The trailers' files in a row as `model` keeps them: the first is its "trailer", the next that one's ...
static func files(model: RigModel) -> Array[Dictionary]:
	return files_of({ "trailer": model.trailer })


## The same for a rig file's contents.
static func files_of(data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Dictionary = data.get("trailer", {})
	while not at.is_empty() and out.size() < MOST_TOWED:
		out.append(at)
		at = at.get("trailer", {})
	return out


## Put `data` in as the trailer `k` along the row behind `model` (0: its own trailer), keeping any it tows in
## turn unless `data` tows its own. {} takes that one, and every one behind it, off.
static func put_in_row(model: RigModel, k: int, data: Dictionary) -> void:
	var row := files(model)
	if k <= 0:
		model.trailer = readable(data, model.catalog) if not data.is_empty() else {}
		return
	var file := row.duplicate(true)
	if k > file.size():
		return
	var whole := data.duplicate(true)
	if k < file.size() and not whole.is_empty() and not whole.has("trailer") and file[k].has("trailer"):
		whole["trailer"] = file[k]["trailer"]
	var at := whole
	for i in range(k - 1, -1, -1):   # from the back up to the first
		var front: Dictionary = file[i].duplicate(true)
		if at.is_empty():
			front.erase("trailer")
		else:
			front["trailer"] = at
		at = front
	model.trailer = readable(at, model.catalog)


## The hitch the rig tows by: of the hitch parts held on its frame (one put down in mid air is not), the
## rear-most. { part (its place in the rig's parts), name, at (the ball or pin, in the rig's frame), tow_kg,
## swing (rad either way), strength (N) }. {} if it has none.
static func of(model: RigModel) -> Dictionary:
	var held: RigCheck = null
	var out := {}
	for i in model.parts.size():
		var placed := model.parts[i]
		var def := model.catalog.part(placed["part"])
		if not def.has("hitch") or placed.get("broken", false):
			continue
		if held == null:
			held = RigCheck.new(model)
		if held.parts[i] != "":
			continue
		var hitch: Dictionary = def["hitch"]
		var at: Vector2 = placed["at"] + _point(def, hitch["ball"], placed["flip"])
		if out.is_empty() or at.x < out["at"].x:
			out = { "part": i, "name": def["name"], "at": at, "tow_kg": float(hitch["tow_kg"]),
					"swing": deg_to_rad(hitch["swing_deg"]), "strength": hitch["breaks_kn"] * 1000.0 }
	return out


## True if the rig has a hitch part on it at all, held or not.
static func any_hitch(model: RigModel) -> bool:
	for placed in model.parts:
		if model.catalog.part(placed["part"]).has("hitch"):
			return true
	return false


## The rig towed, as built (only what is held on it), or null if none is towed.
static func towed(model: RigModel) -> RigModel:
	if model.trailer.is_empty():
		return null
	var rig := RigModel.new(model.catalog)
	rig.read(model.trailer)
	return RigCheck.new(rig).held_copy()


## Where a towed rig is hung by, in its own frame: its coupling, else the front-most end of its frame.
static func coupling(trailer: RigModel) -> Vector2:
	var bar := towbar(trailer)
	if not bar.is_empty():
		return bar["pin"]
	for placed in trailer.parts:
		var def := trailer.catalog.part(placed["part"])
		if def.has("coupling"):
			return placed["at"] + _point(def, def["coupling"], placed["flip"])
	var front := Vector2(-INF, 0.0)
	for tube in trailer.tubes:
		for key in tube:
			var at: Vector2 = trailer.nodes[key]
			if at.x > front.x + 0.001 or (absf(at.x - front.x) <= 0.001 and at.y < front.y):
				front = at
	return front if front.x > -INF else Vector2.ZERO


## True if the towed rig carries a part with this key ("trailer_brakes", "jockey").
static func carries(trailer: RigModel, key: String) -> bool:
	for placed in trailer.parts:
		if trailer.catalog.part(placed["part"]).has(key):
			return true
	return false


## What RigSim.set_trailer is told of the towed rig: as RigPhysics describes it, pulled and never driven, its
## brakes on the towing rig's pedal only with trailer brakes, a handbrake on every pair of wheels.
static func trailer_spec(trailer: RigModel) -> Dictionary:
	var spec := RigPhysics.spec(trailer)
	spec.erase("winch")
	spec["driveline"]["has_engine"] = false
	spec["driveline"]["has_gearbox"] = false
	for axle: Dictionary in spec["driveline"]["axles"]:
		axle["connected"] = false
	var brakes := carries(trailer, "trailer_brakes")
	for i in spec["stations"].size():
		var station: Dictionary = spec["stations"][i]
		if not brakes:
			station["brake_torque"] = 0.0
		station["handbrake_torque"] = maxf(station["handbrake_torque"], PARKED_NM)
	return spec


## What RigSim.set_trailer is told of the hitch between the two.
static func hitch_spec(hitch: Dictionary, trailer: RigModel) -> Dictionary:
	var out := { "at": hitch["at"], "coupling": coupling(trailer), "swing": hitch["swing"], "strength": hitch["strength"],
			"brakes": carries(trailer, "trailer_brakes"), "jockey": carries(trailer, "jockey") }
	var bar := towbar(trailer)
	if not bar.is_empty():   # pinned at both ends between the ball and the vehicle's nose
		out["bar"] = bar["long"]
		out["strength"] = minf(hitch["strength"], bar["strength"])
	return out


## The towbar a vehicle towed on its own wheels is coupled by, held on its frame: { pin (where it is pinned to
## the vehicle, in its frame), long (m, pin to the ball), tow_kg, strength (N), name }. The front-most if it
## has more than one; {} with none.
static func towbar(trailer: RigModel) -> Dictionary:
	var held: RigCheck = null
	var out := {}
	for i in trailer.parts.size():
		var placed := trailer.parts[i]
		var def := trailer.catalog.part(placed["part"])
		if not def.has("towbar") or placed.get("broken", false):
			continue
		if held == null:
			held = RigCheck.new(trailer)
		if held.parts[i] != "":
			continue
		var bar: Dictionary = def["towbar"]
		var pin: Vector2 = placed["at"] + RigModel.mirrored(JsonFile.vec(bar["pin"]), placed["flip"])
		if out.is_empty() or pin.x > out["pin"].x:
			out = { "pin": pin, "long": float(bar["long"]), "tow_kg": float(bar["tow_kg"]), "strength": float(bar["breaks_kn"]) * 1000.0, "name": def["name"], "mass": float(def["mass"]) }
	return out


## A vehicle (it has an engine) towed with nothing to couple it but the front of its frame: it wants a towbar.
static func needs_towbar(trailer: RigModel) -> bool:
	return not has_coupling(trailer) and not trailer.stations.is_empty() and not RigDriveline.new(trailer).engine.is_empty()


## The height of the floor a rig stands on, in its own frame: under its lowest wheel or track (or tube).
static func floor_of(rig: RigModel) -> float:
	var lowest := INF
	for i in rig.stations.size():
		lowest = minf(lowest, rig.stations[i]["hub"].y - rig.tyre_of(i)["radius"])
	for point in RigTrack.loop(rig):
		lowest = minf(lowest, point.y)
	if lowest == INF:
		for key in rig.nodes:
			lowest = minf(lowest, rig.nodes[key].y - rig.tube_radius())
	return 0.0 if lowest == INF else lowest


## m the towbar's pin on the towed vehicle stands above (+) or below (-) the ball, both rigs on a level floor.
static func bar_rise(front: RigModel, hitch: Dictionary, trailer: RigModel) -> float:
	var bar := towbar(trailer)
	if bar.is_empty() or hitch.is_empty():
		return 0.0
	return (bar["pin"].y - floor_of(trailer)) - ((hitch["at"] as Vector2).y - floor_of(front))


## A towbar placed on the rig but not held on its frame (put down in mid air).
static func any_towbar(trailer: RigModel) -> bool:
	for placed in trailer.parts:
		if trailer.catalog.part(placed["part"]).has("towbar"):
			return true
	return false


## The towed rig's weight, kg.
static func weight(trailer: RigModel) -> float:
	return RigWeights.new(trailer, RigDriveline.new(trailer)).mass


## Metres from the rig's nose to the tail of the trailer it tows, end to end (a little over: the trailer is
## counted whole from its coupling back). Just the rig's length if it tows nothing it can hang on.
static func train_long(rig: RigModel) -> float:
	var out := rig.long()
	for link in train(rig):
		out += (link["rig"] as RigModel).long()
	return out


## Each trailer of the row standing on its hitch behind the one in front (RigSim.trailer_bodies' layout), all
## in the rig's frame, its wheels on the floor (height in the rig's frame) as far as each hitch swings.
static func train_poses(rig: RigModel, floor: float) -> Array[PackedFloat64Array]:
	var out: Array[PackedFloat64Array] = []
	var front_at := Vector2.ZERO
	var front_turn := 0.0
	for link in train(rig):
		var hitch: Dictionary = (link["hitch"] as Dictionary).duplicate()
		hitch["at"] = front_at + (hitch["at"] as Vector2).rotated(front_turn)   # the ball, in the rig's frame
		var stands := pose(hitch, link["rig"], floor)
		out.append(stands)
		front_at = Vector2(stands[0], stands[1])
		front_turn = stands[2]
	return out


## kg a towed rig puts on the ball, standing level: its weight balanced between its coupling and the middle
## of its axles (negative: it would lift the ball). 0 with no wheels.
static func on_ball(trailer: RigModel) -> float:
	if trailer.stations.is_empty():
		return 0.0
	var bar := towbar(trailer)
	if not bar.is_empty():   # pinned at both ends: the ball bears about half the bar, none of the vehicle
		return 0.5 * bar["mass"]
	var weights := RigWeights.new(trailer, RigDriveline.new(trailer))
	var axles := 0.0
	for station in trailer.stations:
		axles += station["hub"].x
	axles /= trailer.stations.size()
	var span := coupling(trailer).x - axles
	return weights.mass * (weights.centre.x - axles) / span if absf(span) > 0.05 else 0.0


## True if the towed rig has a coupling part of its own.
static func has_coupling(trailer: RigModel) -> bool:
	if not towbar(trailer).is_empty():
		return true
	for placed in trailer.parts:
		if trailer.catalog.part(placed["part"]).has("coupling"):
			return true
	return false


## The towed rig standing on its hitch as RigSim.trailer_bodies would give it, its coupling on the ball and
## turned about it until its wheels stand on the floor (height in the towing rig's frame), or as far as the
## hitch swings.
static func pose(hitch: Dictionary, trailer: RigModel, floor: float) -> PackedFloat64Array:
	var ball: Vector2 = hitch["at"]
	var hung := coupling(trailer)
	var bar := towbar(trailer)
	if not bar.is_empty() and not trailer.stations.is_empty():
		return _on_a_towbar(ball, hung, bar["long"], trailer, floor)
	var low: Array[Vector3] = []   # points that must stay above the floor: x, y and how far below them it reaches
	for i in trailer.stations.size():
		var hub: Vector2 = trailer.stations[i]["hub"]
		low.append(Vector3(hub.x, hub.y, trailer.tyre_of(i)["radius"]))
	if low.is_empty():
		for key in trailer.nodes:
			low.append(Vector3(trailer.nodes[key].x, trailer.nodes[key].y, trailer.tube_radius()))
	var into := func(angle: float) -> float:
		var most := -INF
		for p in low:
			most = maxf(most, floor + p.z - (ball + (Vector2(p.x, p.y) - hung).rotated(angle)).y)
		return most
	var lo: float = -hitch["swing"]
	var hi: float = hitch["swing"]
	var angle := 0.0
	if into.call(lo) >= 0.0:
		angle = lo
	elif into.call(hi) <= 0.0:
		angle = hi
	else:
		for k in 40:
			var mid := 0.5 * (lo + hi)
			if into.call(mid) < 0.0:
				lo = mid
			else:
				hi = mid
		angle = lo
	var out := RigPhysics.design_pose(trailer)
	var place := func(at: Vector2) -> Vector2: return ball + (at - hung).rotated(angle)
	var frame: Vector2 = place.call(Vector2.ZERO)
	out[0] = frame.x
	out[1] = frame.y
	out[2] = angle
	for k in range(3, out.size(), 10):
		for p in [k, k + 3, k + 6, k + 8]:
			var at: Vector2 = place.call(Vector2(out[p], out[p + 1]))
			out[p] = at.x
			out[p + 1] = at.y
		out[k + 2] += angle
		out[k + 5] += angle
	return out


# A vehicle on a towbar stands level on its own wheels on the floor, pinned the bar's length behind the ball.
static func _on_a_towbar(ball: Vector2, pin: Vector2, long: float, trailer: RigModel, floor: float) -> PackedFloat64Array:
	var lowest := INF   # of its wheels, from its frame
	for i in trailer.stations.size():
		lowest = minf(lowest, trailer.stations[i]["hub"].y - trailer.tyre_of(i)["radius"])
	var drop := clampf(floor - lowest + pin.y - ball.y, -0.9 * long, 0.9 * long)   # how far the pin is below the ball
	var at := Vector2(ball.x - sqrt(long * long - drop * drop), ball.y + drop)       # the pin
	var out := RigPhysics.design_pose(trailer)
	var shift := at - pin
	out[0] = shift.x
	out[1] = shift.y
	out[2] = 0.0
	for k in range(3, out.size(), 10):
		for p in [k, k + 3, k + 6, k + 8]:
			out[p] += shift.x
			out[p + 1] += shift.y
	return out


# A point drawn in a part's picture (pixels, down the picture), in the rig's frame from the part's place.
static func _point(def: Dictionary, pixel: Array, flip: bool) -> Vector2:
	var art: Dictionary = def["sprite"]
	var off := (JsonFile.vec(pixel) - JsonFile.vec(art["pivot"])) / float(art["px_per_m"])
	return RigModel.mirrored(Vector2(off.x, -off.y), flip)
