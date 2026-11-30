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
	var classes := {"hand": true}
	var problems := []
	var order := []
	var unsupported := {}
	for round in 60:
		var av: Array = res.available(2)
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
	print("PROG researched ", order.size(), " nodes in era 1-2")
	print("PROG machine classes ", classes.keys())
	print("PROG unsupported subfamilies (unlocked but no behaviour) ", unsupported)
	print("PROG unbuildable parts ", unbuildable.size(), " ", unbuildable.slice(0, 25))
	print("PROG blocked recipes ", recipe_blocked.size(), " ", recipe_blocked.slice(0, 25))
	quit()
