class_name Wrecks
extends Node2D
## Salvage in the world: field wrecks along the road, parts torn off the rig, and dumped cargo piles.
## Field wrecks hold mostly materials; an intact part is rare (7%), as in the prototype.
## Drawn in metres under the PPM-scaled world root.

const INK := Color("1a110b")
const SALVAGE_POOL := {
	"field": ["block_1x1_scrap", "wheel_salvage_r50", "plate_2x1_scrap", "armor_plate_1x1_scrap", "diesel_engine_s_scrap", "crate_s_scrap", "wedge_1x1_scrap"],
	"raider": ["wheel_salvage_r50", "wheel_salvage_r75", "block_2x1_scrap", "armor_plate_2x1_scrap", "mg_light", "plate_4x1_scrap"],
	"outpost": ["mg_light", "autocannon_20mm", "armor_block_1x1_scrap", "diesel_engine_s_scrap", "battery_m_salvaged", "winch_s_scrap", "radar_s"],
	"cache": ["wheel_salvage_r75", "wheel_salvage_r100", "winch_m_scrap", "radar_s", "diesel_engine_s_scrap", "fuel_tank_m_scrap", "battery_m_salvaged", "mg_light", "gpr_s"],
}
## the chance a find holds a part, by kind: now from the loot table (data/loot/sources.csv, part_chance)
const PART_CHANCE := {"field": 0.3, "raider": 0.5, "outpost": 0.7, "cache": 0.9, "warlord": 1.0}
static func part_chance(kind: String) -> float:
	return LootTable.src(kind, "part_chance", float(PART_CHANCE.get(kind, 0.08)))
## fight and loot: a found part can be anything in the catalog the road has reached, rarer the higher its tier. The
## numbers live in the loot table (data/loot/*.csv, LootTable): each tier's from_km and weight, each part's tier,
## weight multiplier, own from_km and allowed sources
static var _loot_pool := {}   # pool key -> [[part id, cumulative weight]]; source "" pools are keyed by an int
static var _src_pool := {}    # "source:key" -> the same, for parts limited to some sources

## a random part for loot at road distance x, picked with u in 0..1: catalog parts that can be made (have a recipe)
## and have a working role, weighted by the loot table. `source` (a sources.csv name) leaves out parts the sheet
## keeps to other sources
const DECOR_SHARE := 0.1
static func roll_part(_x: float, u: float, source := "") -> String:
	var pool := loot_pool(source)
	if pool.is_empty():
		return "block_1x1_scrap"
	var target: float = u * float(pool[-1][1])
	for e in pool:
		if float(e[1]) >= target:
			return String(e[0])
	return String(pool[-1][0])

## a better find: better_rolls rolls (the source's, else 3) and the rarest kept (highest tier, then the least common)
static func roll_better(u: float, source := "") -> String:
	var n := maxi(1, int(LootTable.src(source, "better_rolls", 3.0)))
	var best := ""
	var best_k := []
	for k in n:
		var t := roll_part(0.0, u if k == 0 else h1(u * 1000.0 + float(k) * 7.31, 9901), source)
		var tier: int = LootTable.part_tier(t, int(Parts.def(t).get("tier", 1)))
		var key := [tier, -LootTable.part_weight(t, tier, 1.0)]
		if best == "" or key > best_k:
			best = t
			best_k = key
	return best

## the loot table's pick list for a source ("" any): [[part id, cumulative weight]]. Where along the road doesn't
## matter (the Studio's Loot page reads chances off it)
static func loot_pool(source := "") -> Array:
	var pools: Dictionary = _loot_pool if source == "" else _src_pool
	var pk = 0 if source == "" else source
	if not pools.has(pk):
		Catalog.ensure()
		var list := []
		var acc := 0.0
		for id in Catalog.parts:
			var d := Parts.def(id)
			if d.get("role", "") == "" or not Catalog.recipes.has(String(Catalog.parts[id].get("recipe", ""))):
				continue
			if d.w * d.h > 16 or String(id).begins_with("art_") or d.get("role", "") == "cockpit":
				continue
			if Research.always_known(String(id)):
				continue
			var tier: int = LootTable.part_tier(String(id), int(d.get("tier", 1)))
			if not LootTable.allowed(String(id), source) or not Parts.art_signed(String(id)):   # unticked in the Studio
				continue
			# decor, seats and fancy controls are finds too, but there are hundreds of them: each weighs a tenth of
			# a working part by default, so together they are a fair share of the rolls, not most of them
			var dx: float = DECOR_SHARE if Parts.is_decor(String(id)) or Parts.is_controls(String(id)) else 1.0
			var wgt: float = LootTable.part_weight(String(id), tier, dx)
			if wgt <= 0.0:
				continue
			acc += wgt
			list.append([id, acc])
		pools[pk] = list
	return pools[pk]

## forget the pick lists (the loot table changed)
static func clear_loot_pools() -> void:
	_loot_pool.clear()
	_src_pool.clear()
## past 5 km the salvage pools add steel-era parts
const DEEP_POOL := ["wheel_salvage_r100", "autocannon_20mm", "winch_m_scrap", "radar_s", "battery_m_salvaged", "fuel_tank_m_scrap",
	"gpr_s", "armor_block_1x1_scrap", "screw_s_steel", "buoyancy_s_scrap"]
## each biome's own raw materials turn up in its wrecks
const BIOME_LOOT := {"grassland": ["clay", "bauxite", "coal"], "jungle": ["latex_sap", "bauxite"], "forest": ["wood", "coal"],
	"desert": ["saltpeter", "copper_ore", "sand"], "salt_flats": ["rock_salt"], "tundra": ["nickel_ore", "water_ice"],
	"mountains": ["copper_ore", "quartz", "gold_ore"], "volcanic": ["sulfur"]}
const SALVAGE_TIME := 1.8

var list: Array = []   # {x, y, kind, parts: [{t, stars}], mats: {}}
## what lies far from the rig: wrecks and trees set aside (out of the per-frame lists) by 500 m stretch, and put back
## when the rig comes within reach again, so a return trip finds the road as you left it
const SHELF_M := 500.0
var archive := {}      # int(x / SHELF_M) -> [entries]

func shelve(entries: Array) -> void:
	for e in entries:
		var b: int = int(floor(float(e.x) / SHELF_M))
		if not archive.has(b):
			archive[b] = []
		archive[b].append(e)

func unshelve(x: float) -> void:
	if archive.is_empty():
		return
	for b in range(int(floor((x - 700.0) / SHELF_M)), int(floor((x + 700.0) / SHELF_M)) + 1):
		if archive.has(b):
			list.append_array(archive[b])
			archive.erase(b)
var next_x := 60.0
var sim: IronSim

static var world_seed := 0   # set by main: every placement hash below follows the world seed
static func h1(x: float, s: int) -> float:
	var n: int = int(floor(x * 1000.0)) * 374761393 + (s + world_seed * 7919) * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffffff) / float(0x1000000)

func make_wreck(x: float, kind: String, n: int) -> Dictionary:
	var r := func(q: int) -> float: return h1(x * 7.13 + q * 3.7, 900 + q)
	n += int(clampf(x / 4000.0, 0.0, 4.0))   # the further east, the richer the pickings
	n = maxi(1, int(round(n * GameTune.g("loot"))))
	var mats := {"scrap_plate": maxi(1, int(round(n * (0.8 + r.call(1) * 1.6)))), "scrap_metal": 3 + int(round(n * 3.0 * (0.6 + r.call(9))))}
	if r.call(2) < 0.4:
		mats["copper_wire"] = 1 + int(floor(r.call(3) * n * 0.7))
	if r.call(10) < 0.35:
		mats["bolts"] = 2 + int(r.call(11) * 4)
	if r.call(12) < 0.25:
		mats["iron_gear"] = 1 + int(r.call(13) * 2)
	if r.call(14) < 0.15:
		mats["salvaged_cell"] = 1
	if r.call(24) < 0.45:   # diesel siphoned out of a wreck's tank
		mats["diesel"] = 2 + int(r.call(25) * (3 + n))
	if sim != null and r.call(15) < 0.6:
		var bl: Array = BIOME_LOOT.get(String(sim.biome_at(x)), [])
		if not bl.is_empty():
			var it: String = bl[int(r.call(16) * bl.size()) % bl.size()]
			mats[it] = mats.get(it, 0) + 1 + int(r.call(17) * (2 + n))
	# iron stock: rods and plate have no early recipe (a press and a smelter are rare finds), so wrecks give a few
	if r.call(31) < 0.3:
		mats["iron_rod"] = 1 + int(r.call(32) * 3.0)
	if r.call(33) < 0.2:
		mats["iron_plate"] = 1 + int(r.call(34) * 2.0)
	# raiders carry belts for their guns: fighting pays for the ammo it uses (the gun has no other early supply)
	if kind == "raider":
		mats["ammo_mg"] = 1 + int(r.call(30) * 2.0)
	elif kind == "outpost":
		mats["ammo_mg"] = 4 + int(r.call(30) * 5.0)
	elif kind == "warlord":
		mats["ammo_mg"] = 6 + int(r.call(30) * 6.0)
	var parts := []
	if kind == "outpost" and r.call(4) < 0.5:
		mats["gold_ore"] = 1
	# finding parts is how you learn them (reverse engineering), so the wrecks near the start always hold one
	if r.call(5) < part_chance(kind) or (kind == "field" and absf(x) < 700.0):
		parts.append({"t": roll_part(x, r.call(6), kind), "stars": 1 + int(floor(r.call(7) * r.call(8) * 3.0))})
		if r.call(26) < LootTable.src(kind, "better_chance", 0.4 if kind in ["outpost", "cache"] else 0.0):
			parts.append({"t": roll_better(r.call(27), kind), "stars": 1 + int(r.call(28) * 2.5)})   # a better find
	if kind == "warlord":
		for q in int(LootTable.src(kind, "extra_parts", 2.0)):
			parts.append({"t": roll_better(r.call(20 + q), kind), "stars": 2 + int(r.call(22 + q) * 1.99)})
	return {"x": x, "y": null, "kind": kind, "parts": parts, "mats": mats}

var tree_next_x := 20.0
var pileup_next_x := 900.0   # highway pileups: the next stretch to roll for one (saved)
var pileups: Array = []      # {x, n, guard, sprung}: where they lie, for the scavengers that may be at one
const PILEUP_LANDS := ["highway", "town", "ruins"]
var stash_next_x := 400.0   # buried stashes: the next spot to look for a cave floor (saved)

## buried stashes: now and then (random gaps) a cache of salvage lies on a cave floor 5-22 m down. It stays hidden
## until the ground there is seen (dug to, or ground radar), and has to be reached on foot to salvage
func _cave_floor(x: float) -> float:
	var s: float = sim.surface_height(x)
	var y: float = s - 5.0
	while y > s - 22.0:
		if not sim.is_solid(Vector2(x, y)) and not sim.is_solid(Vector2(x, y + 1.0)) and sim.is_solid(Vector2(x, y - 0.3)):
			return y - 0.25
		y -= 0.25
	return NAN

## procedural field wrecks ahead of the player, deterministic by position; trees in forest and jungle
## (wood, and latex sap from rubber trees: the catalog's "harvest" resources)
func ensure(x: float) -> void:
	unshelve(x)
	while tree_next_x < x + 120.0:
		var b: String = sim.biome_at(tree_next_x)
		# trees root in soil or mud, not on bare rock, sand or snow
		var gm: String = sim.ground_material(Vector2(tree_next_x, sim.surface_height(tree_next_x) - 0.2))
		if (b == "forest" or b == "jungle") and h1(tree_next_x, 980) < 0.6 and gm in ["Topsoil", "Dirt", "Clay", "Mud", "Gravel"]:
			var rubber: bool = b == "jungle" and h1(tree_next_x, 981) < 0.35
			var mats := {"wood": 2 + int(h1(tree_next_x, 982) * 4.0)}
			if rubber:
				mats["latex_sap"] = 2
			list.append({"x": tree_next_x, "y": null, "kind": "rubber_tree" if rubber else "tree", "parts": [], "mats": mats})
		tree_next_x += 7.0 + h1(tree_next_x, 983) * 16.0
	while stash_next_x < x + 300.0:
		for dx in [0.0, 6.0, -6.0, 12.0]:
			var fy: float = _cave_floor(stash_next_x + dx)
			if not is_nan(fy):
				var st: Dictionary = make_wreck(stash_next_x + dx, "cache", 4)
				st.kind = "stash"
				st.y = fy
				list.append(st)
				break
		stash_next_x += 400.0 - log(1.0 - minf(h1(stash_next_x, 1500), 0.97)) * 650.0
	# pileups: on the old highway and in the towns and ruins, now and then 4-6 burnt-out vehicles lie piled across
	# the road, each worth picking over; some have scavengers already at work
	while pileup_next_x < x + 300.0:
		var px: float = pileup_next_x
		if not PILEUP_LANDS.has(String(sim.biome_at(px))):
			pileup_next_x += 120.0   # look on until the old-world lands begin
			continue
		if h1(px, 1601) < 0.7 and sim.water_level(px) < sim.surface_height(px) - 0.3:
			var n: int = 4 + int(h1(px, 1602) * 3.0)
			for i in n:
				var wx: float = px + float(i) * (3.2 + h1(px + i, 1603) * 2.4)
				var w: Dictionary = make_wreck(wx, "field", 2 + int(h1(wx, 1604) * 3.0))
				w["pileup"] = true
				list.append(w)
			pileups.append({"x": px, "n": n, "guard": h1(px, 1605) < 0.4, "sprung": false})
		pileup_next_x += 250.0 + h1(px, 1606) * 300.0
	while next_x < x + 300.0:
		# wreck fields (the sim's scrap-rich bands) are thick with wrecks; elsewhere they lie at random, scattered gaps
		var field: bool = sim.is_wreck_field(next_x)
		if absf(next_x) > 300.0 and h1(next_x, 995) < LootTable.src("derelict", "spawn_chance", 0.06):
			# now and then a rig left behind on the road (Derelicts): abandoned, or burnt out
			var dstate: String = LootTable.pick({"abandoned": LootTable.src("derelict", "abandon", 60.0), "burnt": LootTable.src("derelict", "burnt", 40.0)}, h1(next_x, 996))
			list.append(Derelicts.make(self, next_x, dstate, "road", 0.35 + 0.4 * h1(next_x, 997)))
		elif h1(next_x, 990) < (0.9 if field else 0.5):
			# now and then a salvage cache instead of a plain wreck: rich pickings, found at random
			var cache: bool = absf(next_x) > 400.0 and h1(next_x, 993) < 0.07
			list.append(make_wreck(next_x, "cache" if cache else "field", (3 if cache else 1) + int(floor(h1(next_x, 991) * 3.0))))
		next_x += (35.0 + h1(next_x, 992) * 70.0) if field else (90.0 - log(1.0 - minf(h1(next_x, 992), 0.97)) * 150.0)
	# far behind the road ahead, natural wrecks and trees are forgotten (scavengers): the list, walked by several
	# per-frame loops, stays short however far the rig goes; the player's own piles, lost parts and parked sections stay
	if list.size() > 150:
		var near := func(w): return absf(float(w.x) - x) < 1500.0 or w.kind in ["pile", "lost", "section"] or w.get("lid") != null or w.has("story")
		shelve(list.filter(func(w): return not near.call(w)))
		list = list.filter(near)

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
const HALF := {"warlord": Vector2(1.8, 0.6), "field": Vector2(1.3, 0.4), "raider": Vector2(1.1, 0.35), "outpost": Vector2(1.6, 0.5), "cache": Vector2(1.0, 0.45),
	"lost": Vector2(0.8, 0.35), "pile": Vector2(0.5, 0.35), "section": Vector2(1.2, 0.5)}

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
		if w.kind == "derelict":
			continue   # an abandoned rig: drawn as a rig (Derelicts)
		if w.kind == "tree" or w.kind == "rubber_tree":
			# generated trees (art/world/journey): a pine, an oak or a birch per tree, sized a little at random
			var tnames: Array = ["tree_0", "tree_1", "tree_2", "tree_3"] if w.kind == "tree" else ["tree_1"]
			var tn: String = tnames[int(h1(w.x, 984) * tnames.size()) % tnames.size()]
			if WorldArt.tex("journey", tn) != null:
				WorldArt.draw(self, "journey", tn, Vector2(x, y - 0.15), WorldArt.height("journey", tn) * (0.75 + 0.5 * h1(w.x, 985)), h1(w.x, 986) < 0.5)
				continue
			var hgt: float = 2.2 + fmod(w.x, 1.3)
			draw_line(Vector2(x, y), Vector2(x, y + hgt), Color("4a3222"), 0.22)
			var leaf := Color("3e6a2e") if w.kind == "tree" else Color("2e5a3a")
			draw_circle(Vector2(x, y + hgt + 0.3), 0.9, leaf)
			draw_circle(Vector2(x - 0.5, y + hgt - 0.1), 0.6, leaf.darkened(0.1))
			draw_circle(Vector2(x + 0.5, y + hgt), 0.65, leaf.lightened(0.08))
			continue
		if w.kind == "stash":
			if not sim.is_revealed(Vector2(x, y + 0.3)):
				continue   # still buried in the dark
			# crates under a rotting tarp, with a glint of metal
			for c in [[-0.9, 0.0, 0.75, 0.6], [-0.1, 0.0, 0.8, 0.72], [-0.55, 0.6, 0.65, 0.5]]:
				var r := Rect2(x + c[0], y + c[1], c[2], c[3])
				draw_rect(r, Color("5a4630"))
				draw_rect(r, INK, false, 0.04)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 1.05, y + 0.3), Vector2(x - 0.6, y + 1.3), Vector2(x + 0.5, y + 1.1), Vector2(x + 0.95, y + 0.4)]), Color(0.32, 0.36, 0.26, 0.85))
			draw_circle(Vector2(x + 0.3, y + 0.4), 0.09 + 0.04 * sin(Time.get_ticks_msec() / 300.0), Color(1.0, 0.9, 0.6, 0.9))
			continue
		if w.kind == "pile":
			_draw_pile(w, x, y)
			continue
		if w.has("section") and not w.section.is_empty():
			_draw_section(w, x, y)
			continue
		if (w.kind == "raider" or w.get("pileup", false)) and WorldArt.tex("journey", "rwreck_0") != null:
			# a destroyed raider: one of the painted burnt-out wrecks (art/world/journey)
			var rn: String = "rwreck_%d" % (int(h1(w.x, 987) * 5.0) % 5)
			WorldArt.draw(self, "journey", rn, Vector2(x, y - 0.1), 1.5, h1(w.x, 988) < 0.5)
			if w.parts.size() > 0:
				draw_circle(Vector2(x, y + 1.9), 0.09, Color(0.44, 0.88, 0.44, 0.9))
			continue
		# any other wreck (field, outpost, cache, lost, warlord): one of the painted scrap heaps, wreck sized
		var wk: int = int(h1(w.x, 431) * 24.0) % 24
		if WorldArt.tex("piles", "scrap_%02d" % wk) != null:
			var wh: float = {"warlord": 1.9, "outpost": 1.7, "field": 1.5, "cache": 1.3, "lost": 1.2}.get(w.kind, 1.4)
			WorldArt.draw(self, "piles", "scrap_%02d" % wk, Vector2(x, y - 0.08), wh, h1(w.x, 432) < 0.5)
			if w.parts.size() > 0:
				draw_circle(Vector2(x, y + wh + 0.25), 0.09, Color(0.44, 0.88, 0.44, 0.9))
			if w.get("held", false):
				FastDraw.arc(self, Vector2(x, y + 0.4), 1.4, 0, TAU, 24, Color(0.37, 0.94, 0.88, 0.6), 0.05)
			continue
		var rust := Color("6b4a32")
		# a bent frame lying on the ground, a loose wheel, and scattered plates
		var pts := PackedVector2Array([Vector2(x - 1.3, y), Vector2(x + 1.1, y), Vector2(x + 0.8, y + 0.55), Vector2(x - 0.6, y + 0.75), Vector2(x - 1.3, y + 0.35)])
		draw_colored_polygon(pts, rust)
		pts.append(pts[0])
		FastDraw.polyline(self, pts, INK, 0.05)
		draw_line(Vector2(x - 1.0, y + 0.1), Vector2(x + 0.6, y + 0.6), Color(0, 0, 0, 0.35), 0.05)
		draw_line(Vector2(x - 0.4, y + 0.7), Vector2(x + 0.7, y + 0.05), Color(0, 0, 0, 0.35), 0.05)
		draw_circle(Vector2(x + 1.45, y + 0.4), 0.4, Color("181615"))
		draw_circle(Vector2(x + 1.45, y + 0.4), 0.2, Color("5a5f63"))
		draw_rect(Rect2(x - 2.0, y, 0.5, 0.12), Color("7d6a55"))
		if w.parts.size() > 0:
			draw_circle(Vector2(x, y + 1.0), 0.09, Color(0.44, 0.88, 0.44, 0.9))
		if w.get("held", false):
			FastDraw.arc(self, Vector2(x, y + 0.4), 1.4, 0, TAU, 24, Color(0.37, 0.94, 0.88, 0.6), 0.05)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## a parked rig section (dropped by decouplers): its parts' footprints in their own layout and colours, shrunk to fit
## its load box, with a dock marker on top
func _draw_section(w: Dictionary, x: float, y: float) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in w.section:
		var r: Rect2 = Parts.rig_rect(q)
		lo = Vector2(minf(lo.x, r.position.x), minf(lo.y, r.position.y))
		hi = Vector2(maxf(hi.x, r.end.x), maxf(hi.y, r.end.y))
	var half: Vector2 = HALF["section"]
	var sz := hi - lo
	var k: float = minf(1.0, minf(half.x * 2.0 / maxf(0.1, sz.x), half.y * 2.0 / maxf(0.1, sz.y)))
	var org := Vector2(x - sz.x * k * 0.5, y)
	for q in w.section:
		var r: Rect2 = Parts.rig_rect(q)
		var rr := Rect2(org + (r.position - lo) * k, r.size * k)
		var d := Parts.def(q.t)
		var c: Color = d.color.lerp(Color("6b4a32"), 0.35)
		if Parts.is_wheel(q.t):
			draw_circle(rr.get_center(), minf(rr.size.x, rr.size.y) * 0.5, Color("181615"))
			draw_circle(rr.get_center(), minf(rr.size.x, rr.size.y) * 0.22, Color("5a5f63"))
			continue
		draw_rect(rr, c)
		draw_rect(rr, INK, false, 0.03)
	var top := Vector2(x, y + sz.y * k + 0.25)
	draw_line(top + Vector2(-0.25, 0), top + Vector2(0.25, 0), Color(0.37, 0.94, 0.88, 0.8), 0.05)
	draw_line(top + Vector2(0, -0.12), top + Vector2(0, 0.12), Color(0.37, 0.94, 0.88, 0.8), 0.05)

## dropped piles (art/world/piles, Krea sheets): ore, stone, sand, coal and wood show their own material's pile; an ore
## with no painting of its own shows the grey stone pile tinted its colour; anything else (scrap, plates, parts) is
## one of 24 scrap heaps, fixed per pile by where it lies. Bigger drops make bigger piles.
const PILE_ART := {"iron_ore": "iron", "bauxite": "iron", "stone": "stone", "nickel_ore": "stone", "copper_ore": "copper",
	"coal": "coal", "coke": "coal", "sand": "sand", "quartz": "pale", "water_ice": "pale", "titanium_ore": "pale",
	"tungsten_ore": "dark", "rock_salt": "salt", "saltpeter": "salt", "phosphate": "mixed", "sulfur": "yellow",
	"gold_ore": "yellow", "clay": "clay", "wood": "wood", "dirt": "clay"}
func _draw_pile(w: Dictionary, x: float, y: float) -> void:
	var top := ""
	var most := -1
	for k in w.mats:
		if int(w.mats[k]) > most:
			most = int(w.mats[k])
			top = String(k)
	var n: float = float(mats_total(w))
	var flip: bool = h1(w.x, 412) < 0.5
	var foot := Vector2(x, y - 0.06)
	var tint := Color.WHITE
	var name := ""
	if PILE_ART.has(top):
		name = "ore_" + String(PILE_ART[top])
	elif Catalog.ORE_COLORS.has(top) and top != "scrap_metal":
		name = "ore_stone"
		tint = Color(String(Catalog.ORE_COLORS[top][0])).lerp(Color.WHITE, 0.35)
	if name != "" and WorldArt.tex("piles", name) != null:
		WorldArt.draw(self, "piles", name, foot, clampf(0.55 + 0.06 * sqrt(n), 0.55, 1.2), flip, tint)
		return
	var k: int = int(h1(w.x, 411) * 24.0) % 24
	if WorldArt.tex("piles", "scrap_%02d" % k) != null:
		WorldArt.draw(self, "piles", "scrap_%02d" % k, foot, clampf(0.7 + 0.07 * sqrt(n), 0.7, 1.4), flip)
		return
	for c in [[-0.5, 0.0], [-0.05, 0.0], [-0.27, 0.36]]:
		var r := Rect2(x + c[0], y + c[1], 0.42, 0.36)
		draw_rect(r, Color("6a5a3a"))
		draw_rect(r, INK, false, 0.04)
