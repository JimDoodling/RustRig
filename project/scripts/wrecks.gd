class_name Wrecks
extends Node2D
## Salvage in the world: field wrecks along the road, parts torn off the rig, and dumped cargo piles.
## Field wrecks hold mostly materials; an intact part is rare (7%), as in the prototype.
## Drawn in metres under the PPM-scaled world root.

const INK := Color("1a110b")
const SALVAGE_POOL := {
	"field": ["block_1x1_scrap", "wheel_salvage_r50", "plate_2x1_scrap", "armor_plate_1x1_scrap", "steam_engine_s", "crate_s_scrap", "wedge_1x1_scrap"],
	"raider": ["wheel_salvage_r50", "wheel_salvage_r75", "block_2x1_scrap", "armor_plate_2x1_scrap", "mg_light", "plate_4x1_scrap"],
	"outpost": ["mg_light", "autocannon_20mm", "armor_block_1x1_scrap", "steam_engine_s", "battery_m_salvaged", "winch_s_scrap", "radar_s"],
	"cache": ["wheel_salvage_r75", "wheel_salvage_r100", "winch_m_scrap", "radar_s", "steam_engine_s", "fuel_tank_m_scrap", "battery_m_salvaged", "mg_light", "gpr_s"],
}
const PART_CHANCE := {"field": 0.07, "raider": 0.1, "outpost": 0.55, "cache": 0.85}
const SALVAGE_TIME := 1.8

var list: Array = []   # {x, y, kind, parts: [{t, stars}], mats: {}}
var next_x := 60.0
var sim: IronSim

static func h1(x: float, s: int) -> float:
	var n: int = int(floor(x * 1000.0)) * 374761393 + s * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffffff) / float(0x1000000)

func make_wreck(x: float, kind: String, n: int) -> Dictionary:
	var r := func(q: int) -> float: return h1(x * 7.13 + q * 3.7, 900 + q)
	var mats := {"scrap_plate": maxi(1, int(round(n * (0.8 + r.call(1) * 1.6)))), "scrap_metal": 3 + int(round(n * 3.0 * (0.6 + r.call(9))))}
	if r.call(2) < 0.4:
		mats["copper_wire"] = 1 + int(floor(r.call(3) * n * 0.7))
	if r.call(10) < 0.35:
		mats["bolts"] = 2 + int(r.call(11) * 4)
	if r.call(12) < 0.25:
		mats["iron_gear"] = 1 + int(r.call(13) * 2)
	if r.call(14) < 0.15:
		mats["salvaged_cell"] = 1
	var parts := []
	if kind == "outpost" and r.call(4) < 0.5:
		mats["gold_ore"] = 1
	if r.call(5) < PART_CHANCE.get(kind, 0.08):
		var pool: Array = SALVAGE_POOL.get(kind, SALVAGE_POOL["field"])
		parts.append({"t": pool[int(r.call(6) * pool.size()) % pool.size()], "stars": 1 + int(floor(r.call(7) * r.call(8) * 3.0))})
	return {"x": x, "y": null, "kind": kind, "parts": parts, "mats": mats}

var tree_next_x := 20.0

## procedural field wrecks ahead of the player, deterministic by position; trees in forest and jungle
## (wood, and latex sap from rubber trees: the catalog's "harvest" resources)
func ensure(x: float) -> void:
	while tree_next_x < x + 120.0:
		var b: String = sim.biome_at(tree_next_x)
		if (b == "forest" or b == "jungle") and h1(tree_next_x, 980) < 0.6:
			var rubber: bool = b == "jungle" and h1(tree_next_x, 981) < 0.35
			var mats := {"wood": 2 + int(h1(tree_next_x, 982) * 4.0)}
			if rubber:
				mats["latex_sap"] = 2
			list.append({"x": tree_next_x, "y": null, "kind": "rubber_tree" if rubber else "tree", "parts": [], "mats": mats})
		tree_next_x += 7.0 + h1(tree_next_x, 983) * 16.0
	while next_x < x + 300.0:
		if h1(next_x, 990) < 0.55:
			list.append(make_wreck(next_x, "field", 1 + int(floor(h1(next_x, 991) * 3.0))))
		next_x += 90.0 + h1(next_x, 992) * 160.0

func add(x: float, kind: String, parts: Array, mats: Dictionary) -> Dictionary:
	# merge into a nearby pile of the same kind so repeated dumps stack
	for w in list:
		if w.kind == kind and absf(w.x - x) < 2.0:
			w.parts.append_array(parts)
			for k in mats:
				w.mats[k] = w.mats.get(k, 0) + mats[k]
			return w
	var w := {"x": x, "y": null, "kind": kind, "parts": parts, "mats": mats}
	list.append(w)
	return w

static func mats_total(w: Dictionary) -> int:
	var t := 0
	for k in w.mats:
		t += int(w.mats[k])
	return t

static func has_loot(w: Dictionary) -> bool:
	return w.parts.size() > 0 or mats_total(w) > 0

func wreck_y(w: Dictionary) -> float:
	if w.y == null:
		var s: float = sim.surface_height(w.x)
		w.y = sim.ground_below(w.x, s + 6.0, 40.0)
	return w.y

func nearest(p: Vector2, r: float = 2.6) -> Dictionary:
	var best := {}
	var bd := r
	for w in list:
		if not has_loot(w):
			continue
		var d: float = Vector2(w.x, wreck_y(w) + 0.5).distance_to(p)
		if d < bd:
			bd = d
			best = w
	return best

## wrecks near the rig become physics bodies (loads you can latch or tow); far ones go back to plain data
const MATERIALIZE_R := 22.0
const DEMATERIALIZE_R := 40.0
const HALF := {"field": Vector2(1.3, 0.4), "raider": Vector2(1.1, 0.35), "outpost": Vector2(1.6, 0.5), "cache": Vector2(1.0, 0.45),
	"lost": Vector2(0.8, 0.35), "pile": Vector2(0.5, 0.35)}

static func is_load(w: Dictionary) -> bool:
	return HALF.has(w.kind)

static func mass_of(w: Dictionary) -> float:
	return 60.0 + mats_total(w) * 12.0 + w.parts.size() * 80.0

## metal loads a magnet can hold (dumped ore piles are not)
static func ferrous(w: Dictionary) -> bool:
	return w.kind != "pile" or w.mats.has("scrap_metal") or w.mats.has("iron_ore") or w.mats.has("iron_plate")

func sync(rig: Vector2) -> void:
	var states := {}
	for s in sim.loose_states():
		states[s.id] = s
	for w in list:
		if not is_load(w):
			continue
		var lid = w.get("lid")
		var half: Vector2 = HALF[w.kind]
		if lid == null:
			if has_loot(w) and absf(w.x - rig.x) < MATERIALIZE_R:
				var y: float = wreck_y(w)
				w["lid"] = sim.add_loose_box(Vector2(w.x, y + half.y + 0.02), half, mass_of(w), w.get("angle", 0.0))
			continue
		if states.has(lid):
			var st: Dictionary = states[lid]
			w.x = st.pos.x
			w.y = st.pos.y - half.y
			w["angle"] = st.angle
			w["held"] = st.held
		if not has_loot(w) or absf(w.x - rig.x) > DEMATERIALIZE_R:
			sim.remove_loose(lid)
			w.erase("lid")
			w.angle = 0.0
			w.y = null

## the load whose box contains (or nearly contains) a world point
func load_at(p: Vector2, slack: float = 0.0) -> Dictionary:
	for w in list:
		if w.get("lid") == null:
			continue
		var half: Vector2 = HALF[w.kind]
		var c := Vector2(w.x, w.y + half.y)
		var local: Vector2 = (p - c).rotated(-w.get("angle", 0.0))
		if absf(local.x) <= half.x + slack and absf(local.y) <= half.y + slack:
			return w
	return {}

func to_save() -> Array:
	var out := []
	for w in list:
		var q: Dictionary = w.duplicate(true)
		q.erase("lid")
		q.erase("held")
		out.append(q)
	return out

func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_draw_body()
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("prof_add"):
		m.prof_add("wrecks_draw", Time.get_ticks_usec() - _t0)

func _draw_body() -> void:
	for w in list:
		if not has_loot(w):
			continue
		var y: float = wreck_y(w)
		var x: float = w.x
		if w.get("lid") != null:
			# loads draw in their own rotated frame
			draw_set_transform(Vector2(x, y), w.get("angle", 0.0), Vector2.ONE)
			x = 0.0
			y = 0.0
		else:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if w.kind == "tree" or w.kind == "rubber_tree":
			var hgt: float = 2.2 + fmod(w.x, 1.3)
			draw_line(Vector2(x, y), Vector2(x, y + hgt), Color("4a3222"), 0.22)
			var leaf := Color("3e6a2e") if w.kind == "tree" else Color("2e5a3a")
			draw_circle(Vector2(x, y + hgt + 0.3), 0.9, leaf)
			draw_circle(Vector2(x - 0.5, y + hgt - 0.1), 0.6, leaf.darkened(0.1))
			draw_circle(Vector2(x + 0.5, y + hgt), 0.65, leaf.lightened(0.08))
			continue
		if w.kind == "pile":
			for c in [[-0.5, 0.0], [-0.05, 0.0], [-0.27, 0.36]]:
				var r := Rect2(x + c[0], y + c[1], 0.42, 0.36)
				draw_rect(r, Color("6a5a3a"))
				draw_rect(r, INK, false, 0.04)
			continue
		var rust := Color("6b4a32")
		# a bent frame lying on the ground, a loose wheel, and scattered plates
		var pts := PackedVector2Array([Vector2(x - 1.3, y), Vector2(x + 1.1, y), Vector2(x + 0.8, y + 0.55), Vector2(x - 0.6, y + 0.75), Vector2(x - 1.3, y + 0.35)])
		draw_colored_polygon(pts, rust)
		pts.append(pts[0])
		draw_polyline(pts, INK, 0.05)
		draw_line(Vector2(x - 1.0, y + 0.1), Vector2(x + 0.6, y + 0.6), Color(0, 0, 0, 0.35), 0.05)
		draw_line(Vector2(x - 0.4, y + 0.7), Vector2(x + 0.7, y + 0.05), Color(0, 0, 0, 0.35), 0.05)
		draw_circle(Vector2(x + 1.45, y + 0.4), 0.4, Color("181615"))
		draw_circle(Vector2(x + 1.45, y + 0.4), 0.2, Color("5a5f63"))
		draw_rect(Rect2(x - 2.0, y, 0.5, 0.12), Color("7d6a55"))
		if w.parts.size() > 0:
			draw_circle(Vector2(x, y + 1.0), 0.09, Color(0.44, 0.88, 0.44, 0.9))
		if w.get("held", false):
			draw_arc(Vector2(x, y + 0.4), 1.4, 0, TAU, 24, Color(0.37, 0.94, 0.88, 0.6), 0.05)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
