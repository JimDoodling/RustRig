class_name Economy
extends RefCounted
## Rig economy, matching the browser prototype's tuning: cargo with an ore capacity and a weight,
## the driver's backpack, fuel burned from coal, smelting, salvaged intact parts and the dump menu.

const PACK_ORE_CAP := 20   # enough stone for a smelter (20) in one trip
const PACK_DIRT_CAP := 30
const FUEL_PER_COAL := 12.0
const SMELT_TIME := 4.0

## inventories hold catalog item ids (see Catalog); a missing key means zero
var cargo := {"scrap_metal": 30, "scrap_plate": 8, "coal": 20, "diesel": 20, "bolts": 8, "iron_gear": 4, "iron_rod": 4, "ammo_mg": 6,
	"iron_plate": 0, "iron_ore": 0, "copper_ore": 0, "gold_ore": 0}
var pack := {"dirt": 0, "charges": 3}
## workshop gear: tool and rig upgrades that are not catalog parts, priced in catalog items and gated by research
const RECIPES := [
	{"n": "Pickaxe Mk II (dig hardness 3: basalt, gold, quartz)", "cost": {"iron_plate": 8, "iron_rod": 4}, "do": "pick2", "unlock": ["basic_smelting"]},
	{"n": "Mining laser (dig hardness 5)", "cost": {"steel_plate": 10, "copper_wire": 10, "circuit_basic": 2}, "do": "laser", "unlock": ["excavation"]},
	{"n": "3 explosive charges", "cost": {"gunpowder": 4, "scrap_plate": 1}, "do": "charges", "unlock": ["scrap_weapons"]},
	{"n": "Patch all rig parts", "cost": {"scrap_plate": 4, "bolts": 4}, "do": "repair_all", "unlock": ["scrapper_basics"]},
]
var fuel := 100.0
var weightless := false   # dev panel: cargo weighs nothing
var stock: Array = []  # intact salvaged parts: {"t": type, "stars": 1..3}
var smelt_t := 0.0
var smelting := false
var stats := {}
var fluid_cap := 0          # litres of fluid tank at the rig and the linked camp (set by Production)

static func ore_count(d: Dictionary) -> int:
	var n := 0
	for k in d:
		if k != "dirt" and Catalog.is_bulk(k):
			n += int(d[k])
	return n

## items to offer in the dump menu: what you hold most of, up to nine
func dump_items() -> Array:
	var ks: Array = cargo.keys().filter(func(k): return cargo[k] > 0)
	ks.sort_custom(func(a, b): return cargo[a] > cargo[b])
	return ks.slice(0, 9)

## rig capabilities derived from its part list (catalog roles and stats)
func update_stats(parts: Array) -> void:
	var s := {"engines": 0, "bays": 0, "batteries": 0, "cap": 80, "wheel_load": 0.0}   # the cab and bed carry 80 even with no crates
	for p in parts:
		var d := Parts.def(p.t)
		match d.role:
			"engine", "emotor": s.engines += 1
			"dronebay": s.bays += 1
			"battery": s.batteries += 1
			"storage":
				s.cap += int(d.stats.get("slots", 0)) * 10 + int(float(d.stats.get("capacity_m3", 0.0)) * 100.0)
			"fuel_tank":
				s.cap += int(float(d.stats.get("capacity", 0.0)) * 0.25)
			"wheel", "track":
				s.wheel_load += d.get("max_load", 0.0)
	stats = s

func room() -> int:
	return maxi(0, stats.get("cap", 20) - ore_count(cargo))

## kg carried by the rig on top of its parts
func cargo_mass() -> float:
	if weightless:
		return 0.0   # dev panel: the +500-of-everything test stock would otherwise weigh hundreds of tonnes
	var m := 0.0
	for k in cargo:
		m += cargo[k] * (15.0 if Catalog.is_bulk(k) else (1.0 if Catalog.is_fluid(k) else 4.0))
	return m

## add items to cargo, ore limited by capacity; returns what did not fit
func add_cargo(items: Dictionary) -> Dictionary:
	var left := {}
	for k in items:
		var n: int = items[k]
		if Catalog.is_fluid(k):
			var have := 0
			for f in cargo:
				if Catalog.is_fluid(f):
					have += int(cargo[f])
			var fitf: int = clampi(fluid_cap - have, 0, n)
			cargo[k] = cargo.get(k, 0) + fitf
			if n - fitf > 0:
				left[k] = n - fitf
		elif Catalog.is_bulk(k):
			var fit: int = mini(n, room())
			cargo[k] = cargo.get(k, 0) + fit
			if n - fit > 0:
				left[k] = n - fit
		elif k != "dirt":
			cargo[k] = cargo.get(k, 0) + n
	return left

func add_pack(items: Dictionary) -> Dictionary:
	var left := {}
	for k in items:
		var n: int = items[k]
		var fit: int
		if k == "dirt":
			fit = mini(n, PACK_DIRT_CAP - pack.dirt)
		else:
			fit = mini(n, PACK_ORE_CAP - ore_count(pack))
		pack[k] = pack.get(k, 0) + maxi(0, fit)
		if n - fit > 0:
			left[k] = n - fit
	return left

## move pack ore into the rig; returns how many units moved
func unload_pack() -> int:
	var moved := 0
	for k in pack.keys():
		if k == "dirt" or k == "charges" or not Catalog.is_bulk(k):
			continue
		while pack[k] > 0 and room() > 0:
			pack[k] -= 1
			cargo[k] = cargo.get(k, 0) + 1
			moved += 1
	return moved

## per-frame: fuel burn, coal top-up, smelting. Returns messages for the HUD.
func tick(dt: float, throttling: bool) -> Array:
	var msgs := []
	if throttling:
		fuel = maxf(0.0, fuel - dt * 0.16 * stats.get("engines", 0))
	fuel = minf(stats.get("fuel_max", 100.0), fuel + dt * 0.12 * stats.get("solar", 0))
	if fuel < stats.get("fuel_max", 100.0) - 15.0 and cargo.coal > 0:
		cargo.coal -= 1
		fuel = minf(stats.fuel_max, fuel + FUEL_PER_COAL)
		msgs.append("Burned 1 coal: +12 fuel")
	smelting = stats.get("smelters", 0) > 0 and (cargo.iron_ore > 0 or cargo.copper_ore > 0)
	smelt_t += dt * stats.get("smelters", 0)
	if smelt_t > SMELT_TIME:
		smelt_t = 0.0
		var yld: int = 1 + (1 if stats.get("crushers", 0) > 0 else 0)
		if cargo.iron_ore > 0:
			cargo.iron_ore -= 1
			cargo.iron_plate += yld
			msgs.append("Smelter: +%d iron plate" % yld)
		elif cargo.copper_ore > 0:
			cargo.copper_ore -= 1
			cargo.copper_ingot += yld
			msgs.append("Smelter: +%d copper plate" % yld)
	return msgs

func affordable(cost: Dictionary) -> bool:
	for k in cost:
		if cargo.get(k, 0) < cost[k]:
			return false
	return true

func stock_index(t: String) -> int:
	var best := -1
	for i in stock.size():
		if stock[i].t == t and (best < 0 or stock[i].stars > stock[best].stars):
			best = i
	return best

## take up to n (or all) of an item out of cargo; returns the amount removed
func dump(k: String, all: bool) -> int:
	var n: int = cargo.get(k, 0) if all else mini(5, cargo.get(k, 0))
	cargo[k] = cargo.get(k, 0) - n
	return n
