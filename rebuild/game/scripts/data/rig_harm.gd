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
## Both are measured from how far the frame's points now are from where they were built. What breaks is
## marked on the rig (RigModel.parts[]["broken"], stations[]["shaft_out"]) and stays broken until the rig
## is put right.

const ENGINE_GIVES := 0.04   # m
const SHAFT_SLIDES := 0.05   # m
const SPOTS_APART := 0.3     # m


## Look over a rig whose frame has bent, beside the same rig as it was built, and mark on it what the bend
## has newly broken. True if anything was.
static func take_stock(model: RigModel, built: RigModel) -> bool:
	var news := false
	# how far each point of the frame is from where it was built (a bend in a tube: from where it went in)
	var pulls := []
	for key: String in model.nodes:
		var was: Vector2 = built.nodes[key] if built.nodes.has(key) else JsonFile.vec(model.straight["kinks"][key])
		if was.distance_to(model.nodes[key]) < 1e-4:
			continue
		var reach := RigBend.LEAST_REACH
		for i in model.tubes_at(key):
			var ends := model.tube_ends(i)
			reach = maxf(reach, RigBend.SOFT_REACH * ends[0].distance_to(ends[1]))
		pulls.append([was, model.nodes[key] - was, reach])
	if pulls.is_empty():
		return false
	var units := {}   # for each placed part that is an engine or a gearbox: the room it and what turns with it take up, as built
	for piece in built.fitted():
		var def: Dictionary = piece["def"]
		if def.has("engine") or def.has("gearbox") or def.has("transfer"):
			var room := RigModel.rect_of(piece)
			units[piece["of"]] = room.merge(units[piece["of"]]) if units.has(piece["of"]) else room
	for i: int in units:
		if i < model.parts.size() and not model.parts[i]["broken"] and _wrung(units[i], pulls) > ENGINE_GIVES:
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


# How far out of shape the frame has gone round a box, m: the most that any two spots in the box (taken
# every SPOTS_APART or so across it), carried with the frame, are nearer or further apart than they were.
static func _wrung(room: Rect2, pulls: Array) -> float:
	var were := PackedVector2Array()
	var are := PackedVector2Array()
	var across := maxi(1, ceili(room.size.x / SPOTS_APART))
	var up := maxi(1, ceili(room.size.y / SPOTS_APART))
	for x in across + 1:
		for y in up + 1:
			var spot := room.position + room.size * Vector2(float(x) / across, float(y) / up)
			were.append(spot)
			are.append(spot + RigBend.carried(spot, pulls))
	var most := 0.0
	for i in were.size():
		for k in range(i + 1, were.size()):
			most = maxf(most, absf(are[i].distance_to(are[k]) - were[i].distance_to(were[k])))
	return most


static func _length(path: PackedVector2Array) -> float:
	var length := 0.0
	for k in path.size() - 1:
		length += path[k].distance_to(path[k + 1])
	return length
