class_name Parts
## Rig parts come from the content catalog (data/parts.json, 999 parts). Each catalog subfamily is mapped to a
## game behaviour ("role"); subfamilies without one stay out of the build menu until they get one.
## Part instances on a rig are {"t": catalog id, "x", "y" (bottom-left cell), "rot", "hp_left", ...};
## a part covers footprint w x h cells (swapped when rotated a quarter turn).

const PG := 0.5
## catalog -> game scaling (one place to tune balance)
const HP_SCALE := 0.12          # catalog HP 72 (scrap block) -> 8.6, matching the damage model
const WHEEL_HP_MULT := 4.0      # salvage wheel r0.5: 65 -> 31 HP (the slice wheel had 40)
const TORQUE_SCALE := 3.0       # catalog engine torque -> wheel drive torque
const GRIP_SCALE := 2.6         # catalog grip_dirt 0.6 -> tyre friction 1.56
const WINCH_SCALE := 3.0        # catalog pull_kn -> newtons x 1000 x this
const PISTON_SCALE := 6.0
const RANGE_SCALE := 0.055      # weapon range_m -> metres on screen
const DMG_SCALE := 0.075        # catalog damage -> game damage (mg_light: 60 dps -> 4.5)
const RADAR_SCALE := 3.0        # radar range_m -> minimap metres
const GPR_SCALE := 0.7          # ore scanner depth_m -> reveal radius
const JOINT_TORQUE_SCALE := 3.0 # hinge/rotator max_torque_nm -> motor torque

const ROLE := {
	"block": "struct", "plate": "struct", "half": "struct", "wedge": "struct", "slope_1_2": "struct", "slope_1_3": "struct",
	"quarter_round": "struct", "inverted_corner": "struct", "hex": "struct", "panel": "struct", "girder": "struct", "truss": "struct",
	"armor": "struct", "glass": "struct", "ramp": "struct", "dozer_blade": "digger", "suspension_strut": "struct", "coupler": "struct",
	"cockpit": "cockpit", "habitation": "struct",
	"wheel": "wheel", "hub_motor": "wheel", "bogie": "wheel",
	"engine": "engine", "electric_engine": "emotor", "generator": "generator", "battery": "battery", "fuel_tank": "fuel_tank", "solar": "solar",
	"machine": "machine", "research": "lab", "storage": "storage", "hopper": "storage",
	"winch": "winch", "piston": "piston", "hydraulic_cylinder": "piston", "drill": "drill", "digging_beam": "drill", "tunnel_boring_head": "drill",
	"mining_laser": "drill", "extractor": "pump", "fluid_tank": "fluid_tank", "radar": "radar", "ore_scanner": "gpr", "dock": "dronebay",
	"hinge": "joint", "rotator": "joint", "rope": "joint", "chain": "joint", "spring": "joint",
	"excavator_boom": "struct", "crane": "struct", "excavator_bucket": "digger", "grabber": "grab", "magnet": "grab",
	"logic": "logic", "sensor": "logic", "input": "logic", "output": "logic", "lidar": "logic",
	"stabilizer": "gyro", "wing": "wing", "conveyor": "conveyor", "mine": "mine_layer", "countermeasure": "smoke",
	"track": "track", "track_sprocket": "wheel", "propeller": "thruster", "ski": "struct", "repair": "repair",
	"jet": "thruster", "ducted_fan": "thruster", "rocket": "thruster", "rotor": "rotor", "hover_pad": "hover",
	"gun": "weapon", "autocannon": "weapon", "cannon": "weapon", "missile": "weapon", "artillery": "weapon", "laser": "weapon",
	"flamer": "weapon", "flak": "weapon", "railgun": "weapon",
}
const FAMILY_COLOR := {
	"structural": Color("7d858a"), "crew": Color("c27a2e"), "mobility": Color("181615"), "power": Color("3a3634"),
	"industry": Color("4a5a50"), "tool": Color("8a6a3a"), "joint": Color("6b6f73"), "sensor_logic": Color("3a4a50"),
	"weapon": Color("4a4f52"), "drone": Color("3a4048"),
}
const TIER_TINT := {1: Color("8a7060"), 2: Color("7d858a"), 3: Color("9aa4aa"), 4: Color("4a4f58"), 5: Color("8a60c0")}
const CATEGORIES := ["structural", "mobility", "power", "industry", "tool", "weapon", "sensor_logic", "crew", "joint", "drone"]

static var _defs := {}

## game definition for a catalog part: the fields the sim, combat and economy use
static func def(t: String) -> Dictionary:
	if _defs.has(t):
		return _defs[t]
	Catalog.ensure()
	var c: Dictionary = Catalog.parts.get(t, {})
	if c.is_empty():
		return {"name": t, "mass": 50.0, "hp": 5.0, "cost": {}, "color": Color.MAGENTA, "w": 1, "h": 1, "role": "struct"}
	var st: Dictionary = c.stats
	var role: String = ROLE.get(c.subfamily, "")
	if c.subfamily == "crane" and String(t).contains("hook"):
		role = "grab"
	if role == "logic" and not (Logic.is_logic(t) or Logic.is_sensor(t)):
		role = ""   # programmable controllers (IronScript) are not supported yet
	var col: Color = FAMILY_COLOR.get(c.family, Color("7d858a"))
	if c.family == "structural":
		col = TIER_TINT.get(int(c.tier), col)
	var d := {
		"id": t, "name": c.name, "family": c.family, "sub": c.subfamily, "tier": int(c.tier), "role": role,
		"mass": float(c.mass_kg), "hp": maxf(2.0, float(c.hp) * HP_SCALE), "cost": c.recipe_inputs,
		"color": col, "w": int(c.footprint.w), "h": int(c.footprint.h), "power_kw": float(c.get("power_kw", 0.0)),
		"unlock": c.unlock, "stats": st, "desc": c.get("description", ""),
	}
	match c.subfamily:
		"wedge", "slope_1_2", "slope_1_3", "ramp": d["shape"] = "wedge"
		"panel": d["sensor"] = true
	if c.subfamily == "ski":
		d["fric"] = 0.05
	if c.subfamily == "half" or c.subfamily == "plate" or c.subfamily == "ski" or (c.subfamily == "armor" and float(st.get("fill", 1.0)) <= 0.5):
		d["shape"] = "half"
	match role:
		"cockpit":
			d["hp"] = 999.0
		"track":
			# a track runs on a chain of road wheels under its footprint
			d["hp"] = float(c.hp) * HP_SCALE * WHEEL_HP_MULT * 0.5
			d["wheel_r"] = minf(int(c.footprint.h) * PG * 0.5, 0.5) * 0.95
			d["track_n"] = maxi(2, int(round(float(st.get("length_m", 2.0)) / 0.7)) + 1)
			d["grip"] = float(st.get("grip_dirt", 1.0)) * GRIP_SCALE * 1.15
			d["max_load"] = float(st.get("max_load_kg", 6000.0))
		"wheel":
			d["hp"] = float(c.hp) * HP_SCALE * WHEEL_HP_MULT  # wheels soak up ground impacts all day
			d["wheel_r"] = float(st.get("radius_m", int(c.footprint.h) * PG * 0.45))
			d["grip"] = float(st.get("grip_dirt", 0.8)) * GRIP_SCALE
			d["max_load"] = float(st.get("max_load_kg", st.get("load_kg", 500.0)))
			if st.has("torque_nm"):
				d["torque"] = float(st.torque_nm) * TORQUE_SCALE
		"engine", "emotor":
			d["torque"] = float(st.get("torque_nm", 0.0)) * TORQUE_SCALE
			d["fuel"] = String(st.get("fuel", "")).split("|", false)
			d["fuel_per_s"] = float(st.get("fuel_kg_min", 0.0)) / 60.0
		"generator":
			d["fuel"] = String(st.get("fuel", "")).split("|", false)
			d["fuel_per_s"] = float(st.get("fuel_l_min", st.get("fuel_kg_min", 0.1))) / 60.0
		"winch":
			d["winch"] = true
			d["pull"] = float(st.get("pull_kn", 7.0)) * 1000.0 * WINCH_SCALE
			d["reel"] = float(st.get("reel_speed_m_s", 0.7)) * 2.0
			d["reach"] = float(st.get("reel_length_m", 20.0))
		"piston":
			d["piston"] = true
			d["stroke"] = clampf(float(st.get("stroke_m", 0.5)) * 2.0, 0.4, 3.0)
			d["pforce"] = float(st.get("force_kn", 8.0)) * 1000.0 * PISTON_SCALE
		"thruster":
			d["thrust"] = float(st.get("thrust_kn", st.get("static_thrust_kn", 4.0))) * 1000.0
		"joint":
			match c.subfamily:
				"hinge":
					d["jtype"] = "hinge"
					var rg: Array = st.get("range_deg", [-90, 90])
					d["jlo"] = deg_to_rad(float(rg[0]))
					d["jhi"] = deg_to_rad(float(rg[1]))
					d["jspeed"] = deg_to_rad(float(st.get("speed_deg_s", 45.0)))
					d["jtorque"] = float(st.get("max_torque_nm", 1000.0)) * JOINT_TORQUE_SCALE
				"rotator":
					d["jtype"] = "rotator"
					d["jspeed"] = float(st.get("max_rpm", 20.0)) * TAU / 60.0
					d["jtorque"] = float(st.get("max_torque_nm", 1000.0)) * JOINT_TORQUE_SCALE
				"rope", "chain":
					d["jtype"] = "rope"
					d["jlen"] = float(st.get("length_m", 5.0))
				"spring":
					d["jtype"] = "spring"
					d["jk"] = float(st.get("stiffness_kn_m", 10.0)) * 1000.0
		"conveyor":
			d["belt"] = float(st.get("items_per_s", 7.5)) * 0.2   # m/s of belt
		"mine_layer":
			d["ammo"] = String(st.get("ammo", "land_mine"))
			d["mine_dmg"] = float(st.get("damage", 1200.0)) * DMG_SCALE / 10.0
			d["arm_s"] = float(st.get("arm_delay_s", 3.0))
		"smoke":
			d["ammo"] = String(st.get("ammo", "smoke_canister"))
			d["cloud_s"] = float(st.get("cloud_s", 20.0))
		"wing":
			d["wing_area"] = float(st.get("area_m2", 1.0))
			d["wing_cl"] = float(st.get("lift_coeff", 1.0))
			d["flap"] = bool(st.get("control_surface", false))
		"gyro":
			d["gyro_torque"] = float(st.get("torque_nm", 2000.0)) * JOINT_TORQUE_SCALE
		"digger":
			d["dig_tier"] = float(st.get("max_hardness", 1))
			d["dozer"] = c.subfamily == "dozer_blade"
			d["dig_r"] = 0.5 if d.dozer else clampf(float(st.get("capacity_m3", 0.25)) * 1.6 + 0.2, 0.3, 0.9)
		"grab":
			d["grab_kg"] = float(st.get("rated_kg", st.get("grip_kg", st.get("hold_kg", 500.0))))
			d["grab_range"] = float(st.get("range_m", st.get("jaw_open_m", 0.6)))
			d["ferrous"] = bool(st.get("ferrous_only", false))
		"repair":
			d["repair_hp_s"] = float(st.get("repair_hp_s", 10.0)) * HP_SCALE
			d["repair_item"] = String(st.get("consumes", "steel_plate"))
		"rotor":
			d["lift"] = float(st.get("lift_kn", 7.0)) * 1000.0
		"hover":
			d["hover"] = true
		"radar":
			d["radar"] = float(st.get("range_m", 200.0)) * RADAR_SCALE
		"gpr":
			d["gpr"] = float(st.get("depth_m", 20.0)) * GPR_SCALE
		"drill":
			d["drill_tier"] = float(st.get("max_hardness", 2))
			d["drill_rate"] = float(st.get("dig_rate_m3_min", st.get("advance_m_min", 0.4)))
			d["drill_reach"] = 1.2 + float(st.get("reach_m", st.get("length_m", 1.0))) * 1.2
		"weapon":
			d["weapon"] = weapon_stats(c.subfamily, st)
	_defs[t] = d
	return d

## catalog weapon stats -> combat parameters (range on screen, cooldown, damage per shot, projectile, ammo item)
static func weapon_stats(sub: String, st: Dictionary) -> Dictionary:
	var cool: float = 60.0 / float(st.rpm) if st.has("rpm") else float(st.get("reload_s", 2.0))
	if sub == "missile":
		cool = 2.8
	var dmg: float
	if st.has("dps"):
		dmg = float(st.dps) * cool * DMG_SCALE
	else:
		dmg = float(st.get("damage", st.get("damage_each", 100.0))) * DMG_SCALE / 10.0
	var w := {"range": clampf(float(st.get("range_m", 400.0)) * RANGE_SCALE, 12.0, 45.0), "cool": maxf(0.1, cool),
		"dmg": maxf(0.5, dmg), "spd": 34.0, "life": 1.2, "ammo": String(st.get("ammo", "")).split("|", false)}
	w["rounds"] = int(st.get("rounds_per_ammo", st.get("salvo", 1)))
	match sub:
		"cannon", "artillery", "railgun":
			w.spd = 42.0
			w["big"] = true
		"missile":
			w.spd = 15.0
			w.life = 3.5
			w["homing"] = true
		"flamer":
			w.spd = 14.0
			w.life = 0.6
	if w.ammo.size() > 0:
		w.ammo = w.ammo[0]
	else:
		w.ammo = ""
	return w

static func has_role(t: String) -> bool:
	return def(t).role != ""

## wheels and tracks hang under the rig rather than joining it at a side
static func is_wheel(t: String) -> bool:
	return def(t).role == "wheel" or def(t).role == "track"

## footprint as placed (quarter turns swap width and height)
static func dims(p: Dictionary) -> Vector2i:
	var d := def(p.t)
	return Vector2i(d.h, d.w) if int(p.get("rot", 0)) % 2 == 1 and not is_wheel(p.t) else Vector2i(d.w, d.h)

static func cells(p: Dictionary) -> Array:
	var s := dims(p)
	var out := []
	for i in s.x:
		for j in s.y:
			out.append(Vector2i(p.x + i, p.y + j))
	return out

## centre of the part in rig-local metres
static func center(p: Dictionary) -> Vector2:
	var s := dims(p)
	return Vector2((p.x + (s.x - 1) * 0.5) * PG, (p.y + (s.y - 1) * 0.5) * PG)

## the rig a new game starts with: scrap you could have pulled out of a wreck
static func starter() -> Array:
	return [
		{"t": "plate_4x1_scrap", "x": -4, "y": 0, "rot": 0}, {"t": "plate_4x1_scrap", "x": 0, "y": 0, "rot": 0},
		{"t": "crate_s_scrap", "x": -4, "y": 1, "rot": 0}, {"t": "steam_engine_s", "x": -2, "y": 1, "rot": 0},
		{"t": "mg_light", "x": 0, "y": 1, "rot": 0}, {"t": "crew_open_seat", "x": 2, "y": 1, "rot": 0},
		{"t": "wedge_1x1_scrap", "x": 3, "y": 1, "rot": 0},
		{"t": "wheel_salvage_r50", "x": -4, "y": -2, "rot": 0}, {"t": "wheel_salvage_r50", "x": 2, "y": -2, "rot": 0},
	]

## expands a part list into the physics description the sim core expects
## multi-body rigs: walk the joined parts from the cockpit; leaving a joint part through any side other than the
## one it was reached from starts that joint's child body. Returns {"body": [per part], "jchild": {part: body},
## "janchor": {part: child-side anchor in rig-local metres}, "channel": {part: actuator channel 1..}}
static func assign_bodies(parts: Array) -> Dictionary:
	Catalog.ensure()
	var owner := {}
	for i in parts.size():
		if is_wheel(parts[i].t):
			continue
		for c in cells(parts[i]):
			owner[c] = i
	var body := []
	body.resize(parts.size())
	body.fill(-1)
	var entry := {}
	var jchild := {}
	var janchor := {}
	var start := -1
	for i in parts.size():
		if def(parts[i].t).role == "cockpit":
			start = i
	var nb := 1
	if start >= 0:
		body[start] = 0
		var stack := [start]
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var p: Dictionary = parts[i]
			var is_joint: bool = def(p.t).role == "joint"
			for c in cells(p):
				for dname in DIRS:
					var n: Vector2i = c + DIRS[dname]
					if not owner.has(n) or owner[n] == i:
						continue
					var j: int = owner[n]
					if body[j] >= 0:
						continue
					if side_type(p, dname) in NO_JOINT or side_type(parts[j], _opposite(dname)) in NO_JOINT:
						continue
					var b: int = body[i]
					if is_joint and _edge_dir(p, n) != entry.get(i, ""):
						if not jchild.has(i):
							jchild[i] = nb
							janchor[i] = center(parts[j])
							nb += 1
						b = jchild[i]
					body[j] = b
					entry[j] = _opposite(dname)
					stack.append(j)
	# wheels ride on the body of the part above them
	for i in parts.size():
		var p: Dictionary = parts[i]
		if not is_wheel(p.t):
			continue
		var s := dims(p)
		for k in s.x:
			var above := Vector2i(p.x + k, p.y + s.y)
			if owner.has(above) and body[owner[above]] >= 0:
				body[i] = body[owner[above]]
				break
	var channel := {}
	var ch := 0
	for i in parts.size():
		var d := def(parts[i].t)
		if d.get("piston", false) or (d.role == "joint" and d.get("jtype", "") in ["hinge", "rotator"]):
			ch += 1
			channel[i] = ch
	for i in body.size():
		if body[i] < 0:
			body[i] = 0
	return {"body": body, "jchild": jchild, "janchor": janchor, "channel": channel}

## each entry carries "src" (index into parts); a track expands into several road-wheel entries
static func to_sim(parts: Array) -> Array:
	var out := []
	var ab := assign_bodies(parts)
	for i in parts.size():
		var p: Dictionary = parts[i]
		var d := def(p.t)
		var s := dims(p)
		var c := center(p)
		var e := {"t": p.t, "x": p.x, "y": p.y, "rot": p.get("rot", 0), "mass": d.mass, "hp": d.hp, "src": i,
			"wheel_r": d.get("wheel_r", 0.0), "grip": d.get("grip", 1.6), "torque": d.get("torque", 0.0),
			"shape": d.get("shape", "box"), "thrust": d.get("thrust", 0.0), "lift": d.get("lift", 0.0), "hover": d.get("hover", false),
			"piston": d.get("piston", false), "winch": d.get("winch", false), "sensor": d.get("sensor", false), "fric": d.get("fric", 0.6),
			"cx": c.x, "cy": c.y, "hw": s.x * PG / 2.0, "hh": s.y * PG / 2.0, "uw": d.w * PG / 2.0, "uh": d.h * PG / 2.0,
			"pull": d.get("pull", 60000.0), "reel": d.get("reel", 3.2), "stroke": d.get("stroke", 1.6), "pforce": d.get("pforce", 70000.0),
			"body": ab.body[i], "channel": ab.channel.get(i, 0),
			"wing_area": d.get("wing_area", 0.0), "wing_cl": d.get("wing_cl", 0.0), "flap": d.get("flap", false), "gyro_torque": d.get("gyro_torque", 0.0),
			"belt": d.get("belt", 0.0) * (-1.0 if int(p.get("rot", 0)) == 2 else 1.0)}
		if ab.jchild.has(i):
			e["jchild"] = ab.jchild[i]
			e["janchor"] = ab.janchor[i]
			for k in ["jtype", "jlo", "jhi", "jspeed", "jtorque", "jlen", "jk"]:
				if d.has(k):
					e[k] = d[k]
		if d.role == "track":
			var n: int = d.track_n
			var r: float = d.wheel_r
			var left: float = p.x * PG - 0.25 + r
			var right: float = (p.x + s.x) * PG - 0.25 - r
			var y: float = p.y * PG - 0.25 + r
			for k in n:
				var w: Dictionary = e.duplicate()
				w.cx = lerpf(left, right, float(k) / float(n - 1))
				w.cy = y
				w.mass = d.mass / n
				out.append(w)
			continue
		out.append(e)
	return out

static func _solid_cells(parts: Array) -> Dictionary:
	var solid := {}
	for p in parts:
		if is_wheel(p.t):
			continue
		for c in cells(p):
			solid[c] = p
	return solid

## a wheel needs a solid cell directly above its footprint
static func _wheel_supported(p: Dictionary, solid: Dictionary) -> bool:
	var s := dims(p)
	for i in s.x:
		if solid.has(Vector2i(p.x + i, p.y + s.y)):
			return true
	return false

## catalog attach sides: which side types take a structural joint, and which must stay open
const NO_JOINT := ["", "exhaust_clear", "tool_tip", "armor_face", "ground"]
const KEEP_CLEAR := ["exhaust_clear", "tool_tip"]
const DIRS := {"N": Vector2i(0, 1), "E": Vector2i(1, 0), "S": Vector2i(0, -1), "W": Vector2i(-1, 0)}
const CW := ["N", "E", "S", "W"]

## the catalog side type facing world direction `dir` ("N"/"E"/"S"/"W"), allowing for quarter turns (clockwise)
static func side_type(p: Dictionary, dir: String) -> String:
	var c: Dictionary = Catalog.parts.get(p.t, {})
	var at: Dictionary = c.get("attach", {})
	if at.is_empty():
		return "struct"
	var r: int = int(p.get("rot", 0)) % 4
	var side: String = CW[(CW.find(dir) - r + 4) % 4]
	return at.get(side, "")

static func _opposite(dir: String) -> String:
	return CW[(CW.find(dir) + 2) % 4]

## which side of part p the cell c sits on, if it is just outside p's footprint (else "")
static func _edge_dir(p: Dictionary, c: Vector2i) -> String:
	var s := dims(p)
	if c.x >= p.x and c.x < p.x + s.x:
		if c.y == p.y + s.y:
			return "N"
		if c.y == p.y - 1:
			return "S"
	if c.y >= p.y and c.y < p.y + s.y:
		if c.x == p.x + s.x:
			return "E"
		if c.x == p.x - 1:
			return "W"
	return ""

static func _reachable(parts: Array) -> Dictionary:
	Catalog.ensure()
	var owner := {}
	for i in parts.size():
		if is_wheel(parts[i].t):
			continue
		for c in cells(parts[i]):
			owner[c] = i
	var start := -1
	for i in parts.size():
		if def(parts[i].t).role == "cockpit":
			start = i
	if start < 0:
		return {}
	# flood over parts: two parts are joined across a shared edge when both facing sides take a joint
	var seen_part := {start: true}
	var stack := [start]
	while not stack.is_empty():
		var i: int = stack.pop_back()
		var p: Dictionary = parts[i]
		for c in cells(p):
			for dname in DIRS:
				var n: Vector2i = c + DIRS[dname]
				if not owner.has(n) or owner[n] == i or seen_part.has(owner[n]):
					continue
				var q: Dictionary = parts[owner[n]]
				if side_type(p, dname) in NO_JOINT or side_type(q, _opposite(dname)) in NO_JOINT:
					continue
				seen_part[owner[n]] = true
				stack.append(owner[n])
	var seen := {}
	for i in seen_part:
		for c in cells(parts[i]):
			seen[c] = true
	return seen

## exhausts and drill tips need the cell in front of them empty; returns the offending part name or ""
static func blocked_face(parts: Array) -> String:
	var owner := {}
	for i in parts.size():
		for c in cells(parts[i]):
			owner[c] = i
	for i in parts.size():
		var p: Dictionary = parts[i]
		for dname in DIRS:
			if not side_type(p, dname) in KEEP_CLEAR:
				continue
			for c in cells(p):
				var n: Vector2i = c + DIRS[dname]
				if owner.has(n) and owner[n] != i and _edge_dir(p, n) == dname:
					return def(p.t).name
	return ""

## parts that stay attached after damage: everything connected to the cockpit plus wheels hanging under it
static func prune(parts: Array) -> Array:
	var seen := _reachable(parts)
	if seen.is_empty():
		return []
	var out := []
	for p in parts:
		if is_wheel(p.t):
			if _wheel_supported(p, seen):
				out.append(p)
		elif seen.has(cells(p)[0]):
			out.append(p)
	return out

## every non-wheel part must connect to the cockpit, no cells may overlap, and every wheel needs a part above it
static func connected_ok(parts: Array) -> bool:
	var used := {}
	for p in parts:
		for c in cells(p):
			if used.has(c):
				return false
			used[c] = true
	var seen := _reachable(parts)
	if seen.is_empty():
		return false
	var solid := _solid_cells(parts)
	if seen.size() != solid.size():
		return false
	if blocked_face(parts) != "":
		return false
	for p in parts:
		if is_wheel(p.t) and not _wheel_supported(p, solid):
			return false
	return true

## index of the part covering a cell, or -1
static func part_at(parts: Array, c: Vector2i) -> int:
	for i in parts.size():
		if cells(parts[i]).has(c):
			return i
	return -1
