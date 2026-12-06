class_name Trip
extends RefCounted
## The trip under way: the route and how far along it the rig has got. This is what is saved, so the game
## opens where it was left. Ruts and holes are not kept.

const FORMAT := 1

var route := Route.new()
var at_km := 0.0  # real kilometres along the route


static func load_saved(path: String) -> Trip:
	var trip := Trip.new()
	if not FileAccess.file_exists(path):
		return trip
	var data: Variant = JsonFile.read(path)
	if data == null:
		return trip
	if int(data.get("format", 0)) != FORMAT:
		push_error("%s: this build reads save format %d" % [path, FORMAT])
		return trip
	trip.route = Route.from_rows(data["route"])
	trip.at_km = clampf(data["at_km"], 0.0, trip.route.length_km())
	return trip


func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({ "format": FORMAT, "route": route.to_rows(), "at_km": at_km }, "\t", false, true))
	return true


## Call after the route has been changed: the rig cannot be further along than the route goes.
func keep_on_route() -> void:
	at_km = clampf(at_km, 0.0, route.length_km())
