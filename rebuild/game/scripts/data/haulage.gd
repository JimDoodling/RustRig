class_name Haulage
extends RefCounted
## The rules of haulage, as written in data/haulage.json: what there is to carry, which jobs a settlement
## offers a driver it holds in a given standing, what a job pays and what comes of how it was delivered.
## A job is { cargo, count, kg, from, to, km, pay, hours, standard, asked_for, local, pack }: from is the
## settlement whose board it was on ({ name, lon, lat }), to where it is bound ({ name, lon, lat, town, whom }:
## another settlement, or for a local job a place out of town; town is the settlement that comes to know
## the driver by it, whom the receiver in words), km the straight line between them on the real map, hours
## the time of the game's clock it is given, standard how whole the load must arrive (0 to 1).

const PIECE := "freight_"   # a cargo's piece is the part of this name and the cargo's id
const ROUND_TO := 5         # dollars

var pay := {}
var time := {}
var near := {}
var points := {}
var care := {}
var fuel := {}
var costs := {}
var delivery := {}
var standings: Array = []
var cargo: Array = []
var _by_id := {}


static func load_file(path: String) -> Haulage:
	var rules := Haulage.new()
	var data: Variant = JsonFile.read(path)
	if data == null:
		return rules
	rules.pay = data["pay"]
	rules.time = data["time"]
	rules.near = data["near"]
	rules.points = data["points"]
	rules.care = data["care"]
	rules.fuel = data["fuel"]
	rules.costs = data["costs"]
	rules.delivery = data.get("delivery", {})
	rules.standings = data["standing"]
	rules.cargo = data["cargo"]
	for kind: Dictionary in rules.cargo:
		rules._by_id[kind["id"]] = kind
	return rules


## Put every cargo's piece on the parts shelf, so a rig can carry it: the part it looks like, with its own
## name and weight, and none of what that part does for a rig.
func stock(catalog: PartsCatalog) -> void:
	for kind: Dictionary in cargo:
		var piece: Dictionary = kind["piece"]
		catalog.add_like(PIECE + kind["id"], piece["like"], { "name": piece["name"], "mass": piece["mass"], "freight": true, "fitted_only": true,
				"about": "", "carries": "", "spares": 0, "tools": false, "paints": false })


func cargo_of(id: String) -> Dictionary:
	return _by_id.get(id, {})


## The parts a job puts on the rig, one for each piece of its load.
func pieces(job: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for n in int(job["count"]):
		out.append(PIECE + job["cargo"])
	return out


## A job's load in words: "3 drums of diesel".
func words(job: Dictionary) -> String:
	var kind := cargo_of(job["cargo"])
	return kind["one"] if int(job["count"]) == 1 else kind["many"] % int(job["count"])


## Which standing a settlement holds a driver in who has this many points with it: a place in `standings`.
func standing(with_points: float) -> int:
	var out := 0
	for n in standings.size():
		if with_points >= standings[n]["from"]:
			out = n
	return out


## How near (real km) the rig must be to a settlement to read its board, at the scale the map is driven at.
func town_km(game_m_per_real_km: float) -> float:
	return maxf(near["town_least_km"], near["town_game_m"] / maxf(game_m_per_real_km, 1.0))


## And how near to a job's destination to hand the load over.
func deliver_km(game_m_per_real_km: float) -> float:
	return maxf(near["deliver_least_km"], near["deliver_game_m"] / maxf(game_m_per_real_km, 1.0))


## The hours of the game's clock a job of `km` is given, driven at this scale with a day this many minutes long.
func hours_allowed(km: float, game_m_per_real_km: float, day_minutes: float) -> float:
	var seconds: float = km * game_m_per_real_km / time["pace_m_s"] + time["ready_s"]
	return seconds / ((day_minutes if day_minutes > 0.0 else DayClock.DAY_MINUTES) * 60.0) * 24.0


## How whole a cargo must arrive after a job of `km` driven at this scale: a long road asks a little less.
func standard_for(kind: Dictionary, km: float, game_m_per_real_km: float) -> float:
	var asked: float = kind["standard"]
	return maxf(minf(asked, care["standard_least"]), asked - float(care["standard_per_game_km"]) * km * game_m_per_real_km / 1000.0)


## What a load pays before bonuses and losses, in whole dollars.
func base_pay(kind: Dictionary, count: int, km: float) -> int:
	var tonnes: float = kind["piece"]["mass"] * count / 1000.0
	var dollars: float = (pay["call_out"] + km * (pay["per_km"] + pay["per_tonne_km"] * tonnes)) * kind["rate"]
	return roundi(dollars / ROUND_TO) * ROUND_TO


## The jobs a settlement offers. here: the settlement; others: the other settlements a load could go to, the
## nearest first, each with its "km" from here; lands: called with a longitude and a latitude, says whether
## a rig can be driven there (for the places out of town); with_points: the driver's points here; turn: a number that
## changes when the board should (HaulageBook.turn, the day); fewer: jobs held back (a load given up is
## talked of); game_m_per_real_km, day_minutes: the scale the map is driven at and how long a day lasts, which
## set the time a job is given. The same settlement, standing and turn always offer the same board.
func board(here: Dictionary, others: Array, with_points: float, turn: int, pack: String, fewer: int, game_m_per_real_km: float, day_minutes: float, lands: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var level := standing(with_points)
	var rank: Dictionary = standings[level]
	var reach := mini(int(rank["reach"]), others.size())
	var chance := RandomNumberGenerator.new()
	chance.seed = ("%s|%s|%d|%d" % [pack, here["name"], turn, level]).hash()
	var asked := int(rank.get("asked_for", 0))
	var wanted := maxi(1, int(rank["jobs"]) - fewer)
	var taken := {}   # destination and cargo already on the board
	for n in wanted * 6:
		if out.size() >= wanted:
			break
		var for_them := out.size() >= wanted - asked   # the last ones never reach the board: they are kept for a driver who is trusted
		var kind := _pick_cargo(chance, level, for_them)
		var local := reach == 0 or out.size() < int(rank["local"])
		var to := _out_of_town(chance, here, kind, game_m_per_real_km, lands) if local else _in_town(others[chance.randi_range(0, reach - 1)], kind)
		if to.is_empty():
			continue
		var key := "%s|%s" % [to["name"], kind["id"]]
		if taken.has(key) or (taken.has(to["name"]) and n < wanted * 3):
			continue
		taken[key] = true
		taken[to["name"]] = true
		var count := chance.randi_range(int(kind["count"][0]), int(kind["count"][1]))
		var dollars := base_pay(kind, count, to["km"])
		if for_them:
			dollars = roundi(dollars * float(pay["asked_for"]) / ROUND_TO) * ROUND_TO
		out.append({ "cargo": kind["id"], "count": count, "kg": float(kind["piece"]["mass"]) * count, "km": float(to["km"]), "pay": dollars, "asked_for": for_them, "local": local, "pack": pack,
				"hours": hours_allowed(to["km"], game_m_per_real_km, day_minutes), "standard": standard_for(kind, to["km"], game_m_per_real_km),
				"from": { "name": here["name"], "lon": here["lon"], "lat": here["lat"] }, "to": to })
	return out


## The load there is to take back from a place out of town where a local load was handed over (drop:
## HaulageBook.drop) to the town it came from: one job, or none. The same drop always has the same answer.
func backload(drop: Dictionary, game_m_per_real_km: float, day_minutes: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var chance := RandomNumberGenerator.new()
	chance.seed = ("back|%s|%s|%d" % [drop["pack"], drop["name"], int(drop["turn"])]).hash()
	if chance.randf() >= float(near["backload_chance"]):
		return out
	var weights := PackedFloat32Array()
	var sum := 0.0
	for kind: Dictionary in cargo:
		var fits: bool = not kind.has("back_from")   # wool comes from a homestead, not from a drill site
		for place: String in kind.get("back_from", []):
			fits = fits or String(drop["name"]).begins_with(place)
		weights.append(float(kind.get("back", 0)) if fits else 0.0)
		sum += weights[weights.size() - 1]
	var at := chance.randf() * sum
	var kind: Dictionary = cargo[0]
	for n in cargo.size():
		at -= weights[n]
		if at <= 0.0 and weights[n] > 0.0:
			kind = cargo[n]
			break
	var town: Dictionary = drop["town"]
	var km := MapData.distance_km(drop["lon"], drop["lat"], town["lon"], town["lat"])
	var count := chance.randi_range(int(kind["count"][0]), int(kind["count"][1]))
	out.append({ "cargo": kind["id"], "count": count, "kg": float(kind["piece"]["mass"]) * count, "km": km, "asked_for": false, "local": false, "back": true, "pack": drop["pack"],
			"pay": roundi(base_pay(kind, count, km) * float(pay["backload"]) / ROUND_TO) * ROUND_TO,
			"hours": hours_allowed(km, game_m_per_real_km, day_minutes), "standard": standard_for(kind, km, game_m_per_real_km),
			"from": { "name": drop["name"], "lon": drop["lon"], "lat": drop["lat"], "town": town["name"] },
			"to": _in_town({ "name": town["name"], "lon": town["lon"], "lat": town["lat"], "km": km }, kind) })
	return out


## What comes of handing a job's load over: condition 0 to 1 (how whole it arrived), hours_taken by the
## game's clock. Gives { pay, base, on_time, to_standard, points, lines }: lines are the reckoning, a plain
## line each.
func settle(job: Dictionary, condition: float, hours_taken: float) -> Dictionary:
	var kind := cargo_of(job["cargo"])
	var base: float = job["pay"]
	var total := base
	var lines := PackedStringArray(["Carriage  $%d" % roundi(base)])
	var asked: float = job["standard"]
	var to_standard := condition >= asked
	if to_standard:
		if kind["bonus"] > 0.0:
			total += base * float(kind["bonus"])
			lines.append("Arrived whole (%d%%)  +$%d" % [roundi(condition * 100.0), roundi(base * float(kind["bonus"]))])
	else:
		var lost: float = base * (1.0 - condition / asked)
		total -= lost
		lines.append("Damaged (%d%% whole, %d%% asked)  -$%d" % [roundi(condition * 100.0), roundi(asked * 100.0), roundi(lost)])
	var late := hours_taken - float(job["hours"])
	if late <= 0.0:
		total += base * float(pay["on_time"])
		lines.append("On time  +$%d" % roundi(base * float(pay["on_time"])))
	else:
		var lost: float = base * minf(float(pay["late_most"]), float(pay["late_per_hour"]) * late)
		total -= lost
		lines.append("%s late  -$%d" % [hours_words(late), roundi(lost)])
	total = maxf(total, base * float(pay["least"]))
	var good := to_standard and late <= 0.0
	return { "pay": roundi(total), "base": roundi(base), "on_time": late <= 0.0, "to_standard": to_standard, "points": float(points["good"] if good else points["poor"]), "lines": lines }


## Whether the load in hand can be handed over: the rig is at (lon, lat), near enough to where it is bound
## at the scale the map is driven at, and has pulled up (speed in m/s).
func can_hand_over(job: Dictionary, lon: float, lat: float, speed: float, game_m_per_real_km: float) -> bool:
	return absf(speed) <= float(near["stopped_m_s"]) and MapData.distance_km(lon, lat, job["to"]["lon"], job["to"]["lat"]) <= deliver_km(game_m_per_real_km)


## What a drive needs to know to carry a job's load (Driving.begin's freight). places: where the driver
## has put each piece on the rig (Loading.places), if they have.
func freight(job: Dictionary) -> Dictionary:
	var kind := cargo_of(job["cargo"])
	return { "pieces": pieces(job), "takes_g": float(kind["takes_g"]), "loss": float(kind["loss"]), "spill": float(care["spill"]), "condition": float(job.get("condition", 1.0)),
			"places": job.get("places", []) }


## The words about the job in hand for the top of a drive: how whole the load is and how long is left.
func line(job: Dictionary, hours_left: float) -> String:
	return "Load %d%% whole, %s" % [roundi(float(job["condition"]) * 100.0), "due in %s" % hours_words(hours_left) if hours_left >= 0.0 else "%s late" % hours_words(hours_left)]


## A barge's fare over so many real km of water, in whole dollars.
## What it costs, and the hours it takes, to have the rig carried `km` to another place without driving it:
## by road on its own continent, or by sea to another. { dollars, hours }.
func rig_delivery(km: float, by_sea: bool) -> Dictionary:
	var dollars := float(delivery["sea"]) + float(delivery["sea_per_km"]) * km if by_sea else float(delivery["call_out"]) + float(delivery["per_km"]) * km
	var hours := float(delivery["port_hours"]) + km / float(delivery["sea_km_h"]) if by_sea else float(delivery["ready_hours"]) + km / float(delivery["km_h"])
	return { "dollars": roundi(dollars / ROUND_TO) * ROUND_TO, "hours": hours }


func barge_fare(water_km: float) -> int:
	return roundi(float(costs["barge"]) + float(costs["barge_per_km"]) * water_km)


## The fuel a rig is built to carry: { litres: what its tanks hold (0: it has none), cans: jerry cans on it,
## can_litres: what one holds, can_at: where the first is (rig metres) }.
static func tanks_on(rig: RigModel) -> Dictionary:
	var out := { "litres": 0.0, "cans": 0, "can_litres": 20.0, "can_at": Vector2.ZERO }
	for placed in rig.parts:
		var def := rig.catalog.part(placed["part"])
		out["litres"] += float(def.get("fuel_litres", 0.0))
		if def.has("can_litres"):
			if out["cans"] == 0:
				out["can_at"] = placed["at"]
			out["cans"] += 1
			out["can_litres"] = float(def["can_litres"])
	return out


## The same as a book wants it (HaulageBook.fit_tank): { holds, cans, can_litres, has_tank }. A rig with no
## tank is not left standing: it runs from a single small can.
func tank_of(rig: RigModel) -> Dictionary:
	var on := tanks_on(rig)
	return { "holds": on["litres"] if on["litres"] > 0.0 else float(fuel["no_tank_litres"]), "cans": on["cans"], "can_litres": on["can_litres"], "has_tank": on["litres"] > 0.0 }


## Fuel brought out to a rig that has run dry `km` from the nearest town, for a rig that burns per_100
## litres to 100 km (0: no record yet) and holds `holds`: { litres, dollars, hours }.
func fuel_brought_out(km: float, per_100: float, holds: float, kind: String) -> Dictionary:
	var how: Dictionary = fuel["brought_out"]
	if per_100 <= 0.0:
		per_100 = float(fuel["usual_per_100_km"])
	var litres := minf(maxf(float(how["least_litres"]), km * per_100 / 100.0 * float(how["spare"])), holds)
	return { "litres": litres, "dollars": roundi(float(how["call_out"]) + float(how["per_km"]) * km + litres * float(fuel[kind]["price"])),
			"hours": float(how["ready_hours"]) + km / float(how["km_h"]) }


## What the workshop charges for what a rig came in needing (RigHarm.needs): [dollars, the bill in words].
func workshop_bill(needs: Dictionary) -> Array:
	var dollars := 0.0
	var lines := PackedStringArray()
	for item: Array in [["frame", "straightening the frame"], ["engine", "the engine back on its mounts"], ["shafts_in_line", "lining the shafts up"], ["tyre", "tyres"],
			["coilover", "coilovers"], ["shaft", "shafts"], ["rope", "a winch rope"], ["spare", "spares restocked"], ["track", "the track refitted"]]:
		var count := int(needs.get(item[0], 0))
		if count > 0:
			dollars += count * float(costs[item[0]])
			lines.append("%s $%d" % [item[1], roundi(count * float(costs[item[0]]))])
	return [roundi(dollars), ", ".join(lines)]


## A length of the game's time in words: "40 minutes", "5 hours", "2 days".
static func hours_words(hours: float) -> String:
	hours = absf(hours)
	if hours < 1.0:
		return "%d minutes" % maxi(1, roundi(hours * 60.0))
	if hours < 36.0:
		return "1 hour" if roundi(hours) == 1 else "%d hours" % roundi(hours)
	return "%d days" % roundi(hours / 24.0)


# Where a load for another settlement is bound.
func _in_town(town: Dictionary, kind: Dictionary) -> Dictionary:
	return { "name": town["name"], "lon": town["lon"], "lat": town["lat"], "km": town["km"], "town": town["name"], "whom": "%s at %s" % [kind["for"], town["name"]] }


# A place out of town for a local load: a few km of driving off, any way that is land. {} if none was found.
func _out_of_town(chance: RandomNumberGenerator, here: Dictionary, kind: Dictionary, game_m_per_real_km: float, lands: Callable) -> Dictionary:
	for attempt in 8:
		var km: float = chance.randf_range(near["local_game_km"][0], near["local_game_km"][1]) * 1000.0 / maxf(game_m_per_real_km, 1.0)
		var bearing := chance.randf() * TAU
		var place := Route.off_from(here["lon"], here["lat"], km * sin(bearing), km * cos(bearing))
		if lands.call(place[0], place[1]):
			var name := "%s %s km %s of %s" % [kind["out"], "%.1f" % km if km < 9.95 else str(roundi(km)), MapData.compass(here["lon"], here["lat"], place[0], place[1]), here["name"]]
			return { "name": name, "lon": place[0], "lat": place[1], "km": km, "town": here["name"], "whom": name }
	return {}


# A cargo this standing is offered, the commoner ones more often; for a job kept for a trusted driver, the
# better paid ones.
func _pick_cargo(chance: RandomNumberGenerator, level: int, for_them: bool) -> Dictionary:
	var weights := PackedFloat32Array()
	var sum := 0.0
	for kind: Dictionary in cargo:
		var weight := 0.0
		if int(kind["from"]) <= level:
			weight = float(kind["often"]) * (pow(float(kind["rate"]), 3.0) if for_them else 1.0)
		weights.append(weight)
		sum += weight
	var at := chance.randf() * sum
	for n in cargo.size():
		at -= weights[n]
		if at <= 0.0 and weights[n] > 0.0:
			return cargo[n]
	return cargo[0]
