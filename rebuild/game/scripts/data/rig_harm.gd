class_name RigHarm
## What a bent frame has broken. A frame can bend a long way and the rig still drive; what stops it is the
## frame taking something that cannot bend with it out of line:
##   - the engine with its gearbox (and transfer case) is one stiff lump of castings, hung on rubber mounts
##     that give about 12 mm each before they tear, on brackets that bend about as much again. When the
##     frame round it has been squeezed, stretched or wrung by more than ENGINE_GIVES, a mount has torn or a
##     casing cracked, and the engine will not run;
##   - a prop shaft takes up its wheels' travel on a sliding spline with about 100 mm of stroke, set near
##     the middle of it. When the frame has moved the shaft's two ends more than SHAFT_SLIDES nearer or
##     further apart than they were built, it has bottomed or pulled out, and turns its axle no more. The
##     rig may still drive on its other axle.
## Both are measured from how far the frame's tubes now are from where they were built. What breaks is
## marked on the rig (RigModel.parts[]["broken"], stations[]["shaft_out"]) and stays broken until the rig
## is put right.

const ENGINE_GIVES := 0.04   # m
const SHAFT_SLIDES := 0.05   # m
const SPOTS_APART := 0.3     # m
const BRACKET := 0.3         # m: the furthest a mount's bracket reaches from the tube it is welded to


## Look over a rig whose frame has bent, beside the same rig as it was built, and mark on it what the bend
## has newly broken. True if anything was.
static func take_stock(model: RigModel, built: RigModel) -> bool:
	var news := false
	# every piece of tube that is not where it was built: [its ends as built, how far each has gone]
	var gone := []
	for tube in model.tubes:
		var a := RigBend.built_at(model, tube[0])
		var b := RigBend.built_at(model, tube[1])
		var a_by := model.nodes[tube[0]] - a
		var b_by := model.nodes[tube[1]] - b
		if a_by.length() > 1e-4 or b_by.length() > 1e-4:
			gone.append([a, b, a_by, b_by])
	if gone.is_empty():
		return false
	var units := {}   # for each placed part that is an engine or a gearbox: the room it and what turns with it take up, as built
	for piece in built.fitted():
		var def: Dictionary = piece["def"]
		if def.has("engine") or def.has("gearbox") or def.has("transfer"):
			var room := RigModel.rect_of(piece)
			units[piece["of"]] = room.merge(units[piece["of"]]) if units.has(piece["of"]) else room
	for i: int in units:
		if i < model.parts.size() and not model.parts[i]["broken"] and _wrung(units[i], gone) > ENGINE_GIVES:
			model.parts[i]["broken"] = true
			news = true
	var now := RigDriveline.new(model)
	var was_built := RigDriveline.new(built)
	for shaft in now.shafts:
		var station: int = shaft["station"]
		var as_built := was_built.shaft_to(station)
		if as_built.is_empty() or model.stations[station]["shaft_out"]:
			continue
		if absf(_length(shaft["path"]) - _length(as_built["path"])) > SHAFT_SLIDES:
			model.stations[station]["shaft_out"] = true
			news = true
	return news


## Whether the rig's engine can still run.
static func engine_runs(model: RigModel) -> bool:
	for placed in model.parts:
		if placed["broken"]:
			return false
	return true


## What is broken on a rig, a plain line each for the driver.
static func words(model: RigModel) -> PackedStringArray:
	var out := PackedStringArray()
	if not engine_runs(model):
		out.append("Engine torn off its mounts: it will not run")
	var names := model.station_names()
	for i in model.stations.size():
		if model.stations[i]["shaft_out"]:
			out.append("%s shaft pulled out of line: %s wheels not driven" % [names[i], names[i].to_lower()])
	return out


## What the workshop has to do about what is broken, a plain sentence ("" if nothing is).
static func mending(model: RigModel) -> String:
	var jobs := PackedStringArray()
	if not engine_runs(model):
		jobs.append("the engine is back on its mounts")
	for station in model.stations:
		if station["shaft_out"]:
			jobs.append("the shafts are back in line")
			break
	var said := " and ".join(jobs)
	return "" if said == "" else said[0].to_upper() + said.substr(1) + "."


# How far out of shape the frame has gone round a box, m: the most that any two spots in the box (taken
# every SPOTS_APART or so across it), each going with the frame near it, are nearer or further apart than
# they were.
static func _wrung(room: Rect2, gone: Array) -> float:
	var were := PackedVector2Array()
	var are := PackedVector2Array()
	var across := maxi(1, ceili(room.size.x / SPOTS_APART))
	var up := maxi(1, ceili(room.size.y / SPOTS_APART))
	for x in across + 1:
		for y in up + 1:
			var spot := room.position + room.size * Vector2(float(x) / across, float(y) / up)
			were.append(spot)
			are.append(spot + _bracket(spot, gone))
	var most := 0.0
	for i in were.size():
		for k in range(i + 1, were.size()):
			most = maxf(most, absf(are[i].distance_to(are[k]) - were[i].distance_to(were[k])))
	return most


# How far a bracket at a spot has gone with the frame: all the way with tube it sits on, none of the way
# with tube further off than BRACKET, and between tubes that went different ways, their mean.
static func _bracket(spot: Vector2, gone: Array) -> Vector2:
	var sum := Vector2.ZERO
	var weight := 0.0
	var nearest := 0.0
	for piece: Array in gone:
		var on := Geometry2D.get_closest_point_to_segment(spot, piece[0], piece[1])
		var share := 1.0 - on.distance_to(spot) / BRACKET
		if share <= 0.0:
			continue
		var along: float = on.distance_to(piece[0]) / maxf((piece[1] as Vector2).distance_to(piece[0]), 1e-6)
		sum += (piece[2] as Vector2).lerp(piece[3], along) * share
		weight += share
		nearest = maxf(nearest, share)
	return sum / weight * nearest if weight > 0.0 else Vector2.ZERO


static func _length(path: PackedVector2Array) -> float:
	var length := 0.0
	for k in path.size() - 1:
		length += path[k].distance_to(path[k + 1])
	return length
