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
var fuel_owed := 0.0     # litres burned since the rig was last filled up, still to be paid for
var fuel_kind := "petrol"
var litres_burned := 0.0 # all the fuel the rig has burned, and the real km it has driven: its record
var km_driven := 0.0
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
	book.drop = data.get("drop", {})
	book.fuel_kind = data.get("fuel_kind", "petrol")
	book.litres_burned = float(data.get("litres_burned", 0.0))
	book.km_driven = float(data.get("km_driven", 0.0))
	return book


func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({ "format": FORMAT, "money": money, "job": job, "turn": turn, "heard": heard, "delivered": delivered,
			"last": Array(last), "points": _points, "drop": drop,
			"fuel_owed": fuel_owed, "fuel_kind": fuel_kind, "litres_burned": litres_burned, "km_driven": km_driven }, "\t", false, true))
	return true


func has_job() -> bool:
	return not job.is_empty()


## The driver's points with a settlement of a continent.
func points_at(pack: String, settlement: String) -> float:
	return _points.get("%s|%s" % [pack, settlement], 0.0)


## The rig has burned so many litres of a fuel over so many real km: it is owed for until the next fill.
func burn(litres: float, km: float, kind: String) -> void:
	fuel_owed += litres
	fuel_kind = kind
	litres_burned += litres
	km_driven += km


## What the rig burns for each 100 real km, on its record; 0 until it has driven far enough to have one.
func litres_per_100_km(rules: Haulage) -> float:
	return litres_burned / km_driven * 100.0 if km_driven >= float(rules.fuel["record_from_km"]) else 0.0


## Fill the rig up at a settlement: what it has burned since the last fill is paid for. Gives the dollars
## paid (0 if there was too little to bother a pump with), and notes it under what came of the last job.
func fill_up(rules: Haulage, settlement: String) -> int:
	if fuel_owed < float(rules.fuel["least_to_fill"]):
		return 0
	var dollars := roundi(fuel_owed * float(rules.fuel[fuel_kind]["price"]))
	for n in range(last.size() - 1, -1, -1):   # the fill before this one is old news
		if last[n].begins_with("Filled up"):
			last.remove_at(n)
	last.append("Filled up at %s: %d litres of %s, $%d" % [settlement, roundi(fuel_owed), fuel_kind, dollars])
	money -= dollars
	fuel_owed = 0.0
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
