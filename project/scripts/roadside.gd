class_name Roadside
extends Node2D
## Roadside camps: travelling traders who have pulled up by the road, every few km in any land. A camp is set on both
## sides of the road: a wagon, a stall and people behind it, a bigger wagon in front (drawn over the rig, in shade), so
## you drive down the middle between them. Stop in the camp (N) to trade, and to hear what they've seen on the road
## ahead. A rumour can be made your destination: it shows on the HUD and the map strip, and what they spoke of really
## is there when you arrive: a wreck worth picking over, a stash, raiders camped by the road.
## People: idle traders cycle their painted poses; walkers play full generated walk cycles (painted over a 10-frame walk
## mannequin, so arms swing and feet swap).
## Art: art/world/camp (wagons, stalls, figures), art/world/people (characters).

var main
const HALF := 14.0                 # how far either side of a camp's centre you can trade
const IDLE := ["merchant", "mechanic", "nomad", "trader_stand", "scav_stand", "nomad_stand", "heavy_stand", "pilgrim_stand", "mohawk_stand"]
const WALK_CYCLES := ["wanderer_walk", "mechanic_walk"]   # art/world/people/<name>_0..9 (kept, unused: they don't swap arms)
## the stall pieces' real heights (m), people in them at PERSON_H: a canopy stall, a cook at a pot, a hooded seller at a
## crate, a backpacker with a dog, two kids sitting on rugs, a guard on a barrel
const STALL_H := {"stall_0": 2.4, "stall_1": 1.5, "stall_2": 1.45, "stall_3": 1.55, "stall_4": 0.9, "stall_5": 0.9, "stall_6": 1.5}
const PERSON_H := 1.44                   # people stand as tall as the driver on foot (the sim's P_HH 0.72 x 2)

var told := {}                     # camp index -> true once its rumour was taken
var destination := {}              # {x, kind, label, armed}: where a rumour sent you ({} = nowhere)
var _t := 0.0
var _stock := {}                   # "camp:epoch" -> offers (bought ones marked sold until the restock)
var _frames := {}                  # character -> [Texture2D]
var front: Node2D                  # the near side of the road (main adds it over the rig)

func _ready() -> void:
	front = Node2D.new()
	front.z_as_relative = false
	front.z_index = 43
	front.draw.connect(_draw_front)

## camp k's place: the first about 1.2 km out, then scattered gaps averaging about 2.8 km
## (memoised per world seed: the scans walk k from 0 every frame, and re-summing every gap made them quadratic)
static var _cx_memo: Array = []
static var _cx_seed := -1
static func camp_x(k: int) -> float:
	if _cx_seed != Wrecks.world_seed:
		_cx_seed = Wrecks.world_seed
		_cx_memo = [1100.0 + Wrecks.h1(0.0, 3201) * 400.0]
	while _cx_memo.size() <= k:
		var i: int = _cx_memo.size() - 1
		var u: float = minf(Wrecks.h1(float(i) + 1.0, 3202), 0.97)
		_cx_memo.append(float(_cx_memo[i]) + 1300.0 - log(1.0 - u) * 1500.0)
	return _cx_memo[maxi(k, 0)]

## a camp only pulls up on dry ground: not in a lake, a creek's ford or a tar pit (decided once per camp)
var _ok := {}
func camp_ok(k: int) -> bool:
	if main == null or main.sim == null:
		return false
	if _ok.has(k):
		return _ok[k]
	var cx := camp_x(k)
	var ok := true
	for dx in [-12.0, 0.0, 12.0]:
		if main.sim.water_level(cx + dx) > main.sim.surface_height(cx + dx) - 0.3:
			ok = false
	for dx in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
		if String(main.sim.ground_material(Vector2(cx + dx, main.sim.surface_height(cx + dx) - 0.3))) == "Tar":
			ok = false
	_ok[k] = ok
	return ok

func camp_at(x: float) -> int:
	var k := 0
	while camp_x(k) < x + HALF + 1.0:
		if absf(camp_x(k) - x) < HALF and camp_ok(k):
			return k
		k += 1
	return -1

static func camp_name(k: int) -> String:
	var a := ["Dust", "Rust", "Long", "Low", "Red", "Salt", "Crow", "Lantern", "Thistle", "Iron"]
	var b := ["Wagons", "Camp", "Market", "Stop", "Fire", "Rest", "Fair", "Roost"]
	return "%s %s" % [a[int(Wrecks.h1(float(k), 3203) * a.size()) % a.size()], b[int(Wrecks.h1(float(k), 3204) * b.size()) % b.size()]]

## what this camp sells now: 5-7 parts for its distance, re-rolled with the trading posts' restock
func stock(k: int) -> Array:
	var key := "%d:%d" % [k, int(main.trade.clock / Trade.RESTOCK_S)]
	if not _stock.has(key):
		_stock[key] = main.trade._roll_stock(camp_x(k), 700 + k, 3300 + int(main.trade.clock / Trade.RESTOCK_S), 5 + int(Wrecks.h1(float(k), 3205) * 3.0), 700.0)
	return _stock[key]

## the rumour a camp tells: [kind, x, label, line]
func rumour(k: int) -> Array:
	var cx := camp_x(k)
	var u: float = Wrecks.h1(float(k), 3206)
	var dist: float = 700.0 + Wrecks.h1(float(k), 3207) * 2200.0
	var x: float = cx + dist
	var km: String = "%.1f km" % (dist / 1000.0)
	# a mobile city within reach ahead outranks the rest
	if main.get("city") != null:
		var ck := 0
		while MobileCity.home_x(ck) < cx + 9000.0:
			var c: float = main.city.city_x(ck)
			if c > cx + 300.0 and c < cx + 9000.0 and u < 0.3:
				return ["city", c, main.city.city_name(ck), "\"%s crawled past us going east, maybe %.0f km on. Best market on the road.\"" % [main.city.city_name(ck), (c - cx) / 1000.0]]
			ck += 1
	if u < 0.5:
		return ["wreck", x, "wreckage", "\"There's a fresh wreck off the road about %s east. Nobody's picked it over yet.\"" % km]
	if u < 0.75:
		return ["stash", x, "a stash", "\"A scavenger died out there about %s on. Said he'd buried his haul by the road.\"" % km]
	return ["raiders", x, "raiders", "\"Raiders camped by the road about %s east. They've got loot from the last convoy... if you're brave.\"" % km]

## make camp k's rumour your destination: what it speaks of is put there now (a wreck, a stash, raiders guarding loot)
func head_there(k: int) -> void:
	if told.has(k):
		return   # one rumour per camp: following it again spawned a fresh cache (or band) every click
	var r: Array = rumour(k)
	told[k] = true
	destination = {"x": float(r[1]), "kind": String(r[0]), "label": String(r[2]), "armed": true}
	match String(r[0]):
		"wreck", "stash":
			var w: Dictionary = main.wrecks.make_wreck(float(r[1]), "cache", 6 if r[0] == "stash" else 4)
			w.parts.append({"t": Wrecks.roll_part(float(r[1]) + 3000.0, Wrecks.h1(float(k), 3208)), "stars": 2})
			w["story"] = "rumour"
			main.wrecks.list.append(w)
		"raiders":
			var w2: Dictionary = main.wrecks.make_wreck(float(r[1]) + 6.0, "cache", 8)
			w2["story"] = "rumour"
			main.wrecks.list.append(w2)
	main.hud.toast("Destination set: %s, %.1f km east (the map strip marks it)" % [String(r[2]), (float(r[1]) - main.ref_pos.x) / 1000.0], 6.0)

func _process(dt: float) -> void:
	queue_redraw()
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	_t += dt
	if front != null:
		front.queue_redraw()
	if destination.is_empty() or main == null or main.sim == null:
		return
	var rx: float = float(main.ref_pos.x)
	var d: float = float(destination.x) - rx
	if destination.kind == "raiders" and destination.get("armed", false) and absf(d) < 140.0:
		destination.armed = false
		for i in 4:
			var q: Dictionary = main.combat.spawn_raider(float(destination.x) + (float(i) - 1.5) * 5.0, null, 1.0, main.combat._squad_kind(absf(rx)))
			q["cool"] = 2.0
		main.hud.toast("There they are: the raider camp the traders spoke of. Their loot lies behind them.", 6.0)
	if absf(d) < 22.0:
		main.hud.toast("You've reached %s." % destination.label, 5.0)
		destination = {}

func _chars(id: String) -> Array:
	if not _frames.has(id):
		var l := []
		for i in 24:
			var t := WorldArt.tex("people", "%s_%d" % [id, i])
			if t == null:
				break
			l.append(t)
		_frames[id] = l
	return _frames[id]

func _draw() -> void:
	if main == null or main.camera == null or main.sim == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 20.0
	var k := 0
	while camp_x(k) < cam.x + half:
		var cx := camp_x(k)
		if cx > cam.x - half and camp_ok(k):
			_draw_camp_back(k, cx)
		k += 1

## the far side of the road: a wagon, a stall or two, two standing traders
func _draw_camp_back(k: int, cx: float) -> void:
	var wn: String = "wagon_%d" % (int(Wrecks.h1(float(k), 3210) * 4.0) % 4)
	_piece("camp", wn, cx - 7.0, 3.3, Color(0.86, 0.86, 0.9), Wrecks.h1(float(k), 3211) < 0.5)
	var st: String = "stall_%d" % (int(Wrecks.h1(float(k), 3212) * 7.0) % 7)
	_piece("camp", st, cx + 1.5, STALL_H.get(st, 1.5), Color.WHITE, false)
	var st2: String = "stall_%d" % ((int(Wrecks.h1(float(k), 3212) * 7.0) + 3) % 7)
	_piece("camp", st2, cx + 8.5, STALL_H.get(st2, 1.5), Color.WHITE, true)
	# an idle trader by the stall, shifting through poses
	var who: String = IDLE[int(Wrecks.h1(float(k), 3213) * IDLE.size()) % IDLE.size()]
	var fr: Array = _chars(who)
	if not fr.is_empty():
		var i: int = int(_t / 2.2 + float(k) * 1.7) % fr.size()
		_figure(fr[i], Vector2(cx - 1.8, main.sim.surface_height(cx - 1.8)), PERSON_H, 1.0 if Wrecks.h1(float(k), 3214) < 0.5 else -1.0)
	# a second trader standing further along (people are stationary for now: generated walk cycles don't swap their
	# arms; walking waits for a 3D model-and-paint pipeline)
	var who2: String = IDLE[(int(Wrecks.h1(float(k), 3213) * IDLE.size()) + 1 + int(Wrecks.h1(float(k), 3215) * (IDLE.size() - 1))) % IDLE.size()]
	var fr2: Array = _chars(who2)
	if not fr2.is_empty():
		var j: int = int(_t / 2.7 + float(k) * 0.9) % fr2.size()
		_figure(fr2[j], Vector2(cx + 4.6, main.sim.surface_height(cx + 4.6)), PERSON_H, -1.0 if Wrecks.h1(float(k), 3216) < 0.5 else 1.0)

## the near side, over the rig: a bigger wagon in the shade of the foreground
func _draw_front() -> void:
	if main == null or main.camera == null or main.sim == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 20.0
	var dk: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	var k := 0
	while camp_x(k) < cam.x + half:
		var cx := camp_x(k)
		if cx > cam.x - half and camp_ok(k):
			var wn: String = "wagon_%d" % ((int(Wrecks.h1(float(k), 3210) * 4.0) + 2) % 4)
			var tint := Color(0.55, 0.55, 0.62).lerp(Color(0.2, 0.2, 0.26), dk)
			_piece("camp", wn, cx + 9.0, 4.2, tint, true, front)
		k += 1

func _piece(group: String, n: String, x: float, h: float, tint: Color, flip: bool, ci: CanvasItem = null) -> void:
	var tex := WorldArt.tex(group, n)
	if tex == null:
		return
	if ci == null:
		ci = self
	var g: float = main.sim.surface_height(x)
	var w: float = h * tex.get_width() / tex.get_height()
	if flip:
		ci.draw_set_transform(Vector2(x, g - 0.15), 0.0, Vector2(-1.0, 1.0))
		ci.draw_texture_rect(tex, Rect2(-w * 0.5, 0.0, w, -h), false, tint)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture_rect(tex, Rect2(x - w * 0.5, g - 0.15, w, -h), false, tint)

## a standing figure, feet at `foot`, h metres tall, facing +1 / -1
func _figure(tex: Texture2D, foot: Vector2, h: float, facing: float) -> void:
	var w: float = h * tex.get_width() / tex.get_height()
	draw_set_transform(foot + Vector2(0, -0.1), 0.0, Vector2(facing, 1.0))
	draw_texture_rect(tex, Rect2(-w * 0.5, 0.0, w, -h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func to_save() -> Dictionary:
	return {"told": told.keys(), "destination": destination}

func from_save(d: Dictionary) -> void:
	told.clear()
	for k in d.get("told", []):
		told[int(k)] = true
	destination = d.get("destination", {})
