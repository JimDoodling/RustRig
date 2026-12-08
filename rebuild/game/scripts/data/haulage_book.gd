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
	return book


func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	file.store_string(JSON.stringify({ "format": FORMAT, "money": money, "job": job, "turn": turn, "heard": heard, "delivered": delivered,
			"last": Array(last), "points": _points }, "\t", false, true))
	return true


func has_job() -> bool:
	return not job.is_empty()


## The driver's points with a settlement of a continent.
func points_at(pack: String, settlement: String) -> float:
	return _points.get("%s|%s" % [pack, settlement], 0.0)


## Take a job off a board. now: the clock's elapsed hours.
func take(offered: Dictionary, now: float) -> void:
	job = offered.duplicate(true)
	job["taken_at"] = now
	job["condition"] = 1.0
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
	_mark(rules, job["from"]["name"], by)
	if job["to"]["town"] != job["from"]["name"]:
		_mark(rules, job["to"]["town"], by)


func _mark(rules: Haulage, settlement: String, by: float) -> void:
	var key := "%s|%s" % [job["pack"], settlement]
	_points[key] = maxf(float(rules.points["least"]), float(_points.get(key, 0.0)) + by)
