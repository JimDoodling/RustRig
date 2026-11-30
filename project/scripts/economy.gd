class_name Economy
extends RefCounted
## Rig economy, matching the browser prototype's tuning: cargo with an ore capacity and a weight,
## the driver's backpack, fuel burned from coal, smelting, salvaged intact parts and the dump menu.

const ORES := ["coal", "iron_ore", "copper_ore", "gold", "crystal"]
const DUMP_ITEMS := ["iron_ore", "copper_ore", "coal", "gold", "crystal", "iron", "copper"]
const LABEL := {"iron": "iron plate", "copper": "copper plate", "coal": "coal", "iron_ore": "iron ore",
	"copper_ore": "copper ore", "gold": "gold", "crystal": "crystal", "dirt": "dirt"}
const PACK_ORE_CAP := 8
const PACK_DIRT_CAP := 30
const FUEL_PER_COAL := 12.0
const SMELT_TIME := 4.0

var cargo := {"iron": 6, "copper": 2, "coal": 6, "iron_ore": 0, "copper_ore": 0, "gold": 0, "crystal": 0}
var pack := {"dirt": 0, "coal": 0, "iron_ore": 0, "copper_ore": 0, "gold": 0, "crystal": 0, "charges": 3}
## workshop recipes (prototype list; tool and upgrade costs carry its 2.5x early-game multiplier)
const RECIPES := [
	{"n": "Field forge: 3 iron ore + 1 coal -> 1 iron plate", "cost": {"iron_ore": 3, "coal": 1}, "do": "forge_iron"},
	{"n": "Field forge: 3 copper ore + 1 coal -> 1 copper plate", "cost": {"copper_ore": 3, "coal": 1}, "do": "forge_copper"},
	{"n": "Pickaxe Mk II (dig basalt, gold)", "cost": {"iron": 20, "copper": 10}, "do": "pick2"},
	{"n": "Mining laser (dig deep rock, crystal)", "cost": {"iron": 30, "copper": 20, "gold": 10}, "do": "laser"},
	{"n": "3 explosive charges", "cost": {"iron": 5, "coal": 8}, "do": "charges"},
	{"n": "Repair all rig parts", "cost": {"iron": 10}, "do": "repair_all"},
	{"n": "Drone laser Mk II (deep rock, crystal)", "cost": {"iron": 25, "copper": 20, "gold": 8}, "do": "drone_laser"},
]
var fuel := 100.0
var stock: Array = []  # intact salvaged parts: {"t": type, "stars": 1..3}
var smelt_t := 0.0
var smelting := false
var stats := {}

static func ore_count(d: Dictionary) -> int:
	var n := 0
	for k in ORES:
		n += int(d.get(k, 0))
	return n

## rig capabilities derived from its part list
func update_stats(parts: Array) -> void:
	var s := {"engines": 0, "smelters": 0, "bays": 0, "batteries": 0, "tanks": 0, "cargo_bays": 0, "crushers": 0, "solar": 0}
	for p in parts:
		match p.t:
			"engine": s.engines += 1
			"smelter": s.smelters += 1
			"dronebay": s.bays += 1
			"battery": s.batteries += 1
			"fueltank": s.tanks += 1
			"cargo": s.cargo_bays += 1
			"crusher": s.crushers += 1
			"solar": s.solar += 1
	s["cap"] = 20 + 40 * s.cargo_bays
	s["fuel_max"] = 100.0 + 60.0 * s.tanks
	stats = s
	fuel = minf(fuel, s.fuel_max)

func room() -> int:
	return maxi(0, stats.get("cap", 20) - ore_count(cargo))

## kg carried by the rig on top of its parts
func cargo_mass() -> float:
	return ore_count(cargo) * 15.0 + (cargo.iron + cargo.copper) * 4.0

## add items to cargo, ore limited by capacity; returns what did not fit
func add_cargo(items: Dictionary) -> Dictionary:
	var left := {}
	for k in items:
		var n: int = items[k]
		if k in ORES:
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
	for k in ORES:
		while pack[k] > 0 and room() > 0:
			pack[k] -= 1
			cargo[k] += 1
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
			cargo.iron += yld
			msgs.append("Smelter: +%d iron plate" % yld)
		elif cargo.copper_ore > 0:
			cargo.copper_ore -= 1
			cargo.copper += yld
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
