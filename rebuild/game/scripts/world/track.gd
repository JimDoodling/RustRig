class_name Track
extends GroundSource
## A hand-laid track (data/tracks/*.json). Nothing here changes once loaded; ruts and holes live in the physics.

const ROUGHNESS_FADE := 2.0  # metres
const OBSTACLES_CLEAR := 8.0 # metres each way from where the rig sets off that the player's obstacles keep clear of

var name := ""
var _profile: Array[Vector3] = []  # x, height, rounding
var _waves: Array[Dictionary] = []
var _sections: Array[Dictionary] = []
var _soils: SoilTable
var _obstacles: Obstacles.Run   # the player's own obstacles: those said to show up on the proving ground


static func load_file(path: String, soils: SoilTable) -> Track:
	var track := Track.new()
	track._soils = soils
	var data: Variant = JsonFile.read(path)
	if data == null:
		return track
	if int(data.get("format", 0)) != 1:
		push_error("%s: this build reads track format 1" % path)
		return track
	track.name = data["name"]
	track.place_seed = hash(track.name)
	track.start_x = data["start"]
	for point: Array in data["profile"]:
		track._profile.append(Vector3(point[0], point[1], point[2] if point.size() > 2 else 0.0))
	for wave: Dictionary in data.get("waves", []):
		track._waves.append(wave)
	var from := -INF
	for section: Dictionary in data["sections"]:
		section["from"] = from
		from = section.get("to", INF)
		section["top_soil"] = soils.index_of(section["layers"][0]["soil"])
		if section.has("roughness"):
			# a made track's roughness comes evenly, as it always has: the checks that drive it are tuned to it
			section["detail"] = TerrainDetail.new([{ "kind": "roll", "height": section["roughness"]["height"], "length": section["roughness"]["length"], "even": true }], 0)
		track._sections.append(section)
	for pool: Dictionary in data.get("water", []):
		track.water.append(pool)
	track._obstacles = Obstacles.Run.new(Obstacles.shared(), track.place_seed, "", track.obstacle_fits, func(place: Dictionary) -> float: return track.x_of(place))
	return track


## Height of the untouched ground at x.
func height(x: float) -> float:
	var y := _profile_height(x)
	for wave in _waves:
		if x > wave["from"] and x < wave["to"]:
			var length: float = wave["length"]
			var fade := minf(1.0, minf(x - wave["from"], wave["to"] - x) / length)
			y += wave["height"] * fade * (0.5 - 0.5 * cos((x - wave["from"]) / length * TAU))
	var section := section_at(x)
	if section.has("detail"):
		# fades out toward the section's ends so neighbouring sections meet at the same height
		var fade := clampf(minf(x - section["from"], section.get("to", INF) - x) / ROUGHNESS_FADE, 0.0, 1.0)
		y += fade * _soils.shaped(section["top_soil"], section["detail"], x, true, place_seed)
	return y + _obstacles.height(x) if _obstacles != null else y


## On the proving ground the player's obstacles lie whole in one section, out of its water and clear of where
## the rig sets off.
func obstacle_fits(from: float, to: float) -> String:
	# (the ground runs on level past the profile's last point, so an obstacle may lie out there too: Muse found
	# nothing would go down past 700 m)
	if _sections.is_empty() or from < _profile[0].x or (_sections.back().has("to") and to > _profile[_profile.size() - 1].x) or (from < start_x + OBSTACLES_CLEAR and to > start_x - OBSTACLES_CLEAR):
		return ""
	if section_at(from) != section_at(to):
		return ""
	for pool in water:
		if pool["to"] >= from and pool["from"] <= to:
			return ""
	return Obstacles.TRACK


func obstacles_between(from: float, to: float) -> Array[Dictionary]:
	return _obstacles.between(from, to)


func section_at(x: float) -> Dictionary:
	for section in _sections:
		if not section.has("to") or x < section["to"]:
			return section
	return _sections.back()


## A track is its own little world: a place on it is the track's name and the metres along.
func place_of(x: float) -> Dictionary:
	return { "track": name, "x": x }


func x_of(place: Dictionary) -> float:
	return float(place["x"]) if place.get("track", "") == name else NAN


func place_name(x: float) -> String:
	return section_at(x)["name"]


## Where the named section begins, in metres along the track.
func section_start(section_name_wanted: String) -> float:
	for section in _sections:
		if section["name"] == section_name_wanted:
			return section["from"]
	push_error("Track has no section '%s'" % section_name_wanted)
	return 0.0


func stack(x: float, top: float) -> Array:
	var soils := []
	var made_of := _obstacles.soil_over(x) if _obstacles != null else []   # an obstacle of the player's may be of a soil of its own
	if not made_of.is_empty() and made_of[1] >= 0.005 and _soils.ids.has(made_of[0]):
		soils.append([_soils.ids.find(made_of[0]), made_of[1]])
		top -= made_of[1]
	var layer_top := top
	var layers: Array = section_at(x)["layers"]
	for i in layers.size():
		var layer: Dictionary = layers[i]
		var thick := 0.0
		if i < layers.size() - 1:
			thick = layer["thickness"] if layer.has("thickness") else layer_top - _bottom(layer["bottom"], x)
			if thick < 0.005:
				continue
		soils.append([_soils.index_of(layer["soil"]), thick])
		layer_top -= thick
	return soils


# The profile is straight lines between its points, with each corner eased into a parabola that reaches
# `rounding` metres to either side of it.
func _profile_height(x: float) -> float:
	var count := _profile.size()
	if x <= _profile[0].x:
		return _profile[0].y
	if x >= _profile[count - 1].x:
		return _profile[count - 1].y
	var i := 0
	while _profile[i + 1].x < x:
		i += 1
	var a := _profile[i]
	var b := _profile[i + 1]
	var slope := (b.y - a.y) / (b.x - a.x)
	var y := a.y + slope * (x - a.x)
	# near the corner behind
	if i > 0 and a.z > 0.0 and x < a.x + a.z:
		var before := _profile[i - 1]
		var slope_in := (a.y - before.y) / (a.x - before.x)
		y = a.y + slope_in * (x - a.x) + (slope - slope_in) * (x - (a.x - a.z)) ** 2 / (4.0 * a.z)
	# near the corner ahead
	if i + 2 < count and b.z > 0.0 and x > b.x - b.z:
		var after := _profile[i + 2]
		var slope_out := (after.y - b.y) / (after.x - b.x)
		y = b.y + slope * (x - b.x) + (slope_out - slope) * (x - (b.x - b.z)) ** 2 / (4.0 * b.z)
	return y


static func _bottom(bottom: Variant, x: float) -> float:
	if bottom is Array:
		var points: Array = bottom
		if x < points[0][0] or x > points.back()[0]:
			return INF  # the layer only exists over the stretch its bottom line covers
		for i in range(1, points.size()):
			if x <= points[i][0]:
				var t: float = (x - points[i - 1][0]) / (points[i][0] - points[i - 1][0])
				return lerpf(points[i - 1][1], points[i][1], t)
	return bottom
