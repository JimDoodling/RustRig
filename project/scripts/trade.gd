class_name Trade
extends Node2D
## Trade: trading posts the seed scatters along the world (random gaps of a few km, never a fixed spacing) and
## travelling trader caravans met at random on the road (combat's "trader" encounter). Park next to one (slow, within
## TRADE_R) and press N: the trade panel sells a few random parts available at this distance (the loot weighting),
## priced in scrap metal by tier and size, and buys your salvaged parts back. A post restocks every RESTOCK_S; a
## caravan's stock is its own and leaves with it. What you bought is saved, so a post doesn't restock early.
## Drawn in world metres from the painted trade kit (art/world/trade, art/world/caravan).

const TRADE_R := 11.0
const RESTOCK_S := 600.0
const CURRENCY := "scrap_metal"
const CARAVANS := ["box_truck", "wagon", "tanker", "flatbed", "bus_market", "pickup", "workshop_van"]

var main
## each caravan painting's wheel arches, measured from its picture (art/world/caravan): [centre across the picture
## 0..1 from its left edge, arch width as a share of the picture's width, arch top as a share of its height]. The
## wagon has its wheel painted on, so none are drawn
const ARCHES := {"box_truck": [[0.214, 0.161, 0.174], [0.848, 0.151, 0.174]], "tanker": [[0.285, 0.149, 0.246], [0.875, 0.165, 0.246]],
	"flatbed": [[0.169, 0.129, 0.237], [0.877, 0.123, 0.237]], "bus_market": [[0.292, 0.118, 0.168], [0.847, 0.115, 0.173]],
	"pickup": [[0.242, 0.19, 0.209], [0.845, 0.178, 0.226]], "workshop_van": [[0.215, 0.176, 0.213], [0.833, 0.173, 0.213]],
	"escort": [[0.215, 0.158, 0.207], [0.847, 0.155, 0.207]]}
var caravans: Array = []      # {x, look, stock: [{t, price}], id}
var bought := {}              # "post:k:epoch" -> [offer indices bought]
var bounty := {}              # the bounty you took: {kind, need, base, scrap, part, text}; {} when none

## bounties: every trader has one on offer (its own, by where it stands); take it, do it, claim at any trader
const BOUNTIES := [
	# road-log counter, text, need [min, max], scrap per unit, from (m)
	["raiders", "Destroy %d raider buggies", [3, 8], 14, 0.0],
	["beasts", "Hunt down %d dangerous beasts", [3, 7], 10, 0.0],
	["outposts", "Raze %d raider outpost", [1, 1], 120, 0.0],
	["warlords", "Bring down %d raider warlord", [1, 1], 300, 2500.0],
]
func bounty_offer(tr: Dictionary) -> Dictionary:
	var x: float = float(tr.get("x", 0.0))
	var key: int = int(tr.get("k", int(x / 50.0))) * 13 + _epoch()
	var pool := BOUNTIES.filter(func(b): return absf(x) >= float(b[4]))
	var b: Array = pool[int(Wrecks.h1(key, 1490) * pool.size()) % pool.size()]
	var need: int = int(b[2][0]) + int(Wrecks.h1(key, 1491) * (int(b[2][1]) - int(b[2][0]) + 1))
	# the reward part: something that does a job (re-roll past plain blocks and plates)
	var part: String = Wrecks.roll_part(x + 2000.0, Wrecks.h1(key, 1492))
	for i in 8:
		if Parts.def(part).get("role", "") != "struct":
			break
		part = Wrecks.roll_part(x + 2000.0, Wrecks.h1(key + i + 1, 1493))
	return {"kind": b[0], "need": need, "text": String(b[1]) % need, "scrap": int(b[3]) * need + int(absf(x) / 200.0), "part": part}

func bounty_progress() -> int:
	if bounty.is_empty():
		return 0
	return int(main.road_log.counts.get(bounty.kind, 0)) - int(bounty.base)

func take_bounty(tr: Dictionary) -> void:
	var b := bounty_offer(tr)
	b["base"] = int(main.road_log.counts.get(b.kind, 0))
	bounty = b
	main.hud.toast("Bounty taken: %s. Claim it at any trader." % b.text, 6.0)

func claim_bounty() -> bool:
	if bounty.is_empty() or bounty_progress() < int(bounty.need):
		return false
	main.econ.cargo[CURRENCY] = int(main.econ.cargo.get(CURRENCY, 0)) + int(bounty.scrap)
	main.econ.stock.append({"t": bounty.part, "stars": 2})
	main.part_found(bounty.part, 2)
	main.hud.toast("Bounty paid: +%d scrap metal and a %s" % [int(bounty.scrap), Parts.def(bounty.part).name], 6.0)
	bounty = {}
	return true
var clock := 0.0              # game seconds, for restocks (saved)
var _px: Array = []           # trading post k's x
var _cid := 0

# ---------------- where ----------------
func post_x(k: int) -> float:
	while _px.size() <= k:
		var i := _px.size()
		var u: float = minf(Wrecks.h1(i, 1401), 0.97)
		var px: float = (650.0 + Wrecks.h1(0, 1400) * 500.0) if i == 0 else float(_px[i - 1]) + 1300.0 - log(1.0 - u) * 1800.0
		# traders keep clear of raider camps: step past any outpost within 300 m
		if main != null and main.get("combat") != null:
			for tries in 8:
				var clash := false
				var j := 0
				while main.combat.outpost_x(j) < px + 300.0:
					if absf(main.combat.outpost_x(j) - px) < 300.0:
						clash = true
					j += 1
				for si in Story.SITES.size():   # and of the story landmarks
					if absf(Story.site_x(si) - px) < 80.0:
						clash = true
				if not clash:
					break
				px += 350.0
		_px.append(px)
	return float(_px[k])

## the trading post near x (within `r`), or -1
func post_near(x: float, r: float) -> int:
	var k := 0
	while post_x(k) < x - r:
		k += 1
	return k if absf(post_x(k) - x) <= r else -1

## a trader to deal with here: {"kind": "post"|"caravan"|"market", ...} or {} (a rig with a market module always has one)
func trader_at(x: float) -> Dictionary:
	var k := post_near(x, TRADE_R)
	if k >= 0:
		return {"kind": "post", "k": k, "x": post_x(k)}
	if main != null and main.get("roadside") != null:
		var rk: int = main.roadside.camp_at(x)
		if rk >= 0:
			return {"kind": "camp", "k": rk, "x": Roadside.camp_x(rk), "name": Roadside.camp_name(rk)}
	for c in caravans:
		if absf(float(c.x) - x) <= TRADE_R * 0.8:
			return {"kind": "caravan", "c": c, "x": c.x}
	if main != null and main.get("city") != null:
		var ck: int = main.city.city_at(x)
		if ck >= 0:
			return {"kind": "city", "k": ck, "x": main.city.city_x(ck), "name": main.city.city_name(ck)}
	if main != null and MobileBase.has_market(main.parts):
		return {"kind": "market", "x": x}
	return {}

## what a trader pays for a part: your own market pays 60%, others 40%
static func sell_price_at(id: String, tr: Dictionary) -> int:
	return maxi(1, int(price(id) * {"market": 0.6, "city": 0.55}.get(String(tr.get("kind", "")), 0.4)))

## your market's own stock: better gear than a post (tier from further east), turning over like a post's
func market_stock() -> Array:
	var x: float = main.ref_pos.x
	var list := _roll_stock(x, 7000 + _epoch(), 1480 + _epoch(), 6, 3000.0)
	for i in bought.get("market:%d" % _epoch(), []):
		if int(i) < list.size():
			list[int(i)]["sold"] = true
	return list

# ---------------- stock ----------------
static func price(id: String) -> int:
	var d := Parts.def(id)
	var tier := int(d.get("tier", 1))
	return int(round(12.0 * pow(tier, 1.8) * (1.0 + float(d.w * d.h) / 6.0)))

static func sell_price(id: String) -> int:
	return maxi(1, int(price(id) * 0.4))

func _roll_stock(x: float, seed_a: int, seed_b: int, n: int, boost: float) -> Array:
	var out := []
	for i in n:
		var u := Wrecks.h1(seed_a * 31 + i, seed_b)
		var id: String = Wrecks.roll_better(u) if boost > 0.0 else Wrecks.roll_part(x, u)   # a richer shop: better finds
		out.append({"t": id, "price": price(id)})
	return out

func _epoch() -> int:
	return int(clock / RESTOCK_S)

## a post's offers now: 4-6 parts for its distance, re-rolled each restock; bought ones are gone until then
func post_stock(k: int) -> Array:
	var x := post_x(k)
	var n: int = 4 + int(Wrecks.h1(k, 1410) * 3.0)
	var list := _roll_stock(x, k, 1420 + _epoch(), n, 0.0)
	for i in bought.get("post:%d:%d" % [k, _epoch()], []):
		if int(i) < list.size():
			list[int(i)]["sold"] = true
	return list

func offers(tr: Dictionary) -> Array:
	if tr.kind == "city":
		return main.city.stock(int(tr.k))
	if tr.kind == "market":
		return market_stock()
	if tr.kind == "camp":
		return main.roadside.stock(int(tr.k))
	return post_stock(int(tr.k)) if tr.kind == "post" else tr.c.stock

func buy(tr: Dictionary, i: int) -> bool:
	var list: Array = offers(tr)
	if i < 0 or i >= list.size() or list[i].get("sold", false):
		return false
	var cost: int = int(list[i].price)
	if int(main.econ.cargo.get(CURRENCY, 0)) < cost and not main.get("dev_free_build"):
		main.hud.toast("Not enough scrap metal (%d needed)" % cost)
		return false
	if not main.get("dev_free_build"):
		main.econ.cargo[CURRENCY] = int(main.econ.cargo.get(CURRENCY, 0)) - cost
	main.econ.stock.append({"t": list[i].t, "stars": 1})
	main.part_found(String(list[i].t), 1)
	if tr.kind == "post" or tr.kind == "market":
		var key := ("post:%d:%d" % [int(tr.k), _epoch()]) if tr.kind == "post" else ("market:%d" % _epoch())
		var b: Array = bought.get(key, [])
		b.append(i)
		bought[key] = b
	else:
		list[i]["sold"] = true
	if main.get("road_log") != null:
		main.road_log.count("traded")
	main.hud.toast("Bought %s for %d scrap metal: it's in your parts inventory" % [Parts.def(list[i].t).name, cost])
	return true

## sell one salvaged part of type `id` from the inventory (to trader `tr`: your own market pays more)
func sell(id: String, tr: Dictionary = {}) -> bool:
	for j in main.econ.stock.size():
		if String(main.econ.stock[j].t) == id:
			main.econ.stock.remove_at(j)
			var pay: int = sell_price_at(id, tr)
			main.econ.cargo[CURRENCY] = int(main.econ.cargo.get(CURRENCY, 0)) + pay   # payment always fits
			main.hud.toast("Sold %s for %d scrap metal" % [Parts.def(id).name, pay])
			if main.get("road_log") != null:
				main.road_log.count("traded")
			return true
	return false

# ---------------- caravans ----------------
## a trader caravan parks on the road ahead (combat's encounter roll calls this)
func spawn_caravan(x: float) -> Dictionary:
	_cid += 1
	var look: String = CARAVANS[(_cid * 7 + int(absf(x))) % CARAVANS.size()]
	var c := {"id": _cid, "x": x, "look": look, "stock": _roll_stock(x, _cid, 1450 + int(absf(x)) % 997, 3 + _cid % 3, 1500.0),
		"dir": -1.0 if (_cid % 2) == 0 else 1.0, "spd": 2.5 + float(_cid % 3) * 0.6, "hp": 60.0, "max": 60.0, "raid": false, "wheel": 0.0}
	caravans.append(c)
	main.hud.toast("A trader caravan has parked %d m ahead: stop beside it and press N to trade" % int(absf(x - main.ref_pos.x)), 6.0)
	return c

func _process(dt: float) -> void:
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	if main == null or get_tree().paused:
		return
	clock += dt
	var ref: Vector2 = main.ref_pos
	var st: Dictionary = main.sim.vehicle_state()
	var rig_slow: bool = not st.is_empty() and Vector2(st.vel).length() < 3.0
	for c in caravans.duplicate():
		if absf(float(c.x) - ref.x) > 400.0:
			caravans.erase(c)
			continue
		var besiegers: Array = main.combat.raiders.filter(func(r): return int(r.get("besiege", -1)) == int(c.id))
		# a raid: raiders at the caravan wear it down; drive them off and the trader pays you in kind
		if c.raid:
			for r in besiegers:
				if absf(r.pos.x - float(c.x)) < 9.0:
					c.hp -= dt * 1.6
			if c.hp <= 0.0:
				caravans.erase(c)
				main.wrecks.list.append(main.wrecks.make_wreck(float(c.x), "cache", 2))
				main.combat.flashes.append([Vector2(c.x, main.sim.surface_height(c.x) + 1.0), 2.0, 0.6])
				main.hud.toast("The raiders burned the caravan. Its cargo lies in the wreck.", 6.0)
				continue
			if besiegers.is_empty() and int(c.get("kills", 0)) == 0:
				c.raid = false   # the raiders drove off while the rig stayed away: no one to thank it
				continue
			if besiegers.is_empty():
				c.raid = false
				var gift: String = String(c.stock[0].t) if c.stock.size() > 0 else Wrecks.roll_part(float(c.x) + 1500.0, randf())
				main.econ.stock.append({"t": gift, "stars": 1})
				main.part_found(gift, 1)
				main.hud.toast("You saved the caravan! The trader gives you a %s, and it'll trade with you." % Parts.def(gift).name, 7.0)
			continue
		# a moving caravan rolls along the road, and pulls over when the rig stops beside it
		var near: bool = absf(float(c.x) - ref.x) < 22.0 and rig_slow
		if not near:
			c.x = float(c.x) + float(c.dir) * float(c.spd) * dt
			c.wheel = float(c.wheel) + float(c.dir) * float(c.spd) * dt / 0.42
	queue_redraw()

# ---------------- save ----------------
func to_save() -> Dictionary:
	return {"bought": bought, "clock": clock, "bounty": bounty}

func from_save(d: Dictionary) -> void:
	bought = d.get("bought", {})
	clock = float(d.get("clock", 0.0))
	bounty = d.get("bounty", {})
	caravans.clear()

# ---------------- drawing ----------------
## a post's painted layout from its index: [piece, x offset, flip]
func _post_look(k: int) -> Array:
	var h := func(n: int) -> float: return Wrecks.h1(k, 1460 + n)
	var L := [["shop", 0.0, false], ["stall", 5.2, false], ["sign", -3.0, false], ["lamp", 2.9, false], ["crates", 8.4, h.call(1) < 0.5]]
	if h.call(2) < 0.6:
		L.append(["water_tower", -6.8, false])
	else:
		L.append(["windmill", -6.8, false])
	if h.call(3) < 0.55:
		L.append(["fuel_pump", 11.2, false])
	if h.call(4) < 0.5:
		L.append(["containers", -12.0, false])
	else:
		L.append(["parts_rack", -11.0, false])
	if h.call(5) < 0.4:
		L.append(["crane", 15.0, true])
	L.sort_custom(func(a, b): return WorldArt.height("trade", a[0]) > WorldArt.height("trade", b[0]))
	return L

func _draw() -> void:
	if main == null or main.camera == null or WorldArt.tex("trade", "shop") == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 20.0
	var k := 0
	while post_x(k) < cam.x - half:
		k += 1
	while post_x(k) < cam.x + half:
		var x := post_x(k)
		for e in _post_look(k):
			var px: float = x + float(e[1])
			WorldArt.draw(self, "trade", String(e[0]), Vector2(px, main.sim.surface_height(px) - 0.1), -1.0, bool(e[2]))
		k += 1
	for c in caravans:
		var x: float = c.x
		if absf(x - cam.x) > half:
			continue
		var g: float = main.sim.surface_height(x)
		var w: float = WorldArt.width("caravan", c.look)
		var hgt: float = WorldArt.height("caravan", c.look)
		for arch in ARCHES.get(c.look, []):   # wheels in its painted arches, turning as it rolls
			var f: float = float(arch[0]) - 0.5
			var wx: float = x + f * w * (-1.0 if float(c.dir) < 0.0 else 1.0)
			var r: float = minf(float(arch[1]) * w * 0.5, (0.18 + float(arch[2]) * hgt) * 0.5)
			var wy: float = main.sim.surface_height(wx) + r
			draw_circle(Vector2(wx, wy), r, Color("1a1714"))
			draw_circle(Vector2(wx, wy), r * 0.45, Color("5a5550"))
			draw_line(Vector2(wx, wy), Vector2(wx, wy) + Vector2.from_angle(-float(c.wheel) * 0.42 / r) * r * 0.7, Color("2a2622"), r * 0.14)
		WorldArt.draw(self, "caravan", c.look, Vector2(x, g + 0.18), -1.0, float(c.dir) < 0.0)
		if c.raid:
			draw_rect(Rect2(x - 1.0, g + WorldArt.height("caravan", c.look) + 0.4, 2.0, 0.16), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(x - 1.0, g + WorldArt.height("caravan", c.look) + 0.4, 2.0 * clampf(float(c.hp) / float(c.max), 0.0, 1.0), 0.16), Color("ffd040"))
