class_name Hud
extends Control
## Minimal HUD for the vertical slice: status panel, cargo, build bar, toasts.

const AMBER := Color("ffb347")
var lines_left: Array = []
var lines_right: Array = []
var bottom := ""
var toasts: Array = []  # [text, time_left]
var dump_lines: Array = []
var build_lines: Array = []
var labels: Array = []  # [screen pos, text, colour]
var main_ref = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func toast(t: String) -> void:
	toasts.append([t, 3.0])
	if toasts.size() > 5:
		toasts.pop_front()

func refresh(main, st: Dictionary) -> void:
	main_ref = main
	var v: Vector2 = st.get("vel", Vector2.ZERO)
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	lines_left = [
		{"drive": "DRIVING · IRONROAD SLICE", "build": "BUILD MODE · rig on jack stands", "foot": "ON FOOT · jetpack %d%%" % int(main.sim.player_state().get("jet", 0.0) * 100), "drone": "DRONE · battery %d%% · hold %d/%d" % [int(main.drone.batt / main._drone_bmax() * 100), Economy.ore_count(main.drone.hold), main.DRONE_CAP]}[main.mode],
		"Speed  %d km/h" % int(abs(v.x) * 3.6),
		"Mass   %d kg" % int(st.get("mass", 0)),
		"Torque %d N·m" % int(st.get("torque", 0)),
		"Zone   %s · %s" % [["plains", "rolling hills", "rock garden", "badlands"][main.sim.zone_at(pos.x)], main.sim.biome_at(pos.x).replace("_", " ") + (" · wreck field" if main.sim.is_wreck_field(pos.x) else "")],
		"%d m east" % int(pos.x),
		"Hull   %d%%   ·   LV %d" % [_hull(main.parts), main.combat.player_level()],
		"Fuel   %d (coal, coke, wood)" % (main.econ.cargo.get("coal", 0) + main.econ.cargo.get("coke", 0) + main.econ.cargo.get("wood", 0)),
		"Power  %d / %d kW%s" % [int(main.production.site_power.rig.supply), int(main.production.site_power.rig.demand), "" if main.production.site_power.rig.ratio >= 0.99 else "  (%d%%)" % int(main.production.site_power.rig.ratio * 100)],
		"Bulk   %d / %d   Load %d / %d kg" % [Economy.ore_count(main.econ.cargo), main.econ.stats.get("cap", 20), int(st.get("mass", 0)), int(main.econ.stats.get("wheel_load", 0))],
		("Air    %d km/h · lift %d N" % [int(st.get("airspeed", 0.0) * 3.6), int(st.get("lift", 0.0))]) if main.parts.any(func(p): return Parts.def(p.t).role == "wing") else "",
		"Research %s" % (("%s %d/%d" % [main.research.node(main.research.current).name, int(main.research.rp), int(main.research.cost(main.research.current))]) if main.research.current != "" else "idle (U) · %d banked" % int(main.research.bank)),
	]
	lines_left = lines_left.filter(func(l): return l != "")
	var near = null
	for o in main.combat.outposts:
		if not o.dead and (near == null or absf(o.x - pos.x) < absf(near.x - pos.x)):
			near = o
	if near != null:
		lines_left.append("Outpost LV %d  %d m  HP %d/%d" % [Combat.outpost_level(near), int(near.x - pos.x), int(maxf(0.0, near.hp)), int(near.max)])
	if main.mode == "foot" or main.player_hp < 100.0 and not main.sim.player_state().is_empty():
		lines_left.append("Health %d" % int(main.player_hp))
	if main.mode == "foot":
		lines_left.append("Pack   %d ore · %d dirt" % [Economy.ore_count(main.econ.pack), main.econ.pack.dirt])
	lines_right = ["RIG CARGO"]
	var held: Array = main.econ.cargo.keys().filter(func(k): return main.econ.cargo[k] > 0)
	held.sort()
	for k in held.slice(0, 16):
		lines_right.append("%-16s %4d" % [Catalog.item_name(k), main.econ.cargo[k]])
	if held.size() > 16:
		lines_right.append("+%d more (J)" % (held.size() - 16))
	if main.econ.stock.size() > 0:
		lines_right.append("SALVAGED PARTS")
		for it in main.econ.stock:
			lines_right.append("%s %s" % [Parts.def(it.t).name, "*".repeat(it.stars)])
	var fl := 0
	for k in main.econ.cargo:
		if Catalog.is_fluid(k):
			fl += main.econ.cargo[k]
	if main.econ.fluid_cap > 0 or fl > 0:
		lines_left.append("Fluids %d / %d L" % [fl, main.econ.fluid_cap])
	if not main.camp.parts.is_empty():
		var cp: Dictionary = main.production.site_power.camp
		lines_left.append("Camp   %d parts · %s · %d/%d kW" % [main.camp.parts.size(), "linked" if main.production.camp_linked else "out of range", int(cp.supply), int(cp.demand)])
	build_lines = []
	if main.mode == "build":
		var l: Array = main.build_list()
		var cat: String = Parts.CATEGORIES[main.build_cat]
		build_lines.append("BUILD %s · %s  (TAB category, G rig/ground, wheel or 1-0 pick, R rotate, LMB place, RMB remove)" % ["ON THE RIG" if main.build_target == "rig" else "ON THE GROUND (camp)", cat.replace("_", " & ").to_upper()])
		var g: Dictionary = main.vehicle_view.ghost
		var lo: int = maxi(0, mini(main.build_sel - 4, l.size() - 9))
		for i in range(lo, mini(l.size(), lo + 9)):
			var d: Dictionary = Parts.def(l[i])
			var cost := []
			for k in d.cost:
				cost.append("%d %s" % [d.cost[k], Catalog.item_name(k)])
			var mark: String = ">" if i == main.build_sel else " "
			var stock: String = " [salvaged x%d]" % main.econ.stock.filter(func(it): return it.t == l[i]).size() if main.econ.stock_index(l[i]) >= 0 else ""
			build_lines.append("%s %d %s  %dx%d  %d kg%s   %s" % [mark, i - lo + 1, d.name, d.w, d.h, int(d.mass), stock, ", ".join(cost)])
		if l.is_empty():
			build_lines.append("  nothing researched in this category yet (U)")
		if not g.is_empty() and not g.ok:
			build_lines.append("  ! " + g.why)
		bottom = "B exit build mode"
	elif main.mode == "foot":
		bottom = "A/D walk · W/SPACE jump, hold SPACE jetpack · LMB dig · RMB place dirt · hold F salvage · Q drone · J dump · E board rig"
	elif main.mode == "drone":
		bottom = "WASD fly · LMB mine · RMB repair rig part (uses iron) · Q recall"
	else:
		bottom = "A/D drive · SPACE brake · W/S tilt · SHIFT thrust · V rotors · 1-4 pistons · T/MMB winch, G next · Q drone · J dump · E exit · B build · BKSP right rig"
	if main.cmd_on:
		bottom = "COMMAND · drag select · RMB order (enemy = attack, rig = escort, ground = move) · N build drone (18 iron, 10 copper) · X deploy turret (20 iron, 8 copper) · C all · Z exit"
	elif main.mode == "foot":
		bottom = "A/D walk · W/SPACE jump/jetpack · 1 %s  2 rifle · LMB use · RMB dirt · G charge (%d) · hold F salvage · C workshop · Q drone · Z command · E board" % [main.tool_name, main.econ.pack.charges]
	elif main.mode == "drive":
		bottom = "A/D drive · SPACE brake · F drill · T winch · K production · U research · C workshop · J dump · Z command · E exit · B build · H help · F5 save"
	dump_lines = []
	if main.prod_open:
		dump_lines.append("PRODUCTION · 1-9 pick machine · [ ] change recipe · 0 stop · K close")
		var ms: Array = main.all_machines()
		for i in ms.size():
			var p: Dictionary = ms[i][1]
			var d: Dictionary = Parts.def(p.t)
			var r: Dictionary = Catalog.recipes.get(p.get("recipe", ""), {})
			var what: String = "idle"
			if not r.is_empty():
				var ins := []
				for k in r.inputs:
					ins.append("%d %s" % [r.inputs[k], Catalog.item_name(k)])
				var outs := []
				for k in r.outputs:
					outs.append("%d %s" % [r.outputs[k], Catalog.item_name(k)])
				what = "%s -> %s  %d%%" % [", ".join(ins), ", ".join(outs), int(p.get("prog", 0.0) / float(r.time_s) * 100)]
				if p.get("blocked", "") != "":
					what += "  (short of %s)" % Catalog.item_name(p.blocked)
			dump_lines.append("%s%d  %s [%s]  %s" % [">" if i == main.prod_sel else " ", i + 1, d.name, ms[i][0], what])
		if ms.is_empty():
			dump_lines.append("  no machines yet: build a Workbench Mk1 on the ground (B, G)")
	if main.logic_open:
		dump_lines.append("LOGIC · 1-9 pick · TAB input slot · [ ] change it (SHIFT: B) · - = output · , . constant · ; operation · ENTER edit script · O close")
		var lp: Array = main.logic_parts()
		for i in lp.size():
			var p: Dictionary = lp[i]
			var c: Dictionary = main.logic.cfg(p)
			var opn := ""
			if p.t == "comparator":
				opn = " " + Logic.CMP_OPS[int(c.op) % Logic.CMP_OPS.size()]
			elif p.t == "math_unit":
				opn = " " + Logic.MATH_OPS[int(c.op) % Logic.MATH_OPS.size()]
			var src := func(k: String) -> String: return ("%.1f" % float(c.k)) if k == "const" else "%s=%.2f" % [k.get_slice("@", 0) + "." + k.get_slice(".", 1) if k.contains("@") else k, float(main.logic.values.get(k, 0.0))]
			var slot: String = Logic.SLOTS[int(c.get("slot", 0))]
			var ins: String = "A: %s  B: %s" % [src.call(c.a), src.call(c.b)]
			if p.t.begins_with("controller"):
				ins = "in0 %s · in1 %s · in2 %s · in3 %s  [%s]  %s" % [src.call(c.a), src.call(c.b), src.call(c.get("c", "const")), src.call(c.get("d", "const")), c.get("expr", ""), ("ERROR " + c.error) if c.has("error") else ""]
			dump_lines.append("%s%d %s%s  %s  (slot %s)  -> %s  = %.2f" % [">" if i == main.logic_sel else " ", i + 1, Parts.def(p.t).name, opn, ins, slot, c.out, float(p.get("logic_q", 0.0))])
		if lp.is_empty():
			dump_lines.append("  no logic parts on the rig (research Basic Controls / Logic Gates, then build them)")
		var sens := []
		for k in main.logic.values:
			if String(k).contains("@"):
				sens.append("%s %.1f" % [String(k).get_slice("@", 0).replace("_", " ") + "." + String(k).get_slice(".", 1), main.logic.values[k]])
		if sens.size() > 0:
			dump_lines.append("  sensors: " + ", ".join(sens.slice(0, 6)))
	if main.research_open:
		var rs = main.research
		dump_lines.append("RESEARCH · %d nodes done · 1-9 start a node (samples are taken from cargo) · U close" % rs.done.size())
		var labs: int = main.parts.filter(func(p): return Parts.def(p.t).role == "lab").size() + main.camp.parts.filter(func(p): return Parts.def(p.t).role == "lab").size()
		dump_lines.append("  labs: %d · current: %s" % [labs, ("%s %.1f / %d RP" % [rs.node(rs.current).name, rs.rp, int(rs.cost(rs.current))]) if rs.current != "" else "none (%.1f RP banked)" % rs.bank])
		var av: Array = rs.available()
		for i in mini(9, av.size()):
			var n: Dictionary = av[i]
			var smp := []
			for k in n.cost.samples:
				smp.append("%d %s" % [n.cost.samples[k], Catalog.item_name(k)])
			dump_lines.append("%d  [era %d] %s · %d RP%s · unlocks %d parts" % [i + 1, n.era, n.name, int(rs.cost(n.id)), (" + samples: " + ", ".join(smp)) if smp.size() > 0 and not rs.samples_paid.has(n.id) else "", n.unlocks_parts.size()])
	if main.craft_open:
		dump_lines.append("WORKSHOP · number to craft · C close")
		for i in Economy.RECIPES.size():
			var r: Dictionary = Economy.RECIPES[i]
			var cost := []
			for k in r.cost:
				cost.append("%d %s" % [r.cost[k], Catalog.item_name(k)])
			var ok: bool = main.econ.affordable(r.cost)
			var known: bool = main.research.unlocked(r.get("unlock", []))
			dump_lines.append("%d  %s   [%s]%s" % [i + 1, r.n, ", ".join(cost), "  - needs research" if not known else ("" if ok else "  - short")])
	if main.dump_open:
		dump_lines.append("DUMP CARGO · number dumps 5, SHIFT+number dumps all · J close")
		var di: Array = main.econ.dump_items()
		for i in di.size():
			var k: String = di[i]
			dump_lines.append("%d  %-13s %d" % [i + 1, Catalog.item_name(k), main.econ.cargo.get(k, 0)])
	labels = []
	for i in main.parts.size():
		var p: Dictionary = main.parts[i]
		if p.t.begins_with("display"):
			labels.append([main.world_to_screen(main._part_world(st, i) + Vector2(0, 0.6)), "%.2f" % float(p.get("logic_q", 0.0)), Color("5ff0e0")])
	var ref: Vector2 = main.sim.player_state().get("pos", pos) if main.mode == "foot" else pos
	for w in main.wrecks.list:
		if not Wrecks.has_loot(w) or absf(w.x - ref.x) > 14.0:
			continue
		var what := ""
		match w.kind:
			"pile": what = "DUMPED CARGO"
			"lost": what = "YOUR LOST PARTS"
			"tree": what = "TREE"
			"rubber_tree": what = "RUBBER TREE"
			_: what = "WRECK"
		var inside := "scrap" if Wrecks.mats_total(w) > 0 else "picked over"
		if w.kind == "pile" or w.kind.ends_with("tree"):
			var bits := []
			for k in w.mats:
				if w.mats[k] > 0:
					bits.append("%d %s" % [w.mats[k], Catalog.item_name(k)])
			inside = ", ".join(bits)
		var txt := what + " · " + inside + (" + something intact" if w.parts.size() > 0 else "")
		var sp: Vector2 = main.world_to_screen(Vector2(w.x, main.wrecks.wreck_y(w) + 1.4))
		labels.append([sp, txt, Color("ffd080")])
		if main.mode == "foot" and main.wrecks.nearest(ref) == w:
			labels.append([sp + Vector2(0, -16), ("Hold F to chop" if w.kind.ends_with("tree") else "Hold F to salvage") + (" %d%%" % int(main.salvage_t / Wrecks.SALVAGE_TIME * 100) if main.salvage_t > 0 else ""), Color("6fe06f")])
	var dt := get_process_delta_time()
	for t in toasts:
		t[1] -= dt
	toasts = toasts.filter(func(t): return t[1] > 0)
	queue_redraw()

func _hull(parts: Array) -> int:
	var have := 0.0
	var full := 0.0
	for p in parts:
		var d: Dictionary = Parts.def(p.t)
		if Parts.def(p.t).role == "cockpit":
			continue
		full += d.hp
		have += maxf(0.0, p.get("hp_left", d.hp))
	return int(100.0 * have / maxf(full, 1.0))

func _panel(r: Rect2) -> void:
	draw_rect(r, Color(0.06, 0.05, 0.04, 0.8))
	draw_rect(r, Color(AMBER, 0.5), false, 1.0)

func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_draw_body()
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("prof_add"):
		m.prof_add("hud_draw", Time.get_ticks_usec() - _t0)

func _draw_body() -> void:
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	_panel(Rect2(12, 12, 300, 24 + lines_left.size() * 22))
	for i in lines_left.size():
		draw_string(font, Vector2(26, 36 + i * 22), lines_left[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, AMBER if i == 0 else Color("f2e6d0"))
	_panel(Rect2(size.x - 232, 12, 220, 24 + lines_right.size() * 20))
	for i in lines_right.size():
		draw_string(font, Vector2(size.x - 218, 34 + i * 20), lines_right[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("cdb999") if i == 0 else Color("e8dcc8"))
	draw_string(font, Vector2(0, size.y - 20), bottom, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("f2e6d0"))
	if main_ref != null:
		_minimap(size)
		if main_ref.cmd_on and main_ref.cmd_drag != null:
			var r := Rect2(main_ref.cmd_drag, get_viewport().get_mouse_position() - main_ref.cmd_drag).abs()
			draw_rect(r, Color(0.37, 0.94, 0.88, 0.12))
			draw_rect(r, Color(0.37, 0.94, 0.88, 0.8), false, 1.0)
		if main_ref.cmd_on:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.37, 0.94, 0.88, 0.6), false, 3.0)
	# stack labels that would overlap
	var placed: Array = []
	for l in labels:
		var p: Vector2 = l[0]
		var w: float = font.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var moved := true
		while moved:
			moved = false
			for q in placed:
				if absf(q[0].y - p.y) < 15.0 and absf(q[0].x - p.x) < (q[1] + w) / 2.0 + 8.0:
					p.y = q[0].y - 16.0
					moved = true
		placed.append([p, w])
		draw_string(font, p - Vector2(200, 0), l[1], HORIZONTAL_ALIGNMENT_CENTER, 400, 12, l[2])
	if build_lines.size() > 0:
		var br := Rect2(size.x / 2 - 470, size.y - 60 - build_lines.size() * 20, 940, 14 + build_lines.size() * 20)
		_panel(br)
		for i in build_lines.size():
			draw_string(font, br.position + Vector2(14, 18 + i * 20), build_lines[i], HORIZONTAL_ALIGNMENT_LEFT, 912, 13, AMBER if i == 0 else (Color("ff8060") if build_lines[i].begins_with("  !") else Color("e8dcc8")))
	if dump_lines.size() > 0:
		var r := Rect2(size.x / 2 - 440, size.y / 2 - 170, 880, 30 + dump_lines.size() * 24)
		_panel(r)
		for i in dump_lines.size():
			draw_string(font, r.position + Vector2(18, 26 + i * 24), dump_lines[i], HORIZONTAL_ALIGNMENT_LEFT, 850, 14 if i == 0 else 13, AMBER if i == 0 else Color("e8dcc8"))
	if main_ref != null and main_ref.help_open:
		var lines := [
			"IRONROAD · CONTROLS (H to close)",
			"Drive:    A/D throttle · SPACE brake · W/S tilt · SHIFT thrusters · V rotors · 1-4 pistons · F drill arm",
			"          T or middle mouse: winch to cursor, G next winch · BACKSPACE right the rig · mouse wheel zoom",
			"Drone:    Q launch/recall (needs a drone bay) · WASD fly · LMB mine · RMB repair the part under the cursor",
			"On foot:  E leave/board · A/D walk · W/SPACE jump, hold for jetpack · W/S on ladders · 1 pickaxe, 2 rifle",
			"          LMB dig/shoot · RMB place dirt · G throw charge · hold F at a wreck to salvage",
			"Rig:      B build (1-0 / wheel pick, R rotate) · C workshop · J dump cargo · Z command mode",
			"Command:  drag select drones · RMB order · N build combat drone · X deploy turret · C select all",
			"Game:     F5 save · F9 load · P pause · H help",
		]
		var r := Rect2(size.x / 2 - 420, size.y / 2 - 150, 840, 30 + lines.size() * 24)
		_panel(r)
		for i in lines.size():
			draw_string(font, r.position + Vector2(18, 28 + i * 24), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if i == 0 else 13, AMBER if i == 0 else Color("e8dcc8"))
	if main_ref != null and main_ref.paused:
		draw_string(font, Vector2(0, size.y / 2 - 180), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, AMBER)
	for i in toasts.size():
		draw_string(font, Vector2(0, 124 + i * 24), toasts[i][0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(1, 0.85, 0.6, clampf(toasts[i][1], 0, 1)))

## strip map across the top: terrain profile, outposts and bands (colour = level relative to yours), wrecks,
## ridges and enemies. Without radar you only see 120 m; radar extends it to 600 m, long radar to 2000 m.
func _minimap(size: Vector2) -> void:
	var m = main_ref
	var mw: float = minf(640.0, size.x - 640.0)
	if mw < 240.0:
		return
	var mh := 74.0
	var mx: float = size.x / 2 - mw / 2
	var my := 14.0
	var ref: Vector2 = m.ref_pos
	var rr: float = m.radar_range()
	var vis: float = maxf(120.0, rr)
	var x0: float = ref.x - 120.0
	var x1: float = ref.x + maxf(420.0, minf(rr, 2000.0))
	var kx: float = mw / (x1 - x0)
	var cy: float = my + mh * 0.45
	var MX := func(x: float) -> float: return mx + (x - x0) * kx
	var MY := func(y: float) -> float: return clampf(cy - (y - ref.y) * 1.0, my + 4, my + mh - 4)
	var seen := func(x: float) -> bool: return absf(x - ref.x) <= vis
	draw_rect(Rect2(mx - 6, my - 4, mw + 12, mh + 8), Color(0.06, 0.05, 0.04, 0.8))
	draw_rect(Rect2(mx - 6, my - 4, mw + 12, mh + 8), Color("5fc8ff") if rr > 0 else Color(AMBER, 0.6), false, 1.0)
	var pts := PackedVector2Array()
	for px in range(0, int(mw) + 1, 4):
		pts.append(Vector2(mx + px, MY.call(m.sim.surface_height(x0 + px / kx))))
	draw_polyline(pts, Color(1, 0.7, 0.28, 0.8), 1.2)
	if rr <= 0.0:
		draw_rect(Rect2(MX.call(ref.x + 120.0), my, mx + mw - MX.call(ref.x + 120.0), mh), Color(0, 0, 0, 0.4))
	var font := ThemeDB.fallback_font
	for g in m.gates:
		if g.x > x0 and g.x < x1 and seen.call(g.x):
			draw_rect(Rect2(MX.call(g.x) - 1, MY.call(m.sim.surface_height(g.x + 2)) - 2, 3, 6), Color("e0d040"))
	for w in m.wrecks.list:
		if Wrecks.has_loot(w) and w.x > x0 and w.x < x1 and seen.call(w.x):
			draw_rect(Rect2(MX.call(w.x) - 2, MY.call(m.sim.surface_height(w.x)) - 3, 4, 3), Color("ffd080"))
	for o in m.combat.outposts:
		if o.x < x0 or o.x > x1:
			continue
		var can: bool = (m.gpr_range() > 0.0 and absf(o.x - ref.x) < 300.0) or (o.alerted and absf(o.x - ref.x) < 40.0) if o.hidden else seen.call(o.x)
		if not can:
			continue
		var ox: float = MX.call(o.x)
		var oy: float = MY.call(o.gy if o.hidden else m.sim.surface_height(o.x))
		if o.dead:
			draw_string(font, Vector2(ox - 4, oy), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("888888"))
			continue
		var lv: int = Combat.outpost_level(o)
		var c: Color = m.combat.rel_color(lv)
		draw_rect(Rect2(ox - 4, oy - 12, 8, 12), c)
		draw_rect(Rect2(ox - 1, oy - 17, 2, 5), c)
		draw_string(font, Vector2(ox - 20, my + 12), "LV%d%s" % [lv, "v" if o.hidden else ""], HORIZONTAL_ALIGNMENT_CENTER, 40, 10, c)
	for b in m.combat.bands:
		if b.state != "roam" or b.x < x0 or b.x > x1 or not seen.call(b.x):
			continue
		var lv: int = Combat.band_level(b)
		var c: Color = m.combat.rel_color(lv)
		var bx: float = MX.call(b.x)
		var by: float = MY.call(m.sim.surface_height(b.x))
		for i in mini(4, b.n):
			draw_rect(Rect2(bx - 6 + i * 3, by - 5, 2, 3), c)
		draw_string(font, Vector2(bx - 15, by - 8), "B%d" % lv, HORIZONTAL_ALIGNMENT_CENTER, 30, 9, c)
	for r in m.combat.raiders:
		draw_rect(Rect2(MX.call(r.pos.x) - 3, MY.call(r.pos.y) - 5, 6, 4), Color("ff7040"))
	for d in m.combat.drones:
		draw_circle(Vector2(MX.call(d.pos.x), MY.call(d.pos.y) - 2), 2.2, Color("ff4030"))
	var ds: Dictionary = m.sim.drone_state()
	if not ds.is_empty():
		draw_rect(Rect2(MX.call(ds.pos.x) - 2, MY.call(ds.pos.y) - 2, 4, 4), Color("d9a520"))
	draw_rect(Rect2(MX.call(ref.x) - 3, MY.call(ref.y) - 3, 6, 6), Color("f2e6d0"))
