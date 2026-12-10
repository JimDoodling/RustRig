class_name RigDriveline
extends RefCounted
## Works out from a rig what turns what: its engine, the gearbox bolted to it, the transfer case that is
## fitted when two axles are driven, and the path of every prop shaft from an output to an axle.

var engine := {}    # the fitted part (as RigModel.fitted() gives it), or empty if the rig has none
var gearbox := {}
var transfer := {}
## Each shaft: { station, path (PackedVector2Array: where it starts, the bends, the axle's pinion), part_time
## (true: only driven with the front drive in), through (true: it starts at the axle before it, which it is
## driven through, not at the case), before (that axle's station, or -1) }.
var shafts: Array[Dictionary] = []
var spare := PackedInt32Array()  # stations with a shaft drawn that has no output left to join
## Road wheels under a crawler track that were given a shaft: a track is driven by its sprocket alone, so one
## shaft goes to the sprocket and these are left free (they turn with the belt).
var on_track := PackedInt32Array()


const BEND_REACH := 0.25   # m a shaft's bend may lie beyond the span from its output to its axle's hub and pinion

func _init(model: RigModel) -> void:
	for piece in model.fitted():
		var def: Dictionary = piece["def"]
		if def.has("engine") and engine.is_empty():
			engine = piece
		if def.has("gearbox") and gearbox.is_empty():
			gearbox = piece
		if def.has("transfer") and transfer.is_empty():
			transfer = piece
	if gearbox.is_empty():
		return
	var driven := Array(model.shafted())
	var track := RigTrack.of(model)
	if not track.is_empty():   # one shaft to the sprocket, however many of its road wheels were given one
		var sprocket: Vector2 = track["sprocket"]
		var tracked := driven.filter(func(i: int) -> bool: return track["stations"].has(i))
		tracked.sort_custom(func(a: int, b: int) -> bool:
				return absf(model.stations[a]["hub"].x - sprocket.x) < absf(model.stations[b]["hub"].x - sprocket.x))
		for k in range(1, tracked.size()):
			driven.erase(tracked[k])
			on_track.append(tracked[k])
	driven.sort_custom(func(a: int, b: int) -> bool: return model.stations[a]["hub"].x > model.stations[b]["hub"].x)
	var outputs := _outputs()
	if outputs.size() == 1:  # one shaft straight from the gearbox turns one axle
		while driven.size() > 1:
			spare.append(driven.pop_back())
	# The axles toward the nose hang on the case's front output and the rest on its rear one. The axle
	# nearest the case takes the shaft from it, and each one beyond is driven through the axle before it.
	var first_behind := 0
	while first_behind < driven.size() and model.stations[driven[first_behind]]["hub"].x > outputs[0].x:
		first_behind += 1
	if outputs.size() > 1 and driven.size() > 1:
		first_behind = clampi(first_behind, 1, driven.size() - 1)  # neither output is left with nothing to turn
	elif outputs.size() == 1:
		first_behind = 0
	for k in driven.size():
		var station: int = driven[k]
		var ahead := k < first_behind
		var nearest := first_behind - 1 if ahead else first_behind
		var before: int = -1 if k == nearest else driven[k + 1 if ahead else k - 1]
		var path := PackedVector2Array([outputs[0 if ahead else outputs.size() - 1] if before < 0 else model.pinion(before)])
		var pinion := model.pinion(station)
		for bend: Vector2 in model.stations[station]["shaft"]:
			# a bend out past either end would have the shaft leave its output the wrong way and double back
			# (bends left where a case or axle used to be): the shaft runs on without it
			var hub: float = model.stations[station]["hub"].x
			if bend.x >= minf(path[0].x, minf(pinion.x, hub)) - BEND_REACH and bend.x <= maxf(path[0].x, maxf(pinion.x, hub)) + BEND_REACH:
				path.append(bend)
		path.append(pinion)
		shafts.append({ "station": station, "path": path, "part_time": ahead and first_behind < driven.size(), "through": before >= 0, "before": before })


## Where a shaft leaves the gearbox, or Vector2.INF if the rig has no gearbox.
func gearbox_output() -> Vector2:
	if gearbox.is_empty():
		return Vector2.INF
	return _place(gearbox, gearbox["def"]["gearbox"]["output"])


## The shaft that drives a station, or empty if nothing does.
func shaft_to(station: int) -> Dictionary:
	for shaft in shafts:
		if shaft["station"] == station:
			return shaft
	return {}


func has_transfer_case() -> bool:
	return not transfer.is_empty()


## The transfer case's crawl range (so many to one), or 0 if it has none.
func crawl() -> float:
	return transfer["def"]["transfer"].get("crawl", 0.0) if has_transfer_case() else 0.0


## How many axles are turned: [with the front drive in, with it out].
func driven() -> PackedInt32Array:
	var always := 0
	for shaft in shafts:
		if not shaft["part_time"]:
			always += 1
	return PackedInt32Array([shafts.size(), always])


# Where shafts can start, the one nearest the nose first.
func _outputs() -> PackedVector2Array:
	if transfer.is_empty():
		return PackedVector2Array([gearbox_output()])
	var out := PackedVector2Array()
	for output: Array in transfer["def"]["transfer"]["outputs"]:
		out.append(_place(transfer, output))
	if out[0].x < out[1].x:
		out.reverse()
	return out


static func _place(piece: Dictionary, local: Array) -> Vector2:
	return piece["at"] + RigModel.mirrored(JsonFile.vec(local), piece["flip"])
