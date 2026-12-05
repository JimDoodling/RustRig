class_name Track
extends RefCounted
## A hand-laid track (data/tracks/*.json) as a ground source: it knows the height of the ground and what it
## is made of at any distance along it, and fills physics chunks from that. Nothing here changes once loaded;
## ruts and holes live in the physics.

const ROUGHNESS_FADE := 2.0  # metres

var name := ""
var start_x := 0.0
var water: Array[Dictionary] = []  # { from, to, level }
var _profile: Array[Vector3] = []  # x, height, rounding
var _waves: Array[Dictionary] = []
var _sections: Array[Dictionary] = []
var _soils: SoilTable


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
	track.start_x = data["start"]
	for point: Array in data["profile"]:
		track._profile.append(Vector3(point[0], point[1], point[2] if point.size() > 2 else 0.0))
	for wave: Dictionary in data.get("waves", []):
		track._waves.append(wave)
	var from := -INF
	for section: Dictionary in data["sections"]:
		section["from"] = from
		from = section.get("to", INF)
		track._sections.append(section)
	for pool: Dictionary in data.get("water", []):
		track.water.append(pool)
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
	var rough: Dictionary = section.get("roughness", {})
	if not rough.is_empty():
		# fades out toward the section's ends so neighbouring sections meet at the same height
		var fade := clampf(minf(x - section["from"], section.get("to", INF) - x) / ROUGHNESS_FADE, 0.0, 1.0)
		y += rough["height"] * fade * (_smooth_noise(x / rough["length"]) - 0.5)
	return y


func section_at(x: float) -> Dictionary:
	for section in _sections:
		if not section.has("to") or x < section["to"]:
			return section
	return _sections.back()


func section_name(x: float) -> String:
	return section_at(x)["name"]


## Where the named section begins, in metres along the track.
func section_start(section_name_wanted: String) -> float:
	for section in _sections:
		if section["name"] == section_name_wanted:
			return section["from"]
	push_error("Track has no section '%s'" % section_name_wanted)
	return 0.0


## One physics chunk of untouched ground, in the arrays RigSim.set_ground_chunk() takes.
func chunk_columns(chunk: int) -> Dictionary:
	var columns := RigSim.chunk_columns()
	var layers := RigSim.max_layers()
	var column_width := RigSim.column_width()
	var tops := PackedFloat64Array()
	var materials := PackedByteArray()
	var thicknesses := PackedFloat32Array()
	tops.resize(columns)
	materials.resize(columns * layers)
	materials.fill(255)
	thicknesses.resize(columns * layers)
	for k in columns:
		var x := (float(chunk) * columns + k) * column_width
		var top := height(x)
		tops[k] = top
		var slot := 0
		var layer_top := top
		var stack: Array = section_at(x)["layers"]
		for i in stack.size():
			var layer: Dictionary = stack[i]
			var last := i == stack.size() - 1
			var thick := 0.0
			if not last:
				thick = layer["thickness"] if layer.has("thickness") else layer_top - _bottom(layer["bottom"], x)
				if thick < 0.005:
					continue
			materials[k * layers + slot] = _soils.index_of(layer["soil"])
			thicknesses[k * layers + slot] = thick
			layer_top -= thick
			slot += 1
			if slot == layers:
				break
	return { "tops": tops, "materials": materials, "thicknesses": thicknesses }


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


# Smooth noise in 0..1 with one bump per unit, the same for the same x every time.
static func _smooth_noise(x: float) -> float:
	var cell := floorf(x)
	var t := x - cell
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(_hash(int(cell)), _hash(int(cell) + 1), t)


static func _hash(n: int) -> float:
	n = (n ^ 61) ^ (n >> 16)
	n = (n * 9) & 0xffffffff
	n = n ^ (n >> 4)
	n = (n * 0x27d4eb2d) & 0xffffffff
	n = n ^ (n >> 15)
	return float(n & 0xffff) / 65535.0
