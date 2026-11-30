class_name Research
extends RefCounted
## The research tree from the catalog (147 nodes, 6 eras). Research labs produce research points (rp_per_min,
## scaled by the power their site has); the selected node also needs its samples, taken from cargo when you
## start it. Discoveries (the first unit of any item you obtain) and destroyed outposts add bonus points.
## Parts and recipes are usable once every node in their unlock list is researched.

## what a salvaged-scrap start already knows: the parts on the starter rig and the ground workbench
const START_NODES := ["scrapper_basics", "scrap_construction", "salvage_wheels", "steam_power", "basic_controls"]
const DISCOVERY_RP := 1.0
## research cost multiplier per era, so each era takes ~6-10 h with a plausible lab count (design pacing target;
## see tests/pacing_model.py): later catalog costs grow faster than lab output does
const ERA_COST_SCALE := {1: 1.0, 2: 1.0, 3: 0.6, 4: 0.5, 5: 0.45, 6: 0.4}
const OUTPOST_RP := 5.0

var done := {}            # node id -> true
var current := ""         # node being researched
var rp := 0.0             # points toward current
var bank := 0.0           # points earned with nothing selected
var samples_paid := {}    # node id -> true once its samples were taken
var seen_items := {}      # item id -> true (for discoveries)

func _init() -> void:
	for n in START_NODES:
		done[n] = true

func node(id: String) -> Dictionary:
	Catalog.ensure()
	return Catalog.nodes.get(id, {})

func unlocked(list) -> bool:
	for n in list:
		if not done.has(n):
			return false
	return true

func part_unlocked(t: String) -> bool:
	return unlocked(Parts.def(t).get("unlock", []))

func recipe_unlocked(r: Dictionary) -> bool:
	return unlocked(r.get("unlock", []))

## nodes whose prerequisites are all done, cheapest first, within the eras on offer
func available(max_era: int = 2) -> Array:
	Catalog.ensure()
	var out := []
	for id in Catalog.nodes:
		var n: Dictionary = Catalog.nodes[id]
		if done.has(id) or int(n.era) > max_era or n.get("world_unlock") != null:
			continue
		if unlocked(n.prerequisites):
			out.append(n)
	out.sort_custom(func(a, b): return [a.era, a.cost.research_points] < [b.era, b.cost.research_points])
	return out

func cost(id: String) -> float:
	var n := node(id)
	return float(n.get("cost", {}).get("research_points", 0)) * ERA_COST_SCALE.get(int(n.get("era", 1)), 1.0)

## pick a node; its samples come out of cargo now. Returns an error message or "".
func select(id: String, econ) -> String:
	var n := node(id)
	if n.is_empty() or done.has(id):
		return "Nothing to research there"
	if not samples_paid.has(id):
		var smp: Dictionary = n.get("cost", {}).get("samples", {})
		for k in smp:
			if econ.cargo.get(k, 0) < smp[k]:
				return "Needs samples: %d %s" % [smp[k], Catalog.item_name(k)]
		for k in smp:
			econ.cargo[k] -= smp[k]
		samples_paid[id] = true
	if current != "" and current != id:
		bank += rp   # switching keeps the points
	current = id
	rp = 0.0
	return ""

## add points; returns the node id finished this call, if any
func add(points: float) -> String:
	if current == "":
		bank += points
		return ""
	rp += points + bank
	bank = 0.0
	if rp >= cost(current):
		var fin := current
		done[fin] = true
		bank = rp - cost(fin)
		rp = 0.0
		current = ""
		return fin
	return ""

## the first unit of an item ever obtained is a discovery worth a research point
func note_items(items: Dictionary) -> int:
	var n := 0
	for k in items:
		if items[k] > 0 and not seen_items.has(k) and k != "dirt":
			seen_items[k] = true
			n += 1
	return n

func to_save() -> Dictionary:
	return {"done": done.keys(), "current": current, "rp": rp, "bank": bank, "samples_paid": samples_paid.keys(), "seen": seen_items.keys()}

func from_save(d: Dictionary) -> void:
	done = {}
	for k in d.done:
		done[k] = true
	current = d.current
	rp = d.rp
	bank = d.bank
	samples_paid = {}
	for k in d.samples_paid:
		samples_paid[k] = true
	seen_items = {}
	for k in d.seen:
		seen_items[k] = true
