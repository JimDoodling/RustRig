class_name EngineBuild
extends RefCounted
## An engine as it is with upgrade parts fitted. Each upgrade in data/parts.json ("engine_upgrades") says
## which engines it fits and what it does: what it multiplies the full-throttle torque by across the revs
## (as a share of the engine's own redline), what it does to the redline, idle, spinning mass and friction,
## what it weighs, and any part it bolts on where it can be seen.


## Whether an upgrade fits an engine part: every word in its "fits" has to match the engine's "kind".
static func fits(def: Dictionary, upgrade: Dictionary) -> bool:
	if not def.has("engine"):
		return false
	var kind: Dictionary = def.get("kind", {})
	var wanted: Dictionary = upgrade.get("fits", {})
	for key: String in wanted:
		if kind.get(key) != wanted[key]:
			return false
	return true


## The upgrades on the shelf that fit an engine part, in the order they are written.
static func choices(def: Dictionary, catalog: PartsCatalog) -> PackedStringArray:
	var out := PackedStringArray()
	for id in catalog.ids("engine_upgrades"):
		if fits(def, catalog.entry("engine_upgrades", id)):
			out.append(id)
	return out


## The engine part `def` with these upgrades on it (those that do not fit are left off): a new part of the
## same shape, heavier or lighter, with its own torque curve.
static func built(def: Dictionary, upgrades: Array, catalog: PartsCatalog) -> Dictionary:
	var out := def.duplicate(true)
	var engine: Dictionary = out["engine"]
	var stock_redline: float = engine["redline_rpm"]
	engine["stock_redline_rpm"] = stock_redline
	for id: String in upgrades:
		if not catalog.has("engine_upgrades", id):
			continue
		var upgrade := catalog.entry("engine_upgrades", id)
		if not fits(def, upgrade):
			continue
		out["mass"] += upgrade.get("mass", 0.0)
		if upgrade.has("torque_x_at_revs"):
			for point: Array in engine["torque_nm_at_rpm"]:
				point[1] = snappedf(point[1] * _at(upgrade["torque_x_at_revs"], point[0] / stock_redline), 0.1)
		engine["redline_rpm"] = roundf(engine["redline_rpm"] * upgrade.get("redline_x", 1.0) / 50.0) * 50.0
		engine["idle_rpm"] += upgrade.get("idle_add_rpm", 0.0)
		engine["inertia_kg_m2"] *= upgrade.get("inertia_x", 1.0)
		engine["friction_nm"] *= upgrade.get("friction_x", 1.0)
		engine["friction_nm_per_1000rpm"] *= upgrade.get("friction_x", 1.0)
		if upgrade.has("part") and def.has("intake"):
			var bolted: Array = out.get("with", [])
			var sits: Array = def["intake"]
			var rise: float = catalog.part(upgrade["part"])["size"][1] * 0.5
			bolted.append({ "part": upgrade["part"], "at": [sits[0], sits[1] + rise] })
			out["with"] = bolted
	return out


# A curve of [x, y] points read at x, held level past its ends.
static func _at(points: Array, x: float) -> float:
	if x <= points[0][0]:
		return points[0][1]
	for i in range(1, points.size()):
		if x <= points[i][0]:
			return lerpf(points[i - 1][1], points[i][1], (x - points[i - 1][0]) / (points[i][0] - points[i - 1][0]))
	return points[-1][1]
