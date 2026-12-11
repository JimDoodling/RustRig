class_name TownPlan
extends RefCounted
## Where the buildings of the towns a drive passes stand, on the land beside the route (to its left, where
## the backdrop looks). A town the route's line comes within REACH_KM of gets drawn; its buildings are laid
## out about the place on the line nearest it, in the order a driver passes them in a real outback town
## (Muse's checked research, towns seen from the road, 2026-12-09): the roadhouse with its fuel canopy and
## sign at the edge, the workshop, houses, then the main street shoulder to shoulder (the pub on the corner,
## the general store, the post office), the church a street back, the police station, the school, more
## houses, and in wheat country the silos behind it all, the tallest thing for miles. Every town's layout is
## its own, from its name, and the same on every visit.
##
## Buildings stand at their real size in metres, as the plants do. The squeeze of the map (a real km is
## fewer game metres) is not put on them; a town just takes up less of the drive than it would for real.

const SET := "outback"
const PACKS: Array[String] = ["australia"]   # the packs whose towns are drawn with this set
const REACH_KM := 1.2        # real km from the route's line within which a town is drawn
const LOOK_STEP_KM := 0.5    # the line is looked along this often for towns near it
const BEYOND_KM := 60.0      # and this far past its two ends, where the drive can carry on
const KEEP_CLEAR := 2.0      # metres around a building's footprint where no plant stands
const SQUARE_DEG := 0.05     # degrees: the line's looks are kept in squares this size (wider than REACH_KM + LOOK_STEP_KM)
const WHEAT_CROP := 0.08     # a town with this much of the land about it under crops is wheat country: silos
const RAIL_OUT := 92.0       # metres out to the railway in a wheat town, in front of the silos
const MAIN_STREET := 22.0    # metres out from the route to the shop fronts: a wide country main street
const STREET_FROM := 3.0     # the street in front of a building is bare from this far out from the route back to it

## Every building: { name, picture, x (game metres along the route, its middle), out (metres out to its
## front), wide, deep, town }. Far ones first within a town.
var buildings: Array[Dictionary] = []
var towns: Array[Dictionary] = []   # { name, x, wheat, size }
var art: TownArt

var _boxes := PackedFloat32Array()   # each building's footprint and a margin: x from, x to, out from, out to
var _spans := PackedFloat64Array()   # for each town: x from, x to, its first box's place in _boxes, and the place after its last
var _out_most := -INF                # no footprint reaches further out than this


## The towns beside a route and their buildings; an empty plan where there is no art for the map's pack.
static func lay_out(land: LandBeside, flora: Flora) -> TownPlan:
	var plan := TownPlan.new()
	var map := land.map()
	if map.pack not in PACKS:
		return plan
	plan.art = TownArt.shared(SET)
	if plan.art == null:
		return plan
	plan._find_towns(land, flora)
	for town in plan.towns:
		plan._lay_out_town(town)
	plan._fence()
	return plan


## True if nothing could be drawn: no town is near the route.
func is_empty() -> bool:
	return buildings.is_empty()


## True if a plant at x along the route, `out` from it, would stand in a building. Asked for every plant
## that might stand on the land beside the route, so it is quick to say no: first by how far out, then by
## each town's stretch of the route, and only then building by building.
func covers(x: float, out: float) -> bool:
	if out > _out_most:
		return false
	for t in range(0, _spans.size(), 4):
		if x >= _spans[t] and x <= _spans[t + 1]:
			for n in range(int(_spans[t + 2]), int(_spans[t + 3]), 4):
				if x >= _boxes[n] and x <= _boxes[n + 1] and out >= _boxes[n + 2] and out <= _boxes[n + 3]:
					return true
	return false


## The town whose buildings are nearest x along the route, or {} if there is none within `within` metres.
func town_near(x: float, within: float) -> Dictionary:
	var best := {}
	var best_away := within
	for town in towns:
		var away := absf(float(town["x"]) - x)
		if away <= best_away:
			best = town
			best_away = away
	return best


func _find_towns(land: LandBeside, flora: Flora) -> void:
	var ground := land.ground()
	var map := land.map()
	var listed := map.names()
	if listed == null:
		return
	var m_per_km := land.out_at(1.0)
	var from_km := maxf(ground.near_x() / m_per_km, -BEYOND_KM)
	var to_km := minf(ground.far_x() / m_per_km, ground.route.length_km() + BEYOND_KM)
	# the line, looked along; the places looked at are kept in squares of the map, so that each town is
	# measured only against the line near it
	var line := PackedFloat64Array()
	var steps := maxi(1, ceili((to_km - from_km) / LOOK_STEP_KM))
	var squares := {}   # Vector2i -> PackedInt32Array of the looks in it
	for n in steps + 1:
		var here := ground.line_place(from_km + (to_km - from_km) * n / steps)
		line.append_array(here)
		var square := Vector2i(floori(here[0] / SQUARE_DEG), floori(here[1] / SQUARE_DEG))
		if not squares.has(square):
			squares[square] = PackedInt32Array()
		squares[square].append(n)
	var towns_group: int = MapNames.GROUP_OF["town"]
	for n in listed.words.size():
		if listed.group[n] != towns_group or listed.kind[n] == "capital":
			continue
		var lon := map.lon_of(listed.at[n].x)
		var lat := map.lat_of(listed.at[n].y)
		var home := Vector2i(floori(lon / SQUARE_DEG), floori(lat / SQUARE_DEG))
		var nearest := INF
		var at := 0
		for i in range(-1, 2):
			for j in range(-1, 2):
				for k: int in squares.get(home + Vector2i(i, j), PackedInt32Array()):
					var away := MapData.distance_km(lon, lat, line[2 * k], line[2 * k + 1])
					if away < nearest:
						nearest = away
						at = k
		if nearest > REACH_KM + LOOK_STEP_KM:
			continue
		# closed in on between the two looks either side of the nearest
		var low := from_km + (to_km - from_km) * maxi(at - 1, 0) / steps
		var high := from_km + (to_km - from_km) * mini(at + 1, steps) / steps
		for narrowing in 30:
			var third := (high - low) / 3.0
			var a := ground.line_place(low + third)
			var b := ground.line_place(high - third)
			if MapData.distance_km(lon, lat, a[0], a[1]) < MapData.distance_km(lon, lat, b[0], b[1]):
				high -= third
			else:
				low += third
		var km := 0.5 * (low + high)
		var found := ground.line_place(km)
		if MapData.distance_km(lon, lat, found[0], found[1]) > REACH_KM:
			continue
		var crops := 0.0
		if flora != null:
			for k in 5:   # about the town, a few km out each way
				var e := 0.0 if k == 0 else (0.04 if k == 1 else (-0.04 if k == 2 else 0.0))
				var s := 0.0 if k < 3 else (0.04 if k == 3 else -0.04)
				crops += flora.crop_share(lon + e, lat + s) / 5.0
		towns.append({ "name": listed.words[n], "x": km * m_per_km, "wheat": crops >= WHEAT_CROP,
				"size": 2 if listed.kind[n] == "city" else 1, "lon": lon, "lat": lat })
	towns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["x"] < b["x"])
	# two towns whose buildings would run into each other: the lesser is left out
	var kept: Array[Dictionary] = []
	for town in towns:
		if not kept.is_empty() and float(town["x"]) - float(kept[-1]["x"]) < 420.0:
			if int(town["size"]) > int(kept[-1]["size"]):
				kept[-1] = town
			continue
		kept.append(town)
	towns = kept


func _lay_out_town(town: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(town["name"]))
	var middle: float = town["x"]
	var size: int = town["size"]
	var mine: Array[Dictionary] = []
	var put := func(name: String, x: float, out: float) -> void:
		var picture := art.picture(name)
		if picture >= 0:
			mine.append({ "name": name, "picture": picture, "x": x, "out": out, "wide": art.wide[picture],
					"deep": art.deep[picture], "town": town["name"] })
	var houses: Array[String] = ["house_cream", "house_green", "house_white", "house_blue", "house_fibro"]
	var house_at := func(x: float, out: float) -> void:
		put.call(houses[rng.randi() % houses.size()], x, out)

	# coming in: the roadhouse at the edge of town, its sign at the road, the canopy over the bowsers
	var edge := middle - 150.0 - 40.0 * (size - 1)
	put.call("dongas", edge + 24.0, 50.0)
	put.call("roadhouse", edge + 8.0, 34.0)
	put.call("fuel_canopy", edge + 4.0, 17.0)
	put.call("pole_sign", edge - 12.0, 9.0)
	if rng.randf() < 0.5:
		put.call("windmill", edge - 38.0, 40.0)
	# the workshop, and houses up to the main street
	put.call("shed", middle - 104.0, 20.0 + rng.randf_range(0.0, 4.0))
	var x := middle - 86.0
	while x < middle - 40.0:
		house_at.call(x, rng.randf_range(23.0, 29.0))
		x += rng.randf_range(16.0, 21.0)
	# the main street: shoulder to shoulder on one footpath line, the pub on the corner
	var row: Array[String] = ["pub_brick" if rng.randf() < 0.6 else "pub_render", "store_green" if rng.randf() < 0.5 else "store_red", "post_office"]
	if size > 1:
		row.insert(2, "store_red" if row[1] == "store_green" else "store_green")
	x = middle - 30.0
	for name in row:
		var wide: float = art.wide[art.picture(name)]
		x += wide * 0.5
		put.call(name, x, MAIN_STREET)
		x += wide * 0.5 + rng.randf_range(0.3, 2.0)
	# a street back: the church; then the police station, the school, more houses
	put.call("church_stone" if rng.randf() < 0.4 else "church_timber", middle + rng.randf_range(-10.0, 15.0), 48.0)
	x = maxf(x, middle + 20.0) + 10.0
	put.call("police", x + 6.0, 25.0)
	x += 22.0
	house_at.call(x, rng.randf_range(24.0, 28.0))
	x += 20.0
	put.call("school", x + 14.0, 36.0)
	x += 36.0
	var last := middle + 150.0 + 40.0 * (size - 1)
	while x < last:
		house_at.call(x, rng.randf_range(23.0, 30.0))
		x += rng.randf_range(16.0, 24.0)
	# the second street of houses, further back
	x = middle - 70.0
	while x < last - 20.0:
		if absf(x - middle) > 12.0:
			house_at.call(x, rng.randf_range(64.0, 72.0))
		x += rng.randf_range(20.0, 32.0)
	# wheat country: the silos by the railway behind the town, a farm's silos out at the far edge
	if town["wheat"]:
		# the railway the grain goes out on runs past in front of the silos, its goods shed beside it
		var rail := art.picture("railway")
		if rail >= 0:
			var length: float = art.wide[rail] - 0.1   # each length just overlaps the next, so no seam shows
			x = middle - 230.0 - 40.0 * (size - 1)
			while x < last + 60.0:
				put.call("railway", x, RAIL_OUT)
				x += length
		put.call("goods_shed", middle + rng.randf_range(-90.0, -50.0), RAIL_OUT - 4.0)
		put.call("silos", middle + rng.randf_range(-20.0, 30.0), RAIL_OUT + 12.0)
		put.call("farm_silos", last + 30.0, 44.0)
	elif rng.randf() < 0.6:
		put.call("windmill", last + 25.0, 40.0)
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["out"] > b["out"])
	buildings.append_array(mine)


func _fence() -> void:
	_boxes.clear()
	_spans.clear()
	var town_name := ""
	for b in buildings:
		if b["town"] != town_name:
			town_name = b["town"]
			_spans.append_array(PackedFloat64Array([INF, -INF, _boxes.size(), _boxes.size()]))
		var half: float = float(b["wide"]) * 0.5 + KEEP_CLEAR
		var from_x: float = float(b["x"]) - half
		var to_x: float = float(b["x"]) + half
		var out_to: float = float(b["out"]) + float(b["deep"]) + KEEP_CLEAR
		# the ground in front of a building up to the road is its yard and the street: nothing grows on it
		# but what stands beside the track itself (out to STREET_FROM)
		_boxes.append_array(PackedFloat32Array([from_x, to_x, minf(STREET_FROM, float(b["out"]) - KEEP_CLEAR), out_to]))
		var last := _spans.size() - 4
		_spans[last] = minf(_spans[last], from_x)
		_spans[last + 1] = maxf(_spans[last + 1], to_x)
		_spans[last + 3] = _boxes.size()
		_out_most = maxf(_out_most, out_to)
