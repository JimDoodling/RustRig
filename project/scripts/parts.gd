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
const ROCKET_VOLLEY := 6         # rockets per volley
const ROCKET_GAP := 0.12          # seconds between rockets inside a volley
const ROCKET_COOL := 5.0          # seconds from one volley to the next
const RADAR_SCALE := 3.0        # radar range_m -> minimap metres
const GPR_SCALE := 0.7          # ore scanner depth_m -> reveal radius
const JOINT_TORQUE_SCALE := 3.0 # hinge/rotator max_torque_nm -> motor torque
const FLOAT_SCALE := 1.5        # buoyancy tank displacement_kg -> kg of lift in the water (other parts float on area)
const WATER_THRUST_SCALE := 2.0 # screw / paddle water_thrust_kn -> newtons x 1000 x this

const ROLE := {
	"chassis": "struct", "block": "struct", "plate": "struct", "half": "struct", "wedge": "struct", "slope_1_2": "struct", "slope_1_3": "struct",
	"quarter_round": "struct", "inverted_corner": "struct", "hex": "struct", "panel": "struct", "girder": "struct", "truss": "struct",
	"armor": "struct", "glass": "struct", "ramp": "struct", "dozer_blade": "digger", "suspension_strut": "struct", "coupler": "joint",
	"cockpit": "cockpit", "habitation": "struct",
	"wheel": "wheel", "hub_motor": "wheel", "bogie": "wheel",
	"engine": "engine", "electric_engine": "emotor", "generator": "generator", "battery": "battery", "fuel_tank": "fuel_tank", "solar": "solar",
	"machine": "machine", "research": "lab", "storage": "storage", "hopper": "storage",
	"winch": "winch", "piston": "piston", "hydraulic_cylinder": "piston", "drill": "drill", "digging_beam": "drill", "tunnel_boring_head": "drill",
	"mining_laser": "drill", "extractor": "pump", "fluid_tank": "fluid_tank", "radar": "radar", "ore_scanner": "gpr", "dock": "dronebay",
	"light": "light", "hinge": "joint", "rotator": "joint", "rope": "joint", "chain": "joint", "spring": "joint",
	"excavator_boom": "struct", "crane": "struct", "excavator_bucket": "digger", "grabber": "grab", "magnet": "grab",
	"logic": "logic", "sensor": "logic", "input": "logic", "output": "logic", "lidar": "logic",
	"stabilizer": "gyro", "wing": "wing", "conveyor": "conveyor", "mine": "mine_layer", "countermeasure": "smoke",
	"track": "track", "track_sprocket": "wheel", "propeller": "thruster", "ski": "struct", "repair": "repair",
	"jet": "thruster", "ducted_fan": "thruster", "rocket": "thruster", "rotor": "rotor", "hover_pad": "hover",
	"gun": "weapon", "autocannon": "weapon", "cannon": "weapon", "missile": "weapon", "artillery": "weapon", "laser": "weapon",
	"flamer": "weapon", "flak": "weapon", "railgun": "weapon",
	"capacitor": "battery", "nuclear": "reactor", "fusion": "reactor", "anchor": "anchor", "outrigger": "anchor",
	"shield": "shield", "comms": "comms", "exotic": "emp", "decoupler": "decoupler", "inserter": "feeder", "pipe": "feeder",
	"buoyancy_tank": "float", "water_drive": "water_drive", "gearbox": "gearbox", "transfer_case": "gearbox",
	"walker_joint": "leg", "leg_segment": "leg_seg", "foot": "foot",
	"docking_clamp": "grab", "tractor_beam": "tractor", "bridge": "bridge", "bucket_wheel": "digger", "drill_track": "track",
	"camera": "radar", "lander_leg": "anchor",
	"frame": "drone_frame", "module": "drone_mod", "brain": "drone_brain", "market": "market",
}
const FAMILY_COLOR := {
	# dust, rust, grime and oil: every family sits in the same weathered range
	"structural": Color("7a7268"), "crew": Color("9a5a30"), "mobility": Color("1c1916"), "power": Color("3a3430"),
	"industry": Color("55503e"), "tool": Color("7e6040"), "joint": Color("66605a"), "sensor_logic": Color("44463e"),
	"weapon": Color("4a4640"), "drone": Color("48443e"),
}
const TIER_TINT := {1: Color("86684e"), 2: Color("76706a"), 3: Color("948e84"), 4: Color("4e4a46"), 5: Color("6e5a6a")}
## "painted" is the build-test tab: every part with painted art (Catalog art parts), whatever it does
const CATEGORIES := ["structural", "mobility", "power", "industry", "storage", "tool", "weapon", "sensor_logic", "lights", "crew", "steering", "joint", "drone", "painted", "weld", "decor"]

## the Weld tab, weld parts: painted panels (doors, hoods, plates, signs, spikes, beams ...) that weld on anywhere over the rig,
## at any angle, off the grid, plus every weapon and light, which mount the same way and still work (guns aim and
## fire from where they sit, lamps shine the way they face). They take no grid cells, but they are real metal:
## their weight rides on the part under them, a front-layer one takes a bullet before the part behind it (its armour
## rating cuts the damage), and enough hits shoot it off the rig.
static func weldable(t: String) -> bool:
	if is_controls(t):
		return true
	var role: String = def(t).get("role", "")
	if role == "weapon" or role == "light":
		return true
	if not t.begins_with("pp_") or t.begins_with("pp_frame") or t.begins_with("pp_wheel") or t.begins_with("pp_cab"):
		return false
	return painted_group(t) == "Structure" and t.find("apc") < 0

## a weld part's drawn (and picked) size in cells: its real size (stats.size_m) for small things like clutter and
## steering wheels, else its footprint
static func weld_size(t: String) -> Vector2:
	var d := def(t)
	var sm = d.get("stats", {}).get("size_m", null)
	if sm is Array and sm.size() == 2:
		return Vector2(float(sm[0]), float(sm[1])) / PG
	# a painted grid part set down freely (a car body, a cab): the size of its painting, which overhangs its footprint
	var ar = d.get("stats", {}).get("art_rect", null)
	if ar is Array and ar.size() == 4 and not d.get("stats", {}).has("gun_rig") and not d.has("wheel_r"):
		return Vector2(float(ar[2]), float(ar[3]))
	return Vector2(d.w, d.h)

## seats and clutter: weld-on things for sitting on and decorating the rig (the build menu's Decor tab)
static func is_decor(t: String) -> bool:
	var st: Dictionary = def(t).get("stats", {})
	return st.get("clutter", false) or st.get("seat", false)

## how an item seats the driver, from its own data (editable per item in the Asset Studio's Seat box):
## {seat: bool, pose: "upright"|"recline", offset: Vector2 m (nudges where the hips sit), behind: bool (the driver is
## drawn behind the seat's art, stats.seat_layer "behind", for seats whose sides wrap round him), open: bool (a painted
## open-topped car body, stats.seat_open, that shows him sat in it: a jeep tub)}. Without the keys: a crew
## cockpit or seat is a seat; crates, stools, chairs and open seats sit upright, bucket seats and cabs recline
static func seat_info(t: String) -> Dictionary:
	var d := def(t)
	var st: Dictionary = d.get("stats", {})
	var is_seat: bool = bool(st.get("seat", d.get("role", "") == "cockpit"))
	var up: bool = t == "crew_open_seat" or t == "crew_gunner_seat" or "crate" in t or "stool" in t
	var pose := String(st.get("seat_pose", "upright" if up else "recline"))
	var off = st.get("seat_offset", [0, 0])
	var o := Vector2(float(off[0]), float(off[1])) if off is Array and off.size() == 2 else Vector2.ZERO
	return {"seat": is_seat, "pose": pose, "offset": o, "behind": String(st.get("seat_layer", "front")) == "behind",
		"open": bool(st.get("seat_open", false)) and st.has("art")}

## weld-on only (body panels, steering, seats, clutter): never a grid part, so not in the grid tabs
## parts whose physics is built from grid cells (a track's road wheels along its footprint, joints and pistons
## between bodies, legs, drills and blades facing a cell): these still fit to the build grid; every other part goes on
## freely, anywhere on the rig, at any angle
static func grid_only(t: String) -> bool:
	return def(t).get("role", "") in ["track", "joint", "piston", "digger", "leg", "leg_seg", "foot"]

## the reach (cells) within which a free part counts as touching another: half of each one's larger side, plus a gap
static func weld_touch(a: String, b: String) -> float:
	var sa: Vector2 = weld_size(a)
	var sb: Vector2 = weld_size(b)
	return (maxf(sa.x, sa.y) + maxf(sb.x, sb.y)) * 0.5 + 0.6

## the part's painted art is signed off in the Asset Studio (or it has none): an unticked part doesn't drop as loot and
## isn't offered in the build menu (its art loads blank in the game)
static func art_signed(t: String) -> bool:
	var st: Dictionary = def(t).get("stats", {})
	for k in ["art"]:
		if st.has(k) and not Signoff.signed(String(st[k])):
			return false
	var g = st.get("gun_rig", null)
	if g is Dictionary:
		for k in ["art_mount", "art_gun", "art_hub"]:
			if g.has(k) and not Signoff.signed(String(g[k])):
				return false
	return true

static func weld_only(t: String) -> bool:
	var st: Dictionary = def(t).get("stats", {})
	return st.get("weld_only", false) or st.get("body_panel", false)

## steering: a steering wheel (wheeled rigs) or steering levers (tracked ones) are what drive a rig. They weld on
## anywhere (or sit in a grid cell); a rig without one is still a rig, it just can't be driven
static func is_controls(t: String) -> bool:
	return String(def(t).get("stats", {}).get("controls", "")) != ""

## the rig's controls: the first steering part among the welds, then the grid parts: {"weld": bool, "i": index} or {}
static func controls_of(parts: Array, welds: Array) -> Dictionary:
	for k in welds.size():
		if is_controls(String(welds[k].t)) and float(welds[k].get("hp_left", 1.0)) > 0.0:
			return {"weld": true, "i": k}
	for k in parts.size():
		if is_controls(String(parts[k].t)):
			return {"weld": false, "i": k}
	# a seat whose art has its own steering wheel in it drives the rig too (no second wheel needed)
	for k in welds.size():
		if seat_wheel(String(welds[k].t)) and float(welds[k].get("hp_left", 1.0)) > 0.0:
			return {"weld": true, "i": k, "seat": true}
	for k in parts.size():
		if seat_wheel(String(parts[k].t)):
			return {"weld": false, "i": k, "seat": true}
	return {}

## a seat with a steering wheel built into its art (the bucket seat and wheel, the roll-bar driver seat)
static func seat_wheel(t: String) -> bool:
	return bool(def(t).get("stats", {}).get("seat_wheel", false))

## a weld part that weighs on the rig and takes hits: every one that is still in the catalog
static func live_weld(wd: Dictionary) -> bool:
	return def(String(wd.get("t", ""))).get("role", "") != ""

## share of a hit a weld part's armour stops: its catalog armour (mm of plate) over 40, at most 60% (8 mm scrap
## plate stops a fifth, 24 mm steel three fifths); bare kit like a gun or a lamp stops none
static func weld_armor_cut(t: String) -> float:
	Catalog.ensure()
	return clampf(float(Catalog.parts.get(t, {}).get("armor", 0)) / 40.0, 0.0, 0.6)

## a free-mounted part (main.welds entry: x, y cell centre, a degrees, flip) or a grid part: its centre on the rig in
## metres, rig-local, y up
## a gun's turret pivot and barrel length in rig-local metres, the same the gun is drawn with (VehicleView): shots
## leave from pivot + barrel direction * length, the muzzle
static func gun_pivot(p: Dictionary) -> Array:
	var st: Dictionary = def(String(p.t)).get("stats", {})
	var off: Vector2 = gun_pivot_offset(st)
	var mz: float = float(st.get("w_muzzle", -1.0))
	if p.has("a"):
		return [mount_center(p) + off, mz if mz > 0.0 else 0.55]
	var r := rig_rect(p)
	if bool(p.get("flip", false)):
		off.x = -off.x
	var at := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * gun_pivot_h(String(p.t)))
	if st.has("gun_rig"):
		var g: Array = st.gun_rig.pivot   # a split painted gun turns where its art turns
		at = r.position + Vector2(float(g[0]), float(g[1])) * PG
		if bool(p.get("flip", false)):
			at.x = r.position.x + r.size.x - float(g[0]) * PG   # mirrored about the footprint, as it's drawn
	return [at + off, mz if mz > 0.0 else maxf(0.5, r.size.x * 0.45) + 0.05]

## the Asset Studio's pivot nudge for a gun (stats.w_pivot, metres, y up)
static func gun_pivot_offset(st: Dictionary) -> Vector2:
	var o = st.get("w_pivot", null)
	return Vector2(float(o[0]), float(o[1])) if o is Array and o.size() == 2 else Vector2.ZERO

## how high up its cell a grid gun pivots (0..1): most sit up top on their mount; the light machine gun rides low
## on a short pintle just off the deck (no tall post under it)
static func gun_pivot_h(t: String) -> float:
	return 0.32 if t == "mg_light" else 0.9

## the launch angle that lands a shot fired at speed v from `from` on `to` under gravity g (the flatter of the two
## arcs); straight at it when it is out of reach
static func ballistic_angle(from: Vector2, to: Vector2, v: float, g := 9.8) -> float:
	var d := to - from
	var x: float = absf(d.x)
	if x < 0.05:
		return d.angle()
	var v2: float = v * v
	var disc: float = v2 * v2 - g * (g * x * x + 2.0 * d.y * v2)
	if disc < 0.0:
		return Vector2(signf(d.x), 1.0).angle() if d.x != 0.0 else d.angle()   # out of range: 45 degrees, the longest throw
	var th: float = atan((v2 - sqrt(disc)) / (g * x))
	return th if d.x >= 0.0 else PI - th

static func mount_center(p: Dictionary) -> Vector2:
	if p.has("a"):
		return Vector2(float(p.x), float(p.y)) * PG
	return center(p)

## draw layers, back to front, for any part on a rig (its "layer"; 1 when missing): where a part starts out
const LAYERS := ["back", "body", "front", "top"]
const LAYER_DESC := ["behind the rig's parts", "with the rig's parts", "over the driver and the wheels", "over everything, someone walking past too"]

## draw order: every part on a rig has a number ("z", else from its layer and kind); higher is drawn later, in front.
## Bumping a part forward or back (main.bump_part) moves it just past the nearest part it overlaps. The rig is drawn
## in three passes and a part's z says which: under Z_WHEEL with the body, Z_WHEEL itself with the wheels (sunk in
## the mud), over it in the front pass (over the wheels, a driver in a cab and, past Z_WALKER, someone on foot)
const Z_BACK := -10.0
const Z_GRID := 0.0
const Z_WELD := 10.0
const Z_DRIVER := 15.0
const Z_WHEEL := 20.0
const Z_FRONT := 30.0
const Z_WALKER := 35.0
const Z_TOP := 40.0

static func zof(p: Dictionary, weld: bool) -> float:
	if p.get("z", null) != null:
		return float(p.z)
	if is_wheel(String(p.get("t", ""))):
		return Z_WHEEL
	match int(p.get("layer", 1)):
		0: return Z_BACK
		2: return Z_FRONT
		3: return Z_TOP
	return Z_WELD if weld else Z_GRID

## the Painted tab's sub-groups, in the order its group row shows them
const PAINTED_GROUPS := ["Bodies", "Wheels", "Structure", "Cargo", "Weapons", "Gear"]

## which Painted sub-group a painted part sits in, from the build category of the part it works like
static func painted_group(t: String) -> String:
	match category(t):
		"crew": return "Bodies"
		"mobility": return "Wheels"
		"structural": return "Structure"
		"storage": return "Cargo"
		"weapon": return "Weapons"
	return "Gear"

## build-menu category of a part: its catalog family, except that crates, hoppers and fluid tanks (catalog family
## "industry") get a Storage tab of their own so cargo space is easy to find
static func category(t: String) -> String:
	var d := def(t)
	if d.role == "storage" or d.role == "fluid_tank":
		return "storage"
	if d.role == "light":
		return "lights"
	return d.family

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
		role = ""   # a logic-family part the logic network has no model for stays out of the build menu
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
	if c.subfamily == "ski":
		d["shape"] = "half"   # a ski is a runner; every other part fills its whole cell so nothing leaves a gap
	match role:
		"cockpit":
			# seats and cabs can be shot out now (the driver is thrown clear); a cab's shell is tougher than its parts
			d["hp"] = maxf(60.0, float(c.hp) * HP_SCALE * 1.5)
		"track":
			# a track runs on a chain of road wheels under its footprint
			d["hp"] = float(c.hp) * HP_SCALE * WHEEL_HP_MULT * 0.5
			d["wheel_r"] = minf(int(c.footprint.h) * PG * 0.5, 0.5) * 0.95
			d["track_n"] = maxi(2, int(round(float(st.get("length_m", 2.0)) / 0.7)) + 1)
			d["grip"] = float(st.get("grip_dirt", 1.0)) * GRIP_SCALE * 1.15
			d["max_load"] = float(st.get("max_load_kg", 6000.0))
			d["flotation"] = 0.45   # a track spreads the load: it rides over soft ground
			var tty: Dictionary = DrivetrainProfile.tyre(t, "track")
			d["tread"] = tty.tread
			d["kinetic"] = tty.kinetic
			d["sink_res"] = tty.sink_res
		"wheel":
			d["hp"] = float(c.hp) * HP_SCALE * WHEEL_HP_MULT  # wheels soak up ground impacts all day
			d["wheel_r"] = float(st.get("radius_m", int(c.footprint.h) * PG * 0.45))
			d["grip"] = float(st.get("grip_dirt", 0.8)) * GRIP_SCALE
			d["max_load"] = float(st.get("max_load_kg", st.get("load_kg", 500.0)))
			# soft ground: how deep this tyre sinks (fat balloons float, narrow road tyres cut in) and whether spikes bite snow
			var nm: String = String(c.name)
			d["flotation"] = 0.4 if "Balloon" in nm else (0.6 if ("Regolith" in nm or "Mesh" in nm) else (0.8 if "Airless" in nm else (1.15 if nm.begins_with("Road") or " Road " in nm else (0.9 if "Off-road" in nm else 1.0))))
			d["spikes"] = "Spiked" in nm
			var ty: Dictionary = DrivetrainProfile.tyre(t, "wheel")   # tread: grip by surface, grip left spinning, resisting digging in
			d["tread"] = ty.tread
			d["kinetic"] = ty.kinetic
			d["sink_res"] = ty.sink_res
			if st.has("torque_nm"):
				d["torque"] = float(st.torque_nm) * TORQUE_SCALE
		"engine", "emotor":
			d["torque"] = float(st.get("torque_nm", 0.0)) * TORQUE_SCALE
			d["power"] = absf(float(c.get("power_kw", 0.0)))   # kW: with the rig's weight, sets how fast it can go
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
				"coupler":
					# tow hitch: a free pivot (no motor), so whatever is built beyond it is a trailer that follows
					d["jtype"] = "pivot"
					d["jlo"] = deg_to_rad(-70.0)
					d["jhi"] = deg_to_rad(70.0)
					d["jtorque"] = 40.0   # a little joint friction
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
			if c.subfamily == "bucket_wheel":
				d["dig_r"] = clampf(float(st.get("diameter_m", 3.0)) * 0.3, 0.6, 2.4)   # the lower rim bites the ground
		"grab":
			d["grab_kg"] = float(st.get("rated_kg", st.get("grip_kg", st.get("hold_kg", float(st.get("hold_kn", 5.0)) * 100.0))))
			d["grab_range"] = float(st.get("range_m", st.get("jaw_open_m", st.get("capture_range_m", 0.6))))
			d["ferrous"] = bool(st.get("ferrous_only", false))
		"repair":
			d["repair_hp_s"] = float(st.get("repair_hp_s", 10.0)) * HP_SCALE
			d["repair_item"] = String(st.get("consumes", "steel_plate"))
		"rotor":
			d["lift"] = float(st.get("lift_kn", 7.0)) * 1000.0
		"hover":
			d["hover"] = true
		"radar":
			d["radar"] = float(st.get("range_m", 200.0)) * RADAR_SCALE * (0.5 if c.subfamily == "camera" else 1.0)
		"gpr":
			d["gpr"] = float(st.get("depth_m", 20.0)) * GPR_SCALE
		"drill":
			d["drill_tier"] = float(st.get("max_hardness", 2))
			d["drill_rate"] = float(st.get("dig_rate_m3_min", st.get("advance_m_min", 0.4)))
			d["drill_reach"] = 1.2 + float(st.get("reach_m", st.get("length_m", 1.0))) * 1.2
		"weapon":
			d["weapon"] = weapon_stats(c.subfamily, st)
			# rocket launchers (missile pods, rocket rails, the painted rocket pod built on a heavy MG) fire in volleys
			if c.subfamily == "missile" or String(WeaponFx.BY_PART.get(t, "")) == "rocket":
				d.weapon["volley"] = ROCKET_VOLLEY
				d.weapon["gap"] = ROCKET_GAP
				d.weapon["cool"] = ROCKET_COOL
				if st.has("dps"):   # a gun-based rocket pod: each rocket hits like a rocket-pod rocket, not a bullet
					d.weapon["dmg"] = 300.0 * DMG_SCALE / 10.0
			# per-item tuning from the Asset Studio's Weapon box (stats.w_*)
			for k in ["spd", "dmg", "cool", "range", "life"]:
				if st.has("w_" + k) and float(st["w_" + k]) > 0.0:
					d.weapon[k] = float(st["w_" + k])
		"leg":
			d["leg_torque"] = float(st.get("torque_nm", 3000.0)) * JOINT_TORQUE_SCALE
			d["leg_speed"] = deg_to_rad(float(st.get("speed_deg_s", 90.0)))
		"leg_seg":
			d["seg_len"] = float(st.get("length_m", 1.0))
		"foot":
			d["grip"] = float(st.get("grip_dirt", st.get("grip_ice", st.get("grip_metal", 0.9)))) * GRIP_SCALE * 0.5
		"tractor":
			# a cable-less winch: locks onto a load up to its range away and reels it in on a capped pull
			d["winch"] = true
			d["pull"] = minf(float(st.get("pull_kn", 100.0)) * 1000.0, 150000.0)
			d["reel"] = 4.0
			d["reach"] = float(st.get("range_m", 60.0)) * 0.4
		"bridge":
			d["span"] = float(st.get("deployed_length_m", 4.0)) * 2.0
		"float":
			d["disp"] = float(st.get("displacement_kg", 300.0)) * FLOAT_SCALE
			d["ballast"] = bool(st.get("ballast_control", false))
		"water_drive":
			if st.has("water_thrust_kn"):
				d["water_thrust"] = float(st.water_thrust_kn) * 1000.0 * WATER_THRUST_SCALE
				d["shaft"] = bool(st.get("needs_shaft_power", false))
			d["rudder"] = float(st.get("turn_authority", 0.0))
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

## grid cell -> part index for every part of a rig, wheels included
static func occupancy(parts: Array) -> Dictionary:
	var occ := {}
	for i in parts.size():
		for c in cells(parts[i]):
			occ[c] = i
	return occ

## which half of its footprint a half-height part (plate, half block, thin armour, ski) fills on a rig:
## 0 top, 1 right, 2 bottom, 3 left. Rotation makes it horizontal or vertical; it then sits against whichever long
## face has more parts touching it (`occ` from occupancy()), so a deck is flush with the parts standing on it and a
## half block rests on what is under it. Ties: a horizontal part becomes a deck (top), a vertical one follows its
## rotation. A ski always fills its ground side.
static func half_side(p: Dictionary, occ: Dictionary) -> int:
	var rot: int = int(p.get("rot", 0)) % 4
	if def(p.t).sub == "ski":
		return (rot + 2) % 4
	var s := dims(p)
	var a := 0   # parts touching the top (horizontal) or right (vertical) face
	var b := 0   # parts touching the bottom or left face
	if rot % 2 == 0:
		for i in s.x:
			a += int(occ.has(Vector2i(p.x + i, p.y + s.y)))
			b += int(occ.has(Vector2i(p.x + i, p.y - 1)))
		return 0 if a >= b else 2
	for j in s.y:
		a += int(occ.has(Vector2i(p.x + s.x, p.y + j)))
		b += int(occ.has(Vector2i(p.x - 1, p.y + j)))
	if a == b:
		return rot
	return 1 if a > b else 3

## the slab inside footprint rectangle `r` (rig-local metres, y up) for half_side() `side`
static func half_slab(r: Rect2, side: int) -> Rect2:
	match side:
		0: return Rect2(r.position.x, r.position.y + r.size.y * 0.5, r.size.x, r.size.y * 0.5)
		1: return Rect2(r.position.x + r.size.x * 0.5, r.position.y, r.size.x * 0.5, r.size.y)
		2: return Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5))
	return Rect2(r.position, Vector2(r.size.x * 0.5, r.size.y))

## footprint rectangle of a rig part in rig-local metres
## the underside of the rig's deck over x (rig-local metres): the bottom of the lowest non-wheel grid part whose
## columns come within `reach` of x; INF when nothing is over it
static func deck_bottom_at(parts: Array, x: float, reach := 0.0) -> float:
	var y := INF
	for p in parts:
		if is_wheel(String(p.t)):
			continue
		var r := rig_rect(p)
		if x >= r.position.x - reach and x <= r.end.x + reach:
			y = minf(y, r.position.y)
	return y

## the driveline's height (rig-local metres): one line under the chassis, at the underside of its lowest part (not
## counting wheels, or anything on a hinged/jointed body). INF on an empty rig
static func driveline_y(parts: Array) -> float:
	var bodies: Array = assign_bodies(parts).body
	var y := INF
	for i in parts.size():
		var p: Dictionary = parts[i]
		if is_wheel(String(p.t)) or (i < bodies.size() and int(bodies[i]) != 0):
			continue
		y = minf(y, rig_rect(p).position.y)
	return y

## a wheel set down off the grid (snap off) at `hub` (rig-local metres, y up): it can go anywhere its tyre touches
## the rig (under it, on its ends, on its roof, so a flipped rig still has wheels to drive on). It is driven only once
## the player connects it to the driveline. "" if fine, else why not
static func free_wheel_why(parts: Array, t: String, hub: Vector2) -> String:
	if def(t).role != "wheel":
		return "tracks fit to the build grid"
	var r: float = float(def(t).get("wheel_r", 0.4))
	for p in parts:
		if not is_wheel(String(p.t)) and rig_rect(p).grow(r + 0.15).has_point(hub):
			return ""
	return "a wheel has to touch the rig: put its tyre against a part"

## where a grid part is drawn (rig-local m, y up): its painting where it has one (stats.art_rect, cells from the
## footprint's corner, may overhang; mirrored about the footprint when flipped), else its footprint. A painted car
## body hangs well below its footprint, so draw-order overlaps must use this, not rig_rect
static func drawn_rect(p: Dictionary) -> Rect2:
	var r := rig_rect(p)
	var st: Dictionary = def(String(p.t)).get("stats", {})
	if not st.has("art") or not st.has("art_rect") or st.has("gun_rig"):
		return r
	var ar: Array = st.art_rect
	var qt: int = posmod(int(p.get("rot", 0)), 4)
	var c: Vector2 = r.get_center()
	var fr := r
	if qt != 0:
		var us := Vector2(float(def(String(p.t)).w), float(def(String(p.t)).h)) * PG
		fr = Rect2(c - us * 0.5, us)   # the footprint unturned: the painting turns with the part about its centre
	var rr := Rect2(fr.position + Vector2(float(ar[0]), float(ar[1])) * PG, Vector2(float(ar[2]), float(ar[3])) * PG)
	if qt != 0:
		var xf := Transform2D(-qt * PI / 2.0, c) * Transform2D(0.0, -c)
		var out := Rect2(xf * rr.position, Vector2.ZERO)
		for k in [Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]:
			out = out.expand(xf * k)
		rr = out
	if p.get("flip", false) and def(String(p.t)).get("role", "") != "weapon":
		rr.position.x = r.position.x + r.end.x - rr.end.x
	return rr

static func rig_rect(p: Dictionary) -> Rect2:
	var s := dims(p)
	return Rect2(p.x * PG - 0.25, p.y * PG - 0.25, s.x * PG, s.y * PG)

## the rig a new game starts with: scrap you could have pulled out of a wreck
static func starter() -> Array:
	return [
		{"t": "plate_4x1_scrap", "x": -4, "y": 0, "rot": 0}, {"t": "plate_4x1_scrap", "x": 0, "y": 0, "rot": 0},
		{"t": "crate_s_scrap", "x": -4, "y": 1, "rot": 0}, {"t": "diesel_engine_xs_scrap", "x": -2, "y": 1, "rot": 0},
		{"t": "mg_light", "x": 0, "y": 1, "rot": 0}, {"t": "crew_open_seat", "x": 2, "y": 1, "rot": 0},
		{"t": "wedge_1x1_scrap", "x": 3, "y": 1, "rot": 0},
		{"t": "wheel_salvage_r50", "x": -4, "y": -2, "rot": 0}, {"t": "wheel_salvage_r50", "x": 2, "y": -2, "rot": 0},
	]

## a new game's rig: one of the preset cars and trucks (art/rig/presets), a different one each new game. The old
## starter's gun, winch and crate wait in the parts inventory (main.gd). Automated tests build on the bare starter().
static func new_game_rig() -> Array:
	Catalog.ensure()
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig/presets/index.json")) if FileAccess.file_exists("res://art/rig/presets/index.json") else null
	var list: Array = idx.get("presets", []) if idx is Dictionary else []
	list.shuffle()
	for e in list:
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig/presets/" + String(e.json)))
		if not j is Dictionary:
			continue
		var out := []
		for a in j.get("parts", []):
			if Catalog.parts.has(String(a.id)):
				out.append({"t": String(a.id), "x": int(a.x), "y": int(a.y), "rot": 0})
		if out.size() == j.parts.size() and connected_ok(out):
			return out
	return starter() + [{"t": "pp_winch", "x": 4, "y": 0, "rot": 0}, {"t": "pp_spare_rack", "x": -4, "y": 2, "rot": 0}]

## the part a rig is reckoned from (its main body, what stays when pieces fall off). No part is special any more (no
## cab is needed: steering wheels and levers drive the rig, and they weld on anywhere), so it is the part with the
## most joined neighbours, by footprint size first: the chassis, in practice, which moving a part rarely breaks.
## -1 when there are no non-wheel parts.
static func root_part(parts: Array) -> int:
	Catalog.ensure()
	var best := -1
	var best_score := -1.0
	for i in parts.size():
		if is_wheel(parts[i].t):
			continue
		var d := def(parts[i].t)
		var score: float = float(d.w * d.h) + (0.5 if d.role == "cockpit" else 0.0) - float(i) * 1e-4
		if score > best_score:
			best_score = score
			best = i
	return best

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
	var start := root_part(parts)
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
const TRACK_WHEEL_MAX_KG := 40.0

## walker legs: each walker joint with leg segments hanging straight down under it (and maybe a foot at the
## bottom) is a leg. Returns [{"hip": joint index, "segs": [segment indices, top first], "foot": index or -1,
## "len": metres from the joint's centre to the bottom of the leg}]
static func legs(parts: Array) -> Array:
	var out := []
	var occ := occupancy(parts)
	for i in parts.size():
		if def(parts[i].t).role != "leg":
			continue
		var s := dims(parts[i])
		var col: int = parts[i].x + (s.x - 1) / 2
		var y: int = parts[i].y - 1
		var segs := []
		var foot := -1
		var bottom: int = parts[i].y
		while occ.has(Vector2i(col, y)):
			var j: int = occ[Vector2i(col, y)]
			var r: String = def(parts[j].t).role
			if r == "leg_seg" and not segs.has(j):
				segs.append(j)
				bottom = parts[j].y
				y = parts[j].y - 1
			elif r == "foot" and segs.size() > 0:
				foot = j
				bottom = parts[j].y
				break
			else:
				break
		if segs.is_empty():
			continue
		var hip := center(parts[i])
		out.append({"hip": i, "segs": segs, "foot": foot, "len": hip.y - (bottom * PG - 0.25)})
	return out

static func to_sim(parts: Array) -> Array:
	var out := []
	var leg_of := {}   # part index -> its leg
	for lg in legs(parts):
		leg_of[lg.hip] = lg
		for j in lg.segs:
			leg_of[j] = lg
		if lg.foot >= 0:
			leg_of[lg.foot] = lg
	var ab := assign_bodies(parts)
	var occ := occupancy(parts)
	for i in parts.size():
		var p: Dictionary = parts[i]
		var d := def(p.t)
		var s := dims(p)
		var c := center(p)
		var e := {"t": p.t, "x": p.x, "y": p.y, "rot": p.get("rot", 0), "mass": d.mass, "hp": d.hp, "src": i,
			"wheel_r": d.get("wheel_r", 0.0), "grip": d.get("grip", 1.6), "torque": d.get("torque", 0.0), "power": d.get("power", 0.0), "flotation": d.get("flotation", 1.0), "spikes": d.get("spikes", false), "tread": d.get("tread", []), "kinetic": d.get("kinetic", 0.85), "sink_res": d.get("sink_res", 0.4),
			"shape": d.get("shape", "box"), "thrust": d.get("thrust", 0.0), "lift": d.get("lift", 0.0), "hover": d.get("hover", false),
			"piston": d.get("piston", false), "winch": d.get("winch", false), "sensor": d.get("sensor", false), "fric": d.get("fric", 0.6),
			"cx": c.x, "cy": c.y, "hw": s.x * PG / 2.0, "hh": s.y * PG / 2.0, "uw": d.w * PG / 2.0, "uh": d.h * PG / 2.0,
			"pull": d.get("pull", 60000.0), "reel": d.get("reel", 3.2), "stroke": d.get("stroke", 1.6), "pforce": d.get("pforce", 70000.0),
			"body": ab.body[i], "channel": ab.channel.get(i, 0),
			"wing_area": d.get("wing_area", 0.0), "wing_cl": d.get("wing_cl", 0.0), "flap": d.get("flap", false), "gyro_torque": d.get("gyro_torque", 0.0),
			"belt": d.get("belt", 0.0) * (-1.0 if int(p.get("rot", 0)) == 2 else 1.0),
			"nodrive": d.get("role", "") == "wheel" and not bool(p.get("drive", true))}   # not connected to the driveline: rolls free
		for k in ["disp", "water_thrust", "shaft", "rudder", "ballast"]:
			if d.has(k):
				e[k] = d[k]
		if leg_of.has(i):
			var lg: Dictionary = leg_of[i]
			if lg.hip == i:
				e["leg_len"] = lg.len
				e["leg_torque"] = d.leg_torque
				e["leg_speed"] = d.leg_speed
				e["leg_grip"] = def(parts[lg.foot].t).grip if lg.foot >= 0 else 0.9
			else:
				e.sensor = true   # the leg itself is drawn stepping; its weight rides on the hip
		if e.shape == "half":
			# the sim gets the slab itself as a plain box, on the same side the view draws it
			var hs := half_slab(rig_rect(p), half_side(p, occ))
			e.shape = "box"
			e.cx = hs.get_center().x
			e.cy = hs.get_center().y
			e.hw = hs.size.x / 2.0
			e.hh = hs.size.y / 2.0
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
			# road wheels stay light (a heavy wheel on a light hull makes the joints blow up); the rest of the track's
			# weight rides in a non-colliding frame on the hull, so the rig weighs the same
			var wm: float = minf(d.mass / n, TRACK_WHEEL_MAX_KG)
			for k in n:
				var w: Dictionary = e.duplicate()
				w.cx = lerpf(left, right, float(k) / float(n - 1))
				w.cy = y
				w.mass = wm
				out.append(w)
			if d.mass - wm * n > 1.0:
				var fr: Dictionary = e.duplicate()
				fr.wheel_r = 0.0
				fr.sensor = true
				fr.mass = d.mass - wm * n
				out.append(fr)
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
	for j in s.y:
		if solid.has(Vector2i(p.x - 1, p.y + j)) or solid.has(Vector2i(p.x + s.x, p.y + j)):
			return true
	return false

## catalog attach sides: which side types take a structural joint, and which must stay open
## building is meant to be easy: every side of every part joins its neighbour, except a drill's working tip, which
## also needs the cell in front of it clear. (The catalog's side types only matter for wheels, which hang on axles.)
const NO_JOINT := ["tool_tip"]
const KEEP_CLEAR := ["tool_tip"]
const DIRS := {"N": Vector2i(0, 1), "E": Vector2i(1, 0), "S": Vector2i(0, -1), "W": Vector2i(-1, 0)}
const CW := ["N", "E", "S", "W"]

## the catalog side type facing world direction `dir` ("N"/"E"/"S"/"W"), allowing for quarter turns (clockwise)
static func side_type(p: Dictionary, dir: String) -> String:
	var c: Dictionary = Catalog.parts.get(p.t, {})
	var at: Dictionary = c.get("attach", {})
	if at.is_empty():
		return "struct"
	if p.get("flip", false) and (dir == "E" or dir == "W"):
		dir = _opposite(dir)   # a flipped part joins mirrored: its east side faces west
	var r: int = int(p.get("rot", 0)) % 4
	var side: String = CW[(CW.find(dir) - r + 4) % 4]
	return at.get(side, "struct")   # sides the catalog leaves out join like plain structure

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
	var start := root_part(parts)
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

## parts that stay attached after damage: everything connected to the rig's main body (root_part) plus wheels hanging
## under it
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

## every non-wheel part must join on to the rest (one piece), no cells may overlap, and every wheel needs a part above
## it. No cab is needed (a rig without steering just can't be driven)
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

## a drill's arm in the rig's frame (metres, y up), out `ext` 0..1, built like a pickup-bed crane: a mast rises from
## a base plate on the drill part, a boom pinned to its top reaches out (behind the rig, or ahead for a flipped weld),
## braced by a hydraulic jack from part way up the mast; the auger hangs straight down from a gearbox head at the
## boom's tip and bores down by itself. bit_len is how long the hanging auger is.
static func drill_geom(p: Dictionary) -> Dictionary:
	var d := def(String(p.t))
	var e: float = float(p.get("ext", 0.0))
	var c: Vector2 = mount_center(p)
	var hh: float = (weld_size(String(p.t)).y if p.has("a") else float(dims(p).y)) * PG
	var dir: float = 1.0 if p.has("a") and p.get("flip", false) else -1.0
	var piv: Vector2 = c - Vector2(0.0, hh * 0.5)                                   # the mast's base plate, on what the part sits on
	var mast: Vector2 = piv + Vector2(0.0, CRANE_MAST)                             # the mast's top (the boom pin)
	var a: float = lerpf(PI * 0.5, deg_to_rad(10.0), e)                           # the boom swings down from upright
	var along := Vector2(dir * cos(a), sin(a))
	var yend: Vector2 = mast + along * CRANE_YELLOW                                # the end of the yellow boom
	var tip: Vector2 = yend + along * (0.12 + CRANE_TELESCOPE * e)               # the inner tube slides out of it
	return {"piv": piv, "mast": mast, "elbow": mast, "yend": yend, "tip": tip, "dir": dir, "bit_len": CRANE_HEAD + CRANE_AUGER}

## the drill crane's pieces (art/parts/crane, cut from one Krea sheet) in metres: pin to pin, measured from the art
const CRANE_MAST := 0.75
const CRANE_BOOM := 1.117
const CRANE_YELLOW := 0.75      # the yellow outer boom, pin to its end
const CRANE_TELESCOPE := 0.75   # how far the inner tube slides out at full reach
const CRANE_HEAD := 0.229
const CRANE_AUGER := 1.133
