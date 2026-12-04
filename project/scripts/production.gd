class_name Production
extends RefCounted
## Power, fuel and machines, on the rig and at the ground camp. Each site has its own power network:
## engines and generators burn fuel items from cargo (1 item = 1 kg), batteries buffer, and the catalog's
## power_kw (positive = produces, negative = consumes) sets the balance. Machines run the catalog recipe they are
## set to, at crafting_speed x the site's power ratio. Simplification: engine shaft power counts as usable power.
## Camp machines use the rig's cargo while the rig is within CAMP_RANGE of any camp part.

const CAMP_RANGE := 25.0
const IDLE_BURN := 0.3     # engines idle at 30% fuel burn when only machines need them
const PUMP_SCALE := 0.1    # catalog pump rate_per_s (litres) -> items per second
## which biomes hold each pumped fluid on Earth (from materials.json; water is everywhere 10-100 m down)
const PUMP_BIOMES := {"crude_oil": ["desert"], "lithium_brine": ["salt_flats"], "water": []}

var main
var site_power := {"rig": {"supply": 0.0, "demand": 0.0, "ratio": 0.0, "stored": 0.0, "cap": 0.0}, "camp": {"supply": 0.0, "demand": 0.0, "ratio": 0.0, "stored": 0.0, "cap": 0.0}}
var fuel_acc := {}         # part key -> fractional fuel burned
var camp_linked := false

## recipes a machine of this class can run (its own class plus what it can also run), unlocked ones only
func recipes_for(machine_class: String) -> Array:
	Catalog.ensure()
	var classes := [machine_class]
	for r in _machines_also(machine_class):
		classes.append(r)
	var out := []
	for id in Catalog.recipes:
		var r: Dictionary = Catalog.recipes[id]
		if r.category == "part":
			continue
		if r.machine in classes and main.research.recipe_unlocked(r):
			out.append(r)
	out.sort_custom(func(a, b): return a.id < b.id)
	return out

static var _also := {}
static func _machines_also(c: String) -> Array:
	if _also.is_empty():
		var f := FileAccess.open("res://data/recipes.json", FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f != null else {}
		for k in d.get("machines", {}):
			_also[k] = d.machines[k].get("can_also_run", [])
	return _also.get(c, [])

## machine classes available at a site (for building parts whose recipe needs one)
func classes_at(site: String) -> Array:
	var out := ["hand"]
	for p in site_parts(site):
		var d := Parts.def(p.t)
		if d.role == "machine":
			var c: String = d.stats.get("machine_class", "")
			out.append(c)
			out.append_array(_machines_also(c))
	return out

func site_parts(site: String) -> Array:
	return main.working_parts() if site == "rig" else main.camp.parts

## can a part be made right now (machine for its recipe within reach, inputs in cargo)?
func can_make(t: String) -> String:
	if main.dev_free_build:
		return ""
	var r: Dictionary = Catalog.recipes.get("rcp_" + t, {})
	var machine: String = r.get("machine", "hand")
	var have: Array = classes_at("rig")
	var rig: Vector2 = main.sim.vehicle_state().get("com", Vector2.INF)
	for p in main.camp.parts:
		var d := Parts.def(p.t)
		if d.role == "machine" and main.camp_center(p).distance_to(rig) < CAMP_RANGE:
			var c: String = d.stats.get("machine_class", "")
			have.append(c)
			have.append_array(_machines_also(c))
	if not have.has(machine):
		return "needs a %s" % machine.replace("_", " ")
	for k in Parts.def(t).cost:
		if main.econ.cargo.get(k, 0) < Parts.def(t).cost[k]:
			return "needs %d %s" % [Parts.def(t).cost[k], Catalog.item_name(k)]
	return ""

func tick(dt: float, throttling: bool) -> Array:
	var msgs := []
	var rig: Vector2 = main.sim.vehicle_state().get("com", Vector2.INF)
	camp_linked = main.camp.parts.any(func(p): return main.camp_center(p).distance_to(rig) < CAMP_RANGE)
	var fc := 60   # the rig's own fuel tank and jerry cans: room for diesel and a little more before any tank part
	for p in main.working_parts() + (main.camp.parts if camp_linked else []):
		if Parts.def(p.t).role == "fluid_tank":
			fc += int(Parts.def(p.t).stats.get("capacity_l", 0))
	main.econ.fluid_cap = fc
	for site in ["rig", "camp"]:
		_tick_site(site, dt, throttling and site == "rig", msgs)
	return msgs

## how many parts of subfamily `sub` touch part `p` (share an edge with its footprint) in `parts`
func _neighbours(parts: Array, p: Dictionary, sub: String) -> int:
	var mine := {}
	for c in Parts.cells(p):
		mine[c] = true
	var n := 0
	for q in parts:
		if q == p or Parts.def(q.t).get("sub", "") != sub:
			continue
		for c in Parts.cells(q):
			var hit := false
			for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if mine.has(c + dv):
					hit = true
					break
			if hit:
				n += 1
				break
	return n

func _part_key(site: String, p: Dictionary) -> String:
	return "%s:%d:%d" % [site, p.x, p.y]

func _take_fuel(fuels: Array, amount: float, key: String) -> bool:
	var acc: float = fuel_acc.get(key, 0.0) + amount * GameTune.g("fuel_burn")
	while acc >= 1.0:
		var ok := false
		for f in fuels:
			if main.econ.cargo.get(f, 0) > 0:
				main.econ.cargo[f] -= 1
				ok = true
				break
		if not ok:
			fuel_acc[key] = acc
			return false
		acc -= 1.0
	fuel_acc[key] = acc
	return true

func has_fuel(fuels: Array) -> bool:
	for f in fuels:
		if main.econ.cargo.get(f, 0) > 0:
			return true
	return false

func _tick_site(site: String, dt: float, throttling: bool, msgs: Array) -> void:
	var parts: Array = site_parts(site)
	var pw: Dictionary = site_power[site]
	var usable: bool = site == "rig" or camp_linked
	# demand from machines with work to do, labs and active drills
	var demand := 0.0
	for p in parts:
		var d := Parts.def(p.t)
		if d.power_kw >= 0.0:
			continue
		if (d.role == "machine" and p.get("recipe", "") != "" and p.get("blocked", "") == "") or (d.role == "lab" and main.research.current != "") or d.role == "pump" or d.role == "repair" or (d.role == "drill" and p.get("active", false)) or (d.role == "shield" and site == "rig"):
			demand += -d.power_kw
	# supply from engines and generators that have fuel; batteries cover the gap
	var supply := 0.0
	var cap := 0.0
	for p in parts:
		var d := Parts.def(p.t)
		match d.role:
			"engine", "generator":
				var want: bool = throttling or demand > 0.0
				p["running"] = false
				if want and usable and d.get("fuel", []).size() > 0:
					var load: float = 1.0 if throttling else IDLE_BURN
					if has_fuel(d.fuel) and _take_fuel(d.fuel, d.fuel_per_s * load * dt, _part_key(site, p)):
						p["running"] = true
						supply += maxf(0.0, d.power_kw)
			"solar":
				supply += maxf(0.0, d.power_kw)
			"reactor":
				# RTGs and the zero-point core run free; fission and fusion burn their fuel item when the catalog has it
				var fv = d.stats.get("fuel", "")
				var item: String = String(fv[0]) if (fv is Array and fv.size() > 0) else (fv if fv is String else "")   # one item or a list
				var per_h: float = float(d.stats.get("fuel_rods_per_h", d.stats.get("pellets_per_h", 0.0)))
				p["running"] = true
				if item != "" and item != "<null>" and Catalog.items.has(item) and per_h > 0.0:
					p["fuel_acc"] = float(p.get("fuel_acc", 0.0)) + per_h * dt / 3600.0
					if p.fuel_acc >= 1.0:
						if int(main.econ.cargo.get(item, 0)) >= 1:
							main.econ.cargo[item] = int(main.econ.cargo[item]) - 1
							p.fuel_acc -= 1.0
						else:
							p["running"] = false
							p.fuel_acc = 1.0
				if p.running and usable:
					supply += maxf(0.0, float(d.stats.get("output_kw", d.power_kw)))
			"battery":
				cap += float(d.stats.get("capacity_kwh", 0.0))
	pw.cap = cap
	var ratio := 1.0
	if demand > 0.0:
		var gap: float = demand - supply
		if gap > 0.0 and pw.stored > 0.0:
			var take: float = minf(pw.stored, gap * dt / 3600.0)
			pw.stored -= take
			supply += take * 3600.0 / maxf(dt, 1e-4)
		ratio = clampf(supply / demand, 0.0, 1.0)
	if supply > demand and cap > 0.0:
		pw.stored = minf(cap, pw.stored + (supply - demand) * dt / 3600.0)
	pw.supply = supply
	pw.demand = demand
	pw.ratio = ratio
	if not usable:
		return
	# machines
	for p in parts:
		var d := Parts.def(p.t)
		if d.role == "repair" and site == "rig":
			_repair_tick(p, d, dt * ratio, msgs)
			continue
		if d.role == "pump" and site == "camp":
			var fluid := pump_fluid(p)
			p["pumping"] = fluid
			if fluid != "":
				var piped: float = 1.5 if _neighbours(parts, p, "pipe") > 0 else 1.0   # a pipe run off the pump carries more
				p["acc"] = p.get("acc", 0.0) + float(d.stats.get("rate_per_s", 1.0)) * PUMP_SCALE * dt * ratio * piped
				if p.acc >= 1.0:
					var n := int(p.acc)
					p.acc -= n
					var left: Dictionary = main.econ.add_cargo({fluid: n})
					main.note_items({fluid: n - left.get(fluid, 0)})
					p["full"] = not left.is_empty()
			continue
		if d.role == "lab":
			# an idle lab (nothing picked) draws no power, so it doesn't keep a parked engine burning diesel: it only
			# tinkers, banking points at half rate
			var lab_k: float = ratio if main.research.current != "" else (0.5 if supply > 0.0 else 0.0)   # an unpowered site banks nothing
			var fin: String = main.research.add(float(d.stats.get("rp_per_min", 1.0)) / 60.0 * dt * lab_k)
			if fin != "":
				if fin.begins_with("re:"):
					msgs.append("Reverse engineered: %s, you can make it now" % Parts.def(fin.substr(3)).name)
				else:
					msgs.append("Research complete: " + main.research.node(fin).name)
			continue
		if d.role != "machine" or p.get("recipe", "") == "":
			continue
		var r: Dictionary = Catalog.recipes.get(p.recipe, {})
		if r.is_empty():
			continue
		var short := ""
		for k in r.inputs:
			if main.econ.cargo.get(k, 0) < r.inputs[k]:
				short = k
				break
		p["blocked"] = short
		if short != "":
			continue
		var speed: float = float(d.stats.get("crafting_speed", 1.0)) * (ratio if d.power_kw < 0.0 else 1.0)
		speed *= minf(2.0, 1.0 + 0.25 * _neighbours(parts, p, "inserter"))   # inserters beside a machine keep it fed
		p["prog"] = p.get("prog", 0.0) + dt * speed
		if p.prog >= float(r.time_s):
			p.prog = 0.0
			for k in r.inputs:
				main.econ.cargo[k] -= r.inputs[k]
			var left: Dictionary = main.econ.add_cargo(r.outputs)
			main.note_items(r.outputs)
			if not left.is_empty():
				msgs.append("Cargo full: %s output lost" % d.name)

## the first fluid this pump can reach where it stands ("" if none)
func pump_fluid(p: Dictionary) -> String:
	var biome: String = main.sim.biome_at(main.camp_center(p).x)
	for f in Parts.def(p.t).stats.get("extracts", []):
		if not PUMP_BIOMES.has(f):
			continue
		var bs: Array = PUMP_BIOMES[f]
		if bs.is_empty() or biome in bs:
			return f
	return ""

## a repair welder patches the most damaged rig part, using one of its catalog item per 10 catalog HP restored
func _repair_tick(p: Dictionary, d: Dictionary, dt: float, msgs: Array) -> void:
	var worst := -1
	var worst_f := 1.0
	for i in main.parts.size():
		var q: Dictionary = main.parts[i]
		var full: float = Parts.def(q.t).hp
		var f: float = q.get("hp_left", full) / full
		if f < worst_f - 0.001 and Parts.def(q.t).role != "cockpit":
			worst_f = f
			worst = i
	if worst < 0:
		return
	var item: String = d.repair_item
	if main.econ.cargo.get(item, 0) <= 0:
		if not p.get("short", false):
			p["short"] = true
			msgs.append("Repair welder needs %s" % Catalog.item_name(item))
		return
	p["short"] = false
	var q: Dictionary = main.parts[worst]
	var heal: float = minf(d.repair_hp_s * dt, Parts.def(q.t).hp - q.hp_left)
	q.hp_left += heal
	p["acc"] = p.get("acc", 0.0) + heal
	var per_item: float = 10.0 * Parts.HP_SCALE
	while p.acc >= per_item and main.econ.cargo.get(item, 0) > 0:
		p.acc -= per_item
		main.econ.cargo[item] -= 1
