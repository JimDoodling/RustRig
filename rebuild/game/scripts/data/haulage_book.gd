class_name HaulageBook
extends RefCounted
## The driver's haulage book: the money made, how each settlement has come to know them, and the job in
## hand. This is what is saved. The rules it is kept by are Haulage's.

const FORMAT := 1

var money := 0
var job := {}        # the job in hand (Haulage's job, with taken_at and condition); empty: none
var turn := 0        # goes up with every job ended: the boards change
var heard := 0       # loads given up that are still talked of: each keeps a job off every board until a good delivery
var delivered := 0
var last := PackedStringArray()   # what came of the last job, for the map screen: a heading and the reckoning
var drop := {}           # where the last local load was handed over, while there may be a load to take back from it: { name, lon, lat, pack, turn, town: { name, lon, lat } }
var fuel_owed := 0.0     # litres burned and not yet paid for in a book from before rigs had tanks (fit_tank settles it)
var in_tank := -1.0      # litres in the rig's tank; under 0: not known yet (fit_tank fills it the first time)
var tank_holds := 0.0    # litres the tank holds; 0 until a rig has been fitted to the book
var in_cans := 0.0       # litres in the jerry cans on the rig,
var cans := 0            # how many cans there are
var can_litres := 20.0   # and what one holds
var fuel_kind := "petrol"
var litres_burned := 0.0 # all the fuel the rig has burned, and the real km it has driven: its record
var km_driven := 0.0
var metres_driven := 0.0 # metres truly driven in the game, wheels on the ground: what a rig dragged along on the map skipped is not in it
var rig_at := {}         # where the rig truly is: { pack, lon, lat }; empty until it has been driven or delivered anywhere
const MILESTONE_M := 1000.0   # metres truly driven to a milestone
var _points := {}    # "pack|settlement": points with it


static func load_saved(path: String) -> HaulageBook:
	var book := HaulageBook.new()
	if not FileAccess.file_exists(path):
		return book
	var data: Variant = JsonFile.read(path)
	if data == null:
		return book
	if int(data.get("format", 0)) != FORMAT:
		push_error("%s: this build reads haulage book format %d" % [path, FORMAT])
		return book
	book.money = int(data.get("money", 0))
	book.job = data.get("job", {})
	book.turn = int(data.get("turn", 0))
	book.heard = int(data.get("heard", 0))
	book.delivered = int(data.get("delivered", 0))
	book.last = PackedStringArray(data.get("last", []))
	book._points = data.get("points", {})
	book.fuel_owed = float(data.get("fuel_owed", 0.0))
	book.in_tank = float(data.get("in_tank", -1.0))
	book.in_cans = float(data.get("in_cans", 0.0))
	book.drop = data.get("drop", {})
	book.fuel_kind = data.get("fuel_kind", "petrol")
	book.litres_burned = float(data.get("litres_burned", 0.0))
	book.km_driven = float(data.get("km_driven", 0.0))
	book.metres_driven = float(data.get("metres_driven", 0.0))
	var at: Variant = data.get("rig_at")
	if at is Dictionary and at.get("pack") is String and at.get("lon") is float and at.get("lat") is float:
		book.rig_at = at
	return book


func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({ "format": FORMAT, "money": money, "job": job, "turn": turn, "heard": heard, "delivered": delivered,
			"last": Array(last), "points": _points, "drop": drop,
			"fuel_owed": fuel_owed, "in_tank": in_tank, "in_cans": in_cans, "fuel_kind": fuel_kind, "litres_burned": litres_burned, "km_driven": km_driven, "metres_driven": metres_driven, "rig_at": rig_at }, "\t", false, true))
	return true


func has_job() -> bool:
	return not job.is_empty()


## The driver's points with a settlement of a continent.
func points_at(pack: String, settlement: String) -> float:
	return _points.get("%s|%s" % [pack, settlement], 0.0)


## The book is told what the rig holds (Haulage.tank_of), whenever the rig may have changed. The first time,
## the tank and the cans are full; what a book from before tanks still owed for is paid then.
func fit_tank(tank: Dictionary, rules: Haulage) -> void:
	can_litres = tank["can_litres"]
	if in_tank < 0.0:
		in_tank = tank["holds"]
		in_cans = int(tank["cans"]) * can_litres
		if fuel_owed >= float(rules.fuel["least_to_fill"]):
			var dollars := roundi(fuel_owed * float(rules.fuel[fuel_kind]["price"]))
			money -= dollars
			last.append("Paid for the %d litres of %s burned before the rig had a tank: $%d" % [roundi(fuel_owed), fuel_kind, dollars])
		fuel_owed = 0.0
	tank_holds = tank["holds"]
	cans = tank["cans"]
	in_tank = minf(in_tank, tank_holds)
	in_cans = minf(in_cans, cans * can_litres)


## True when the tank is empty: the engine gets nothing.
func dry() -> bool:
	return tank_holds > 0.0 and in_tank <= 0.0


## Litres the tank and the cans would take at a pump.
func room() -> float:
	return maxf(tank_holds - in_tank, 0.0) + maxf(cans * can_litres - in_cans, 0.0)


## How far the fuel in the tank should take the rig, real km: on its record, or as rigs usually burn.
func range_km(rules: Haulage) -> float:
	var per_100 := litres_per_100_km(rules)
	return maxf(in_tank, 0.0) / (per_100 if per_100 > 0.0 else float(rules.fuel["usual_per_100_km"])) * 100.0


## Pour a jerry can into the tank: as much of one as there is and as fits. Gives the litres poured.
func pour_can() -> float:
	var litres := minf(minf(can_litres, in_cans), tank_holds - in_tank)
	if litres <= 0.0:
		return 0.0
	in_cans -= litres
	in_tank += litres
	return litres


## Fuel is brought out to the rig (Haulage.fuel_brought_out), and paid for.
func bring_fuel(brought: Dictionary, from: String) -> void:
	in_tank = minf(in_tank + float(brought["litres"]), tank_holds)
	money -= int(brought["dollars"])
	last.append("Fuel brought out from %s: %d litres, $%d" % [from, roundi(brought["litres"]), int(brought["dollars"])])


## The rig has burned so many litres of a fuel over so many real km (`metres` of them truly driven in the
## game): they are gone from the tank.
func burn(litres: float, km: float, kind: String, metres: float = 0.0) -> void:
	if in_tank >= 0.0:
		in_tank = maxf(in_tank - litres, 0.0)
	fuel_kind = kind
	litres_burned += litres
	km_driven += km
	metres_driven += metres


## What the rig burns for each 100 real km, on its record; 0 until it has driven far enough to have one.
func litres_per_100_km(rules: Haulage) -> float:
	return litres_burned / km_driven * 100.0 if km_driven >= float(rules.fuel["record_from_km"]) else 0.0


## Fill the rig up at a settlement, tank and cans: what goes in is paid for. Gives the dollars paid (0 if
## there was room for less than `least` litres: too little to bother a pump with), and notes it under what
## came of the last job.
func fill_up(rules: Haulage, settlement: String, least: float = -1.0) -> int:
	var litres := room()
	if in_tank < 0.0 or litres < (least if least >= 0.0 else float(rules.fuel["least_to_fill"])):
		return 0
	var dollars := roundi(litres * float(rules.fuel[fuel_kind]["price"]))
	for n in range(last.size() - 1, -1, -1):   # the fill before this one is old news
		if last[n].begins_with("Filled up"):
			last.remove_at(n)
	last.append("Filled up at %s: %d litres of %s, $%d" % [settlement, roundi(litres), fuel_kind, dollars])
	money -= dollars
	in_tank = tank_holds
	in_cans = cans * can_litres
	return dollars


## Pay something out of the book (a barge's fare, the workshop's bill).
func pay_out(dollars: int) -> void:
	money -= dollars


## Take a job off a board. now: the clock's elapsed hours.
func take(offered: Dictionary, now: float) -> void:
	job = offered.duplicate(true)
	job["taken_at"] = now
	job["condition"] = 1.0
	drop = {}
	last = PackedStringArray()


## The hours of the game's clock left to deliver the job in hand; under 0 it is late.
func hours_left(now: float) -> float:
	return float(job["taken_at"]) + float(job["hours"]) - now


## Hand the load over at its destination. Gives Haulage.settle's reckoning, with "standing" added when the
## destination now holds the driver in a new one (its name).
func deliver(rules: Haulage, now: float) -> Dictionary:
	var done := rules.settle(job, job["condition"], now - float(job["taken_at"]))
	money += int(done["pay"])
	var town: String = job["to"]["town"]
	var was := rules.standing(points_at(job["pack"], town))
	_mark_both(rules, done["points"])
	var now_is := rules.standing(points_at(job["pack"], town))
	if now_is != was:
		done["standing"] = rules.standings[now_is]["name"]
		done["town"] = town
	if done["points"] > 0.0:
		heard = maxi(0, heard - 1)
	delivered += 1
	last = PackedStringArray(["%s delivered to %s: $%d" % [rules.words(job), job["to"]["name"], int(done["pay"])]])
	last.append_array(done["lines"])
	if done.has("standing"):
		last.append("%s now knows you as: %s" % [town, done["standing"]])
	drop = {}
	if job["local"]:   # out of town there may be a load to take back
		drop = { "name": job["to"]["name"], "lon": job["to"]["lon"], "lat": job["to"]["lat"], "pack": job["pack"], "turn": turn, "town": job["from"].duplicate() }
	job = {}
	turn += 1
	return done


## Leave the load behind. Nothing is paid, both ends think the less of the driver, and word of it gets
## about: every board is a job shorter until a good delivery.
func give_up(rules: Haulage) -> void:
	_mark_both(rules, rules.points["given_up"])
	heard += 1
	last = PackedStringArray(["%s for %s given up. Nothing paid, and word of it gets about." % [rules.words(job), job["to"]["name"]]])
	job = {}
	turn += 1


# The settlement that sent the load and the one it was for both think the more or the less of the driver.
func _mark_both(rules: Haulage, by: float) -> void:
	var sent_by: String = job["from"].get("town", job["from"]["name"])   # a load brought back from out of town is the town's own
	_mark(rules, sent_by, by)
	if job["to"]["town"] != sent_by:
		_mark(rules, job["to"]["town"], by)


func _mark(rules: Haulage, settlement: String, by: float) -> void:
	var key := "%s|%s" % [job["pack"], settlement]
	_points[key] = maxf(float(rules.points["least"]), float(_points.get(key, 0.0)) + by)


## How many whole 1000 m stretches have truly been driven: the marks counted towards achievements.
func milestones() -> int:
	return floori(metres_driven / MILESTONE_M)
