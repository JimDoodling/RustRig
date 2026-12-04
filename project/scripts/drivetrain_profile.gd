class_name DrivetrainProfile
## The rig's drivetrain as data (its VehicleStats): what the fitted engine, gearbox, transfer case and tyres make of
## it. Upgrading or swapping one of those parts changes only this profile; the sim takes it whole
## (IronSim.set_transmission) and each tyre's tread with its part (Parts.to_sim: tread, kinetic, sink_res).
##
##   engine:        peak torque (N m, the sum of the engines), idle and max rpm, where the torque curve peaks
##   transmission:  forward ratios (1st first), reverse, final drive, shift time, AUTOMATIC or MANUAL; no gearbox
##                  fitted = the rig's own salvage 5-speed
##   LOW range (torque x low_tq, top speed x low_spd): every rig has a basic one; a transfer case makes it stronger.
##                  Low range goes in or out only near a standstill (the clutch needs the rig all but stopped)
##   tyres:         tread type: grip on hard ground, dirt, sand, mud, snow and ice, the grip left when it spins
##                  (kinetic) and how it resists digging itself in (sink_res, 0.1 .. 1)

const SURFACES := ["hard", "dirt", "sand", "mud", "snow", "ice"]

## tread types: grip by surface (as in SURFACES; ice is filled from the tyre's own catalog grip_ice), kinetic, sink_res
const TREADS := {
	"street":      {"name": "Street",       "grip": [1.10, 0.65, 0.55, 0.25, 0.30, 0.0], "kinetic": 0.75, "sink_res": 0.20},
	"all_terrain": {"name": "All-terrain",  "grip": [0.95, 0.85, 0.70, 0.55, 0.55, 0.0], "kinetic": 0.85, "sink_res": 0.40},
	"mud_terrain": {"name": "Mud-terrain",  "grip": [0.85, 0.95, 0.80, 0.85, 0.70, 0.0], "kinetic": 0.95, "sink_res": 0.55},
	"paddle_snow": {"name": "Paddle / snow", "grip": [0.70, 0.80, 0.75, 0.75, 1.30, 0.0], "kinetic": 0.95, "sink_res": 0.70},
	"flotation":   {"name": "Flotation",    "grip": [0.85, 0.80, 0.95, 0.70, 0.85, 0.0], "kinetic": 0.90, "sink_res": 0.90},
	"track":       {"name": "Track",        "grip": [0.80, 0.95, 0.90, 0.90, 0.90, 0.0], "kinetic": 0.95, "sink_res": 0.85},
}

## the LOW range every rig has without a transfer case: more torque for climbs and mud, but less than a case gives
const BASIC_LOW_TQ := 2.0
const BASIC_LOW_SPD := 0.6

## the gearbox every rig has when none is fitted
const BUILT_IN := {"name": "Salvage 5-speed (built in)", "gears": [3.2, 2.45, 1.88, 1.44, 1.1], "reverse": 3.4, "final_drive": 4.1,
	"shift_time": 0.5, "type": "automatic", "transfer": false}

## the catalog's gearboxes and transfer cases (Catalog._add_gearboxes builds parts from these)
const GEARBOX_PARTS := {
	"gearbox_scrap_3": {"name": "Scrap 6-Speed Gearbox", "tier": 1, "gears": [3.4, 2.66, 2.09, 1.63, 1.28, 1.0], "reverse": 3.4, "final_drive": 4.1,
		"shift_time": 0.4, "type": "automatic", "mass": 90.0, "cost": {"scrap_plate": 3, "iron_gear": 4, "bolts": 2}, "unlock": ["simple_mechanics"],
		"desc": "Six forward gears and reverse in a cast scrap case: a lower first than the built-in box and a taller top. Shifts itself, slowly."},
	"gearbox_steel_4": {"name": "Steel 8-Speed Gearbox", "tier": 2, "gears": [3.8, 3.12, 2.56, 2.1, 1.72, 1.41, 1.16, 0.95], "reverse": 3.5, "final_drive": 4.1,
		"shift_time": 0.28, "type": "automatic", "mass": 110.0, "cost": {"steel_plate": 2, "steel_gear": 4, "bearing": 2}, "unlock": ["steel_construction", "simple_mechanics"],
		"desc": "Eight forward gears: a low first for pulling, an overdrive top for the road, and close steps between. Quicker shifts."},
	"gearbox_steel_5m": {"name": "Steel 10-Speed Manual", "tier": 2, "gears": [4.2, 3.52, 2.94, 2.46, 2.06, 1.73, 1.44, 1.21, 1.01, 0.85], "reverse": 3.6, "final_drive": 4.3,
		"shift_time": 0.2, "type": "manual", "mass": 120.0, "cost": {"steel_plate": 3, "steel_gear": 5, "bearing": 2}, "unlock": ["steel_construction", "diesel_engines"],
		"desc": "Ten close ratios, a crawler first and an overdrive top, shifted by hand (arrow keys or the gear buttons). Fast shifts, no automatic."},
	"gearbox_alloy_5": {"name": "Alloy 12-Speed Gearbox", "tier": 3, "gears": [4.4, 3.77, 3.23, 2.76, 2.37, 2.03, 1.73, 1.48, 1.27, 1.09, 0.93, 0.8], "reverse": 3.6, "final_drive": 4.3,
		"shift_time": 0.16, "type": "automatic", "transfer": true, "mass": 105.0, "cost": {"alloy_plate": 2, "steel_gear": 5, "bearing": 3, "circuit_basic": 1}, "unlock": ["assembly_1"],
		"desc": "Twelve speeds, quick automatic shifts and a transfer case built in (LOW range)."},
	"transfer_case_steel": {"name": "Transfer Case", "tier": 1, "transfer": true, "low_tq": 2.8, "low_spd": 0.5, "mass": 70.0,
		"cost": {"iron_gear": 4, "iron_rod": 2, "bolts": 2}, "unlock": ["simple_mechanics"],
		"desc": "A stronger LOW range: 2.8x the torque at the wheels for mud, snow and climbs, at half the speed (every rig's basic LOW gives 2x). Shift into LOW or back only when (nearly) stopped."},
}

## a tyre's tread type, from its catalog family (tracks are tracks)
static func tread_of(t: String, role := "") -> String:
	if role == "":
		role = String(Parts.def(t).get("role", ""))
	if role == "track":
		return "track"
	if t.contains("offroad"):
		return "mud_terrain"
	if t.contains("road") or t.contains("rail"):
		return "street"
	if t.contains("spiked") or t.contains("paddle"):
		return "paddle_snow"
	if t.contains("balloon"):
		return "flotation"
	return "all_terrain"

## the numbers the sim takes for one tyre: grip by surface (ice from its catalog grip_ice against grip_dirt), kinetic, sink_res
static func tyre(t: String, role := "") -> Dictionary:
	var ty: String = tread_of(t, role)
	var tr: Dictionary = TREADS[ty]
	var g: Array = tr.grip.duplicate()
	Catalog.ensure()
	var st: Dictionary = Catalog.parts.get(t, {}).get("stats", {})
	var gd: float = maxf(0.05, float(st.get("grip_dirt", 0.8)))
	g[5] = float(g[1]) * float(st.get("grip_ice", 0.2)) / gd
	return {"type": ty, "name": tr.name, "tread": g, "kinetic": float(tr.kinetic), "sink_res": float(tr.sink_res)}

static func gearbox_role(t: String) -> String:
	return "transfer" if t.begins_with("transfer_case") else ("gearbox" if GEARBOX_PARTS.has(t) else "")

## the whole drivetrain from the rig's parts (grid and weld): {engine, transmission, transfer, low_tq, low_spd, sim}
static func build(parts: Array) -> Dictionary:
	# engine: the engines' torque adds up; the biggest one sets the revs
	var peak := 0.0
	var big := 0.0
	var idle := 800.0
	var redline := 2200.0
	var peak_at := 0.68
	var kind := ""
	for p in parts:
		var d: Dictionary = Parts.def(String(p.t))
		if not d.role in ["engine", "emotor"]:
			continue
		Catalog.ensure()
		var st: Dictionary = Catalog.parts.get(String(p.t), {}).get("stats", {})
		var tq: float = float(st.get("torque_nm", 0.0))
		peak += tq
		if tq >= big:
			big = tq
			kind = String(d.role)
			if d.role == "emotor":
				idle = 0.0
				redline = float(st.get("max_rpm", 6000.0))
				peak_at = 0.4      # an electric motor pulls hardest from low revs
			else:
				redline = float(st.get("max_rpm", 2200.0))
				idle = 800.0 if redline <= 3000.0 else redline * 0.25
				peak_at = 0.68
	# gearbox: the best fitted one (highest tier), else the built-in 5-speed; transfer case from any part that has one
	var gb: Dictionary = BUILT_IN.duplicate(true)
	var best_tier := 0
	# every rig has a basic LOW range (a crawler ratio in the built-in box); a transfer case is the stronger one
	var transfer := true
	var low_tq := BASIC_LOW_TQ
	var low_spd := BASIC_LOW_SPD
	var fitted_case := false
	for p in parts:
		var g = GEARBOX_PARTS.get(String(p.t), null)
		if g == null:
			continue
		if bool(g.get("transfer", false)) and float(g.get("low_tq", 2.8)) >= low_tq:
			fitted_case = true
			low_tq = float(g.get("low_tq", 2.8))
			low_spd = float(g.get("low_spd", 0.5))
		if g.has("gears") and int(g.tier) > best_tier:
			best_tier = int(g.tier)
			gb = {"name": g.name, "gears": g.gears, "reverse": g.reverse, "final_drive": g.final_drive, "shift_time": g.shift_time, "type": g.type}
	var sim := {"gears": gb.gears, "reverse": gb.reverse, "final_drive": gb.final_drive, "shift_time": gb.shift_time,
		"low_tq": low_tq, "low_spd": low_spd, "idle_rpm": idle, "max_rpm": redline, "peak_at": peak_at}
	return {"engine": {"peak_torque": peak, "idle_rpm": idle, "max_rpm": redline, "peak_at": peak_at, "kind": kind},
		"transmission": gb, "transfer": transfer, "transfer_case": fitted_case, "low_tq": low_tq, "low_spd": low_spd, "sim": sim}
