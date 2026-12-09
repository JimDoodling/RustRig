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
##
## Other things break with no help from the frame, and the physics says when (RigSim.take_breaks): a tyre
## cut on its rim (stations[]["flats"]), a coilover that has lost its oil (["blown"]), a shaft twisted in
## two (["snapped"]). Some of all this can be mended by the road with what the rig carries: see jobs().

const ENGINE_GIVES := 0.04   # m
const SHAFT_SLIDES := 0.05   # m
const SPOTS_APART := 0.3     # m
const BRACKET := 0.3         # m: the furthest a mount's bracket reaches from the tube it is welded to


## Look over a rig whose frame has bent, beside the same rig as it was built, and mark on it what the bend
## has newly broken. True if anything was.
static func take_stock(model: RigModel, built: RigModel) -> bool:
	var news := false
	var gone := _gone(model)
	if gone.is_empty():
		return false
	var wrung := _wrung_lumps(built, gone)
	for i: int in wrung:
		# one lashed back down by the road has taken up the bend there was: it lets go when the frame gives as far again
		if i < model.parts.size() and not model.parts[i]["broken"] and wrung[i] - model.parts[i]["lashed"] > ENGINE_GIVES:
			model.parts[i]["broken"] = true
			news = true
	var now := RigDriveline.new(model)
	var was_built := RigDriveline.new(built)
	for shaft in now.shafts:
		var station: int = shaft["station"]
		var as_built := was_built.shaft_to(station)
		if as_built.is_empty() or model.stations[station]["shaft_out"]:
			continue
		# one made up again for a bent frame (refit) has the bend there was taken up in its length
		if absf(_length(shaft["path"]) - _length(as_built["path"]) - model.stations[station]["refit"]) > SHAFT_SLIDES:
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
		var station := model.stations[i]
		var lower := names[i].to_lower()
		if station["shaft_out"]:
			out.append("%s shaft pulled out of line: %s wheels not driven" % [names[i], lower])
		if station["snapped"]:
			out.append("%s shaft snapped: %s wheels not driven" % [names[i], lower])
		if station["flats"] > 0:
			out.append("%s tyre flat" % names[i] if station["flats"] == 1 else "Both %s tyres flat" % lower)
		if station["blown"] > 0:
			out.append("%s coilover blown: nothing damps that corner" % names[i] if station["blown"] == 1 else "Both %s coilovers blown: nothing damps that end" % lower)
	if RigWinch.parted(model):
		out.append("Winch rope parted: no winch until the workshop")
	if model.track_off == "thrown":
		out.append("Track thrown off its wheels: the track drives nothing")
	elif model.track_off == "snapped":
		out.append("Track broken, a pin sheared: the track drives nothing")
	return out


## What a rig needs of the workshop, counted, for its bill: { frame (1 if it is bent), engine (engines off
## their mounts), shafts_in_line (shafts pulled out of line), tyre, coilover, shaft, rope, spare (spares used) }.
static func needs(model: RigModel) -> Dictionary:
	var out := { "frame": int(not model.straight.is_empty()), "engine": 0, "shafts_in_line": 0, "tyre": 0, "coilover": 0, "shaft": 0, "rope": int(RigWinch.parted(model)), "spare": 0, "track": int(model.track_off != "") }
	for station in model.stations:
		out["shafts_in_line"] += int(station["shaft_out"])
		out["tyre"] += int(station["flats"])
		out["coilover"] += int(station["blown"])
		out["shaft"] += int(station["snapped"])
	for placed in model.parts:
		out["engine"] += int(placed["broken"])
		if not model.catalog.part(placed["part"]).has("winch"):
			out["spare"] += int(placed["used"])
	return out


## The jobs the workshop can do on a rig, one for each single thing that is wrong with it, in the order the
## workshop would take them: { what (a key of needs(), or "scrapes"), at (the station or placed part it is
## on, -1 for the rig as a whole), count (how many of them the job does, for its price), words ("Mend a
## flat rear tyre (2 flat)") }. The driver picks which to have done (workshop()); none waits for another.
static func workshop_jobs(model: RigModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not model.straight.is_empty():
		out.append({ "what": "frame", "at": -1, "count": 1, "words": "Straighten the frame" })
	for i in model.parts.size():
		if model.parts[i]["broken"]:
			out.append({ "what": "engine", "at": i, "count": 1, "words": "Put the engine back on its mounts" })
	var names := model.station_names()
	for i in model.stations.size():
		var station := model.stations[i]
		var lower := names[i].to_lower()
		if station["shaft_out"]:
			out.append({ "what": "shafts_in_line", "at": i, "count": 1, "words": "Line the %s shaft up again" % lower })
		if station["flats"] > 0:
			out.append({ "what": "tyre", "at": i, "count": 1, "words": "Mend the flat %s tyre" % lower if station["flats"] == 1 else "Mend a flat %s tyre (%d flat)" % [lower, station["flats"]] })
		if station["blown"] > 0:
			out.append({ "what": "coilover", "at": i, "count": 1, "words": "Fit a new %s coilover" % lower if station["blown"] == 1 else "Fit a new %s coilover (%d blown)" % [lower, station["blown"]] })
		if station["snapped"]:
			out.append({ "what": "shaft", "at": i, "count": 1, "words": "Fit a new %s shaft" % lower })
	for i in model.parts.size():
		var used: int = model.parts[i]["used"]
		if used > 0:
			var def := model.catalog.part(model.parts[i]["part"])
			if def.has("winch"):
				out.append({ "what": "rope", "at": i, "count": 1, "words": "Fit a new winch rope" })
			else:
				out.append({ "what": "spare", "at": i, "count": used, "words": "Restock the %s" % String(def["name"]).to_lower() })
	if model.track_off != "":
		out.append({ "what": "track", "at": -1, "count": 1, "words": "Put the thrown track back on" if model.track_off == "thrown" else "Join the broken track and put it back on" })
	if not model.scars.is_empty():
		out.append({ "what": "scrapes", "at": -1, "count": model.scars.size(), "words": "Touch up the scrapes" })
	return out


## The workshop does one of workshop_jobs() on a rig. False if there was no such job to do.
static func workshop(model: RigModel, what: String, at := -1) -> bool:
	var there := false
	for job in workshop_jobs(model):
		there = there or (job["what"] == what and job["at"] == at)
	if not there:
		return false
	match what:
		"frame":
			var scars := model.scars.duplicate(true)
			var kept := []   # everything else that is broken stays broken: only the tubes are pulled straight
			for placed in model.parts:
				kept.append([placed["broken"], placed["used"]])
			var wheels := []
			for station in model.stations:
				wheels.append([station["shaft_out"], station["flats"], station["blown"], station["snapped"]])
			var track_off := model.track_off
			model.put_right()
			model.scars = scars
			model.track_off = track_off
			for i in model.parts.size():
				model.parts[i]["broken"] = kept[i][0]
				model.parts[i]["used"] = kept[i][1]
			for i in model.stations.size():
				model.stations[i]["shaft_out"] = wheels[i][0]
				model.stations[i]["flats"] = wheels[i][1]
				model.stations[i]["blown"] = wheels[i][2]
				model.stations[i]["snapped"] = wheels[i][3]
		"engine":   # on a frame still bent it is mounted to the frame as it is, like one lashed down by the road
			model.parts[at]["broken"] = false
			model.parts[at]["lashed"] = _wrung_lumps(model.as_built(), _gone(model)).get(at, 0.0)
		"shafts_in_line":   # on a frame still bent the shaft is made up to the length it now needs
			model.stations[at]["shaft_out"] = false
			model.stations[at]["refit"] = 0.0
			if not model.straight.is_empty():
				var now := RigDriveline.new(model).shaft_to(at)
				var as_built := RigDriveline.new(model.as_built()).shaft_to(at)
				if not now.is_empty() and not as_built.is_empty():
					model.stations[at]["refit"] = _length(now["path"]) - _length(as_built["path"])
		"tyre":
			model.stations[at]["flats"] -= 1
		"coilover":
			model.stations[at]["blown"] -= 1
		"shaft":
			model.stations[at]["snapped"] = false
		"rope", "spare":
			model.parts[at]["used"] = 0
		"track":
			model.track_off = ""
		"scrapes":
			model.scars.clear()
	return true


## What the workshop has to do about what is broken, a plain sentence ("" if nothing is).
static func mending(model: RigModel) -> String:
	var jobs := PackedStringArray()
	if not engine_runs(model):
		jobs.append("the engine is back on its mounts")
	for station in model.stations:
		if station["shaft_out"]:
			jobs.append("the shafts are back in line")
			break
	var flats := 0
	var blown := 0
	var snapped := 0
	for station in model.stations:
		flats += station["flats"]
		blown += station["blown"]
		snapped += int(station["snapped"])
	if flats > 0:
		jobs.append("the flat tyre is mended" if flats == 1 else "the flat tyres are mended")
	if blown > 0:
		jobs.append("the blown coilover is replaced" if blown == 1 else "the blown coilovers are replaced")
	if snapped > 0:
		jobs.append("the snapped shaft is replaced" if snapped == 1 else "the snapped shafts are replaced")
	if RigWinch.parted(model):
		jobs.append("the winch has a new rope")
	if model.track_off != "":
		jobs.append("the track is back on its wheels")
	for placed in model.parts:
		if placed["used"] > 0 and not model.catalog.part(placed["part"]).has("winch"):
			jobs.append("the spares are restocked")
			break
	var said := " and ".join(jobs)
	return "" if said == "" else said[0].to_upper() + said.substr(1) + "."


## What can be done by the road about what is broken, each job:
##   what ("wheel", "coilover", "shaft", "engine"), station (-1 for the engine), at (where on the rig the
##   work is, rig metres), words ("Change a rear wheel"), minutes (what it takes off the day), cannot (""
##   if the rig carries what the job needs, else why it cannot be done).
static func jobs(model: RigModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var breaking := model.catalog.breaking()
	var tools := _carries_tools(model)
	var names := model.station_names()
	for i in model.stations.size():
		var station := model.stations[i]
		var lower := names[i].to_lower()
		if station["flats"] > 0:
			var minutes: Array = breaking.get("wheel_minutes", [15, 30])
			out.append({ "what": "wheel", "station": i, "at": station["hub"], "words": "change a %s wheel" % lower, "minutes": float(minutes[0] if tools else minutes[1]),
					"cannot": "" if _spare(model, "wheel") >= 0 else "no spare wheel left on the rig" })
		if station["blown"] > 0:
			out.append({ "what": "coilover", "station": i, "at": (model.shock_bottom(i) + station["shock_top"]) / 2.0, "words": "fit a new %s coilover" % lower,
					"minutes": float(breaking.get("coilover_minutes", 45)), "cannot": _spares_lack(model, tools) })
		if station["snapped"]:
			out.append({ "what": "shaft", "station": i, "at": station["hub"], "words": "fit a new %s shaft" % lower,
					"minutes": float(breaking.get("shaft_minutes", 60)), "cannot": _spares_lack(model, tools) })
		if station["shaft_out"]:
			out.append({ "what": "line", "station": i, "at": station["hub"], "words": "put the %s shaft back in line" % lower, "minutes": 0.0,
					"cannot": "the frame must be straightened first: a workshop job" })
	if model.track_off != "":
		var track := RigTrack.of(model)
		var at: Vector2 = (track["sprocket"] + track["idler"]) / 2.0 if not track.is_empty() else Vector2.ZERO
		if model.track_off == "thrown":   # levered back over the teeth with a bar and the adjuster let off: slow work without the tools
			var minutes: Array = breaking.get("track_minutes", [90, 180])
			out.append({ "what": "track", "station": -1, "at": at, "words": "put the track back on its wheels", "minutes": float(minutes[0] if tools else minutes[1]), "cannot": "" })
		else:   # a new pin and a link out of the crate of spares, then put back on
			out.append({ "what": "track", "station": -1, "at": at, "words": "join the broken track with a spare link and put it back on",
					"minutes": float(breaking.get("track_join_minutes", 120)), "cannot": _spares_lack(model, tools) })
	for i in model.parts.size():
		if model.parts[i]["broken"]:
			out.append({ "what": "engine", "station": -1, "at": model.parts[i]["at"], "words": "lash the engine back down",
					"minutes": float(breaking.get("lash_minutes", 120)), "cannot": "" if tools else "it needs a toolbox" })
			break
	return out


## Do one of jobs() on a rig, beside the same rig as it was built. False if the rig does not carry what it needs.
static func mend(model: RigModel, built: RigModel, job: Dictionary) -> bool:
	var station: int = job["station"]
	match job["what"]:
		"wheel":
			var spare := _spare(model, "wheel")
			if spare < 0 or model.stations[station]["flats"] <= 0:
				return false
			model.parts[spare]["used"] += 1   # the flat one rides on the carrier now
			model.stations[station]["flats"] -= 1
		"coilover", "shaft":
			var spare := _spare(model, "parts")
			if spare < 0 or not _carries_tools(model):
				return false
			if job["what"] == "coilover":
				if model.stations[station]["blown"] <= 0:
					return false
				model.stations[station]["blown"] -= 1
			else:
				if not model.stations[station]["snapped"]:
					return false
				model.stations[station]["snapped"] = false
			model.parts[spare]["used"] += 1
		"track":
			if model.track_off == "":
				return false
			if model.track_off == "snapped":
				var spare := _spare(model, "parts")
				if spare < 0 or not _carries_tools(model):
					return false
				model.parts[spare]["used"] += 1
			model.track_off = ""
		"engine":
			if not _carries_tools(model):
				return false
			var gone := _gone(model)
			var wrung := _wrung_lumps(built, gone)
			for i in model.parts.size():
				if model.parts[i]["broken"]:
					model.parts[i]["broken"] = false
					model.parts[i]["lashed"] = wrung.get(i, 0.0)
		_:
			return false
	return true


# Which placed part still has a spare of a kind ("wheel", "parts") to give, or -1.
static func _spare(model: RigModel, kind: String) -> int:
	for i in model.parts.size():
		var def := model.catalog.part(model.parts[i]["part"])
		if def.get("carries", "") == kind and model.parts[i]["used"] < int(def.get("spares", 0)):
			return i
	return -1


static func _carries_tools(model: RigModel) -> bool:
	for placed in model.parts:
		if model.catalog.part(placed["part"]).get("tools", false):
			return true
	return false


static func _spares_lack(model: RigModel, tools: bool) -> String:
	if not tools:
		return "it needs a toolbox"
	return "" if _spare(model, "parts") >= 0 else "no spare left: it comes out of a crate of spares"


# Every piece of tube that is not where it was built: [its ends as built, how far each has gone].
static func _gone(model: RigModel) -> Array:
	var gone := []
	for tube in model.tubes:
		var a := RigBend.built_at(model, tube[0])
		var b := RigBend.built_at(model, tube[1])
		var a_by := model.nodes[tube[0]] - a
		var b_by := model.nodes[tube[1]] - b
		if a_by.length() > 1e-4 or b_by.length() > 1e-4:
			gone.append([a, b, a_by, b_by])
	return gone


# For each placed part that is an engine or a gearbox: how far out of shape the frame has gone round the
# room it and what turns with it take up, m.
static func _wrung_lumps(built: RigModel, gone: Array) -> Dictionary:
	var units := {}
	for piece in built.fitted():
		var def: Dictionary = piece["def"]
		if def.has("engine") or def.has("gearbox") or def.has("transfer"):
			var room := RigModel.rect_of(piece)
			units[piece["of"]] = room.merge(units[piece["of"]]) if units.has(piece["of"]) else room
	var out := {}
	for i: int in units:
		out[i] = _wrung(units[i], gone) if not gone.is_empty() else 0.0
	return out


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
