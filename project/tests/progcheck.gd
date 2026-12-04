extends SceneTree
## progression walk: research era 1-2 in prerequisite order and check that every node gives the player
## something they can use, every recipe's machine and inputs are reachable, and every part has a behaviour.
func _init():
	Catalog.ensure()
	var res := Research.new()
	var have := {}   # obtainable items
	for id in Catalog.raw:
		var m: Dictionary = Catalog.raw[id]
		if m.found.any(func(f): return f.world == "earth") and m.extraction != "pump":
			have[id] = "world"
	have["water"] = "pump(pipes_fluids)"
	have["crude_oil"] = "pump(oil_refining)"
	have["lithium_brine"] = "pump(salt flats)"
	var classes := {"hand": true}
	var problems := []
	var order := []
	var unsupported := {}
	var max_era := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--era="):
			max_era = int(a.substr(6))
	for round in 400:
		var av: Array = res.available(max_era)
		if av.is_empty():
			break
		var n: Dictionary = av[0]
		res.done[n.id] = true
		order.append(n.id)
		for t in n.unlocks_parts:
			var d := Parts.def(t)
			if d.role == "":
				unsupported[Catalog.parts[t].subfamily] = unsupported.get(Catalog.parts[t].subfamily, 0) + 1
			if d.role == "machine":
				classes[d.stats.machine_class] = true
				for c in Production._machines_also(d.stats.machine_class):
					classes[c] = true
	# items producible by researched recipes (fixed point)
	var changed := true
	while changed:
		changed = false
		for rid in Catalog.recipes:
			var r: Dictionary = Catalog.recipes[rid]
			if r.category == "part" or not res.recipe_unlocked(r) or not classes.has(r.machine):
				continue
			if r.inputs.keys().all(func(k): return have.has(k)):
				for k in r.outputs:
					if not have.has(k):
						have[k] = rid
						changed = true
	var unbuildable := []
	for t in Catalog.parts:
		var d := Parts.def(t)
		if not res.part_unlocked(t) or d.role == "":
			continue
		var r: Dictionary = Catalog.recipes.get("rcp_" + t, {})
		var miss := []
		if not classes.has(r.get("machine", "hand")):
			miss.append("machine " + r.get("machine", "?"))
		for k in d.cost:
			if not have.has(k):
				miss.append(k)
		if miss.size() > 0:
			unbuildable.append("%s: %s" % [t, ", ".join(miss)])
	var recipe_blocked := []
	for rid in Catalog.recipes:
		var r: Dictionary = Catalog.recipes[rid]
		if r.category == "part" or not res.recipe_unlocked(r):
			continue
		var miss := []
		if not classes.has(r.machine):
			miss.append("machine " + r.machine)
		for k in r.inputs:
			if not have.has(k):
				miss.append(k)
		if miss.size() > 0:
			recipe_blocked.append("%s: %s" % [rid, ", ".join(miss)])
	# eras open in turn: a fresh game offers eras 1-2, era 3 once 60% of era 2 is done
	var gate := Research.new()
	var e0: int = gate.open_era()
	var era2: Array = Catalog.nodes.keys().filter(func(id): return int(Catalog.nodes[id].era) == 2 and Catalog.nodes[id].get("world_unlock") == null)
	for k in int(ceil(era2.size() * 0.6)):
		gate.done[era2[k]] = true
	print("PROG era gate: fresh game opens era %d, 60%% of era 2 opens era %d" % [e0, gate.open_era()])
	print("PROG researched ", order.size(), " nodes in era 1-%d" % max_era)
	print("PROG machine classes ", classes.keys())
	print("PROG unsupported subfamilies (unlocked but no behaviour) ", unsupported)
	print("PROG unbuildable parts ", unbuildable.size(), " ", unbuildable.slice(0, 25))
	print("PROG blocked recipes ", recipe_blocked.size(), " ", recipe_blocked.slice(0, 25))
	quit()
