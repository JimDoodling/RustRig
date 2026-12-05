class_name FrameRig
## The tube-frame rig (the no-snap builder, FrameBuilder): points anywhere on the rig, joined by tubes. The frame lives
## in main.frame, in rig-local metres (y up, the same frame as the sim's chassis body), and is saved with the rig:
##   {"nodes": [Vector2, ...], "tubes": [{"a": node, "b": node, "m": material id}, ...], "paint": "rrggbb"}
## Every tube is a solid, welded bar on the chassis (to_sim): it carries its weight and the rig sits and crashes on it.
## A tube costs its material by the metre (rounded up), and comes back off for the same.

## tube stock, worst to best (the frame's upgrade set). kg and hp per metre, its drawn outer diameter (m), what one
## metre costs and the research that opens it ("" = from the start)
const TUBES := {
	"scrap": {"name": "Scrap Pipe", "kg_m": 9.0, "hp_m": 30.0, "d": 0.085, "cost": {"scrap_metal": 1}, "unlock": "",
		"col": "7a5a3c", "desc": "Rusty water pipe off a wreck: heavy and weak, but it's free"},
	"mild": {"name": "Mild Steel Tube", "kg_m": 7.0, "hp_m": 50.0, "d": 0.08, "cost": {"iron_rod": 1}, "unlock": "",
		"col": "6d6f70", "desc": "Plain welded steel tube"},
	"dom": {"name": "DOM Steel Tube", "kg_m": 6.0, "hp_m": 80.0, "d": 0.075, "cost": {"steel_pipe": 1}, "unlock": "steel_construction",
		"col": "8a8d8f", "desc": "Drawn-over-mandrel seamless tube: the rock crawler standard"},
	"chromoly": {"name": "Chromoly Tube", "kg_m": 4.5, "hp_m": 110.0, "d": 0.07, "cost": {"steel_pipe": 1, "alloy_plate": 1}, "unlock": "alloy_construction",
		"col": "9aa3a8", "desc": "4130 chrome-moly: light and strong, a competition buggy's cage"},
	"titanium": {"name": "Titanium Tube", "kg_m": 2.8, "hp_m": 150.0, "d": 0.07, "cost": {"titanium_plate": 1}, "unlock": "titanium_process",
		"col": "b8b2a6", "desc": "Aerospace titanium: half the weight of steel, tougher than all of it"},
}
const TUBE_ORDER := ["scrap", "mild", "dom", "chromoly", "titanium"]
const MIN_TUBE := 0.15    # m: a tube shorter than this isn't worth cutting
const MAX_TUBE := 4.5     # m: the longest single length
const NODE_R := 0.11      # m: how close a click must be to grab a point
const SIM_HH := 0.07      # m: half the thickness of a tube's collision bar (thinner bars can slip through the ground)

## coilovers, worst to best (the suspension upgrade set): the wheel's travel up and down (m), spring and damper
## multipliers, what one costs (the arm is cut from mild tube on top) and its research
const COILS := {
	"spring": {"name": "Scrap Coil Spring", "up": 0.25, "dn": 0.35, "k": 1.1, "c": 0.7, "cost": {"scrap_metal": 4, "bolts": 2}, "unlock": "",
		"col": "8a4a2a", "desc": "A truck's coil spring and a tired damper: short travel, bouncy"},
	"coil": {"name": "Coilover", "up": 0.32, "dn": 0.55, "k": 1.0, "c": 1.0, "cost": {"iron_rod": 2, "bolts": 4}, "unlock": "",
		"col": "d9a321", "desc": "A proper coil-over-shock with an adjustable collar"},
	"reservoir": {"name": "Remote-Reservoir Coilover", "up": 0.42, "dn": 0.7, "k": 0.95, "c": 1.15, "cost": {"steel_pipe": 2, "bolts": 4}, "unlock": "steel_construction",
		"col": "c23b22", "desc": "A piggyback reservoir keeps the oil cool: more travel, steady damping"},
	"air": {"name": "Air Shock", "up": 0.5, "dn": 0.85, "k": 0.85, "c": 1.2, "cost": {"steel_pipe": 2, "alloy_plate": 1}, "unlock": "alloy_construction",
		"col": "2c5fa8", "desc": "Nitrogen-charged: soft on the bumps, stiffens as it compresses"},
	"bypass": {"name": "Long-Travel Bypass Shock", "up": 0.6, "dn": 1.0, "k": 0.9, "c": 1.35, "cost": {"steel_pipe": 2, "titanium_plate": 1}, "unlock": "titanium_process",
		"col": "e0a526", "desc": "External bypass tubes tune every inch of travel: a trophy truck's suspension"},
}
const COIL_ORDER := ["spring", "coil", "reservoir", "air", "bypass"]
const ARM_MIN := 0.4      # m: shortest arm, pivot to hub
const ARM_MAX := 3.2
const SHOCK_MIN := 0.3    # m: shortest and longest coilover
const SHOCK_MAX := 1.7
const MOUNT_R := 0.16     # m: a pivot or shock mount must sit this close to a tube (it goes on the tube)

## the engines the tube builder offers (the engine upgrade set), weakest to strongest; each drives through the driveline
const ENGINES := ["eng_slant6_37", "eng_i6_49", "eng_sbv8_57", "eng_ls3_62", "eng_bbv8_74", "eng_blown_bbv8_74"]
## the lights it offers (the lights upgrade set)
const LIGHTS := ["light_pod", "light_fog", "light_headlights", "light_bar_s", "light_bar_l", "pp_searchlight"]
## seats and controls
const CONTROLS := ["pp_seat_driver", "pp_seat_open", "pp_ctl_wheel_column"]

## the wheels the tube builder offers (the wheel upgrade set), small to big
const WHEELS := ["pp_wheel_small", "pp_wheel_knobby", "pp_wheel_offroad", "pp_wheel_mud", "pp_wheel_lugs", "pp_wheel_monster"]

static func coil_def(c: String) -> Dictionary:
	return COILS.get(c, COILS["coil"])

## a wheel weld hung on a swinging arm (it has its suspension)
static func has_arm(wd: Dictionary) -> bool:
	return wd.has("arm") and wd.has("shock")

## what a wheel's suspension costs: its coilover, and its arm cut from mild tube
static func susp_cost(c: String, arm_len: float) -> Dictionary:
	var out: Dictionary = coil_def(c).cost.duplicate()
	var a := tube_cost("mild", arm_len)
	for k in a:
		out[k] = int(out.get(k, 0)) + int(a[k])
	return out

static func wheel_susp_cost(wd: Dictionary) -> Dictionary:
	if not has_arm(wd):
		return {}
	return susp_cost(String(wd.get("coil", "coil")), Vector2(wd.arm).distance_to(Parts.mount_center(wd)))

## the coilover's low mount on the arm as built (rig-local m): the point on the arm nearest its top mount, between a
## third of the way out and the hub (as the sim has it)
static func shock_low(pivot: Vector2, hub: Vector2, top: Vector2) -> Vector2:
	var av := hub - pivot
	var t := clampf((top - pivot).dot(av) / maxf(av.length_squared(), 0.0025), 0.35, 0.95)
	return pivot + av * t

## the sim keys for a wheel on its arm
static func arm_sim(wd: Dictionary) -> Dictionary:
	var cd := coil_def(String(wd.get("coil", "coil")))
	var a: Vector2 = wd.arm
	var t: Vector2 = wd.shock
	return {"arm": true, "apx": a.x, "apy": a.y, "stx": t.x, "sty": t.y, "arm_up": cd.up, "arm_dn": cd.dn, "coil_k": cd.k, "coil_c": cd.c}

## the point on the nearest tube to p, if one is within r: [point, true], else [p, false]
static func on_tube(f: Dictionary, p: Vector2, r := MOUNT_R) -> Array:
	var nt := nearest_tube(f, p)
	if int(nt[1]) < 0 or float(nt[0]) > r:
		return [p, false]
	var e := ends(f, f.tubes[int(nt[1])])
	return [Geometry2D.get_closest_point_to_segment(p, e[0], e[1]), true]

# ---------------- the driveline ----------------
## Runs of shaft (main.frame.drive): each a list of points, clicked from the engine (or from a point on another run,
## through a transfer case) to a wheel's hub; every click between is a bend with a U-joint, and a diff sits at the
## hub. An engine only drives once its runs reach every wheel on the rig. {"pts": [Vector2, ...]}, rig-local metres
const SHAFT_COST := {"iron_rod": 1}                  # a metre of shaft
const UJOINT_COST := {"iron_gear": 1}
const TCASE_COST := {"iron_gear": 2, "bolts": 2}
const DIFF_COST := {"iron_gear": 2, "bolts": 1}
const LINE_R := 0.12      # m: a click this close to a run starts a branch on it

static func _add_cost(out: Dictionary, c: Dictionary, n := 1) -> void:
	for k in c:
		out[k] = int(out.get(k, 0)) + int(c[k]) * n

static func run_len(pts: Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += Vector2(pts[i - 1]).distance_to(pts[i])
	return l

## a run's parts: its shaft by the metre, a U-joint per bend, a diff at the wheel, and a transfer case if it branches
## off another run
static func run_cost(pts: Array, branch: bool) -> Dictionary:
	var out := {}
	_add_cost(out, SHAFT_COST, maxi(1, ceili(run_len(pts) - 0.001)))
	_add_cost(out, UJOINT_COST, maxi(0, pts.size() - 2))
	_add_cost(out, DIFF_COST)
	if branch:
		_add_cost(out, TCASE_COST)
	return out

static func drive_cost(f: Dictionary) -> Dictionary:
	var out := {}
	var runs: Array = f.get("drive", [])
	for r in runs:
		_add_cost(out, run_cost(r.pts, bool(r.get("branch", false))))
	return out

static func is_engine(t: String) -> bool:
	return Parts.def(t).get("role", "") == "engine"

static func engines_in(welds: Array) -> Array:
	var out := []
	for k in welds.size():
		if is_engine(String(welds[k].t)):
			out.append(k)
	return out

## the engine weld whose body covers p (its painting's box, a little grown), -1 if none
static func engine_at(welds: Array, p: Vector2) -> int:
	for k in welds.size():
		var t := String(welds[k].t)
		if not is_engine(t):
			continue
		var sz: Vector2 = Parts.weld_size(t) * Parts.PG
		var c: Vector2 = Parts.mount_center(welds[k])
		if Rect2(c - sz * 0.5, sz).grow(0.1).has_point(p):
			return k
	return -1

## the wheel weld whose hub is at p (within `r`), -1 if none
static func wheel_hub_at(welds: Array, p: Vector2, r := 0.15) -> int:
	for k in welds.size():
		if Parts.def(String(welds[k].t)).get("role", "") == "wheel" and Parts.mount_center(welds[k]).distance_to(p) <= r:
			return k
	return -1

## the nearest point on any run to p within r: [point, run index], or [p, -1]
static func on_line(f: Dictionary, p: Vector2, r := LINE_R) -> Array:
	var best := r
	var out := [p, -1]
	var runs: Array = f.get("drive", [])
	for i in runs.size():
		var pts: Array = runs[i].pts
		for j in range(1, pts.size()):
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, pts[j - 1], pts[j])
			if q.distance_to(p) <= best:
				best = q.distance_to(p)
				out = [q, i]
	return out

## what the driveline drives: {"engines": {weld index: true} for engines whose runs reach every wheel, "wheels":
## {weld index: true} for wheels those engines drive, "reach": {engine: [wheels]}, "root": [engine per run, -1 none]}
static func drive_state(f: Dictionary, welds: Array) -> Dictionary:
	var runs: Array = f.get("drive", [])
	var root := []
	root.resize(runs.size())
	root.fill(-1)
	for i in runs.size():
		if not runs[i].pts.is_empty():
			root[i] = engine_at(welds, runs[i].pts[0])
	# branches take their engine from the run they start on (repeat: a branch may start on a branch)
	for _pass in runs.size():
		for i in runs.size():
			if root[i] >= 0 or runs[i].pts.is_empty():
				continue
			var p0: Vector2 = runs[i].pts[0]
			for j in runs.size():
				if j == i or root[j] < 0:
					continue
				var pts: Array = runs[j].pts
				for s in range(1, pts.size()):
					if Geometry2D.get_closest_point_to_segment(p0, pts[s - 1], pts[s]).distance_to(p0) < 0.06:
						root[i] = root[j]
	var reach := {}
	for i in runs.size():
		if root[i] < 0 or runs[i].pts.size() < 2:
			continue
		var w := wheel_hub_at(welds, runs[i].pts[-1])
		if w >= 0:
			if not reach.has(root[i]):
				reach[root[i]] = []
			if not reach[root[i]].has(w):
				reach[root[i]].append(w)
	var all_wheels := []
	for k in welds.size():
		if Parts.def(String(welds[k].t)).get("role", "") == "wheel":
			all_wheels.append(k)
	var engines := {}
	var wheels := {}
	for e in reach:
		if not all_wheels.is_empty() and all_wheels.all(func(w): return reach[e].has(w)):
			engines[e] = true
			for w in reach[e]:
				wheels[w] = true
	return {"engines": engines, "wheels": wheels, "reach": reach, "root": root, "all": all_wheels}

## the frame's paint (the colour upgrade set): id -> [name, colour]; "" = bare metal (each tube shows its material)
const PAINTS := [
	["", "Bare metal"], ["c23b22", "Rescue red"], ["e0a526", "Hazard yellow"], ["2f6d3a", "Army green"],
	["2c5fa8", "Cobalt blue"], ["e8e4da", "Bone white"], ["1d1d1f", "Satin black"], ["d0611c", "Safety orange"],
	["6b3fa0", "Plum crazy"], ["8fb339", "Lime squeeze"],
]

static func empty() -> Dictionary:
	return {"nodes": [], "tubes": [], "paint": "", "drive": []}

static func has_frame(f: Dictionary) -> bool:
	return not f.get("tubes", []).is_empty() or not f.get("nodes", []).is_empty()

static func tube_def(m: String) -> Dictionary:
	return TUBES.get(m, TUBES["mild"])

static func ends(f: Dictionary, tb: Dictionary) -> Array:
	return [Vector2(f.nodes[int(tb.a)]), Vector2(f.nodes[int(tb.b)])]

static func tube_len(f: Dictionary, tb: Dictionary) -> float:
	var e := ends(f, tb)
	return Vector2(e[0]).distance_to(e[1])

## what a tube of length `len` costs: its material per metre, by whole metres (rounded up, at least one)
static func tube_cost(m: String, len: float) -> Dictionary:
	var n: int = maxi(1, ceili(len - 0.001))
	var out := {}
	var c: Dictionary = tube_def(m).cost
	for k in c:
		out[k] = int(c[k]) * n
	return out

## everything the frame holds that came out of cargo: its tubes and its driveline
static func frame_cost(f: Dictionary) -> Dictionary:
	var out := drive_cost(f)
	for tb in f.get("tubes", []):
		var c := tube_cost(String(tb.m), tube_len(f, tb))
		for k in c:
			out[k] = int(out.get(k, 0)) + int(c[k])
	return out

static func frame_mass(f: Dictionary) -> float:
	var kg := 0.0
	for tb in f.get("tubes", []):
		kg += tube_len(f, tb) * float(tube_def(String(tb.m)).kg_m)
	return kg

static func total_len(f: Dictionary) -> float:
	var l := 0.0
	for tb in f.get("tubes", []):
		l += tube_len(f, tb)
	return l

## the sim's parts for the frame: one welded bar per tube on the chassis body (src -1, like a free-placed part)
static func to_sim(f: Dictionary) -> Array:
	var out := []
	for tb in f.get("tubes", []):
		var e := ends(f, tb)
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var len: float = a.distance_to(b)
		if len < 0.01:
			continue
		var td := tube_def(String(tb.m))
		var c: Vector2 = (a + b) * 0.5
		out.append({"t": "frame_tube", "x": int(round(c.x / Parts.PG)), "y": int(round(c.y / Parts.PG)), "rot": 0,
			"cx": c.x, "cy": c.y, "hw": len * 0.5 + 0.03, "hh": SIM_HH, "ang": (b - a).angle(),
			"mass": len * float(td.kg_m), "hp": len * float(td.hp_m), "wheel_r": 0.0, "src": -1, "body": 0, "channel": 0, "sensor": false,
			"fric": 0.7})
	return out

## the distance from p to the nearest tube (INF with none), and that tube's index
static func nearest_tube(f: Dictionary, p: Vector2) -> Array:
	var best := INF
	var bi := -1
	var tubes: Array = f.get("tubes", [])
	for i in tubes.size():
		var e := ends(f, tubes[i])
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, e[0], e[1])
		var d: float = p.distance_to(q)
		if d < best:
			best = d
			bi = i
	return [best, bi]

static func node_at(f: Dictionary, p: Vector2, r := NODE_R) -> int:
	var best := -1
	var bd := r
	var nodes: Array = f.get("nodes", [])
	for i in nodes.size():
		var d: float = p.distance_to(Vector2(nodes[i]))
		if d <= bd:
			bd = d
			best = i
	return best

static func tube_between(f: Dictionary, a: int, b: int) -> int:
	var tubes: Array = f.get("tubes", [])
	for i in tubes.size():
		var t: Dictionary = tubes[i]
		if (int(t.a) == a and int(t.b) == b) or (int(t.a) == b and int(t.b) == a):
			return i
	return -1

## take point i out (and every tube on it); the later points move down one
static func remove_node(f: Dictionary, i: int) -> void:
	var keep := []
	for t in f.tubes:
		if int(t.a) == i or int(t.b) == i:
			continue
		if int(t.a) > i:
			t.a = int(t.a) - 1
		if int(t.b) > i:
			t.b = int(t.b) - 1
		keep.append(t)
	f.tubes = keep
	f.nodes.remove_at(i)

## drop points no tube uses
static func prune(f: Dictionary) -> void:
	for i in range(f.nodes.size() - 1, -1, -1):
		if not f.tubes.any(func(t): return int(t.a) == i or int(t.b) == i):
			remove_node(f, i)

## the frame's pieces that hang together: {node: group}; the biggest group is the frame proper
static func groups(f: Dictionary) -> Dictionary:
	var g := {}
	var n := 0
	for s in f.nodes.size():
		if g.has(s):
			continue
		var todo := [s]
		g[s] = n
		while not todo.is_empty():
			var a: int = todo.pop_back()
			for t in f.tubes:
				var o := -1
				if int(t.a) == a:
					o = int(t.b)
				elif int(t.b) == a:
					o = int(t.a)
				if o >= 0 and not g.has(o):
					g[o] = n
					todo.append(o)
		n += 1
	return g

## the frame's rough box (rig-local metres); an empty Rect2 with no tubes
static func bounds(f: Dictionary) -> Rect2:
	var r := Rect2()
	var first := true
	for v in f.get("nodes", []):
		if first:
			r = Rect2(Vector2(v), Vector2.ZERO)
			first = false
		else:
			r = r.expand(Vector2(v))
	return r

## the colour a tube is drawn in: the frame's paint, else its metal
static func tube_color(f: Dictionary, tb: Dictionary) -> Color:
	var p := String(f.get("paint", ""))
	if p != "":
		return Color(p)
	return Color(String(tube_def(String(tb.m)).col))

## ---------------- the rock crawler: the builder's starting template ----------------
## A long-travel, mid-engine tube buggy: belly rails, a full cage over the seat, a nose and a tail hoop, braced.
## Rig-local metres; the seat is the rig's one grid part, at the origin
## the template frame: a long-travel desert buggy cage (Jim's reference frame: engine behind the driver, nose to the right). Rig-local metres.
const CRAWLER_NODES := [
	Vector2(-2.99, 0.78), Vector2(-2.68, 0.29), Vector2(-2.42, 0.77), Vector2(-1.62, 0.32),       # 0-3 tail: bumper top, bumper foot, upper rail, lower rail
	Vector2(-1.23, 0.77), Vector2(-1.36, 1.38), Vector2(-0.26, 1.29),                             # 4-6 firewall, roof back, roof front
	Vector2(-0.85, 0.55), Vector2(-0.55, -0.41), Vector2(0.26, -0.41), Vector2(0.6, 0.64),    # 7-10 door rail, belly front and back, B pillar foot
	Vector2(1, -0.38), Vector2(1.3, 0.2), Vector2(1.32, 0.75),                            # 11-13 front kick-up, kick top, front shock tower
	Vector2(2.15, 0.7), Vector2(2.1, 0.4), Vector2(-0.85, 0.02),                             # 14-16 nose top, nose foot, firewall foot
]
const CRAWLER_TUBES := [
	[0, 1], [0, 2], [1, 2], [1, 3],             # front bumper and its brace
	[2, 4], [3, 16], [2, 5], [4, 5],            # front rail, lower rail, windscreen pillar, cowl post
	[5, 6], [6, 10],                            # roof, rear pillar
	[4, 7], [7, 10], [10, 13], [13, 14],        # the long side rail, nose to tail
	[14, 15], [15, 12], [12, 11], [11, 9],      # tail and the rear kick-up
	[9, 8], [8, 16], [16, 7], [4, 16],          # belly and the front hoop
	[7, 9], [8, 10], [10, 11], [13, 12],        # the X in the door, rear braces
]
## rig-local metres: where the template's parts go (welds are in cells: x / PG)
const CRAWLER_SEAT := {"t": "pp_seat_driver", "x": -1, "y": 0, "rot": 0}
const CRAWLER_WELDS := [
	{"t": "pp_wheel_offroad", "at": Vector2(1.95, -0.6), "layer": 1, "arm": Vector2(0.26, -0.41), "shock": Vector2(1.32, 0.75)},
	{"t": "pp_wheel_offroad", "at": Vector2(-2.1, -0.6), "layer": 1, "arm": Vector2(-0.85, 0.02), "shock": Vector2(-2.42, 0.77)},
	{"t": "eng_bbv8_74", "at": Vector2(-1.3, 0.5), "layer": 0},
	{"t": "light_pod", "at": Vector2(2.3, 0.9), "layer": 1},
	{"t": "light_pod", "at": Vector2(-1, 1.5), "layer": 1},
]

## the template's driveline: out of the transmission's tail (behind the engine) down to a transfer case, on to the
## rear wheel, and forward along the belly to the front wheel
const CRAWLER_DRIVE := [
	{"pts": [Vector2(-1.3, 0.5), Vector2(-2.75, -0.1), Vector2(-2.1, -0.6)]},
	{"pts": [Vector2(-2.75, -0.1), Vector2(-0.3, -0.32), Vector2(1.95, -0.6)], "branch": true},
]

static func crawler_frame(m := "mild") -> Dictionary:
	var f := empty()
	f["drive"] = CRAWLER_DRIVE.duplicate(true)
	for v in CRAWLER_NODES:
		f.nodes.append(v)
	for t in CRAWLER_TUBES:
		f.tubes.append({"a": t[0], "b": t[1], "m": m})
	f.paint = "c23b22"
	return f

## the template's weld rows for main.load_preset (cells)
static func crawler_weld_rows() -> Array:
	var out := []
	for w in CRAWLER_WELDS:
		var at: Vector2 = w.at
		out.append({"t": w.t, "x": snappedf(at.x / Parts.PG, 0.01), "y": snappedf(at.y / Parts.PG, 0.01), "a": 0.0, "flip": false, "layer": w.layer, "drive": true})
		if w.has("arm"):
			out[-1]["arm"] = w.arm
			out[-1]["shock"] = w.shock
			out[-1]["coil"] = "coil"
	return out

## what the template's suspension costs, on top of its parts and frame (frame_cost counts its driveline)
static func crawler_susp_cost() -> Dictionary:
	var out := {}
	for w in CRAWLER_WELDS:
		if w.has("arm"):
			var c := susp_cost("coil", Vector2(w.arm).distance_to(w.at))
			for k in c:
				out[k] = int(out.get(k, 0)) + int(c[k])
	return out
