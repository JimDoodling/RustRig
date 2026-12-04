class_name LooseParts
## Loose parts in build mode. Every part can be picked up, the rig's main body too, and set down anywhere in the air
## within reach of the rig, joined on or not. Leaving build mode, whatever isn't joined to the rig's main body falls
## to the ground where it hung, as a pile of lost parts: salvage it (F) to get it back, or drive off and lose it.
## Coming back into build mode, the pieces lying near the rig float back up, in rows above it, to be fitted again.

const REACH := 6.0     # m: how far outside the rig's outline a part may hang loose
const LIFT_R := 40.0   # m: dropped pieces this near the rig float back up into build mode

## the rig's outline (rig-local metres): grid parts and welded panels
static func bounds(main) -> Rect2:
	var r := Rect2()
	var first := true
	for p in main.parts:
		var c: Vector2 = Parts.center(p)
		var s: Vector2 = Vector2(Parts.dims(p)) * Parts.PG
		var pr := Rect2(c - s * 0.5, s)
		r = pr if first else r.merge(pr)
		first = false
	for wd in main.welds:
		var c: Vector2 = Parts.mount_center(wd)
		var d := Parts.def(String(wd.t))
		var s := Vector2(float(d.get("w", 1)), float(d.get("h", 1))) * Parts.PG
		var pr := Rect2(c - s * 0.5, s)
		r = pr if first else r.merge(pr)
		first = false
	return r

## a part centred at `local` (rig-local metres) is within reach of the rig to hang there loose
static func in_reach(main, local: Vector2) -> bool:
	if main.parts.is_empty():
		return true
	return bounds(main).grow(REACH).has_point(local)

## no cell of `probe` is taken by a part in `base`
static func free_spot(base: Array, probe: Dictionary) -> bool:
	var occ := Parts.occupancy(base)
	for c in Parts.cells(probe):
		if occ.has(c):
			return false
	return true

static func _world(st: Dictionary, local: Vector2) -> Vector2:
	return Vector2(st.pos) + local.rotated(float(st.get("angle", 0.0)))

## the parts that stay the rig: of the joined-up groups (two parts join across a shared edge, as Parts.connected_ok
## has it), the one carrying the most wheels, then the biggest, with the wheels hanging under it. A main body lifted
## off into the air on its own doesn't take the rig with it: the group on the wheels stays
static func keep_set(parts: Array) -> Array:
	var owner := {}
	for i in parts.size():
		if Parts.is_wheel(parts[i].t):
			continue
		for c in Parts.cells(parts[i]):
			owner[c] = i
	var done := {}
	var best: Array = []
	var best_score := -1.0
	for i0 in parts.size():
		if Parts.is_wheel(parts[i0].t) or done.has(i0):
			continue
		var comp := {i0: true}
		var stack := [i0]
		while not stack.is_empty():
			var i: int = stack.pop_back()
			var p: Dictionary = parts[i]
			for c in Parts.cells(p):
				for dname in Parts.DIRS:
					var n: Vector2i = c + Parts.DIRS[dname]
					if not owner.has(n) or comp.has(owner[n]):
						continue
					var q: Dictionary = parts[owner[n]]
					if Parts.side_type(p, dname) in Parts.NO_JOINT or Parts.side_type(q, Parts._opposite(dname)) in Parts.NO_JOINT:
						continue
					comp[owner[n]] = true
					stack.append(owner[n])
		var solid := {}
		var ncells := 0
		for i in comp:
			done[i] = true
			for c in Parts.cells(parts[i]):
				solid[c] = parts[i]
				ncells += 1
		var out := []
		var wheels := 0
		for k in parts.size():
			if comp.has(k):
				out.append(parts[k])
			elif Parts.is_wheel(parts[k].t) and Parts._wheel_supported(parts[k], solid):
				out.append(parts[k])
				wheels += 1
		var score: float = wheels * 10000.0 + ncells
		if score > best_score:
			best_score = score
			best = out
	return best

## leaving build mode: what isn't joined to the main body falls. Returns how many parts fell, or -1 when nothing
## would be left of the rig (build mode stays open)
static func shed(main) -> int:
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty() or main.parts.is_empty():
		return 0
	var keep: Array = keep_set(main.parts)
	if keep.is_empty():
		main.hud.toast("Nothing holds together: join the parts up before you drive", 4.0)
		return -1
	var drops := []   # [world position, stock entry]
	for p in main.parts:
		if keep.has(p):
			continue
		var d := Parts.def(String(p.t))
		var ent: Dictionary = main.stock_ent(String(p.t), float(p.get("hp_left", d.hp)), float(d.hp))
		main._pack_into(ent, keep)   # a crate that falls takes the cargo that no longer fits
		drops.append([_world(st, Parts.center(p)), ent])
	main.parts = keep
	main._occ_n = -1
	var held: Dictionary = main._welds_attached()
	for k in range(main.welds.size() - 1, -1, -1):
		if held.has(k):
			continue
		var wd: Dictionary = main.welds[k]
		var d := Parts.def(String(wd.t))
		drops.append([_world(st, Parts.mount_center(wd)), main.stock_ent(String(wd.t), float(wd.get("hp_left", d.hp)), float(d.hp))])
		main.welds.remove_at(k)
	if main.vehicle_view != null:
		main.vehicle_view.welds = main.welds
	for e in drops:
		var w: Dictionary = main.wrecks.add(float(e[0].x), "lost", [e[1]], {})
		w["build_drop"] = true
	if not drops.is_empty():
		main.hud.toast("%d loose part%s fell to the ground: hold F by %s to pick %s up, or leave %s" % [drops.size(), "" if drops.size() == 1 else "s",
			"it" if drops.size() == 1 else "them", "it" if drops.size() == 1 else "them", "it" if drops.size() == 1 else "them"], 5.0)
	return drops.size()

## entering build mode: the parts lying near the rig float back up, in rows above it. Returns how many
static func lift(main) -> int:
	var st: Dictionary = main.sim.vehicle_state()   # (empty just after the rig is rebuilt: then where it was)
	var x: float = float(st.pos.x) if not st.is_empty() else float(main.ref_pos.x)
	var got := []
	for w in main.wrecks.list.duplicate():
		# (one held on a winch or in a claw stays where it is)
		if String(w.kind) != "lost" or absf(float(w.x) - x) > LIFT_R or w.parts.is_empty() or bool(w.get("held", false)):
			continue
		if w.get("lid") != null:   # lying near the rig it's a physical load: take its body out of the world
			main.sim.remove_loose(w.lid)
			w.erase("lid")
		got.append_array(w.parts)
		w.parts = []
		if not Wrecks.has_loot(w):
			main.wrecks.list.erase(w)
	if got.is_empty():
		return 0
	# rows above the rig, a cell apart, starting over its left end
	var b := bounds(main)
	var pg: float = Parts.PG
	var left: float = b.position.x / pg + 0.5
	var row_y: float = b.end.y / pg + 2.0
	var cx := left
	var row_h := 1
	var into_stock := 0
	for ent in got:
		var t := String(ent.t)
		var d := Parts.def(t)
		if Parts.grid_only(t) or not Parts.live_weld({"t": t}):
			main.econ.stock.append(ent)   # tracks, joints, legs and drills only go on the grid: back to the inventory
			into_stock += 1
			continue
		var w: int = int(d.get("w", 1))
		var h: int = int(d.get("h", 1))
		if cx + w > left + 16.0:
			cx = left
			row_y += row_h + 1
			row_h = 1
		var wd := {"t": t, "x": cx + (w - 1) * 0.5, "y": row_y + (h - 1) * 0.5, "a": 0.0, "flip": false, "layer": 1,
			"hp_left": main.stock_hp(ent, float(d.hp))}
		if String(d.get("role", "")) == "wheel":
			wd["drive"] = false
		main.welds.append(wd)
		cx += w + 1
		row_h = maxi(row_h, h)
	if main.vehicle_view != null:
		main.vehicle_view.welds = main.welds
	main._rebuild()
	var n: int = got.size() - into_stock
	main.hud.toast("%d part%s you left lying here float above the rig: fit %s on, or %s fall%s again when you drive%s" % [n, "" if n == 1 else "s",
		"it" if n == 1 else "them", "it" if n == 1 else "they", "s" if n == 1 else "", (" (%d back in your inventory)" % into_stock) if into_stock > 0 else ""], 5.0)
	return got.size()
