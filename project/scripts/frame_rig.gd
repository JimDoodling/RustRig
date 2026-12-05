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

## the frame's paint (the colour upgrade set): id -> [name, colour]; "" = bare metal (each tube shows its material)
const PAINTS := [
	["", "Bare metal"], ["c23b22", "Rescue red"], ["e0a526", "Hazard yellow"], ["2f6d3a", "Army green"],
	["2c5fa8", "Cobalt blue"], ["e8e4da", "Bone white"], ["1d1d1f", "Satin black"], ["d0611c", "Safety orange"],
	["6b3fa0", "Plum crazy"], ["8fb339", "Lime squeeze"],
]

static func empty() -> Dictionary:
	return {"nodes": [], "tubes": [], "paint": ""}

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

static func frame_cost(f: Dictionary) -> Dictionary:
	var out := {}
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
const CRAWLER_NODES := [
	Vector2(-1.95, -0.15), Vector2(-0.55, -0.45), Vector2(0.95, -0.45), Vector2(2.2, -0.1),     # 0-3 belly rail, tail to nose
	Vector2(-1.85, 0.65), Vector2(-0.45, 1.75), Vector2(1.05, 1.75), Vector2(2.1, 0.6),         # 4-7 tail hoop, roof, nose hoop
	Vector2(-0.5, 0.6), Vector2(1.0, 0.6),                                                       # 8-9 door bar
	Vector2(-1.2, 1.1),                                                                          # 10 rear brace top
]
const CRAWLER_TUBES := [
	[0, 1], [1, 2], [2, 3],          # belly
	[0, 4], [4, 10], [10, 5], [5, 6], [6, 7], [7, 3],   # the outer hoop
	[1, 8], [8, 5], [2, 9], [9, 6],  # B and A pillars (through the door bar)
	[4, 8], [8, 9], [9, 7],          # door bar, tail to nose
	[0, 8], [3, 9], [10, 8],         # diagonal braces
]
## rig-local metres: where the template's parts go (welds are in cells: x / PG)
const CRAWLER_SEAT := {"t": "pp_seat_driver", "x": 0, "y": 0, "rot": 0}
const CRAWLER_WELDS := [
	{"t": "pp_wheel_offroad", "at": Vector2(-1.6, -0.6), "layer": 1},
	{"t": "pp_wheel_offroad", "at": Vector2(1.95, -0.6), "layer": 1},
	{"t": "eng_sbv8_57", "at": Vector2(-1.15, 0.2), "layer": 0},
	{"t": "light_pod", "at": Vector2(2.3, 0.75), "layer": 1},
	{"t": "light_pod", "at": Vector2(1.15, 1.9), "layer": 1},
]

static func crawler_frame(m := "mild") -> Dictionary:
	var f := empty()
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
	return out
