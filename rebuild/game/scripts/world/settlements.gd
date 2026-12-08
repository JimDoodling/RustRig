class_name Settlements
extends RefCounted
## The settlements haulage runs between: a map's named towns that stand on ground a rig can be driven to.

const KM_PER_DEGREE := 111.195
const SPARE := 8   # more than asked for are looked at, in case some stand where no rig can go

var names := PackedStringArray()   # every town on the map, reachable or not
var lons := PackedFloat64Array()
var lats := PackedFloat64Array()
var _map: MapData
var _by_value: Array[Dictionary]
var _reached := PackedByteArray()  # for each town: 0 not yet looked at, 1 a rig can be driven there, 2 it cannot


## by_value: the ground rule for each surface value of the map (RouteRules.for_map).
func _init(map: MapData, by_value: Array[Dictionary]) -> void:
	_map = map
	_by_value = by_value
	var listed := map.names()
	var towns: int = MapNames.GROUP_OF["town"]
	for n in listed.words.size():
		if listed.group[n] != towns:
			continue
		var lon := map.lon_of(listed.at[n].x)
		var lat := map.lat_of(listed.at[n].y)
		if map.contains(lon, lat):
			names.append(listed.words[n])
			lons.append(lon)
			lats.append(lat)
	_reached.resize(names.size())


## The settlement nearest a place: { name, lon, lat, km }; {} on a map with none.
func nearest(lon: float, lat: float) -> Dictionary:
	var found := near(lon, lat, 1)
	return {} if found.is_empty() else found[0]


## The `most` settlements nearest a place, the nearest first, each { name, lon, lat, km }. One at the place
## itself (`but`, by name) is left out, and any nearer than least_km.
func near(lon: float, lat: float, most: int, but: String = "", least_km: float = 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if names.is_empty() or most <= 0:
		return out
	var narrow := cos(deg_to_rad(lat))
	var away := PackedFloat32Array()
	away.resize(names.size())
	for n in names.size():
		var east := (lons[n] - lon) * narrow
		var north := lats[n] - lat
		away[n] = east * east + north * north
	var too_near := least_km / KM_PER_DEGREE
	var sorted := PackedFloat32Array()
	for n in names.size():
		if away[n] >= too_near * too_near:
			sorted.append(away[n])
	if sorted.is_empty():
		return out
	sorted.sort()
	var within := sorted[mini(most + SPARE, sorted.size() - 1)]
	for n in names.size():
		if away[n] <= within and names[n] != but and _can_be_reached(n):
			var km := MapData.distance_km(lon, lat, lons[n], lats[n])
			if km >= least_km:
				out.append({ "name": names[n], "lon": lons[n], "lat": lats[n], "km": km })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["km"] < b["km"])
	if out.size() > most:
		out.resize(most)
	return out


# Whether a town stands on ground a rig can be driven to. Looked up when first asked: reading the ground
# under every town of a continent at once is seconds of work.
func _can_be_reached(town: int) -> bool:
	if _reached[town] == 0:
		_reached[town] = 1 if _by_value[_map.surface_at(lons[town], lats[town])]["drivable"] else 2
	return _reached[town] == 1
