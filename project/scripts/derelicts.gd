class_name Derelicts
extends Node2D
## Abandoned rigs. A raider beaten in a fight explodes, sits and burns, or is abandoned by its crew (weights in the
## loot table, data/loot/sources.csv, row "raider"); out on the road you also come across rigs left behind, intact
## or burnt out (row "derelict"). Each is a real rig layout (one of the painted preset cars and trucks, worn), with
## loot in its boot rolled from the loot table for how far along the road it lies.
##   Abandoned: walk up and press E to take it over: you drive it away, keep it, build on it. Your old rig stays
##              parked where it was, as another abandoned rig you can come back for (E) or strip.
##   Burning:   too hot to touch until the fire dies (BURN_TIME); then it's burnt out.
##   Burnt out: nothing left to drive; some parts are gone, the rest badly damaged.
## Hold F beside any of them to strip it, a part at a time (the boot's loot first). Once a part is gone it may not
## drive any more.
## They live in the wreck list (kind "derelict": saved, shelved and salvaged like wrecks), with:
##   state ("abandoned", "burning", "burnt", "parked": your own old rig), rig {parts, welds} (the layout, worn),
##   parts (what F strips: the layout as parts, the boot's loot last), burn_t, src ("raider", "road", "yours").
##   look (a beaten raider's): its painted body, kept so the wreck is the same car or truck you fought
##   (Combat.raider_look_of); its layout is a preset of the same kind.
## Drawn by a still VehicleView each (vehicle_view.gd, still mode) while near the rig, or a raider's painted body
## (Combat.draw_still_raider), plus fire and smoke here.

const TAKE_R := 3.2       # m: how close you stand to take one over
const BURN_TIME := 25.0   # s a beaten raider burns
const VIEW_R := 90.0      # m: drawn when this near the rig (or you)
const BURNT_LOSS := 0.4   # share of a burnt rig's parts the fire destroys

var main
var _views := {}          # did -> VehicleView
var _bodies: Node2D = null   # the layer beaten raiders' wrecks are drawn on (_draw_bodies)
static var _next_did := 1
static var _presets: Array = []   # [[part rows], ...] from art/rig/presets
static var _preset_ids: Array = []   # their ids, in step
## the presets a beaten raider's layout is picked from, by its painted body group, so taking one over gives you a
## vehicle of the same kind (a raider car never becomes a van)
const RAIDER_PRESETS := {
	"car": ["preset_blacktop_brawler", "preset_long_nose", "preset_stilt_sedan", "preset_gravel_hatch", "preset_red_sedan",
		"preset_blue_muscle", "preset_police", "preset_orange_coupe", "preset_hatchback", "preset_hearse"],
	"truck": ["preset_red_pickup", "preset_cash_box", "preset_tow_truck", "preset_garbage", "preset_fire_truck"],
}   # bikes and quads (painted with their riders) always explode: Combat.kill_raider

## the painted preset cars and trucks, each a connected layout of catalog parts
static func presets() -> Array:
	if not _presets.is_empty():
		return _presets
	Catalog.ensure()
	var idx = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig/presets/index.json")) if FileAccess.file_exists("res://art/rig/presets/index.json") else null
	for e in (idx.get("presets", []) if idx is Dictionary else []):
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig/presets/" + String(e.json)))
		if not j is Dictionary:
			continue
		var out := []
		for a in j.get("parts", []):
			if not Catalog.parts.has(String(a.id)):
				out = []
				break
			var p := {"t": String(a.id), "x": int(a.x), "y": int(a.y), "rot": 0}
			if a.has("z"):
				p["z"] = float(a.z)
			out.append(p)
		if not out.is_empty() and Parts.connected_ok(out):
			_presets.append(out)
			_preset_ids.append(String(e.id))
	if _presets.is_empty():
		_presets.append(Parts.starter())
		_preset_ids.append("")
	return _presets

## a worn layout: preset picked by u (from those of raider body group `g`, if given), every part at `cond` (0..1 of
## its hp, varied a little)
static func layout(u: float, cond: float, seed_x: float, g := "") -> Array:
	var ps := presets()
	var pick := ps
	if RAIDER_PRESETS.has(g):
		var want: Array = RAIDER_PRESETS[g]
		var sub := []
		for i in ps.size():
			if _preset_ids[i] in want:
				sub.append(ps[i])
		if not sub.is_empty():
			pick = sub
	var rows: Array = pick[int(u * pick.size()) % pick.size()]
	var out := []
	for i in rows.size():
		var p: Dictionary = rows[i].duplicate()
		var hp: float = float(Parts.def(p.t).hp)
		p["hp_left"] = maxf(1.0, hp * clampf(cond * (0.8 + 0.4 * Wrecks.h1(seed_x + i, 7710)), 0.05, 1.0))
		out.append(p)
	return out

## make a derelict at x. state "abandoned", "burning" or "burnt"; src "raider" or "road"; `cond` how worn its parts are;
## `look` a beaten raider's (Combat.raider_look_of): drawn as that raider (a car or truck), its layout a preset of the same kind
static func make(wrecks, x: float, state: String, src: String, cond: float = 0.6, look := {}) -> Dictionary:
	var row: String = "raider" if src == "raider" else "derelict"
	var w: Dictionary = wrecks.make_wreck(x, "field", 1)   # scrap, a little diesel in the tank, biome finds
	w["kind"] = "derelict"
	w["src"] = src
	w["state"] = state
	w["did"] = _next_did
	_next_did += 1
	if not look.is_empty():
		w["look"] = look
	var rig := layout(Wrecks.h1(x, 7701), cond, x, String(look.get("g", "")))
	w["rig"] = {"parts": rig, "welds": []}
	var trunk := []
	for k in int(LootTable.src(row, "trunk_parts", 1.0)):
		trunk.append({"t": Wrecks.roll_part(x, Wrecks.h1(x + k, 7702), row), "stars": 1 + int(Wrecks.h1(x + k, 7703) * 2.2)})
	if Wrecks.h1(x, 7704) < LootTable.src(row, "better_chance", 0.0):
		trunk.append({"t": Wrecks.roll_better(Wrecks.h1(x, 7705), row), "stars": 2})
	w["trunk"] = trunk
	_restock(w)
	if state == "burning":
		w["burn_t"] = BURN_TIME
	elif state == "burnt":
		burn_out(w)
	return w

## what F strips: the layout as parts (the boot's loot last, so it comes off first)
static func _restock(w: Dictionary) -> void:
	var out := []
	for p in w.rig.parts:
		var d := Parts.def(String(p.t))
		out.append(_ent(String(p.t), float(p.get("hp_left", d.hp)), float(d.hp)))
	for q in w.rig.welds:
		var d := Parts.def(String(q.t))
		out.append(_ent(String(q.t), float(q.get("hp_left", d.hp)), float(d.hp)))
	out.append_array(w.get("trunk", []))
	w.parts = out

static func _ent(t: String, hp_left: float, max_hp: float) -> Dictionary:
	var f: float = clampf(hp_left / maxf(0.001, max_hp), 0.01, 1.0)
	return {"t": t, "stars": clampi(int(ceil(f * 3.0)), 1, 3), "hp": f, "from_rig": true}

## the fire's done: some parts are gone, the rest scorched; the diesel burnt off
static func burn_out(w: Dictionary) -> void:
	w.state = "burnt"
	w.erase("burn_t")
	var keep := []
	var i := 0
	for p in w.rig.parts:
		i += 1
		var big: bool = Parts.def(String(p.t)).w * Parts.def(String(p.t)).h >= 6   # the frame and body survive
		if not big and Wrecks.h1(float(w.x) + i, 7720) < BURNT_LOSS:
			continue
		p["hp_left"] = maxf(1.0, float(p.get("hp_left", 1.0)) * (0.15 + 0.2 * Wrecks.h1(float(w.x) + i, 7721)))
		keep.append(p)
	w.rig.parts = keep
	w.mats.erase("diesel")
	if w.has("trunk"):
		w.trunk = w.trunk.filter(func(q): return Wrecks.h1(float(w.x) + String(q.t).length(), 7722) < 0.6)
	_restock(w)

## a raider beaten: "explode", "burn" or "abandon", by the loot table's weights
static func raider_fate(u: float) -> String:
	var ws := {"explode": LootTable.src("raider", "explode", 35.0), "burn": LootTable.src("raider", "burn", 30.0), "abandon": LootTable.src("raider", "abandon", 35.0)}
	return LootTable.pick(ws, u)

## what to call a beaten raider's vehicle, by its look
static func noun(look: Dictionary) -> String:
	return {"car": "car", "truck": "truck", "quad": "quad", "bike": "bike"}.get(String(look.get("g", "")), "buggy")

## a raider's wreck drawn as its own painted body: where that body's centre stands, and its box (for E and F)
func look_pos(w: Dictionary) -> Vector2:
	return Vector2(float(w.x), main.wrecks.wreck_y(w) + 0.85 * float(w.look.get("size", 1.0)))
func box(w: Dictionary) -> Rect2:
	if w.has("look"):
		if main.get("combat") != null:
			var r: Rect2 = main.combat.still_raider_box(w.look, look_pos(w))
			if r.size != Vector2.ZERO:
				return r
		var sz: float = float(w.look.get("size", 1.0))
		return Rect2(Vector2(float(w.x) - 1.5 * sz, main.wrecks.wreck_y(w)), Vector2(3.0 * sz, 1.9 * sz))
	var b := bounds(w.rig.parts)
	return Rect2(origin(w) + b.position, b.size)

## can this layout be driven: wheels (or tracks) under a joined-up body
static func drivable(rows: Array) -> bool:
	if rows.is_empty() or not Parts.connected_ok(rows):
		return false
	return rows.any(func(p): return Parts.is_wheel(String(p.t)) or Parts.def(String(p.t)).role == "track")

## the layout's bounds in rig metres
static func bounds(rows: Array) -> Rect2:
	var r := Rect2()
	var first := true
	for p in rows:
		var q: Rect2 = Parts.rig_rect(p)
		r = q if first else r.merge(q)
		first = false
	return r

## where the layout's origin goes for the rig to stand at w.x on the ground
func origin(w: Dictionary) -> Vector2:
	var b := bounds(w.rig.parts)
	return Vector2(float(w.x) - b.get_center().x, main.wrecks.wreck_y(w) - b.position.y)

## the derelict a player at p could take over (or is beside), or {}
func near(p: Vector2, r: float = TAKE_R) -> Dictionary:
	var best := {}
	var bd := INF
	for w in main.wrecks.list:
		if String(w.kind) != "derelict" or w.rig.parts.is_empty():
			continue
		if box(w).grow(r).has_point(p):
			var d: float = absf(p.x - float(w.x))
			if d < bd:
				bd = d
				best = w
	return best

## E on foot beside a derelict (and not beside your own rig): take it over. True when E was used here
func take_over() -> bool:
	var ps: Dictionary = main.sim.player_state()
	if ps.is_empty():
		return false
	var p: Vector2 = ps.pos
	if main.near_rig(p, 1.6):
		return false
	var w := near(p)
	if w.is_empty():
		return false
	match String(w.state):
		"burning":
			main.hud.toast("It's burning: wait for the fire to die down")
			return true
		"burnt":
			main.hud.toast("Burnt out: nothing left to drive. Hold F to strip what's left")
			return true
	if not drivable(w.rig.parts):
		main.hud.toast("Stripped too far to drive: hold F to take the rest")
		return true
	var st: Dictionary = main.sim.vehicle_state()
	# your old rig stays parked where it is, to come back for or strip
	if not main.parts.is_empty() and not st.is_empty():
		var old := {"parts": main.parts.map(func(q): return _clean(q)), "welds": main.welds.map(func(q): return q.duplicate())}
		var ow := {"x": float(st.pos.x), "y": null, "kind": "derelict", "src": "yours", "state": "parked", "did": _next_did,
			"rig": old, "trunk": [], "parts": [], "mats": {}}
		_next_did += 1
		_restock(ow)
		main.wrecks.list.append(ow)
	# the boot's loot comes with it into your parts inventory
	for q in w.get("trunk", []):
		main.econ.stock.append(main.stock_ent(String(q.t), float(Parts.def(String(q.t)).hp) * 0.9, float(Parts.def(String(q.t)).hp)))
		main.part_found(String(q.t), int(q.get("stars", 1)))
	if not w.mats.is_empty():
		var left: Dictionary = main.econ.add_cargo(w.mats)
		w.mats = left
	var o := origin(w)
	main.parts = w.rig.parts.map(func(q): return q.duplicate())
	main.welds = w.rig.welds.map(func(q): return q.duplicate())
	main.vehicle_view.welds = main.welds
	main._occ_n = -1
	main.facing = 1.0
	main.sim.set_facing(1.0)
	main.wrecks.list.erase(w)
	_drop_view(int(w.did))
	main.ensure_steering()
	main.econ.update_stats(main.working_parts())
	main.apply_drivetrain()
	main.sim.remove_player()
	main.mode = "drive"
	main.sim.build_vehicle(main._sim_parts(), o + Vector2(0, main.spawn_clearance() * 0.5), 0.0)
	main.remember_rig()
	if main.sfx != null:
		main.sfx.play("door_slam", 0.8, 0.5)
	main.hud.toast("Took over the %s: it's your rig now (your old one is parked behind you: E beside it to swap back)" % ("raider's " + noun(w.get("look", {})) if w.src == "raider" else "abandoned rig"), 6.0)
	return true

static func _clean(q: Dictionary) -> Dictionary:
	var c := q.duplicate(true)
	for k in ["cool", "flash", "aim", "hit_t", "active", "ext", "len", "spin", "latched", "vl"]:
		c.erase(k)
	return c

## F stripped part `it` off derelict w: take it off the drawn layout too
static func part_taken(w: Dictionary, it: Dictionary) -> void:
	var from_rig: bool = bool(it.get("from_rig", false))
	it.erase("from_rig")   # it's an ordinary stock entry now
	if not from_rig:
		if w.has("trunk"):
			for k in w.trunk.size():
				if String(w.trunk[k].t) == String(it.t):
					w.trunk.remove_at(k)
					break
		return
	for src in [w.rig.parts, w.rig.welds]:
		# the outermost of its kind comes off (wheels and bolt-ons before the frame they hang on)
		var best := -1
		var bs := -INF
		for k in src.size():
			if String(src[k].t) != String(it.t):
				continue
			var s: float = absf(float(src[k].x)) + absf(float(src[k].y))
			if s > bs:
				bs = s
				best = k
		if best >= 0:
			src.remove_at(best)
			return

func tick(dt: float, ref: Vector2) -> void:
	for w in main.wrecks.list:
		if String(w.kind) != "derelict":
			continue
		if String(w.state) == "burning":
			w.burn_t = float(w.get("burn_t", BURN_TIME)) - dt
			if float(w.burn_t) <= 0.0:
				burn_out(w)
				_drop_view(int(w.did))   # redrawn scorched
	_sync_views(ref)
	if _bodies == null:
		_bodies = Node2D.new()
		_bodies.show_behind_parent = true
		if main.has_method("grade_material"):
			_bodies.material = main.grade_material()
		_bodies.draw.connect(_draw_bodies)
		add_child(_bodies)
	_bodies.queue_redraw()
	queue_redraw()

func _drop_view(did: int) -> void:
	if _views.has(did):
		_views[did].queue_free()
		_views.erase(did)

func _sync_views(ref: Vector2) -> void:
	var live := {}
	for w in main.wrecks.list:
		if String(w.kind) != "derelict" or w.rig.parts.is_empty() or absf(float(w.x) - ref.x) > VIEW_R:
			continue
		var did := int(w.get("did", 0))
		if did <= 0:
			w["did"] = _next_did
			did = _next_did
			_next_did += 1
		live[did] = true
		if w.has("look"):
			continue   # a raider's: drawn as its own painted body (_draw)
		var v: VehicleView = _views.get(did)
		if v == null:
			v = VehicleView.new()
			v.still = true
			if main.has_method("grade_material"):
				v.material = main.grade_material()
			if String(w.state) == "burnt":
				v.modulate = Color(0.32, 0.27, 0.24)
			add_child(v)
			_views[did] = v
		v.parts = w.rig.parts
		v.welds = w.rig.welds
		v.state = {"pos": origin(w), "angle": 0.0, "wheels": [], "bodies": []}
		v.queue_redraw()
	for did in _views.keys():
		if not live.has(did):
			_drop_view(did)

## beaten raiders' wrecks: the very car or truck you fought, on its wheels while it has any. On a layer
## of their own behind the fire, colour-graded for the time of day like the raiders themselves
func _draw_bodies() -> void:
	if main == null or main.get("combat") == null:
		return
	for w in main.wrecks.list:
		if String(w.kind) != "derelict" or not w.has("look") or w.rig.parts.is_empty() or absf(float(w.x) - main.ref_pos.x) > VIEW_R:
			continue
		var tint: Color = {"burnt": Color(0.32, 0.27, 0.24), "burning": Color(0.75, 0.62, 0.55)}.get(String(w.state), Color(0.85, 0.85, 0.85))
		var whl: bool = w.rig.parts.any(func(p): return Parts.is_wheel(String(p.t)) or Parts.def(String(p.t)).role == "track")
		main.combat.draw_still_raider(_bodies, w.look, look_pos(w), tint, whl)

func _draw() -> void:
	if main == null:
		return

	var t: float = Time.get_ticks_msec() / 1000.0
	for w in main.wrecks.list:
		if String(w.kind) != "derelict" or w.rig.parts.is_empty():
			continue
		var b: Rect2
		var o: Vector2
		if w.has("look"):
			if absf(float(w.x) - main.ref_pos.x) > VIEW_R:
				continue
			b = box(w)   # its body is drawn by _bodies, behind the fire
			o = Vector2.ZERO
		elif not _views.has(int(w.get("did", 0))):
			continue
		else:
			b = bounds(w.rig.parts)
			o = origin(w)
		var top := o + Vector2(b.get_center().x, b.end.y)
		if String(w.state) == "burning":
			# flames licking up off the body, and a column of black smoke
			for k in 7:
				var fx: float = lerpf(b.position.x + 0.3, b.end.x - 0.3, float(k) / 6.0)
				var hgt: float = 0.6 + 0.5 * sin(t * 9.0 + k * 1.7) + 0.3 * sin(t * 13.0 + k)
				var base := o + Vector2(fx, b.end.y - 0.3)
				var pts := PackedVector2Array([base + Vector2(-0.28, 0), base + Vector2(0.28, 0), base + Vector2(0.05 * sin(t * 7.0 + k), hgt)])
				draw_colored_polygon(pts, Color(1.0, 0.45 + 0.2 * sin(t * 11.0 + k), 0.1, 0.85))
				var inner := PackedVector2Array([base + Vector2(-0.12, 0), base + Vector2(0.12, 0), base + Vector2(0.0, hgt * 0.55)])
				draw_colored_polygon(inner, Color(1.0, 0.9, 0.4, 0.9))
			for k in 6:
				var ph: float = fmod(t * 0.35 + k / 6.0, 1.0)
				draw_circle(top + Vector2(sin(k * 2.1 + t * 0.5) * 0.6 + ph * 1.5, 0.8 + ph * 7.0), 0.5 + ph * 1.6, Color(0.08, 0.07, 0.07, 0.55 * (1.0 - ph)))
		elif String(w.state) == "burnt":
			# a last wisp of smoke
			for k in 3:
				var ph: float = fmod(t * 0.2 + k / 3.0, 1.0)
				draw_circle(top + Vector2(ph * 0.8, 0.4 + ph * 4.0), 0.25 + ph * 0.8, Color(0.3, 0.3, 0.3, 0.25 * (1.0 - ph)))
