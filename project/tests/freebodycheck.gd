extends SceneTree
## no snapping in build mode: the rig's main body (a painted car body) carried and set down goes exactly where the
## cursor puts it, off the grid, while every other part stays put on screen; the rig still holds together when you
## drive off. And draw order: a part over a car body's painting (below its footprint) counts as overlapping it, so the
## body can be bumped in front of it.
## Run: godot --headless --path project --script res://tests/freebodycheck.gd
var main: Node
var f := 0
var fails := []
var before := {}
var want := Vector2.ZERO
var body_t := ""
var n_rest := 0
func _check(ok: bool, what: String) -> void:
	print(("FREEBODYCHECK ok   " if ok else "FREEBODYCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

## every drawn thing's centre in the world: grid parts by their painting or footprint, free parts by their mount
func _world_centres() -> Array:
	var st: Dictionary = main.sim.vehicle_state()
	var out := []
	for p in main.parts:
		if String(p.t) == body_t:
			continue
		var d := Parts.def(String(p.t))
		var art: bool = d.stats.has("art") and d.stats.has("art_rect") and not Parts.is_wheel(String(p.t))
		out.append([String(p.t), Vector2(st.pos) + (Parts.drawn_rect(p).get_center() if art else Parts.center(p))])
	for wd in main.welds:
		out.append([String(wd.t), Vector2(st.pos) + Parts.mount_center(wd)])
	out.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and (a[1].x < b[1].x or (a[1].x == b[1].x and a[1].y < b[1].y))))
	return out

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig/presets/preset_ice_cream.json"))
		var ps := []
		for a in j.parts:
			ps.append({"t": String(a.id), "x": int(a.x), "y": int(a.y), "rot": 0, "z": float(a.get("z", 0))})
		main.parts = ps
		main.welds = []
		main.vehicle_view.welds = main.welds
		main._rebuild()
		main._key_event(KEY_B)
	if f == 50:
		_check(main.mode == "build", "in build mode")
		var r: int = Parts.root_part(main.parts)
		body_t = String(main.parts[r].t)
		n_rest = main.parts.size() - 1
		before = {"c": _world_centres()}
		var st: Dictionary = main.sim.vehicle_state()
		# carry the body and set it down 0.3 of a cell right and 0.2 up of where it was: no grid cell is there
		main.carry_cab = r
		var p: Dictionary = main.parts[r]
		var sz: Vector2i = Parts.dims(p)
		var corner := Vector2(float(p.x) + 0.3, float(p.y) + 0.2)
		var local := Vector2(corner.x + (sz.x - 1) * 0.5, corner.y + (sz.y - 1) * 0.5) * Parts.PG
		want = Vector2(st.pos) + local
		main.mouse_override = Vector2(st.pos) + local
		var g: Dictionary = main._ghost_info(st)
		_check(g.ok and absf(float(g.fx) - 0.3) < 0.01 and absf(float(g.fy) - 0.2) < 0.01, "the carried body's ghost sits off the grid, on the cursor (ok %s %s, off %.2f, %.2f)" % [g.ok, g.why, g.fx, g.fy])
		# R turns the carried body a quarter turn, and its painting turns with it
		main.rotate_in_hand(1, false)
		var g2: Dictionary = main._ghost_info(st)
		var q := {"t": body_t, "x": 0, "y": 0, "rot": int(g2.rot)}
		var ar: Array = Parts.def(body_t).stats.art_rect
		var dr: Rect2 = Parts.drawn_rect(q)
		_check(int(g2.rot) % 2 == 1 and absf(dr.size.x - float(ar[3]) * Parts.PG) < 0.01 and absf(dr.size.y - float(ar[2]) * Parts.PG) < 0.01, "R turns the carried body and its painting (rot %d, drawn %s)" % [int(g2.rot), dr.size])
		main.rotate_in_hand(-1, false)
		main._place_part()
		main.mouse_override = null
	if f == 52:
		var st: Dictionary = main.sim.vehicle_state()
		var r: int = Parts.root_part(main.parts)
		var p: Dictionary = main.parts[r]
		var c: Vector2 = Vector2(st.pos) + Parts.center(p)
		_check(c.distance_to(want) < 0.02, "the body went down where the cursor put it (%.3f m off)" % c.distance_to(want))
		var now: Array = _world_centres()
		var b: Array = before.c
		var moved := 0.0
		for k in mini(b.size(), now.size()):
			moved = maxf(moved, (b[k][1] as Vector2).distance_to(now[k][1]))
		_check(now.size() == b.size() and moved < 0.02, "every other part stayed put on screen (%d -> %d, moved at most %.3f m)" % [b.size(), now.size(), moved])
		_check(main.parts.size() == 1 and main.welds.size() == n_rest + 0, "the rest of the rig became free parts (%d grid, %d free)" % [main.parts.size(), main.welds.size()])
		var held: Dictionary = main._welds_attached()
		_check(held.size() == main.welds.size(), "they all still hold onto the body (%d of %d)" % [held.size(), main.welds.size()])
		# draw order: a part over the body's painting, below its footprint, counts as overlapping it
		var frame := -1
		for k in main.welds.size():
			if String(main.welds[k].t).begins_with("pp_frame"):
				frame = k
		_check(frame >= 0, "the frame is a free part now")
		if frame >= 0:
			main.welds[frame]["z"] = 50.0   # drawn over the body
			var bc: Vector2 = Parts.drawn_rect(main.parts[r]).get_center()
			var z0: float = Parts.zof(main.parts[r], false)
			# the frame is frontmost there, so bump the body by pointing at it above the frame
			for k in 6:   # one step a press, past the nearest thing it overlaps each time
				main.bump_part(1, Vector2(bc.x, bc.y + 0.3))
			_check(Parts.zof(main.parts[r], false) > 50.0, "bumped forward, the body goes in front of the frame over its painting (z %.1f -> %.1f)" % [z0, Parts.zof(main.parts[r], false)])
		main._key_event(KEY_B)
	if f == 80:
		_check(main.mode != "build", "out of build mode")
		_check(main.welds.size() == n_rest, "nothing fell off when leaving build mode (%d of %d free parts kept)" % [main.welds.size(), n_rest])
		print("FREEBODYCHECK OK" if fails.is_empty() else "FREEBODYCHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
