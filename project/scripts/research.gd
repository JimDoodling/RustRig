class_name Research
extends RefCounted
## The research tree from the catalog (147 nodes, 6 eras). Research labs produce research points (rp_per_min,
## scaled by the power their site has); the selected node also needs its samples, taken from cargo when you
## start it. Discoveries (the first unit of any item you obtain) and destroyed outposts add bonus points.
## Parts and recipes are usable once every node in their unlock list is researched.
## Reverse engineering: a part you found (in the parts inventory) that you can't make yet can be taken apart by the
## labs instead of a node: when its points are in, you know it and can make as many as your materials allow. The
## part itself is kept. A reverse-engineering job is the current item "re:<part id>".

## what a salvaged-scrap start already knows: the parts on the starter rig and the ground workbench
const START_NODES := ["scrapper_basics", "scrap_construction", "salvage_wheels", "steam_power", "basic_controls"]
const DISCOVERY_RP := 1.0
## research cost multiplier per era, so each era takes ~6-10 h with a plausible lab count (design pacing target;
## see tests/pacing_model.py): later catalog costs grow faster than lab output does
const ERA_COST_SCALE := {1: 1.0, 2: 1.0, 3: 0.7, 4: 0.6, 5: 0.45, 6: 0.4}
const OUTPOST_RP := 5.0

var done := {}            # node id -> true
var current := ""         # node being researched
var rp := 0.0             # points toward current
var bank := 0.0           # points earned with nothing selected
var samples_paid := {}    # node id -> true once its samples were taken
var seen_items := {}      # item id -> true (for discoveries)
var found := {}           # part id -> true: every kind of part you've ever found (the first find of each is a discovery)
var known := {}           # part id -> true: reverse-engineered, makeable whatever its research nodes say
## salvage progression (every new game): there is no research tree to pick from. You know only the parts of your
## starter rig and a few camp basics; anything else you build you first have to find (salvage, trade, loot) and
## reverse-engineer in a lab. Machine recipes (smelting, refining ...) run on any machine you have. Saves from
## before it keep the research tree they were started with (salvage false).
var salvage := true
const START_KNOWN := ["plate_4x1_scrap", "plate_2x1_scrap", "plate_1x1_scrap", "block_1x1_scrap", "wedge_1x1_scrap",
	"crate_s_scrap", "diesel_engine_xs_scrap", "mg_light", "crew_open_seat", "wheel_salvage_r50", "chassis_2x1_scrap",
	"fuel_tank_s_scrap", "light_headlights", "workbench_mk1", "research_lab_mk1", "pp_winch", "pp_spare_rack"]

func _init() -> void:
	for n in START_NODES:
		done[n] = true
	for t in START_KNOWN:
		known[t] = true

func node(id: String) -> Dictionary:
	Catalog.ensure()
	return Catalog.nodes.get(id, {})

func unlocked(list) -> bool:
	for n in list:
		if not done.has(n):
			return false
	return true

## the plain steering (what drives a rig: you must always be able to fit one) needs no finding. Every other control,
## seat and piece of decor is found like any part (wreck loot), then reverse-engineered to make more
const ALWAYS_KNOWN := ["pp_ctl_wheel_column", "pp_ctl_levers_tank"]
static func always_known(t: String) -> bool:
	return t in ALWAYS_KNOWN

func part_unlocked(t: String) -> bool:
	return always_known(t) or known.has(t) or (not salvage and unlocked(Parts.def(t).get("unlock", [])))

func recipe_unlocked(r: Dictionary) -> bool:
	if r.get("category", "") == "part":
		for o in r.get("outputs", {}):
			if known.has(o) or always_known(String(o)):
				return true
		if salvage:
			return false
	elif salvage and String(r.get("machine", "hand")) != "hand":
		return true   # a machine recipe: having the machine is what counts
	return unlocked(r.get("unlock", []))

## research points to reverse-engineer a part: more for higher tiers and bigger parts
func re_cost(t: String) -> float:
	var d := Parts.def(t)
	var tier: float = float(d.get("tier", 1))
	# a first find (tier 1, 1x1) takes a starter lab about 12 minutes; tier 3 about 50 (it was 24 and 110: the
	# "know 8 / 25 parts" goals asked for 3-5 and ~25 lab-hours)
	return (6.0 + 4.0 * tier * tier + float(d.get("w", 1) * d.get("h", 1)) * 2.0) * ERA_COST_SCALE.get(1, 1.0)

## parts you found that you can't make yet: what the labs could reverse-engineer
func re_candidates(econ, rig: Array = []) -> Array:
	var seen := {}
	var out := []
	for e in econ.stock + rig:
		var t: String = e.t
		if seen.has(t) or part_unlocked(t) or Parts.def(t).get("role", "") == "":
			continue
		seen[t] = true
		out.append(t)
	return out

## the research panel's list: found parts to reverse-engineer first, then the tree's nodes
func options(econ, rig: Array = []) -> Array:
	var out := []
	for t in re_candidates(econ, rig):
		out.append({"kind": "re", "id": "re:" + t, "part": t, "name": "Reverse engineer: " + String(Parts.def(t).name)})
	if salvage:
		return out
	for n in available():
		out.append({"kind": "node", "id": n.id, "name": n.name, "node": n})
	return out

func start_reverse(t: String) -> String:
	if part_unlocked(t):
		return "You can already make that"
	if current != "" and current != "re:" + t:
		bank += rp
	current = "re:" + t
	rp = 0.0
	return ""

func current_name() -> String:
	if current.begins_with("re:"):
		return "Reverse engineering " + String(Parts.def(current.substr(3)).name)
	return String(node(current).get("name", current))

## nodes whose prerequisites are all done, cheapest first, within the eras on offer
## eras open one after another: the next era's technologies appear once 60% of the current era is researched
const ERA_OPEN_FRAC := 0.6
func open_era() -> int:
	Catalog.ensure()
	var total := {}
	var have := {}
	for id in Catalog.nodes:
		var n: Dictionary = Catalog.nodes[id]
		if n.get("world_unlock") != null:
			continue
		var e := int(n.era)
		total[e] = int(total.get(e, 0)) + 1
		if done.has(id):
			have[e] = int(have.get(e, 0)) + 1
	var e := 2
	while total.has(e + 1) and float(have.get(e, 0)) >= ERA_OPEN_FRAC * float(total.get(e, 1)):
		e += 1
	return e

func available(max_era: int = -1) -> Array:
	if max_era < 0:
		max_era = open_era()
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
	if id.begins_with("re:"):
		return re_cost(id.substr(3))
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
	points *= GameTune.g("research_speed")
	if current == "":
		bank += points
		return ""
	rp += points + bank
	bank = 0.0
	if rp >= cost(current):
		var fin := current
		if fin.begins_with("re:"):
			known[fin.substr(3)] = true
		else:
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
	return {"done": done.keys(), "current": current, "rp": rp, "bank": bank, "samples_paid": samples_paid.keys(), "seen": seen_items.keys(), "known": known.keys(), "found": found.keys(), "salvage": salvage}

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
	known = {}
	for k in d.get("known", []):
		known[k] = true
	found = {}
	for k in d.get("found", []):
		found[k] = true
	salvage = bool(d.get("salvage", false))   # older saves were started on the research tree
