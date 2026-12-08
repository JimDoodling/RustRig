extends SceneTree
## Test: digging on foot. The dig grid on made ground (sand, red dirt over rock, rock): breaking, lifting,
## heaps, pits whose banks crumble, shafts with their timber and ladders, a person climbing out, and the hands.
## godot --headless --path rebuild/game -s tests/dig_check.gd      (exit code 0 = all passed)

const TICK := 1.0 / 120.0
const C := Diggings.CELL

var _failed := 0
var _soils: SoilTable


## Flat ground a little off the grid's lines: sand, then a metre of red dirt over rock, then rock.
class Made extends GroundSource:
	const TOP := 10.07
	var lift := 0.0   # the whole ground stands this much higher (as after a retune)
	const DIRT := 40.0
	const ROCK := 80.0
	var sand := 0
	var dirt := 0
	var rock := 0

	func height(_x: float) -> float:
		return TOP + lift

	func place_of(x: float) -> Dictionary:
		return { "track": "made", "x": x }

	func x_of(place: Dictionary) -> float:
		return float(place["x"]) if place.get("track", "") == "made" else NAN

	func stack(x: float, _top: float) -> Array:
		if x < DIRT:
			return [[sand, 0.0]]
		if x < ROCK:
			return [[dirt, 1.0], [rock, 0.0]]
		return [[rock, 0.0]]


func _init() -> void:
	_soils = SoilTable.load_file("res://data/soils.json")
	_the_grid()
	_heaps()
	_pits()
	_shafts_and_tunnels()
	_the_hands()
	_nothing_falls_through_earth()
	_kept_by_place()
	print("dig_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


# A person can jump about in diggings, and earth can come down on them: they never end up sinking through
# the earth (Jim, 2026-12-08: "dug in the ground and fell through the world").
func _nothing_falls_through_earth() -> void:
	var front := _front()
	var top := floori(Made.TOP / C)
	# a shaft, and beside it a tunnel under a roof two cells thick
	_dig_out(front.diggings, Vector2i(300, top - 10), Vector2i(304, top))
	_dig_out(front.diggings, Vector2i(305, top - 4), Vector2i(308, top - 2))
	var person := Walker.new()
	person.stand_at(front, Diggings.middle(304))
	# in the air in the shaft, the roof's edge between the knees and the chest, going at it
	person.y = (top - 1) * C - 0.35
	person.on_floor = false
	person.speed = 1.5
	for tick in 30:
		person.step(front, TICK, 1.0, false, false)
	_check(person.x <= Diggings.middle(304) + 0.001, "a person in the air is stopped by a ledge thinner than they are tall (at %.2f, the ledge from %.2f)" % [person.x, 305 * C])
	# feet that are in the earth all the same, falling
	person.x = 70.0
	person.y = Made.TOP - 3.0
	person.on_floor = false
	person.rise = -4.0
	for tick in 240:
		person.step(front, TICK, 0.0, false, false)
	_check(person.on_floor and is_equal_approx(person.y, front.top(70.0)), "feet that are inside the earth are stood on top of it: they do not sink through it (%.2f, the top is %.2f)" % [person.y, front.top(70.0)])
	# and buried deeper than they are tall while standing
	person.y = Made.TOP - 2.5
	person.on_floor = true
	person.step(front, TICK, 0.0, false, false)
	_check(person.on_floor and is_equal_approx(person.y, front.top(70.0)), "nor are they left standing buried over the head")


func _kept_by_place() -> void:
	var path := "user://dig_check_diggings.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var top := floori(Made.TOP / C)
	var made := _made()
	var front := FrontGround.new(RigSim.new(), made, _soils)
	_dig_out(front.diggings, Vector2i(450, top - 6), Vector2i(454, top - 1))
	_dig_out(front.diggings, Vector2i(900, top - 3), Vector2i(903, top - 1))
	front.diggings.put(Vector2i(452, top - 6), made.rock)
	var kept := DigSites.load_saved(path)
	kept.sites.append({ "place": { "lon": 133.0, "lat": -23.0 }, "cells": [[0, -1, Diggings.OPEN]] })
	kept.lay_on(made, front)
	kept.take_from(made, front)
	_check(kept.sites.size() == 3 and kept.save(), "diggings are kept as sites: two holes 90 m apart are two, and one elsewhere on the map stays as it was")
	_check(kept.on_map().size() == 1, "(only the one on the map is marked on the map)")
	# the next drive: the same ground, standing 0.9 m higher than it did
	var later := _made()
	later.lift = 0.9
	var again := FrontGround.new(RigSim.new(), later, _soils)
	var read := DigSites.load_saved(path)
	read.lay_on(later, again)
	var up := floori((Made.TOP + 0.9) / C - 0.5) - floori(Made.TOP / C - 0.5)
	_check(again.diggings.kind(Vector2i(452, top - 5 + up)) == Diggings.OPEN and again.diggings.kind(Vector2i(452, top - 6 + up)) == Diggings.LOOSE
			and again.diggings.kind(Vector2i(901, top - 3 + up)) == Diggings.OPEN and again.diggings.kind(Vector2i(901, top - 4 + up)) == Diggings.GROUND,
			"read back, they lie where they were, moved up with ground that now stands higher")
	_check(not again.diggings.restless() and again.shoring.ladders(445, 460).size() == 2, "at rest, with their ladders")
	read.take_from(later, again)
	_check(read.sites.size() == 3, "and saving again does not double them")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _made() -> Made:
	var made := Made.new()
	made.sand = _soils.index_of("dry_sand")
	made.dirt = _soils.index_of("red_dirt")
	made.rock = _soils.index_of("rock")
	return made


func _front() -> FrontGround:
	var made := Made.new()
	made.sand = _soils.index_of("dry_sand")
	made.dirt = _soils.index_of("red_dirt")
	made.rock = _soils.index_of("rock")
	return FrontGround.new(RigSim.new(), made, _soils)


func _still(diggings: Diggings) -> void:
	for k in 4000:
		if diggings.settle() == 0 and not diggings.restless():
			return
	_check(false, "the diggings come to rest")


func _count(diggings: Diggings, kind: int) -> int:
	var n := 0
	for row: Array in diggings.to_rows():
		if int(row[2]) & Diggings.KIND == kind:
			n += 1
	return n


# Dig a box of cells out and carry the dirt away.
func _dig_out(diggings: Diggings, first: Vector2i, last: Vector2i) -> void:
	for row in range(last.y, first.y - 1, -1):
		for column in range(first.x, last.x + 1):
			var cell := Vector2i(column, row)
			if diggings.dig(cell):
				diggings.take(cell)
			elif diggings.kept(cell) == Diggings.LOOSE:
				diggings.take(cell)
		_still(diggings)
		for column in range(first.x, last.x + 1):   # what crumbled in is carried away too
			for up in range(row, last.y + 1):
				diggings.take(Vector2i(column, up))
	_still(diggings)


func _the_grid() -> void:
	var front := _front()
	var diggings := front.diggings
	var top := floori(Made.TOP / C)   # the row the surface lies in; its middle is above the surface
	var sand: int = _soils.index_of("dry_sand")
	_check(diggings.kind(Vector2i(50, top)) == Diggings.AIR and diggings.kind(Vector2i(50, top - 1)) == Diggings.GROUND, "left alone, the grid is air above the ground and earth below")
	_check(diggings.soil(Vector2i(250, top - 2)) == _soils.index_of("red_dirt") and diggings.soil(Vector2i(250, top - 8)) == _soils.index_of("rock"),
			"the earth is the soils the drive is on: red dirt over rock here")
	var cell := Vector2i(50, top - 1)
	_check(diggings.dig(cell) and diggings.kind(cell) == Diggings.LOOSE and diggings.soil(cell) == sand, "a cell of ground is broken loose where it lies, and is still that soil")
	_check(not diggings.dig(cell), "loose dirt cannot be broken again")
	_check(front.solid(Diggings.middle(50), Diggings.middle(top - 1)) and is_equal_approx(front.top(Diggings.middle(50)), top * C), "loose dirt can be stood on")
	_check(diggings.take(cell) == sand and diggings.kind(cell) == Diggings.OPEN and not front.solid(Diggings.middle(50), Diggings.middle(top - 1)), "lifted out, it leaves a hole")
	_check(is_equal_approx(front.top(Diggings.middle(50)), (top - 1) * C), "whose floor is one cell down")
	_check(diggings.put(Vector2i(60, top + 12), sand), "dirt can be put in the air")
	_still(diggings)
	_check(diggings.kind(Vector2i(60, top)) == Diggings.LOOSE and diggings.kind(Vector2i(60, top + 12)) == Diggings.AIR, "and falls to the ground")
	_check(not diggings.put(Vector2i(60, top - 3), sand), "but not in the earth")
	var kept := diggings.to_rows()
	var other := _front()
	var again := other.diggings
	again.add_rows(kept, Vector2i(5, 0))
	_check(again.kind(cell + Vector2i(5, 0)) == Diggings.OPEN and again.kind(Vector2i(65, top)) == Diggings.LOOSE, "diggings can be kept and laid down again somewhere else")


func _heaps() -> void:
	var slopes := {}
	for id: String in ["dry_sand", "rock"]:
		var front := _front()
		var diggings := front.diggings
		var top := floori(Made.TOP / C)
		var soil: int = _soils.index_of(id)
		for k in 120:
			diggings.put(Vector2i(500, top + 30), soil)
			_still(diggings)
		var high := 0
		while diggings.kind(Vector2i(500, top + high)) == Diggings.LOOSE:
			high += 1
		var left := 500
		while diggings.kind(Vector2i(left - 1, top)) == Diggings.LOOSE:
			left -= 1
		var right := 500
		while diggings.kind(Vector2i(right + 1, top)) == Diggings.LOOSE:
			right += 1
		slopes[id] = 2.0 * high / (right - left + 1)
		_check(_count(diggings, Diggings.LOOSE) == 120, "120 cells of %s tipped in one place are all still there" % _soils.names[soil])
		var lies := tan(deg_to_rad(_soils.value(soil, "loose_repose_deg")))
		_check(absf(slopes[id] - lies) < 0.2 and absi(500 - left - (right - 500)) <= 2,
				"and lie in an even heap at their own angle (%.0f deg, the soil's is %.0f)" % [rad_to_deg(atan(slopes[id])), rad_to_deg(atan(lies))])
	_check(slopes["rock"] > slopes["dry_sand"], "broken rock heaps steeper than sand")


func _pits() -> void:
	var top := floori(Made.TOP / C)
	var wide := {}
	for at: Array in [["sand", 100], ["red dirt", 250], ["rock", 450]]:
		var front := _front()
		var diggings := front.diggings
		var first: int = at[1]
		_dig_out(diggings, Vector2i(first, top - 5), Vector2i(first + 15, top - 1))   # 3.2 m wide, 1 m deep
		var left := first
		while diggings.kind(Vector2i(left - 1, top - 1)) != Diggings.GROUND:
			left -= 1
		var right := first + 15
		while diggings.kind(Vector2i(right + 1, top - 1)) != Diggings.GROUND:
			right += 1
		wide[at[0]] = right - left + 1
		_check(diggings.kind(Vector2i(first + 8, top - 6)) == Diggings.GROUND, "(the pit in %s is a metre deep)" % at[0])
	_check(wide["rock"] == 16, "a pit dug in rock stands as it was cut")
	_check(wide["red dirt"] > 16 and wide["red dirt"] <= 20, "in red dirt the lip crumbles a little (%.1f m wide at the top, cut 3.2)" % (wide["red dirt"] * C))
	_check(wide["sand"] >= 24, "in sand the banks run in until they lie at the sand's angle (%.1f m wide at the top)" % (wide["sand"] * C))


func _shafts_and_tunnels() -> void:
	var front := _front()
	var diggings := front.diggings
	var shoring := front.shoring
	var top := floori(Made.TOP / C)
	# a shaft in sand, 1 m wide and 3 m deep
	_dig_out(diggings, Vector2i(100, top - 15), Vector2i(104, top - 1))
	_check(diggings.kind(Vector2i(99, top - 1)) == Diggings.GROUND and diggings.kind(Vector2i(105, top - 1)) == Diggings.GROUND and _count(diggings, Diggings.LOOSE) == 0,
			"a shaft a metre wide stands even in sand: it is timbered")
	var timber := shoring.timber(95, 110)
	_check(timber["frames"].size() == 3 and timber["boards"].size() == 30, "with a frame every metre and boards down both walls (%d frames, %d boards)" % [timber["frames"].size(), timber["boards"].size()])
	var ladders := shoring.ladders(95, 110)
	_check(ladders.size() == 2 and ladders[0] == [100, top - 15, top - 1 + Shoring.STANDS_OVER, -1] and ladders[1] == [104, top - 15, top - 1 + Shoring.STANDS_OVER, 1],
			"and a ladder on each wall, from its floor to a little past the top")

	# out of the shaft by ladder
	var person := Walker.new()
	person.stand_at(front, Diggings.middle(102))
	_check(is_equal_approx(person.y, (top - 15) * C), "a person stood in the shaft is on its floor, 3 m down")
	person.step(front, TICK, 0.0, false, true)
	for k in 240:
		person.step(front, TICK, 0.0, false, false)
	_check(person.on_floor and is_equal_approx(person.y, (top - 15) * C), "jumping does not get them out")
	for k in 120:
		person.step(front, TICK, -1.0, false, false)
	var seconds := 0.0
	while seconds < 30.0 and person.y < Made.TOP + 0.03:
		person.step(front, TICK, 0.0, false, false, 1.0)
		seconds += TICK
	_check(person.climbing and absf(seconds - 3.0 / Walker.CLIMB) < 0.5, "W takes them up the ladder at a rung a second (%.1f s for 3 m)" % seconds)
	for k in 5:
		person.step(front, TICK, 0.0, false, false)
	_check(person.climbing and absf(person.y - Made.TOP) < 0.06, "they hold on where they stop")
	for k in 120:
		person.step(front, TICK, -1.0, false, false)
	_check(person.on_floor and not person.climbing and person.x < 100 * C and is_equal_approx(person.y, Made.TOP), "and step off at the top onto the ground")
	while person.x < 100 * C - 0.3:
		person.step(front, TICK, 1.0, false, false)
	for k in 60:
		person.step(front, TICK, 0.0, false, false)
	_check(person.on_floor and person.x < 100 * C and person.x > 100 * C - 0.25, "(they stand at the edge of the shaft)")
	for k in 240:
		person.step(front, TICK, 0.0, false, false, -1.0)
	_check(person.climbing and person.y < Made.TOP - 0.5, "from the edge, S takes them back down it")
	for k in 1200:
		person.step(front, TICK, 0.0, false, false, -1.0)
	_check(person.on_floor and is_equal_approx(person.y, (top - 15) * C), "to the floor")

	# a tunnel off the foot of a shaft, in red dirt and on into rock
	_dig_out(diggings, Vector2i(390, top - 20), Vector2i(394, top - 1))
	_dig_out(diggings, Vector2i(395, top - 20), Vector2i(420, top - 11))
	_check(diggings.kind(Vector2i(410, top - 10)) == Diggings.GROUND and diggings.kind(Vector2i(410, top - 11)) == Diggings.OPEN, "a tunnel's roof holds")
	_check(shoring.timber(395, 420)["boards"].is_empty(), "in rock a tunnel needs no timber")
	_dig_out(diggings, Vector2i(250, top - 4), Vector2i(254, top - 1))
	_dig_out(diggings, Vector2i(250, top - 13), Vector2i(254, top - 5))
	_dig_out(diggings, Vector2i(255, top - 4 - 9), Vector2i(290, top - 5))
	timber = shoring.timber(255, 290)
	_check(diggings.kind(Vector2i(270, top - 4)) == Diggings.GROUND and _count(diggings, Diggings.LOOSE) == 0, "under red dirt the roof holds too")
	_check(timber["props"].size() == 5 and timber["props"][0] == [256, top - 13, top - 5], "with boards overhead and a prop every 1.6 m (%d props)" % timber["props"].size())
	person.stand_at(front, Diggings.middle(252))
	for k in 1200:
		person.step(front, TICK, 1.0, false, false)
	_check(person.x > 289 * C and is_equal_approx(person.y, (top - 13) * C), "a person can walk the length of a tunnel 1.8 m high")


func _the_hands() -> void:
	var front := _front()
	var diggings := front.diggings
	var hands := Digger.new(diggings, _soils)
	var top := floori(Made.TOP / C)
	var x := Diggings.middle(100)
	var target := Vector2i(104, top - 1)   # the ground 0.8 m ahead of the feet
	var px := Diggings.middle(target.x)
	var py := Diggings.middle(target.y)
	var seconds := 0.0
	while seconds < 5.0 and diggings.kind(target) == Diggings.GROUND:
		hands.step(x, Made.TOP, px, py, true, false, TICK)
		seconds += TICK
	_check(hands.has_face and absf(seconds - _soils.value(_soils.index_of("dry_sand"), "dig_s")) < 0.02 and diggings.kind(target) == Diggings.LOOSE,
			"pointing at the sand ahead and digging breaks a cell loose in %.2f s" % seconds)
	hands.step(x, Made.TOP, px, py, false, true, TICK)
	_check(hands.load == _soils.index_of("dry_sand") and diggings.kind(target) == Diggings.OPEN, "the shovel lifts it")
	hands.step(x, Made.TOP, x - 2.5, Made.TOP + 0.5, false, true, TICK)
	_check(hands.load >= 0 and hands.thrown.is_empty(), "and holds it while it is held out")
	hands.step(x, Made.TOP, x - 2.5, Made.TOP + 0.5, false, false, TICK)
	_check(hands.load < 0 and hands.thrown.size() == 1, "let go, it is thrown where the player points")
	for k in 120:
		hands.step(x, Made.TOP, x - 2.5, Made.TOP + 0.5, false, false, TICK)
		diggings.settle()
	var landed := Diggings.cell_at(x - 2.5, Made.TOP + 0.5)
	_check(hands.thrown.is_empty() and diggings.kind(Vector2i(landed.x, top)) == Diggings.LOOSE and _count(diggings, Diggings.LOOSE) == 1, "and lands there, 2.5 m off")
	for k in 600:
		hands.step(x, Made.TOP, x + 6.0, Made.TOP - 0.1, true, false, TICK)
	_check(not hands.has_face and _count(diggings, Diggings.OPEN) == 1, "ground out of arm's reach cannot be dug")
	for k in 600:
		hands.step(x, Made.TOP, x, Made.TOP - 3.0, true, false, TICK)
	_check(diggings.kind(Vector2i(100, top - 1)) == Diggings.LOOSE and diggings.kind(Vector2i(100, top - 2)) == Diggings.GROUND, "nor ground behind other ground: only the face that can be seen")
	# rock takes the pick, and longer
	x = Diggings.middle(450)
	seconds = 0.0
	target = Vector2i(453, top - 1)
	while seconds < 10.0 and diggings.kind(target) == Diggings.GROUND:
		hands.step(x, Made.TOP, Diggings.middle(target.x), Diggings.middle(target.y), true, false, TICK)
		seconds += TICK
		if seconds < 1.0 and not hands.with_pick:
			break
	_check(hands.with_pick and absf(seconds - _soils.value(_soils.index_of("rock"), "dig_s")) < 0.02, "rock is broken with the pick, and takes %.1f s a cell" % seconds)


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
