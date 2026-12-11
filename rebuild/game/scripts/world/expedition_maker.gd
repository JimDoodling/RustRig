class_name ExpeditionMaker
extends RefCounted
## Creative drive: a random expedition route laid on a map to the player's wishes. How long it is to drive,
## what country it goes through (the biome), how rough the going is, where on the map, how winding, whether it
## comes back to where it began and what water it may cross. It tries many routes from the same seed and keeps
## the one that fits best, so the same wishes and seed give the same route again. It reads the map only:
## laying the route and moving the rig is the map screen's job.

const BIOMES: Array[String] = ["any", "forest", "grass", "desert", "dunes", "mountains", "snow", "tundra", "wet", "farm", "coast"]
const BIOME_NAMES: Array[String] = ["Any country", "Forest", "Grassland and scrub", "Desert and bare ground", "Sand dunes", "Mountains",
		"Snow and ice", "Tundra and moss", "Swamp, mud and rivers", "Farm country", "Along the coast"]
const ROUGH: Array[String] = ["any", "smooth", "mixed", "rough", "extreme"]
const ROUGH_NAMES: Array[String] = ["Any", "Smooth", "Mixed", "Rough", "Extreme"]
const ROUGH_AIM := { "smooth": 1.0, "mixed": 4.0, "rough": 8.0, "extreme": 14.0 }   # the roughness (see _roughness) each is aimed at
const TWISTS: Array[String] = ["straight", "winding", "wandering"]
const TWIST_NAMES: Array[String] = ["Fairly straight", "Winding", "Wandering"]
const TWIST_LEGS := { "straight": Vector2i(2, 3), "winding": Vector2i(5, 7), "wandering": Vector2i(9, 13) }
const TWIST_TURN := { "straight": 25.0, "winding": 55.0, "wandering": 95.0 }   # degrees a leg may turn from the last
const WATERS: Array[String] = ["fords", "dry", "any"]
const WATER_NAMES: Array[String] = ["Fords, no sea", "Keep out of water", "Anything, barges too"]
const AREAS: Array[String] = ["view", "rig", "map", "world"]
const AREA_NAMES: Array[String] = ["Where the map is looking", "Around the rig", "Anywhere on this map", "Anywhere in the world"]
const TRIES := 36          # routes tried; the best kept
const LOOKS := 72          # places along a route looked at to judge it
const CENTRE_LOOKS := 90   # places on a map looked at to find where a route of the wished country might go
const SPOT_LOOKS := 12     # places a waypoint is tried at before the route is given up
const LEAST_LEGS_KM := 0.4 # real km: no leg is shorter

## The wishes, as the creative drive panel sets them.
var length_km := 40.0          # to drive, game km
var biome := "any"
var rough := "any"
var twist := "winding"
var water := "fords"
var area := "view"
var area_km := 300.0           # real km round the middle of the area that the route keeps within (not on "map" or "world")
var round_trip := false
var seed := 1

var _map: MapData
var _rules: RouteRules
var _by_value: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _cover := PackedFloat32Array()


## The wishes as a dictionary, to keep and to give back (take).
func wishes() -> Dictionary:
	return { "length_km": length_km, "biome": biome, "rough": rough, "twist": twist, "water": water, "area": area,
			"area_km": area_km, "round_trip": round_trip, "seed": seed }


func take(kept: Dictionary) -> void:
	length_km = clampf(float(kept.get("length_km", length_km)), 2.0, 1000.0)
	biome = _one_of(kept.get("biome"), BIOMES, biome)
	rough = _one_of(kept.get("rough"), ROUGH, rough)
	twist = _one_of(kept.get("twist"), TWISTS, twist)
	water = _one_of(kept.get("water"), WATERS, water)
	area = _one_of(kept.get("area"), AREAS, area)
	area_km = clampf(float(kept.get("area_km", area_km)), 20.0, 3000.0)
	round_trip = bool(kept.get("round_trip", round_trip))
	seed = int(kept.get("seed", seed))


static func _one_of(value: Variant, allowed: Array[String], otherwise: String) -> String:
	return String(value) if value is String and String(value) in allowed else otherwise


## For "Anywhere in the world": which map the expedition goes on. Each pack's chance goes with the root of
## its land; a pack that cannot hold the wished country (no snow in Melanesia) is passed over where
## another can.
func pick_pack(packs: PackedStringArray, salt: int = 0) -> String:
	_rng.seed = hash([seed, "pack", salt])
	var weights := PackedFloat64Array()
	var total := 0.0
	for pack in packs:
		var info: Variant = JsonFile.read(MapData.path_of(pack))
		var weight := 0.0
		if info is Dictionary and info.has("west"):
			var mid := deg_to_rad((float(info["north"]) + float(info["south"])) * 0.5)
			weight = sqrt(absf((float(info["east"]) - float(info["west"])) * (float(info["north"]) - float(info["south"]))) * cos(mid))   # (the root, so the islands come up now and then too)
			weight *= _pack_fits(pack, float(info["north"]), float(info["south"]))
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return packs[0] if not packs.is_empty() else ""
	var roll := _rng.randf() * total
	for n in packs.size():
		roll -= weights[n]
		if roll <= 0.0:
			return packs[n]
	return packs[packs.size() - 1]


# How well a pack can hold the wished country, from where it lies alone (0.05 to 1): a rough first sort.
func _pack_fits(pack: String, north: float, south: float) -> float:
	var polar := maxf(absf(north), absf(south)) > 55.0
	var tropic := absf((north + south) * 0.5) < 25.0
	match biome:
		"snow":
			return 1.0 if pack.begins_with("antarctic") or pack == "ross_sea" else 0.25 if polar else 0.02
		"tundra":
			return 1.0 if polar and not (pack.begins_with("antarctic") or pack == "ross_sea") else 0.05
		"dunes", "desert":
			return 0.05 if pack.begins_with("antarctic") or pack == "ross_sea" or pack in ["new_zealand", "japan", "hawaii", "melanesia", "siberia"] else 1.0
		"forest", "wet":
			return 0.05 if pack.begins_with("antarctic") or pack == "ross_sea" else 1.0
		"farm":
			return 0.02 if pack.begins_with("antarctic") or pack == "ross_sea" else 0.5 if polar or tropic and pack == "melanesia" else 1.0
	return 0.3 if pack.begins_with("antarctic") or pack == "ross_sea" else 1.0


## Make an expedition on `map`. `middle` is [lon, lat] of the middle of the area wished for (the view's
## middle, the rig), unused on "map" and "world". Gives { ok, points: [[lon, lat], ...], said, fit } or
## { ok: false, said: why }.
func make(map: MapData, rules: RouteRules, middle: PackedFloat64Array) -> Dictionary:
	_map = map
	_rules = rules
	_by_value = rules.for_map(map)
	_cover.resize(FloraMap.READINGS)
	_rng.seed = hash([seed, map.pack, length_km, biome, rough, twist, water, area, area_km, round_trip])
	var real_km := length_km * 1000.0 / maxf(rules.game_m_per_real_km, 1.0)
	var centre := middle
	var reach := area_km
	if area in ["map", "world"] or centre.size() < 2 or not map.contains(centre[0], centre[1]):
		centre = _good_middle(real_km)
		reach = maxf(real_km * 0.7, 30.0)
		if centre.is_empty():
			return { "ok": false, "said": "No land on %s fits: try other wishes." % map.name }
	var wished_reach := reach
	reach = maxf(reach, real_km * (0.25 if round_trip else 0.55))   # room for the route to be as long as wished
	var best := {}
	var best_fit := -INF
	for attempt in TRIES:
		var points := _lay(centre, reach, real_km)
		if points.is_empty():
			continue
		var judged := _judge(points)
		if judged["fit"] > best_fit:
			best_fit = judged["fit"]
			best = judged
			best["points"] = points
	if best.is_empty():
		return { "ok": false, "said": "No route of %s km fits there: the land is too broken by the sea, or too small. Try a shorter route, more room, or other water." % _whole(real_km) }
	var first: Array = best["points"][0]
	var last: Array = best["points"][best["points"].size() - 1]
	var from := _map.nearest_place(first[0], first[1])
	var to := _map.nearest_place(last[0], last[1])
	var lines := PackedStringArray()
	if round_trip:
		lines.append("A round trip of %s km to drive from near %s." % [_whole(length_km), from.get("name", "nowhere")])
	else:
		lines.append("%s km to drive, from near %s to near %s." % [_whole(length_km), from.get("name", "nowhere"), to.get("name", "nowhere")])
	lines.append(_mostly(best))
	if reach > wished_reach + 1.0 and area in ["view", "rig"]:
		lines.append("It is too long to keep within %s km, so it reaches %s km out." % [_whole(wished_reach), _whole(reach)])
	if best["fit"] < 0.35:
		lines.append("Nothing fitted your wishes well here: this is the nearest found.")
	return { "ok": true, "points": best["points"], "said": " ".join(lines), "fit": best["fit"] }


# A place on the map to make the route round: the best of many looked at for the wished country.
func _good_middle(real_km: float) -> PackedFloat64Array:
	var best := PackedFloat64Array()
	var best_fit := -INF
	var inset_lon := minf((map_east() - map_west()) * 0.1, real_km * 0.3 / _km_per_lon((map_north() + map_south()) * 0.5))
	var inset_lat := minf((map_north() - map_south()) * 0.1, real_km * 0.3 / Route.KM_PER_DEGREE)
	for n in CENTRE_LOOKS:
		var lon := _rng.randf_range(map_west() + inset_lon, map_east() - inset_lon)
		var lat := _rng.randf_range(map_south() + inset_lat, map_north() - inset_lat)
		if not _drivable(lon, lat):
			continue
		var fit := _biome_at(lon, lat, real_km * 0.15) + _rng.randf() * 0.15   # a little chance, so the same country is not always the same spot
		if fit > best_fit:
			best_fit = fit
			best = PackedFloat64Array([lon, lat])
	return best


func map_west() -> float: return _map.west
func map_east() -> float: return _map.east
func map_north() -> float: return _map.north
func map_south() -> float: return _map.south


static func _km_per_lon(lat: float) -> float:
	return maxf(Route.KM_PER_DEGREE * cos(deg_to_rad(lat)), 1.0)


# The waypoints of one try: [[lon, lat], ...], or [] where the land would not have it.
func _lay(centre: PackedFloat64Array, reach: float, real_km: float) -> Array:
	var legs_range: Vector2i = TWIST_LEGS[twist]
	var legs := _rng.randi_range(legs_range.x, legs_range.y)
	legs = clampi(legs, 1, maxi(1, floori(real_km / LEAST_LEGS_KM)))
	var start := PackedFloat64Array()
	for n in SPOT_LOOKS * 2:
		var angle := _rng.randf() * TAU
		var away := sqrt(_rng.randf()) * reach * (0.3 if round_trip else 0.6)
		var lat := centre[1] + sin(angle) * away / Route.KM_PER_DEGREE
		var lon := centre[0] + cos(angle) * away / _km_per_lon(lat)
		if _drivable(lon, lat):
			start = PackedFloat64Array([lon, lat])
			break
	if start.is_empty():
		return []
	if round_trip:
		return _lay_loop(start, centre, reach, real_km, legs)
	var points: Array = [[start[0], start[1]]]
	var leg_km := real_km / legs
	var heading := _rng.randf() * TAU
	var turn := deg_to_rad(TWIST_TURN[twist])
	for leg in legs:
		var placed := false
		for look in SPOT_LOOKS:
			var tried := heading + _rng.randf_range(-turn, turn) * (1.0 + float(look) / SPOT_LOOKS)   # wider and wider, if the straight way is the sea
			var last: Array = points[points.size() - 1]
			var lat := float(last[1]) + sin(tried) * leg_km / Route.KM_PER_DEGREE
			var lon := float(last[0]) + cos(tried) * leg_km / _km_per_lon(lat)
			if not _drivable(lon, lat) or MapData.distance_km(lon, lat, centre[0], centre[1]) > reach:
				continue
			if water != "any" and _sea_between(last, lon, lat):
				continue
			points.append([lon, lat])
			heading = tried
			placed = true
			break
		if not placed:
			return []
	return points


# A round trip: waypoints on a rough ring through the start, back to the start.
func _lay_loop(start: PackedFloat64Array, _centre: PackedFloat64Array, reach: float, real_km: float, legs: int) -> Array:
	legs = maxi(legs, 3)
	var radius := real_km / TAU
	var into := _rng.randf() * TAU   # the ring's middle is this way from the start
	var mid_lat := start[1] + sin(into) * radius / Route.KM_PER_DEGREE
	var mid_lon := start[0] + cos(into) * radius / _km_per_lon(mid_lat)
	var points: Array = [[start[0], start[1]]]
	var round_way := 1.0 if _rng.randf() < 0.5 else -1.0
	var jitter := deg_to_rad(TWIST_TURN[twist]) / 90.0
	for n in range(1, legs):
		var placed := false
		for look in SPOT_LOOKS:
			var angle := into + PI + round_way * TAU * float(n) / legs + _rng.randf_range(-0.3, 0.3) * jitter
			var r := radius * _rng.randf_range(1.0 - 0.5 * jitter, 1.0 + 0.5 * jitter) * (1.0 + 0.1 * look)
			var lat := mid_lat + sin(angle) * r / Route.KM_PER_DEGREE
			var lon := mid_lon + cos(angle) * r / _km_per_lon(lat)
			var last: Array = points[points.size() - 1]
			if not _drivable(lon, lat) or MapData.distance_km(lon, lat, start[0], start[1]) > reach * 2.0:
				continue
			if water != "any" and _sea_between(last, lon, lat):
				continue
			points.append([lon, lat])
			placed = true
			break
		if not placed:
			return []
	if water != "any" and _sea_between(points[points.size() - 1], start[0], start[1]):
		return []
	points.append([start[0], start[1]])
	return points


func _drivable(lon: float, lat: float) -> bool:
	return _map.contains(lon, lat) and _by_value[_map.surface_at(lon, lat)]["drivable"]


# Whether the straight line from `from` to lon, lat crosses sea that cannot be driven (a quick look, every km or so).
func _sea_between(from: Array, lon: float, lat: float) -> bool:
	var km := MapData.distance_km(from[0], from[1], lon, lat)
	var steps := clampi(ceili(km / 1.0), 2, 60)
	for s in range(1, steps):
		var t := float(s) / steps
		if not _drivable(lerpf(from[0], lon, t), lerpf(from[1], lat, t)):
			return true
	return false


# How a route fits the wishes: { fit 0 to 1, shares: by biome, rough, wet }.
func _judge(points: Array) -> Dictionary:
	var km := PackedFloat64Array([0.0])
	for n in range(1, points.size()):
		km.append(km[n - 1] + MapData.distance_km(points[n - 1][0], points[n - 1][1], points[n][0], points[n][1]))
	var total := km[km.size() - 1]
	var biome_sum := 0.0
	var shares := {}
	for name in BIOMES:
		shares[name] = 0.0
	var slope_sum := 0.0
	var wet := 0
	var rocky := 0
	var sandy := 0
	var last_height := NAN
	var step_km := total / LOOKS
	var leg := 0
	for look in LOOKS + 1:
		var at := total * look / LOOKS
		while leg < points.size() - 2 and km[leg + 1] < at:
			leg += 1
		var t := clampf((at - km[leg]) / maxf(km[leg + 1] - km[leg], 0.0001), 0.0, 1.0)
		var lon := lerpf(points[leg][0], points[leg + 1][0], t)
		var lat := lerpf(points[leg][1], points[leg + 1][1], t)
		var value := _map.surface_at(lon, lat)
		var surface: String = _map.surface_names[value] if value < _map.surface_names.size() else ""
		if not _by_value[value]["drivable"]:
			wet += 1
		if surface == "rock":
			rocky += 1
		elif surface in ["sand", "dunes"]:
			sandy += 1
		var height := _map.height_at(lon, lat)
		if not is_nan(last_height) and step_km > 0.0:
			slope_sum += _rules.driven_slope_deg(absf(height - last_height) / step_km)
		last_height = height
		_read(lon, lat)
		for name in BIOMES:
			shares[name] += _biome_share(name, surface)
	var looks := float(LOOKS + 1)
	for name in BIOMES:
		shares[name] /= looks
	var roughness := slope_sum / LOOKS + 6.0 * rocky / looks + 3.0 * sandy / looks
	shares["mountains"] = clampf(roughness / 10.0, 0.0, 1.0)
	var fit := 1.0 if biome == "any" else float(shares[biome])
	if rough != "any":
		var aim: float = ROUGH_AIM[rough]
		fit *= clampf(1.0 - absf(roughness - aim) / maxf(aim, 2.0), 0.05, 1.0)
	if water == "dry":
		fit *= 1.0 - minf(float(wet) / looks * 10.0, 0.95)
	return { "fit": fit + _rng.randf() * 0.02, "shares": shares, "roughness": roughness, "wet": float(wet) / looks }


# What covers the ground here, into _cover (zero where the map has no country map).
func _read(lon: float, lat: float) -> void:
	var country := _map.country()
	if country == null:
		_cover.fill(0.0)
	else:
		country.read(lon, lat, _cover)


# How much of a biome one place is, 0 to 1 (mountains are worked out from the whole route).
func _biome_share(name: String, surface: String) -> float:
	var c := _cover
	match name:
		"forest":
			return c[FloraMap.TREE]
		"grass":
			return clampf(c[FloraMap.GRASS] + 0.6 * c[FloraMap.SHRUB], 0.0, 1.0)
		"desert":
			return clampf(c[FloraMap.BARE] + (0.4 if surface in ["sand", "dunes", "rock"] else 0.0) - c[FloraMap.TREE] - c[FloraMap.SNOW], 0.0, 1.0)
		"dunes":
			return 1.0 if surface == "dunes" else 0.35 if surface == "sand" else 0.0
		"snow":
			return clampf(c[FloraMap.SNOW] + (1.0 if surface == "ice" else 0.0), 0.0, 1.0)
		"tundra":
			return clampf(c[FloraMap.MOSS] + 0.3 * c[FloraMap.SNOW], 0.0, 1.0)
		"wet":
			return clampf(c[FloraMap.SWAMP] + (0.7 if surface in ["mud", "water"] else 0.0) + 0.5 * c[FloraMap.CREEK], 0.0, 1.0)
		"farm":
			return clampf(c[FloraMap.CROP] + 0.4 * c[FloraMap.BUILT], 0.0, 1.0)
		"coast":
			return c[FloraMap.COAST]
	return 0.0


# How well the land about a place fits the wished country, for choosing where to lay the routes.
func _biome_at(lon: float, lat: float, around_km: float) -> float:
	if biome == "any" and rough == "any":
		return 1.0
	var sum := 0.0
	var heights := PackedFloat32Array()
	for n in 5:
		var angle := TAU * n / 5.0
		var away := 0.0 if n == 0 else around_km
		var y := lat + sin(angle) * away / Route.KM_PER_DEGREE
		var x := lon + cos(angle) * away / _km_per_lon(y)
		if not _map.contains(x, y):
			continue
		var value := _map.surface_at(x, y)
		var surface: String = _map.surface_names[value] if value < _map.surface_names.size() else ""
		_read(x, y)
		sum += _biome_share(biome, surface) if biome != "any" else 0.5
		heights.append(_map.height_at(x, y))
	if heights.is_empty():
		return 0.0
	var fit := sum / heights.size()
	if biome == "mountains" or rough != "any":
		var spread := 0.0
		for h in heights:
			spread = maxf(spread, absf(h - heights[0]))
		var steep := _rules.driven_slope_deg(spread / maxf(around_km, 1.0)) * 3.0   # a guess of the roughness from the spread of heights
		if biome == "mountains":
			fit = clampf(steep / 10.0, 0.0, 1.0)
		if rough != "any":
			var aim: float = ROUGH_AIM[rough]
			fit *= clampf(1.0 - absf(steep - aim) / maxf(aim, 2.0), 0.1, 1.0)
	return fit


# "Through forest, grassland and scrub. Rough going." (the most first)
func _mostly(judged: Dictionary) -> String:
	var shares: Dictionary = judged["shares"]
	var order: Array = []
	for n in range(1, BIOMES.size()):
		if BIOMES[n] != "mountains" and shares[BIOMES[n]] >= 0.12:
			order.append(n)
	order.sort_custom(func(a: int, b: int) -> bool: return shares[BIOMES[a]] > shares[BIOMES[b]])
	var parts := PackedStringArray()
	for n: int in order.slice(0, 3):
		parts.append(BIOME_NAMES[n].to_lower())
	var r: float = judged["roughness"]
	var going := "Smooth going." if r < 2.5 else "Mixed going." if r < 6.0 else "Rough going." if r < 11.0 else "Extreme going."
	return ("Through %s. " % ", ".join(parts) if not parts.is_empty() else "") + going


static func _whole(number: float) -> String:
	var digits := str(roundi(number))
	for at in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ",")
	return digits
