class_name Parts
## Part catalog for the vertical slice. Values match the browser prototype's tuning.
## Production loads the full catalog from data/parts.json (999 parts) through the same fields.

const DEFS := {
	"frame":    {"name": "Frame",     "mass": 60.0,  "hp": 8.0,  "cost": {"iron": 5},              "color": Color("7d858a")},
	"plate":    {"name": "Light plate","mass": 25.0, "hp": 5.0,  "cost": {"iron": 3},              "color": Color("8d959a"), "shape": "half"},
	"wedge":    {"name": "Wedge",     "mass": 40.0,  "hp": 8.0,  "cost": {"iron": 5},              "color": Color("7d858a"), "shape": "wedge", "rotates": true},
	"armor":    {"name": "Armor",     "mass": 170.0, "hp": 24.0, "cost": {"iron": 13},             "color": Color("565d62")},
	"cockpit":  {"name": "Cockpit",   "mass": 150.0, "hp": 999.0, "cost": {},                      "color": Color("c27a2e")},
	"engine":   {"name": "Engine",    "mass": 260.0, "hp": 12.0, "cost": {"iron": 15, "copper": 8},"color": Color("3a3634"), "torque": 4200.0},
	"cargo":    {"name": "Cargo bay", "mass": 80.0,  "hp": 8.0,  "cost": {"iron": 10},             "color": Color("3f6f6a")},
	"wheel":    {"name": "Wheel",     "mass": 45.0,  "hp": 40.0, "cost": {"iron": 8, "copper": 3}, "color": Color("181615"), "wheel_r": 0.45, "grip": 1.6},
	"bigwheel": {"name": "Big wheel", "mass": 120.0, "hp": 48.0, "cost": {"iron": 15, "copper": 5},"color": Color("181615"), "wheel_r": 0.75, "grip": 1.6},
	"treadwheel":{"name": "Tread wheel","mass": 75.0,"hp": 40.0, "cost": {"iron": 10, "copper": 5},"color": Color("181615"), "wheel_r": 0.55, "grip": 2.4},
}
const BUILD_LIST := ["frame", "plate", "wedge", "armor", "wheel", "bigwheel", "treadwheel", "engine", "cargo"]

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
			"wheel_r": d.get("wheel_r", 0.0), "grip": d.get("grip", 1.6), "torque": d.get("torque", 0.0), "shape": d.get("shape", "box")})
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
