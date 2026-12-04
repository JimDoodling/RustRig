class_name MobileCity
extends Node2D
## Mobile cities: rust-built towns on tracks and giant wheels, 75 m long and some 40 m tall, crawling the wastes from
## about 12 km out (several km apart). Each roams slowly back and forth around its home. Its smoke shows from far off,
## and the map strip marks it. Drive up and park anywhere along its length to trade (N): the biggest shop on the road
## (better, higher-tier parts), the best prices for salvage, repairs and fuel. The first time you reach one, a banner
## gives its name and its story.
## Painted in parts (art/world/city): the hull, track bogies and wheels under it, cranes, smokestacks and a mast on
## top, and drifting smoke.

var main
const LEN := 75.0            # hull length (m)
const GEAR_H := 9.0          # running gear height: the hull rides this far up
const FIRST_X := 12500.0
const NAMES := [
	["THE IRON PILGRIM", "A town that never stops: it has crawled the Ironroad since before the terminus fell silent. Its market takes anything."],
	["HOLLOWMARKET", "Built on the hull of a mining crawler, it trades salvage for water and asks no questions about where you found it."],
	["OLD SMOKESTACK", "Its furnaces have burned for forty years. Smiths up on the high decks rebuild what the road breaks."],
	["SAINT RUST", "Pilgrims, scrappers and runaways ride its decks. It moves to wherever the wrecks are thickest."],
]
var found := {}              # city index -> true once its name has been shown
var friends := {}            # city index -> true once you broke a siege of it (it trades at a discount)
var siege := -1              # the city under attack now (-1: none)
var siege_kills := 0
var siege_need := 1         # raiders of this siege the rig has destroyed
var _near := {}              # city index -> the rig was within reach last check (an approach starts a roll)
var _siege_cool := 0.0       # seconds before another siege can start
var _stock := {}             # "k:epoch" -> offers
var _t := 0.0

## where city k's home is: the first about 12.5 km out, then seven to twelve km apart (seeded)
static var _hx_memo: Array = []
static var _hx_seed := -1
static func home_x(k: int) -> float:
	if _hx_seed != Wrecks.world_seed:
		_hx_seed = Wrecks.world_seed
		_hx_memo = [FIRST_X + Wrecks.h1(0.0, 3101) * 1500.0]
	while _hx_memo.size() <= k:
		var i: int = _hx_memo.size() - 1
		_hx_memo.append(float(_hx_memo[i]) + 7000.0 + Wrecks.h1(float(i) + 1.0, 3102) * 5000.0)
	return _hx_memo[maxi(k, 0)]

## where city k is now: wandering a few hundred metres either side of its home, at a walking pace
func city_x(k: int) -> float:
	var clock: float = float(main.trade.clock) if main != null and main.get("trade") != null else 0.0
	return home_x(k) + sin(clock * 0.0004 + float(k) * 2.1) * 650.0

## the city whose length covers x (and its index), or -1
func city_at(x: float) -> int:
	var k := 0
	while home_x(k) < x + 1500.0:
		if absf(city_x(k) - x) < LEN * 0.5 + 4.0:
			return k
		k += 1
	return -1

func city_name(k: int) -> String:
	return String(NAMES[k % NAMES.size()][0])

## its shop: 9-11 parts from well down the road (higher tiers), re-rolled each restock
func stock(k: int) -> Array:
	var ep: int = int(main.trade.clock / Trade.RESTOCK_S)
	var key := "%d:%d" % [k, ep]
	if not _stock.has(key):
		var x: float = city_x(k)
		var n: int = 9 + int(Wrecks.h1(float(k), 3103) * 3.0)
		var list: Array = main.trade._roll_stock(x, 300 + k, 3104 + ep, n, 6000.0)
		for o in list:
			o["price"] = int(round(float(o.price) * (0.95 if friends.has(k) else 1.15)))
		_stock[key] = list
	return _stock[key]

## services: a full repair of the rig, paid in scrap metal by how much is broken
func repair_cost() -> int:
	var lost := 0.0
	for p in main.parts:
		var d := Parts.def(p.t)
		lost += maxf(0.0, float(d.hp) - float(p.get("hp_left", d.hp)))
	return int(ceil(lost / 40.0))

func repair() -> String:
	var c := repair_cost()
	if c <= 0:
		return "Nothing on the rig needs fixing"
	if int(main.econ.cargo.get(Trade.CURRENCY, 0)) < c and not main.get("dev_free_build"):
		return "Repairs cost %d scrap metal" % c
	if not main.get("dev_free_build"):
		main.econ.cargo[Trade.CURRENCY] = int(main.econ.cargo.get(Trade.CURRENCY, 0)) - c
	for p in main.parts:
		p["hp_left"] = Parts.def(p.t).hp
	main._rebuild()
	return "The city's smiths patch the rig up for %d scrap metal" % c

const FUEL_PRICE := 2        # scrap metal per 5 diesel
func refuel() -> String:
	var have := 0
	for f in main.econ.cargo:
		if Catalog.is_fluid(f):
			have += int(main.econ.cargo[f])
	var room: int = maxi(0, int(main.econ.fluid_cap) - have)
	var want: int = mini(40, room)
	if want <= 0:
		return "No tank room for more diesel"
	var c: int = int(ceil(float(want) / 5.0)) * FUEL_PRICE
	if int(main.econ.cargo.get(Trade.CURRENCY, 0)) < c and not main.get("dev_free_build"):
		return "%d diesel costs %d scrap metal" % [want, c]
	if not main.get("dev_free_build"):
		main.econ.cargo[Trade.CURRENCY] = int(main.econ.cargo.get(Trade.CURRENCY, 0)) - c
	main.econ.cargo["diesel"] = int(main.econ.cargo.get("diesel", 0)) + want
	return "Filled up with %d diesel for %d scrap metal" % [want, c]

func _process(dt: float) -> void:
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	_t += dt
	if main == null or main.sim == null:
		return
	var st: Dictionary = main.sim.vehicle_state()
	if not st.is_empty():
		var k := city_at(float(st.pos.x))
		if k < 0:
			# the banner a little before you reach it
			var j := 0
			while home_x(j) < float(st.pos.x) + 1500.0:
				if absf(city_x(j) - float(st.pos.x)) < 120.0:
					k = j
				j += 1
		_sieges(dt, float(st.pos.x))
		if k >= 0 and not found.has(k):
			found[k] = true
			main.hud.banner = [city_name(k), String(NAMES[k % NAMES.size()][1]), 7.0]
			main.hud.toast("A mobile city: drive alongside and park to trade (N). Its smiths repair and its tanks sell fuel.", 8.0)
	queue_redraw()

## sieges: now and then a raider war band is attacking a city as you come up to it. Break the siege (kill them all) and
## the city pays you in parts and scrap, and trades with you at a friend's prices from then on; drive off and they leave
func _sieges(dt: float, rx: float) -> void:
	_siege_cool = maxf(0.0, _siege_cool - dt)
	var k := 0
	while home_x(k) < rx + 1500.0:
		# close enough that the raiders spawned along the city are in play (raiders past 220 m are culled)
		var near: bool = absf(city_x(k) - rx) < 180.0
		if near and not _near.get(k, false) and siege < 0 and _siege_cool <= 0.0 and not main.testing and randf() < 0.4:
			start_siege(k)
		_near[k] = near
		k += 1
	if siege < 0:
		return
	var left: Array = main.combat.raiders.filter(func(r): return int(r.get("besiege_city", -1)) == siege)
	if left.is_empty():
		var won: bool = absf(city_x(siege) - rx) < 300.0 and siege_kills >= siege_need
		if won:
			friends[siege] = true
			_stock.clear()
			var gift: String = Wrecks.roll_part(city_x(siege) + 8000.0, randf())
			main.econ.stock.append({"t": gift, "stars": 3})
			main.part_found(gift, 3)
			main.econ.cargo[Trade.CURRENCY] = int(main.econ.cargo.get(Trade.CURRENCY, 0)) + 150
			main.hud.banner = ["SIEGE BROKEN", "%s gives you a %s and 150 scrap metal, and trades with you at a friend's prices" % [city_name(siege), Parts.def(gift).name], 7.0]
			if main.get("road_log") != null:
				main.road_log.count("sieges")
		else:
			main.hud.toast("The war band left %s. Nobody broke the siege, so the city owes you nothing." % city_name(siege), 6.0)
		siege = -1
		_siege_cool = 600.0

## a war band attacks city k: 4-7 raiders (more, and tougher, the farther out) along its length
func start_siege(k: int) -> void:
	siege = k
	siege_kills = 0
	var cx: float = city_x(k)
	var n: int = clampi(4 + int(cx / 8000.0), 4, 7)
	siege_need = int(ceil(n / 2.0))   # beat at least half the war band (one kill and a cull isn't a broken siege)
	for i in n:
		var x: float = cx + (float(i) / float(maxi(1, n - 1)) - 0.5) * LEN * 0.9
		var q: Dictionary = main.combat.spawn_raider(x, null, 1.0, main.combat._squad_kind(absf(cx)))
		q["besiege_city"] = k
	main.hud.toast("%s is under attack! Destroy at least %d of the raiders on its decks and the city will reward you." % [city_name(k), siege_need], 7.0)

func _draw() -> void:
	if main == null or main.camera == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + LEN
	var k := 0
	while home_x(k) < cam.x + half + 700.0:
		var cx: float = city_x(k)
		if absf(cx - cam.x) < half + 80.0:
			_draw_city(k, cx)
		k += 1

## a light's colour, lifted against the night's tint (the world's CanvasModulate multiplies everything drawn), so a
## lit window shows at full warmth in the dark
func _lit(c: Color) -> Color:
	var cm: Color = main.canvas_mod.color if main.get("canvas_mod") != null else Color.WHITE
	return Color(c.r / maxf(0.05, cm.r), c.g / maxf(0.05, cm.g), c.b / maxf(0.05, cm.b), c.a)

## where the hull's windows are: opaque spots in its upper two thirds (the shanty decks), picked once from the
## painting, in 0..1 of its width and height (y from the top)
var _windows := []
func _window_points(body: Texture2D) -> Array:
	if not _windows.is_empty():
		return _windows
	var img: Image = body.get_image()
	if img == null:
		return _windows
	if img.is_compressed():
		img.decompress()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	var tries := 0
	while _windows.size() < 70 and tries < 4000:
		tries += 1
		var u: float = rng.randf_range(0.08, 0.92)
		var v: float = rng.randf_range(0.04, 0.66)
		var px := img.get_pixel(int(u * (img.get_width() - 1)), int(v * (img.get_height() - 1)))
		if px.a > 0.95 and px.get_luminance() < 0.5:   # inside the decks, on a darker patch (a window, a doorway)
			_windows.append(Vector2(u, v))
	return _windows

func _tex(n: String) -> Texture2D:
	return WorldArt.tex("city", n)

## the city: running gear on the ground, the hull riding on it, cranes, stacks and a mast on its decks, smoke
func _draw_city(k: int, cx: float) -> void:
	var body := _tex("citybody_0")
	if body == null:
		return
	var bh: float = LEN * body.get_height() / body.get_width()
	var x0: float = cx - LEN * 0.5
	# the ground under it, at its running gear
	var gear_x := [0.1, 0.27, 0.46, 0.64, 0.82, 0.93]
	var gear_n := ["citygear_0", "citygear_1", "citygear_3", "citygear_2", "citygear_0", "citygear_4"]
	var top_g := -1e9
	for gx in gear_x:
		top_g = maxf(top_g, main.sim.surface_height(x0 + LEN * gx))
	var foot: float = top_g + GEAR_H - 0.6
	var bob: float = sin(_t * 0.9 + k) * 0.08
	# running gear: each unit stands on its own ground and reaches up to the hull
	for i in gear_x.size():
		var gt := _tex(gear_n[i])
		if gt == null:
			continue
		var gxm: float = x0 + LEN * gear_x[i]
		var g: float = main.sim.surface_height(gxm)
		var gh: float = foot + bob - g + 1.5
		var gw: float = gh * gt.get_width() / gt.get_height()
		draw_texture_rect(gt, Rect2(gxm - gw * 0.5, g - 0.2, gw, -gh), false)
	# the hull
	var flip: bool = (k % 2) == 1
	if flip:
		draw_set_transform(Vector2(cx, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(body, Rect2(-LEN * 0.5, foot + bob, LEN, -bh), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(body, Rect2(x0, foot + bob, LEN, -bh), false)
	# after dark its windows light up: warm points over the shanty decks (sampled once from the painting), flickering
	var dk: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	if dk > 0.25:
		var la: float = clampf((dk - 0.25) / 0.35, 0.0, 1.0)
		for wp in _window_points(body):
			var ux: float = wp.x if not flip else 1.0 - wp.x
			var q := Vector2(x0 + ux * LEN, foot + bob + (1.0 - wp.y) * bh)
			var fl: float = 0.65 + 0.35 * sin(_t * (0.6 + fmod(wp.x * 97.0, 1.3)) + wp.y * 40.0)
			if fmod(wp.x * 311.0 + wp.y * 17.0, 1.0) < 0.12:
				fl *= 0.3 + 0.7 * float(int(_t * 0.5 + wp.x * 9.0) % 3 != 0)   # a few switch on and off
			draw_circle(q, 0.85, _lit(Color(1.0, 0.72, 0.32, 0.18 * la * fl)))
			draw_circle(q, 0.32, _lit(Color(1.0, 0.86, 0.5, 0.95 * la * fl)))
	# on the decks: [piece, x along the hull, deck height as a share of the hull's height, height in m]
	var deck: float = foot + bob
	var tops := [["citytop_1", 0.14, 0.45, 13.0], ["citytop_2", 0.21, 0.42, 17.0], ["citytop_0", 0.33, 0.62, 16.0],
		["citytop_3", 0.71, 0.55, 15.0], ["citytop_4", 0.8, 0.4, 12.0], ["citytop_5", 0.95, 0.3, 14.0]]
	var stacks := []
	for e in tops:
		var tt := _tex(String(e[0]))
		if tt == null:
			continue
		var fx: float = float(e[1]) if not flip else 1.0 - float(e[1])
		var px: float = x0 + LEN * fx
		var py: float = deck + bh * float(e[2]) - 1.0
		var h: float = float(e[3])
		var w: float = h * tt.get_width() / tt.get_height()
		if String(e[0]) in ["citytop_0", "citytop_3"]:
			# the cranes slew a little on their bases as they work
			var sw: float = sin(_t * 0.25 + px * 0.1) * 0.035
			draw_set_transform(Vector2(px, py), sw, Vector2.ONE)
			draw_texture_rect(tt, Rect2(-w * 0.5, 0.0, w, -h), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(tt, Rect2(px - w * 0.5, py, w, -h), false)
		if String(e[0]) in ["citytop_1", "citytop_2", "citytop_4"]:
			stacks.append(Vector2(px, py + h))
	# smoke from its stacks, drifting up and back
	for s in stacks:
		for j in 9:
			var age: float = fposmod(_t * 0.18 + float(j) / 9.0 + s.x * 0.013, 1.0)
			var p: Vector2 = s + Vector2(-age * 22.0 + sin(age * 6.0 + j) * 2.0, age * 38.0)
			draw_circle(p, 2.2 + age * 9.0, Color(0.2, 0.18, 0.18, 0.55 * (1.0 - age)))

func to_save() -> Dictionary:
	return {"found": found.keys(), "friends": friends.keys()}

func from_save(d: Dictionary) -> void:
	siege = -1   # a siege isn't saved: loading mid-siege mustn't resolve the old one against the new world
	siege_kills = 0
	found.clear()
	for k in d.get("found", []):
		found[int(k)] = true
	friends.clear()
	for k in d.get("friends", []):
		friends[int(k)] = true
