class_name Parts
## Part catalog for the vertical slice. Values match the browser prototype's tuning.
## Production loads the full catalog from data/parts.json (999 parts) through the same fields.

const DEFS := {
	"frame":    {"name": "Frame",     "mass": 60.0,  "hp": 8.0,  "cost": {"iron_plate": 5},              "color": Color("7d858a")},
	"plate":    {"name": "Light plate","mass": 25.0, "hp": 5.0,  "cost": {"iron_plate": 3},              "color": Color("8d959a"), "shape": "half"},
	"wedge":    {"name": "Wedge",     "mass": 40.0,  "hp": 8.0,  "cost": {"iron_plate": 5},              "color": Color("7d858a"), "shape": "wedge", "rotates": true},
	"armorwedge":{"name": "Armor wedge","mass": 90.0, "hp": 14.0, "cost": {"iron_plate": 3},              "color": Color("565d62"), "shape": "wedge", "rotates": true},
	"ladder":   {"name": "Ladder",    "mass": 12.0,  "hp": 4.0,  "cost": {"iron_plate": 1},              "color": Color("6a5a40")},
	"armor":    {"name": "Armor",     "mass": 170.0, "hp": 24.0, "cost": {"iron_plate": 13},             "color": Color("565d62")},
	"cockpit":  {"name": "Cockpit",   "mass": 150.0, "hp": 999.0, "cost": {},                      "color": Color("c27a2e")},
	"engine":   {"name": "Engine",    "mass": 260.0, "hp": 12.0, "cost": {"iron_plate": 15, "copper_ingot": 8},"color": Color("3a3634"), "torque": 4200.0},
	"cargo":    {"name": "Cargo bay", "mass": 80.0,  "hp": 8.0,  "cost": {"iron_plate": 10},             "color": Color("3f6f6a")},
	"wheel":    {"name": "Wheel",     "mass": 45.0,  "hp": 40.0, "cost": {"iron_plate": 8, "copper_ingot": 3}, "color": Color("181615"), "wheel_r": 0.45, "grip": 1.6},
	"bigwheel": {"name": "Big wheel", "mass": 120.0, "hp": 48.0, "cost": {"iron_plate": 15, "copper_ingot": 5},"color": Color("181615"), "wheel_r": 0.75, "grip": 1.6},
	"treadwheel":{"name": "Tread wheel","mass": 75.0,"hp": 40.0, "cost": {"iron_plate": 10, "copper_ingot": 5},"color": Color("181615"), "wheel_r": 0.55, "grip": 2.4},
	"thruster": {"name": "Thruster",  "mass": 70.0,  "hp": 8.0,  "cost": {"iron_plate": 10, "copper_ingot": 6}, "color": Color("4a4f55"), "thrust": 16000.0, "rotates": true},
	"rotor":    {"name": "Rotor",     "mass": 90.0,  "hp": 6.0,  "cost": {"iron_plate": 12, "copper_ingot": 10},"color": Color("5a6168"), "lift": 11000.0},
	"hover":    {"name": "Hover pad", "mass": 80.0,  "hp": 7.0,  "cost": {"iron_plate": 10, "copper_ingot": 8, "crystal": 1}, "color": Color("3d5a66"), "hover": true},
	"piston":   {"name": "Piston",    "mass": 70.0,  "hp": 10.0, "cost": {"iron_plate": 10, "copper_ingot": 2}, "color": Color("6b6f73"), "piston": true, "rotates": true},
	"crusher":  {"name": "Crusher",   "mass": 260.0, "hp": 12.0, "cost": {"iron_plate": 7, "copper_ingot": 2},  "color": Color("4a4038")},
	"solar":    {"name": "Solar panel","mass": 40.0, "hp": 4.0,  "cost": {"iron_plate": 2, "copper_ingot": 3},  "color": Color("2a3a5a"), "shape": "half"},
	"drillarm": {"name": "Drill arm", "mass": 380.0, "hp": 14.0, "cost": {"iron_plate": 10, "copper_ingot": 5}, "color": Color("d9a520")},
	"smelter":  {"name": "Smelter",   "mass": 300.0, "hp": 12.0, "cost": {"iron_plate": 8, "copper_ingot": 2},  "color": Color("5a3a2a")},
	"dronebay": {"name": "Drone bay", "mass": 140.0, "hp": 10.0, "cost": {"iron_plate": 6, "copper_ingot": 4},  "color": Color("3a4048")},
	"battery":  {"name": "Battery",   "mass": 120.0, "hp": 8.0,  "cost": {"iron_plate": 3, "copper_ingot": 5},  "color": Color("3a5a3a")},
	"fueltank": {"name": "Fuel tank", "mass": 90.0,  "hp": 6.0,  "cost": {"iron_plate": 4},               "color": Color("7a3a2a")},
	"turret":   {"name": "Turret",    "mass": 90.0,  "hp": 10.0, "cost": {"iron_plate": 6, "copper_ingot": 4},  "color": Color("4a4f52"), "weapon": true},
	"cannon":   {"name": "Cannon",    "mass": 220.0, "hp": 14.0, "cost": {"iron_plate": 10, "copper_ingot": 4}, "color": Color("3e4245"), "weapon": true},
	"missile":  {"name": "Missile pod","mass": 160.0,"hp": 10.0, "cost": {"iron_plate": 8, "copper_ingot": 6},  "color": Color("4a5040"), "weapon": true},
	"radar":    {"name": "Radar",     "mass": 60.0,  "hp": 6.0,  "cost": {"iron_plate": 5, "copper_ingot": 4},  "color": Color("3a4a50"), "radar": 600.0},
	"radar2":   {"name": "Long radar","mass": 140.0, "hp": 8.0,  "cost": {"iron_plate": 10, "copper_ingot": 8, "gold_ore": 2}, "color": Color("34465a"), "radar": 2000.0},
	"gpr":      {"name": "Ground radar","mass": 160.0,"hp": 8.0, "cost": {"iron_plate": 30, "copper_ingot": 20, "gold_ore": 6}, "color": Color("4a3a5a"), "gpr": 14.0},
	"winch":    {"name": "Winch",     "mass": 65.0,  "hp": 10.0, "cost": {"iron_plate": 8, "copper_ingot": 4},  "color": Color("8a6a3a"), "winch": true},
}
const BUILD_LIST := ["frame", "plate", "wedge", "armor", "armorwedge", "ladder", "wheel", "bigwheel", "treadwheel", "engine", "fueltank", "cargo", "smelter", "crusher", "solar", "drillarm", "dronebay", "battery", "winch", "piston", "thruster", "rotor", "hover", "turret", "cannon", "missile", "radar", "radar2", "gpr"]

static func starter() -> Array:
	var p := []
	for x in range(-3, 4):
		p.append({"t": "frame", "x": x, "y": 0, "rot": 0})
	p.append_array([
		{"t": "cockpit", "x": 2, "y": 1, "rot": 0}, {"t": "engine", "x": -2, "y": 1, "rot": 0},
		{"t": "cargo", "x": -1, "y": 1, "rot": 0}, {"t": "wedge", "x": 3, "y": 1, "rot": 0},
		{"t": "wheel", "x": -3, "y": -1, "rot": 0}, {"t": "wheel", "x": 3, "y": -1, "rot": 0},
	])
	return p

## expands a part list into the physics description the sim core expects
static func to_sim(parts: Array) -> Array:
	var out := []
	for p in parts:
		var d: Dictionary = DEFS[p.t]
		out.append({"t": p.t, "x": p.x, "y": p.y, "rot": p.get("rot", 0), "mass": d.mass, "hp": d.hp,
			"wheel_r": d.get("wheel_r", 0.0), "grip": d.get("grip", 1.6), "torque": d.get("torque", 0.0), "shape": d.get("shape", "box"),
			"thrust": d.get("thrust", 0.0), "lift": d.get("lift", 0.0), "hover": d.get("hover", false), "piston": d.get("piston", false), "winch": d.get("winch", false)})
	return out

## parts that stay attached after damage: the cockpit's connected group plus wheels hanging under it
static func prune(parts: Array) -> Array:
	var solid := {}
	var cockpit = null
	for p in parts:
		if not DEFS[p.t].has("wheel_r"):
			solid[Vector2i(p.x, p.y)] = true
			if p.t == "cockpit":
				cockpit = Vector2i(p.x, p.y)
	if cockpit == null:
		return []
	var seen := {cockpit: true}
	var stack := [cockpit]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if solid.has(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	var out := []
	for p in parts:
		var key := Vector2i(p.x, p.y + 1) if DEFS[p.t].has("wheel_r") else Vector2i(p.x, p.y)
		if seen.has(key):
			out.append(p)
	return out

## every non-wheel part must connect to the cockpit; every wheel needs a part directly above it
static func connected_ok(parts: Array) -> bool:
	var solid := {}
	var cockpit = null
	for p in parts:
		if DEFS[p.t].has("wheel_r"):
			continue
		solid[Vector2i(p.x, p.y)] = p
		if p.t == "cockpit":
			cockpit = p
	if cockpit == null:
		return false
	var seen := {Vector2i(cockpit.x, cockpit.y): true}
	var stack := [Vector2i(cockpit.x, cockpit.y)]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if solid.has(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	if seen.size() != solid.size():
		return false
	for p in parts:
		if DEFS[p.t].has("wheel_r") and not solid.has(Vector2i(p.x, p.y + 1)):
			return false
	return true
