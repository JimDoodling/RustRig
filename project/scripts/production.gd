class_name Production
extends RefCounted
## Power, fuel and machines, on the rig and at the ground camp. Each site has its own power network:
## engines and generators burn fuel items from cargo (1 item = 1 kg), batteries buffer, and the catalog's
## power_kw (positive = produces, negative = consumes) sets the balance. Machines run the catalog recipe they are
## set to, at crafting_speed x the site's power ratio. Simplification: engine shaft power counts as usable power.
## Camp machines use the rig's cargo while the rig is within CAMP_RANGE.

const CAMP_RANGE := 25.0
const IDLE_BURN := 0.3     # engines idle at 30% fuel burn when only machines need them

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
	return main.parts if site == "rig" else main.camp.parts

## can a part be made right now (machine for its recipe within reach, inputs in cargo)?
func can_make(t: String) -> String:
	var r: Dictionary = Catalog.recipes.get("rcp_" + t, {})
	var machine: String = r.get("machine", "hand")
	var have: Array = classes_at("rig")
	if camp_linked:
		have.append_array(classes_at("camp"))
	if not have.has(machine):
		return "needs a %s" % machine.replace("_", " ")
	for k in Parts.def(t).cost:
		if main.econ.cargo.get(k, 0) < Parts.def(t).cost[k]:
			return "needs %d %s" % [Parts.def(t).cost[k], Catalog.item_name(k)]
	return ""

func tick(dt: float, throttling: bool) -> Array:
	var msgs := []
	camp_linked = not main.camp.parts.is_empty() and main.camp.origin.distance_to(main.sim.vehicle_state().get("com", Vector2.INF)) < CAMP_RANGE
	for site in ["rig", "camp"]:
		_tick_site(site, dt, throttling and site == "rig", msgs)
	return msgs

func _part_key(site: String, p: Dictionary) -> String:
	return "%s:%d:%d" % [site, p.x, p.y]

func _take_fuel(fuels: Array, amount: float, key: String) -> bool:
	var acc: float = fuel_acc.get(key, 0.0) + amount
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
		if (d.role == "machine" and p.get("recipe", "") != "" and p.get("blocked", "") == "") or d.role == "lab" or (d.role == "drill" and p.get("active", false)):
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
		if d.role == "lab":
			var fin: String = main.research.add(float(d.stats.get("rp_per_min", 1.0)) / 60.0 * dt * ratio)
			if fin != "":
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
		p["prog"] = p.get("prog", 0.0) + dt * speed
		if p.prog >= float(r.time_s):
			p.prog = 0.0
			for k in r.inputs:
				main.econ.cargo[k] -= r.inputs[k]
			var left: Dictionary = main.econ.add_cargo(r.outputs)
			main.note_items(r.outputs)
			if not left.is_empty():
				msgs.append("Cargo full: %s output lost" % d.name)
