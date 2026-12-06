class_name RigDriveline
extends RefCounted
## Works out from a rig what turns what: its engine, the gearbox bolted to it, the transfer case that is
## fitted when two axles are driven, and the path of every prop shaft from an output to an axle.

var engine := {}    # the fitted part (as RigModel.fitted() gives it), or empty if the rig has none
var gearbox := {}
var transfer := {}
## Each shaft: { station, path (PackedVector2Array: the output, the bends, the axle's pinion), part_time
## (true: only driven in four wheel drive) }.
var shafts: Array[Dictionary] = []
var spare := PackedInt32Array()  # stations with a shaft drawn that has no output left to join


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
	driven.sort_custom(func(a: int, b: int) -> bool: return model.stations[a]["hub"].x > model.stations[b]["hub"].x)
	var outputs := _outputs()
	while driven.size() > outputs.size():  # the axles nearest the nose and the tail are the ones driven
		spare.append(driven.pop_at(1 if driven.size() > 1 else 0))
	for k in driven.size():
		var station: int = driven[k]
		var path := PackedVector2Array([outputs[k]])
		path.append_array(model.stations[station]["shaft"])
		path.append(model.pinion(station))
		shafts.append({ "station": station, "path": path, "part_time": driven.size() == 2 and k == 0 })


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
