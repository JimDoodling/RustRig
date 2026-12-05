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
var left_meta: Array = []    # per status line: [icon, bar fraction (-1 none), bar colour]
var cargo_rows: Array = []   # [item id, count]
var _last_st := {}
var cargo_more := 0
var stock_rows: Array = []   # [part id, stars]
var banner: Array = []   # [title, subtitle, seconds left]: the end-of-campaign card
## the HUD's own panels the player can move and scale: the status list (top left), RIG CARGO (top right) and the
## map strip (top middle). Each has a HudHandle over it that takes the mouse; sections holds each panel's default
## rect from the last draw, and a moved one is drawn through its handle's place and zoom.
var sections := {}   # name -> Rect2
var handles := {}    # name -> HudHandle

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func toast(t: String, secs := 3.0) -> void:
	toasts.append([t, secs])
	if main_ref != null and main_ref.sfx != null:
		main_ref.sfx.play("chime" if t.begins_with("Goal done") or t.begins_with("THE END") else "blip", 0.8 if t.begins_with("Goal") else 0.5, 0.25)
	if toasts.size() > 5:
		toasts.pop_front()

## key names in a hint line follow the player's key bindings (token by token, so swapped keys don't swap twice)
var _rb_src := ""
var _rb_out := ""
func _rebound(main, line: String) -> String:
	if main.keys.bound.is_empty():
		return line
	var src := line + str(main.keys.bound)
	if src == _rb_src:
		return _rb_out
	var names := {}
	for d in main.keys.bound:
		names[OS.get_keycode_string(d).to_upper()] = OS.get_keycode_string(main.keys.bound[d]).to_upper()
	var re := RegEx.create_from_string("[A-Za-z0-9]+")
	var out := ""
	var at := 0
	for m in re.search_all(line):
		out += line.substr(at, m.get_start() - at)
		var w := m.get_string()
		out += names.get(w, w) if w == w.to_upper() else w
		at = m.get_end()
	out += line.substr(at)
	_rb_src = src
	_rb_out = out
	return out

func refresh(main, st: Dictionary) -> void:
	main_ref = main
	var v: Vector2 = st.get("vel", Vector2.ZERO)
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	lines_left = [
		{"drive": "DRIVING", "build": "BUILD MODE · rig on jack stands", "foot": "ON FOOT", "drone": "DRONE · battery %d%% · hold %d/%d" % [int(main.drone.batt / main._drone_bmax() * 100), Economy.ore_count(main.drone.hold), main.drone_spec().cap]}[main.mode],
		"Speed  %d km/h" % int(abs(v.x) * 3.6),
		"%d m east · %s · %s" % [int(pos.x), main.sim.biome_at(pos.x).replace("_", " ") + (" · wreck field" if main.sim.is_wreck_field(pos.x) else ""), _ground_here(main, pos)],
		MobileBase.line(main.mobile_base) if main.mobile_base.size() > 0 and (main.mobile_base.n >= 20 or main.mobile_base.has.market) else "",
		"Hull   %d%%   ·   LV %d" % [_hull(main.parts), main.combat.player_level()],
		"Fuel   %d L diesel%s" % [main.econ.cargo.get("diesel", 0), (func(n): return "  (+%d to distil)" % n if n > 0 else "").call(int(main.econ.cargo.get("coal", 0) + main.econ.cargo.get("coke", 0) + main.econ.cargo.get("wood", 0)))],
		"Power  %d / %d kW%s" % [int(main.production.site_power.rig.supply), int(main.production.site_power.rig.demand), "" if main.production.site_power.rig.ratio >= 0.99 else "  (%d%%)" % int(main.production.site_power.rig.ratio * 100)],
		"Cargo  %d / %d bulk" % [Economy.ore_count(main.econ.cargo), main.econ.stats.get("cap", 20)],
		# weight against what the wheels are rated for: only worth a line when it's over (slow, tyres sink)
		("OVERWEIGHT %d / %d kg: more or bigger wheels" % [int(st.get("mass", 0)), int(main.econ.stats.get("wheel_load", 0))]) if int(st.get("mass", 0)) > int(main.econ.stats.get("wheel_load", 0)) * 1.05 and int(main.econ.stats.get("wheel_load", 0)) > 0 else "",
		("Air    %d km/h · lift %d N" % [int(st.get("airspeed", 0.0) * 3.6), int(st.get("lift", 0.0))]) if main.working_parts().any(func(p): return Parts.def(p.t).role == "wing") else "",
		"Research %s" % (("%s %d/%d" % [main.research.current_name(), int(main.research.rp), int(main.research.cost(main.research.current))]) if main.research.current != "" else "idle (U) · %d banked" % int(main.research.bank)),
	]
	if main.mode == "drive" and main.dash_gauges != null:
		# speed, hull and power are on the dash's gauge pod, bottom left: not repeated up here
		lines_left = lines_left.filter(func(l): return not (String(l).begins_with("Speed") or String(l).begins_with("Hull") or String(l).begins_with("Power")))
	lines_left = lines_left.filter(func(l): return l != "")
	if main.mode == "foot" and not main.sim.player_state().is_empty():
		# on foot the rig's speed and power are beside the point: where you are, where the rig is (health and pack below)
		var pp: Vector2 = main.sim.player_state().pos
		var com: Vector2 = st.get("com", pos)
		lines_left = [lines_left[0], "%d m east · %s" % [int(pp.x), _ground_here(main, pp)],
			"Rig    %d m %s" % [int(absf(com.x - pp.x)), "ahead" if com.x > pp.x else "behind"]]
	var near = null
	for o in main.combat.outposts:
		if not o.dead and (near == null or absf(o.x - pos.x) < absf(near.x - pos.x)):
			near = o
	if near != null:
		var vname: String = {"fortress": "Fortress", "depot": "Supply depot", "stronghold": "Raider stronghold"}.get(String(near.get("variant", "")), "Outpost")
		lines_left.append("Raider %s LV %d  %d m" % [vname.to_lower() if vname == "Outpost" else vname, Combat.outpost_level(near), int(near.x - pos.x)])
	# guns that are out of ammunition stay listed until they are fed
	var dry := {}
	for p in main.parts + main.welds:
		if p.get("dry", false):
			var wd: Dictionary = Parts.def(p.t).get("weapon", {})
			dry[Parts.def(p.t).name] = Catalog.item_name(String(wd.get("ammo", "")))
	for n in dry:
		lines_left.append("NO AMMO: %s needs %s" % [n, dry[n]])
	if main.mode == "foot" or main.player_hp < 100.0 and not main.sim.player_state().is_empty():
		lines_left.append("Health %d" % int(main.player_hp))
	if main.mode == "foot":
		lines_left.append("Pack   %d ore · %d dirt" % [Economy.ore_count(main.econ.pack), main.econ.pack.dirt])
	_last_st = st
	cargo_rows = []
	stock_rows = []
	lines_right = ["RIG CARGO"]
	var held: Array = main.econ.cargo.keys().filter(func(k): return main.econ.cargo[k] > 0)
	held.sort()
	for k in held.slice(0, 16):
		cargo_rows.append([k, int(main.econ.cargo[k])])
	cargo_more = maxi(0, held.size() - 16)
	for it in main.econ.stock.slice(0, 8):
		stock_rows.append([String(it.t), int(it.get("stars", 1))])
	if main.econ.stock.size() > 8:
		stock_rows.append(["", main.econ.stock.size() - 8])
	for k in held.slice(0, 16):
		lines_right.append("%-16s %4d" % [Catalog.item_name(k), main.econ.cargo[k]])
	if held.size() > 16:
		lines_right.append("+%d more (J)" % (held.size() - 16))
	if main.econ.stock.size() > 0:
		lines_right.append("SALVAGED PARTS")
		for it in main.econ.stock:
			var load_n := 0
			for k in it.get("contents", {}):
				load_n += int(it.contents[k])
			lines_right.append("%s %s%s" % [Parts.def(it.t).name, "*".repeat(it.stars), ("  [%d stored]" % load_n) if load_n > 0 else ""])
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
		# the part menu itself is the graphical BuildPanel (build_panel.gd)
		bottom = "B exit build mode · TAB category (All first) · 1-0 or wheel pick · R rotate · +/- zoom · G rig/ground · LMB place · RMB remove · MMB pick part · [ ] or Alt+wheel: bump the part under the mouse back / forward"
	elif main.mode == "foot":
		bottom = "A/D walk · SPACE jump · W climb the rig · B build · LMB dig · RMB place dirt · hold F salvage · Q drone · J inventory · E board rig"
	elif main.mode == "drone":
		bottom = "WASD fly · LMB mine · RMB repair rig part (uses iron) · Q recall"
	else:
		bottom = "A/D drive · mouse aim, LMB fire · ↑↓ shift, ←→ LO/HI · SPACE brake · W/S tilt · SHIFT thrust · V rotors · 1-4 pistons · T/MMB winch, G next · Q drone · J inventory · E exit · B build · BKSP recover · HOME tow to camp · I lights"
	if main.cmd_on:
		bottom = "COMMAND · drag select · RMB order (enemy = attack, rig = escort, ground = move) · N build drone (18 iron, 10 copper) · X deploy turret (20 iron, 8 copper) · C all · Z exit"
	elif main.mode == "foot":
		bottom = "A/D walk · SPACE jump · W climb the rig · B build · 1 %s  2 rifle · LMB use · RMB dirt · G charge (%d) · V dump stone · hold F salvage · C workshop · Q drone · Z command · E board" % [main.tool_name, main.econ.pack.charges]
	elif main.mode == "drive":
		bottom = "A/D drive · mouse aim, LMB fire · ↑↓ shift, ←→ LO/HI · SPACE brake · " + ("F drill · " if main.parts.any(func(p): return Parts.def(p.t).role == "drill") else "") + ("T winch · " if not st.get("winches", []).is_empty() else "") + "K machines · U research · C workshop · J inventory · Z command · E exit · B build · H help · F5 save"
	bottom = _rebound(main, bottom)
	dump_lines = []
	if main.prod_open and main.get("machine_win") == null:   # (the Machines window, machine_panel.gd, draws it)
		dump_lines.append("MACHINES · 1-9 pick machine · [ ] change recipe · 0 stop · K close")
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
	if main.logic_open and main.menu_wins.is_empty():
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
			elif p.t == "axis_input":
				opn = " stick Y / up-down" if int(c.op) % 2 == 1 else " stick X / left-right"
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
	if main.research_open and main.menu_wins.is_empty():
		var rs = main.research
		if rs.salvage:
			dump_lines.append("RESEARCH · reverse engineering · you know %d parts · 1-9 take a found part apart in the labs (you keep it) · U close" % rs.known.size())
		else:
			dump_lines.append("RESEARCH · %d nodes done · %d parts reverse-engineered · 1-9 start (samples are taken from cargo) · U close" % [rs.done.size(), rs.known.size()])
		var labs: int = main.working_parts().filter(func(p): return Parts.def(p.t).role == "lab").size() + main.camp.parts.filter(func(p): return Parts.def(p.t).role == "lab").size()
		if labs == 0:
			dump_lines.append("  No research lab yet: build a Research Lab Mk1 on the ground (B, then G)")
		dump_lines.append("  labs: %d · current: %s" % [labs, ("%s %.1f / %d RP" % [rs.current_name(), rs.rp, int(rs.cost(rs.current))]) if rs.current != "" else "none (%.1f RP banked)" % rs.bank])
		var av: Array = rs.options(main.econ, main.working_parts() + main.camp.parts)
		if av.is_empty() and rs.salvage:
			dump_lines.append("  nothing to take apart: salvage wrecks (F), loot raiders or trade (N) to find parts you don't know yet")
		for i in mini(9, av.size()):
			if av[i].kind == "re":
				var t: String = av[i].part
				dump_lines.append("%d  [found] %s · %d RP · then make as many as you like" % [i + 1, av[i].name, int(rs.re_cost(t))])
				continue
			var n: Dictionary = av[i].node
			var smp := []
			for k in n.cost.samples:
				smp.append("%d %s" % [n.cost.samples[k], Catalog.item_name(k)])
			dump_lines.append("%d  [era %d] %s · %d RP%s · unlocks %d parts" % [i + 1, n.era, n.name, int(rs.cost(n.id)), (" + samples: " + ", ".join(smp)) if smp.size() > 0 and not rs.samples_paid.has(n.id) else "", n.unlocks_parts.size()])
	if main.craft_open and main.menu_wins.is_empty():
		dump_lines.append("WORKSHOP · number to craft · C close")
		for i in Economy.RECIPES.size():
			var r: Dictionary = Economy.RECIPES[i]
			var cost := []
			for k in r.cost:
				cost.append("%d %s" % [r.cost[k], Catalog.item_name(k)])
			var ok: bool = main.econ.affordable(r.cost)
			var known: bool = main.research.salvage or main.research.unlocked(r.get("unlock", []))
			var short := ""
			for k in r.cost:
				if int(main.econ.cargo.get(k, 0)) < int(r.cost[k]):
					short = "  - short: %d %s (have %d)" % [r.cost[k], Catalog.item_name(k), int(main.econ.cargo.get(k, 0))]
					break
			dump_lines.append("%d  %s   [%s]%s" % [i + 1, r.n, ", ".join(cost), "  - needs research" if not known else short])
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
		if w.kind == "stash" and not main.sim.is_revealed(Vector2(w.x, float(w.y) + 0.3)):
			continue   # still buried: no label gives it away
		var what := ""
		match w.kind:
			"stash": what = "BURIED STASH"
			"pile": what = "DUMPED CARGO"
			"lost": what = "YOUR LOST PARTS"
			"section": what = "PARKED SECTION"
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
		if w.kind == "section":
			txt = "PARKED SECTION · %d parts · L docks it (needs a clamp)" % w.get("section", w.parts).size()
		var lift := 1.4
		if w.kind == "derelict":
			# an abandoned rig: what state it's in and what you can do with it
			var dr: Array = w.rig.parts
			lift = Derelicts.bounds(dr).size.y + 0.6 if not dr.is_empty() else 1.4
			# a beaten raider's wreck is drawn as that raider (a car or truck): named and labelled so
			var what_rig := "RIG"
			if w.has("look"):
				var bx: Rect2 = main.derelicts.box(w)
				lift = bx.end.y - main.wrecks.wreck_y(w) + 0.6
				what_rig = "RAIDER " + Derelicts.noun(w.look).to_upper()
			match String(w.state):
				"burning": txt = "BURNING %s · wait for the fire to die" % what_rig
				"burnt": txt = "BURNT-OUT %s · %d parts left to strip" % [what_rig, w.parts.size()]
				"parked": txt = "YOUR OLD RIG · E beside it to drive it again · hold F to strip it"
				_: txt = ("ABANDONED " + (what_rig if w.has("look") else "RAIDER BUGGY") if w.get("src", "") == "raider" else "ABANDONED RIG") + (" · E to take it over · hold F to strip it" if Derelicts.drivable(dr) else " · stripped: hold F for the rest")
		var sp: Vector2 = main.world_to_screen(Vector2(w.x, main.wrecks.wreck_y(w) + lift))
		labels.append([sp, txt, Color("ffd080")])
		if main.mode == "foot" and main.wrecks.nearest(ref) == w:
			labels.append([sp + Vector2(0, -20), ("Hold F to chop" if w.kind.ends_with("tree") else "Hold F to salvage") + (" %d%%" % int(main.salvage_t / Wrecks.SALVAGE_TIME * 100) if main.salvage_t > 0 else ""), Color("6fe06f"), true])
	var dt := get_process_delta_time()
	for t in toasts:
		t[1] -= dt
	toasts = toasts.filter(func(t): return t[1] > 0)
	if banner.size() == 3:
		banner[2] -= dt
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
	var f: Dictionary = main_ref.frame if main_ref != null else {}
	for tb in f.get("tubes", []):   # the tube frame (FrameRig)
		var thp: float = FrameRig.tube_len(f, tb) * float(FrameRig.tube_def(String(tb.m)).hp_m)
		full += thp
		have += maxf(0.0, float(tb.get("hp_left", thp)))
	return int(100.0 * have / maxf(full, 1.0))

## the icon and bar for a status line, from what it says
func _meta(main, st: Dictionary, l: String) -> Array:
	var pw: Dictionary = main.production.site_power.rig
	if l.begins_with("Speed"):
		return ["speed", clampf(absf(Vector2(st.get("vel", Vector2.ZERO)).x) * 3.6 / 60.0, 0.0, 1.0), Color("7fb8d8")]
	if l.begins_with("Hull"):
		var h: float = _hull(main.parts) / 100.0
		return ["hull", minf(h, 1.0), GOOD_C if h > 0.6 else (WARN_C if h > 0.3 else BAD_C)]
	if l.begins_with("Fuel"):
		return ["fuel", -1.0, AMBER]
	if l.begins_with("Power"):
		return ["power", clampf(float(pw.demand) / maxf(1.0, float(pw.supply)), 0.0, 1.0) if float(pw.supply) > 0.0 else -1.0, GOOD_C if float(pw.ratio) >= 0.99 else BAD_C]
	if l.begins_with("Cargo"):
		var f: float = float(Economy.ore_count(main.econ.cargo)) / maxf(1.0, float(main.econ.stats.get("cap", 20)))
		return ["cargo", minf(f, 1.0), AMBER if f < 0.9 else BAD_C]
	if l.begins_with("Research"):
		var rs = main.research
		return ["research", (float(rs.rp) / maxf(1.0, float(rs.cost(rs.current)))) if rs.current != "" else -1.0, GOOD_C]
	if l.begins_with("Raider"):
		return ["raider", -1.0, BAD_C]
	if l.begins_with("NO AMMO") or l.begins_with("OVERWEIGHT"):
		return ["warn", -1.0, BAD_C]
	if l.begins_with("Health"):
		return ["health", clampf(float(main.player_hp) / 100.0, 0.0, 1.0), BAD_C]
	if l.begins_with("Pack"):
		return ["pack", -1.0, AMBER]
	if l.begins_with("Rig "):
		return ["rig", -1.0, AMBER]
	if l.begins_with("Air"):
		return ["air", -1.0, AMBER]
	if l.begins_with("Camp"):
		return ["camp", -1.0, AMBER]
	if l.begins_with("Fluids"):
		return ["fluid", -1.0, AMBER]
	if l.contains(" m east"):
		return ["pin", -1.0, AMBER]
	return ["", -1.0, AMBER]

const GOOD_C := Color("8fd18a")
const WARN_C := Color("e0b050")
const BAD_C := Color("ff8060")
const INK := Color(0.08, 0.06, 0.05)

## a small drawn icon for a status line, centred on c, about s pixels
func _glyph(kind: String, c: Vector2, s: float) -> void:
	var col := Color("e8c890")
	match kind:
		"speed":
			FastDraw.arc(self, c + Vector2(0, s * 0.15), s * 0.45, PI, TAU, 14, col, 2.0)
			draw_line(c + Vector2(0, s * 0.15), c + Vector2(s * 0.25, -s * 0.2), AMBER, 2.0)
		"pin":
			draw_circle(c + Vector2(0, -s * 0.12), s * 0.26, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.02), c + Vector2(s * 0.2, -s * 0.02), c + Vector2(0, s * 0.45)]), col)
			draw_circle(c + Vector2(0, -s * 0.12), s * 0.1, INK)
		"hull":
			var sh := PackedVector2Array([c + Vector2(-s * 0.38, -s * 0.4), c + Vector2(s * 0.38, -s * 0.4), c + Vector2(s * 0.34, s * 0.05), c + Vector2(0, s * 0.45), c + Vector2(-s * 0.34, s * 0.05)])
			draw_colored_polygon(sh, Color("9aa4ac"))
			FastDraw.polyline(self, sh + PackedVector2Array([sh[0]]), INK, 1.5)
		"fuel":
			ItemIcon.draw(self, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), "diesel", 1.0)
		"power":
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.08, -s * 0.48), c + Vector2(-s * 0.3, s * 0.06), c + Vector2(0, s * 0.06), c + Vector2(-s * 0.08, s * 0.48), c + Vector2(s * 0.3, -s * 0.06), c + Vector2(0, -s * 0.06)]), Color("ffd84a"))
		"cargo", "pack":
			var b := Rect2(c - Vector2(s * 0.4, s * 0.32), Vector2(s * 0.8, s * 0.64))
			draw_rect(b, Color("a0784a") if kind == "cargo" else Color("6a7a4a"))
			draw_rect(b, INK, false, 1.5)
			draw_line(b.position + Vector2(0, b.size.y * 0.4), b.position + Vector2(b.size.x, b.size.y * 0.4), INK, 1.0)
		"research":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.1, -s * 0.45), c + Vector2(s * 0.1, -s * 0.45), c + Vector2(s * 0.1, -s * 0.1), c + Vector2(s * 0.38, s * 0.42), c + Vector2(-s * 0.38, s * 0.42), c + Vector2(-s * 0.1, -s * 0.1)]), Color("a8d8e0"))
			draw_rect(Rect2(c + Vector2(-s * 0.28, s * 0.18), Vector2(s * 0.56, s * 0.22)), Color("8fd18a"))
		"raider":
			FastDraw.arc(self, c, s * 0.38, 0, TAU, 18, BAD_C, 2.0)
			draw_line(c - Vector2(s * 0.5, 0), c + Vector2(s * 0.5, 0), BAD_C, 1.5)
			draw_line(c - Vector2(0, s * 0.5), c + Vector2(0, s * 0.5), BAD_C, 1.5)
		"warn":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.45), c + Vector2(s * 0.45, s * 0.4), c + Vector2(-s * 0.45, s * 0.4)]), BAD_C)
			draw_line(c + Vector2(0, -s * 0.15), c + Vector2(0, s * 0.15), INK, 2.0)
			draw_circle(c + Vector2(0, s * 0.28), 1.5, INK)
		"health":
			draw_circle(c + Vector2(-s * 0.17, -s * 0.1), s * 0.2, BAD_C)
			draw_circle(c + Vector2(s * 0.17, -s * 0.1), s * 0.2, BAD_C)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.36, -s * 0.02), c + Vector2(s * 0.36, -s * 0.02), c + Vector2(0, s * 0.42)]), BAD_C)
		"rig", "camp":
			draw_rect(Rect2(c + Vector2(-s * 0.45, -s * 0.2), Vector2(s * 0.9, s * 0.32)), col)
			draw_circle(c + Vector2(-s * 0.26, s * 0.2), s * 0.16, INK)
			draw_circle(c + Vector2(s * 0.26, s * 0.2), s * 0.16, INK)
		"fluid":
			ItemIcon.draw(self, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), "water", 1.0)
		"air":
			draw_line(c + Vector2(-s * 0.45, s * 0.1), c + Vector2(s * 0.45, -s * 0.1), col, 3.0)

func _stars(at: Vector2, n: int) -> void:
	for k in 3:
		var c := at + Vector2(k * 10.0, 0)
		var pts := PackedVector2Array()
		for j in 10:
			var r: float = 4.5 if j % 2 == 0 else 2.0
			pts.append(c + Vector2.from_angle(-PI / 2.0 + j * PI / 5.0) * r)
		draw_colored_polygon(pts, AMBER if k < n else Color(1, 1, 1, 0.15))

func _panel(r: Rect2) -> void:
	HudSkin.panel(self, r)   # riveted scrap steel (hud_skin.gd)

## draw what follows of section `nm` (default rect r) where the player moved it, at their zoom
func _sect(nm: String, r: Rect2) -> void:
	sections[nm] = r
	_sect_xf(nm)

func _sect_xf(nm: String) -> void:
	var h = handles.get(nm)
	if h == null or not sections.has(nm) or not h.grip.moved():
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var z: float = h.scale.x
	draw_set_transform(h.position - sections[nm].position * z, 0.0, Vector2(z, z))

func _sect_end() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	var _t0 := Time.get_ticks_usec()
	_draw_body()
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("prof_add"):
		m.prof_add("hud_draw", Time.get_ticks_usec() - _t0)

func _draw_body() -> void:
	var font := ThemeDB.fallback_font
	var size := get_viewport_rect().size
	sections = {}
	# status: an icon per line, a bar under the ones with a level (hull, power, cargo, research, health)
	var lw := 300.0
	for l in lines_left:
		lw = maxf(lw, font.get_string_size(String(l), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 60.0)
	lw = minf(lw, size.x * 0.4)
	const RH := 25.0
	if main_ref != null:
		left_meta = []
		for l in lines_left:
			left_meta.append(_meta(main_ref, _last_st, String(l)))
	_sect("status", Rect2(12, 12, lw, 20 + lines_left.size() * RH))
	_panel(Rect2(12, 12, lw, 20 + lines_left.size() * RH))
	for i in lines_left.size():
		var y: float = 22.0 + i * RH
		if i == 0:
			draw_rect(Rect2(21, 20, lw - 18, RH - 2), Color(AMBER, 0.12))
			draw_string(font, Vector2(24, y + 16), lines_left[i], HORIZONTAL_ALIGNMENT_LEFT, lw - 30, 15, AMBER)
			continue
		var meta: Array = left_meta[i] if i < left_meta.size() else ["", -1.0, AMBER]
		_glyph(String(meta[0]), Vector2(32, y + 11), 18.0)
		var txt: String = String(lines_left[i])
		var red: bool = meta[0] in ["warn", "raider"]
		draw_string(font, Vector2(50, y + 15), txt, HORIZONTAL_ALIGNMENT_LEFT, lw - 60, 14, BAD_C if red else Color("f2e6d0"))
		if float(meta[1]) >= 0.0:
			var br := Rect2(50, y + 19, lw - 64, 3)
			draw_rect(br, Color(1, 1, 1, 0.08))
			draw_rect(Rect2(br.position, Vector2(br.size.x * float(meta[1]), 3)), meta[2])
	# cargo: item icons and counts, then salvaged parts with their stars
	var cw := 236.0
	var ch: float = 40.0 + cargo_rows.size() * 22.0 + (16.0 if cargo_more > 0 else 0.0) + (26.0 + stock_rows.size() * 20.0 if not stock_rows.is_empty() else 0.0)
	var cx: float = size.x - cw - 12.0
	_sect("cargo", Rect2(cx, 12, cw, ch))
	_panel(Rect2(cx, 12, cw, ch))
	draw_rect(Rect2(cx + 9, 20, cw - 18, 18), Color(AMBER, 0.12))
	draw_string(font, Vector2(cx + 12, 31), "RIG CARGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
	if main_ref != null:
		var used: int = Economy.ore_count(main_ref.econ.cargo)
		var cap: int = int(main_ref.econ.stats.get("cap", 20))
		draw_string(font, Vector2(cx + 100, 31), "%d / %d" % [used, cap], HORIZONTAL_ALIGNMENT_RIGHT, cw - 112, 12, Color("cdb999"))
	var yy := 44.0
	for row in cargo_rows:
		ItemIcon.draw(self, Rect2(cx + 10, yy, 18, 18), String(row[0]), 1.0)
		draw_string(font, Vector2(cx + 36, yy + 14), Catalog.item_name(String(row[0])), HORIZONTAL_ALIGNMENT_LEFT, cw - 90, 13, Color("e8dcc8"))
		draw_string(font, Vector2(cx + cw - 60, yy + 14), str(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, 48, 13, Color("f2e6d0"))
		yy += 22.0
	if cargo_more > 0:
		draw_string(font, Vector2(cx + 36, yy + 10), "+%d more (J)" % cargo_more, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9a8e7c"))
		yy += 16.0
	if not stock_rows.is_empty():
		draw_line(Vector2(cx + 8, yy + 6), Vector2(cx + cw - 8, yy + 6), Color(AMBER, 0.3), 1.0)
		draw_string(font, Vector2(cx + 12, yy + 22), "SALVAGED PARTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, AMBER)
		yy += 28.0
		for row in stock_rows:
			if String(row[0]) == "":
				draw_string(font, Vector2(cx + 12, yy + 12), "+%d more (J)" % int(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9a8e7c"))
				continue
			draw_string(font, Vector2(cx + 12, yy + 12), Parts.def(String(row[0])).name, HORIZONTAL_ALIGNMENT_LEFT, cw - 60, 12, Color("e8dcc8"))
			_stars(Vector2(cx + cw - 34, yy + 7), int(row[1]))
			yy += 20.0
	_sect_end()
	draw_string(font, Vector2(0, size.y - 20), bottom, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("f2e6d0"))
	if main_ref != null:
		_minimap(size)
		_sect_end()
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
		# a dark outline keeps world labels readable over a pale sky; the action prompt is bigger than the label
		var fs: int = 14 if l.size() > 3 and l[3] else 12
		draw_string_outline(font, p - Vector2(200, 0), l[1], HORIZONTAL_ALIGNMENT_CENTER, 400, fs, 4, Color(0.05, 0.04, 0.03, 0.85))
		draw_string(font, p - Vector2(200, 0), l[1], HORIZONTAL_ALIGNMENT_CENTER, 400, fs, l[2])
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
			"RUSTRIG · CONTROLS (H to close; the game waits) · goal: follow the GOAL line east; the road never ends",
			"Drive:    A/D throttle · mouse aims the guns, LMB fires · ↑/↓ shift gear (manual gearbox) · ←/→ LO/HI range, or R (low pulls through sand, mud, snow) · SPACE brake · W/S tilt · SHIFT thrusters · V rotors · 1-4 pistons and joints · mouse wheel zoom",
			"Tools:    F drill arm · T or middle mouse winch at the cursor (G next winch) · L latch a load / dock a parked section",
			"          X lay or fold a bridge · M mine · Y smoke · I lights · TAB road log (map, pins) · PAGE DOWN/UP flood/blow ballast tanks",
			"Rescue:   BACKSPACE recover upright · HOME tow to camp · END anchors · DELETE fire decouplers",
			"On foot:  E get out / board · A/D walk · SPACE jump · hold W against the rig to climb it · B build · LMB dig · RMB place dirt",
			"          hold F at a wreck to salvage (or a tree to chop) · 1 pickaxe, 2 rifle · G throw a charge",
			"Rig:      B build (wheel / 1-0 pick, R rotate, TAB category (All first), G camp) · K machines · U research · C workshop",
			"          O logic (ENTER edits IronScript) · J inventory · Q drone (a drone brain flies it for you)",
			"Command:  Z · drag to select drones · RMB order · N build combat drone · X deploy turret · C select all",
			"          build: click a rig part to pick it up and move it · RMB or Esc puts away what's in hand",
			"Trade:    N beside a trading post, a caravan, a mobile city (past 12 km: the biggest market, repairs, fuel) or a market module",
			"          break a raider siege of a city and it rewards you, and trades with you at a friend's prices",
			"The road: mud, snow, sand and tar sink tyres (balloon wheels float, spiked tyres grip ice) · heavy rigs crack lake ice",
			"          dug walls slump · buried stashes lie in caves (dig, or radar) · rain soaks the ground · fog hides what's near",
			"          thunderstorms strike tall rigs · raiders and wolf packs prowl at night · / or TURN turns the rig round to drive back",
			"Game:     ESC menu and settings (volume too) · F5 save · F9 load · P pause",
		]
		# fit the window: long lines wrap inside the panel (they ran off its edge at 1280 wide)
		var pw: float = minf(1000.0, size.x - 32.0)
		var bw: float = pw - 18.0 - 84.0 - 14.0
		var rows := []   # [label, body, row height]
		var ph := 34.0
		for i in lines.size():
			var ln: String = lines[i]
			var lbl := ""
			var body := ln.strip_edges()
			if i > 0 and not ln.begins_with(" ") and ln.contains(":"):
				lbl = ln.get_slice(":", 0) + ":"
				body = ln.substr(lbl.length()).strip_edges()
			var h: float = 22.0 if i == 0 else maxf(20.0, font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, bw, 13).y + 3.0)
			rows.append([lbl, body, h])
			ph += h
		var r := Rect2(size.x / 2 - pw / 2, maxf(8.0, size.y / 2 - ph / 2), pw, ph)
		_panel(r)
		var y: float = r.position.y + 26.0
		for i in rows.size():
			var at := Vector2(r.position.x + 18.0, y)
			if i == 0:
				draw_string(font, at, rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, pw - 36.0, 14, AMBER)
			else:
				# a label column ("Drive:") and the keys beside it, so continuation lines line up
				draw_string(font, at, rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("cdb999"))
				draw_multiline_string(font, at + Vector2(84, 0), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, bw, 13, -1, Color("e8dcc8"))
			y += rows[i][2]
	if main_ref != null and main_ref.settings.get_value("show_fps"):
		draw_string(font, Vector2(size.x - 232, size.y - 20), "%d fps" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_RIGHT, 220, 13, AMBER)
	if main_ref != null and main_ref.road_log != null and not main_ref.autotest:
		var gl: String = main_ref.road_log.status()
		var gw: float = font.get_string_size(gl, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28.0
		_sect_xf("map")   # the goal line rides under the map strip
		HudSkin.plate(self, Rect2(size.x / 2 - gw / 2 - 6, 93, gw + 12, 30), 7.0)
		draw_string(font, Vector2(size.x / 2 - gw / 2, 113), gl, HORIZONTAL_ALIGNMENT_CENTER, gw, 14, AMBER)
		_sect_end()
	if banner.size() == 3 and banner[2] > 0.0:
		var a: float = clampf(banner[2], 0.0, 1.0)
		_panel(Rect2(size.x / 2 - 360, size.y / 2 - 90, 720, 120))
		draw_string(font, Vector2(0, size.y / 2 - 40), banner[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(AMBER, a))
		draw_string(font, Vector2(0, size.y / 2), banner[1], HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.95, 0.9, 0.8, a))
	if main_ref != null and main_ref.paused:
		draw_string(font, Vector2(0, size.y / 2 - 180), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, AMBER)
	for i in toasts.size():
		draw_string(font, Vector2(0, 142 + i * 24), toasts[i][0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(1, 0.85, 0.6, clampf(toasts[i][1], 0, 1)))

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
	_sect("map", Rect2(mx - 12, my - 9, mw + 24, mh + 18))
	HudSkin.plate(self, Rect2(mx - 12, my - 9, mw + 24, mh + 18), 9.0)
	draw_rect(Rect2(mx - 4, my - 2, mw + 8, mh + 4), Color(0.02, 0.02, 0.02, 0.55))   # the map's screen, sunk in the plate
	if rr > 0:
		draw_rect(Rect2(mx - 4, my - 2, mw + 8, mh + 4), Color("5fc8ff"), false, 1.0)   # radar fitted: the screen's lit edge
	var pts := PackedVector2Array()
	for px in range(0, int(mw) + 1, 4):
		pts.append(Vector2(mx + px, MY.call(m.sim.surface_height(x0 + px / kx))))
	FastDraw.polyline(self, pts, Color(1, 0.7, 0.28, 0.8), 1.2)
	if rr <= 0.0:
		draw_rect(Rect2(MX.call(ref.x + 120.0), my, mx + mw - MX.call(ref.x + 120.0), mh), Color(0, 0, 0, 0.4))
	var font := ThemeDB.fallback_font
	for g in m.gates:
		if g.x > x0 and g.x < x1 and seen.call(g.x):
			draw_rect(Rect2(MX.call(g.x) - 1, MY.call(m.sim.surface_height(g.x + 2)) - 2, 3, 6), Color("e0d040"))
	for w in m.wrecks.list:
		if Wrecks.has_loot(w) and w.x > x0 and w.x < x1 and seen.call(w.x) and (w.kind != "stash" or m.sim.is_revealed(Vector2(w.x, float(w.y) + 0.3))):
			draw_rect(Rect2(MX.call(w.x) - 2, MY.call(m.sim.surface_height(w.x)) - 3, 4, 3), Color("ffd080"))
	# trading posts and parked caravans: green marks (always known: traders want to be found)
	if m.get("trade") != null:
		var tk := 0
		while m.trade.post_x(tk) < x0:
			tk += 1
		while m.trade.post_x(tk) < x1:
			var tx: float = m.trade.post_x(tk)
			draw_rect(Rect2(MX.call(tx) - 2, MY.call(m.sim.surface_height(tx)) - 7, 4, 7), Color("6fe06f"))
			tk += 1
		for cv in m.trade.caravans:
			draw_rect(Rect2(MX.call(cv.x) - 2, MY.call(m.sim.surface_height(cv.x)) - 5, 4, 5), Color("a8f0a0"))
	# roadside camps: green tents; a rumoured destination: a pin (at the strip's edge if past it) with the distance
	if m.get("roadside") != null:
		var rk := 0
		while Roadside.camp_x(rk) < x1:
			var rx: float = Roadside.camp_x(rk)
			if rx > x0 and m.roadside.camp_ok(rk):
				var ry: float = MY.call(m.sim.surface_height(rx))
				draw_colored_polygon(PackedVector2Array([Vector2(MX.call(rx) - 4, ry), Vector2(MX.call(rx), ry - 7), Vector2(MX.call(rx) + 4, ry)]), Color("8fe08a"))
			rk += 1
		var dest: Dictionary = m.roadside.destination
		if not dest.is_empty():
			var dx: float = float(dest.x)
			var px: float = clampf(MX.call(dx), mx, mx + mw)
			var py: float = MY.call(m.sim.surface_height(clampf(dx, x0, x1))) - 14
			draw_line(Vector2(px, py), Vector2(px, py + 12), Color("ff6a50"), 2.0)
			draw_circle(Vector2(px, py), 4.0, Color("ff6a50"))
			var lbl := "%s %.1f km" % [String(dest.label), (dx - ref.x) / 1000.0]
			draw_string(font, Vector2(minf(px + 6, mx + mw - 110), py + 4), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ffb0a0"))
	# your passenger's stop: a blue pin with the distance
	if m.get("hitch") != null and not m.hitch.aboard.is_empty():
		var hx: float = float(m.hitch.aboard.dest)
		var hpx: float = clampf(MX.call(hx), mx, mx + mw)
		var hpy: float = MY.call(m.sim.surface_height(clampf(hx, x0, x1))) - 14
		draw_line(Vector2(hpx, hpy), Vector2(hpx, hpy + 12), Color("6ab0ff"), 2.0)
		draw_circle(Vector2(hpx, hpy), 4.0, Color("6ab0ff"))
		draw_string(font, Vector2(minf(hpx + 6, mx + mw - 120), hpy - 6), "%s %.1f km" % [String(m.hitch.aboard.name), (hx - ref.x) / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("b0d4ff"))
	# mobile cities: a broad block on the strip (their smoke is seen from far off)
	if m.get("city") != null:
		var ck := 0
		while MobileCity.home_x(ck) < x1 + 800.0:
			var cxm: float = m.city.city_x(ck)
			if cxm > x0 and cxm < x1:
				var mx0: float = MX.call(cxm - MobileCity.LEN * 0.5)
				var mx1: float = MX.call(cxm + MobileCity.LEN * 0.5)
				var cmy: float = MY.call(m.sim.surface_height(cxm)) - 9
				draw_rect(Rect2(mx0, cmy, maxf(4.0, mx1 - mx0), 7), Color("d08040"))
				draw_rect(Rect2(mx0, cmy, maxf(4.0, mx1 - mx0), 7), Color("ffd0a0"), false, 1.0)
			ck += 1
	# story landmarks: amber diamonds, hollow until found (always on the map: the old road's names are known)
	if m.get("story") != null:
		for i in Story.SITES.size():
			var lx: float = Story.site_x(i)
			if lx > x0 and lx < x1:
				var c := Vector2(MX.call(lx), MY.call(m.sim.surface_height(lx)) - 9)
				var dia := PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)])
				if m.story.found.has(String(Story.SITES[i][0])):
					draw_colored_polygon(dia, Color("ffb347"))
				else:
					dia.append(dia[0])
					FastDraw.polyline(self, dia, Color("ffb347"), 1.0)
	for o in m.combat.outposts:
		if o.x < x0 or o.x > x1:
			continue
		var can: bool = seen.call(o.x)
		if not can:
			continue
		var ox: float = MX.call(o.x)
		var oy: float = MY.call(m.sim.surface_height(o.x))
		if o.dead:
			draw_string(font, Vector2(ox - 4, oy), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("888888"))
			continue
		var lv: int = Combat.outpost_level(o)
		var c: Color = m.combat.rel_color(lv)
		draw_rect(Rect2(ox - 4, oy - 12, 8, 12), c)
		draw_rect(Rect2(ox - 1, oy - 17, 2, 5), c)
		draw_string(font, Vector2(ox - 20, my + 12), "LV%d" % lv, HORIZONTAL_ALIGNMENT_CENTER, 40, 10, c)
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
	if m.get("road_map") != null:
		_strip_memory(m.road_map, font, ref, x0, x1, mx, my, mw, mh, MX, MY, seen)
	draw_rect(Rect2(MX.call(ref.x) - 3, MY.call(ref.y) - 3, 6, 6), Color("f2e6d0"))

## the map's memory on the strip: places seen before (faded, once out of sight), the lands in a band along the bottom
## with the next one named, your pins, and where the diesel runs out
func _strip_memory(rm, font: Font, ref: Vector2, x0: float, x1: float, mx: float, my: float, mw: float, mh: float, MX: Callable, MY: Callable, seen: Callable) -> void:
	var m = main_ref
	for e in rm.seen.values():
		var ex: float = float(e.x)
		if String(e.k) == "fork" and ex >= x0 and ex <= x1:   # junctions: a signpost, always
			var fp := Vector2(MX.call(ex), MY.call(m.sim.surface_height(ex)))
			draw_line(fp, fp + Vector2(0, -9), RoadMap.KIND_COL.fork, 1.5)
			draw_line(fp + Vector2(0, -5), fp + Vector2(-4, -10), RoadMap.KIND_COL.fork, 1.5)
			draw_line(fp + Vector2(0, -5), fp + Vector2(4, -10), RoadMap.KIND_COL.fork, 1.5)
			continue
		if ex < x0 or ex > x1 or seen.call(ex) or String(e.k) in ["post", "camp", "city", "site"]:
			continue   # in sight, the live marks above show it; traders and landmarks are always drawn
		var c: Color = RoadMap.KIND_COL.get(String(e.k), Color.WHITE)
		draw_rect(Rect2(MX.call(ex) - 2, MY.call(m.sim.surface_height(ex)) - 4, 4, 4), Color(c, 0.4))
	# the lands: a band along the strip's foot, dark where nothing is known
	var step: float = RoadMap.LAND_STEP
	var lx: float = floor(x0 / step) * step
	while lx < x1:
		var a: float = clampf(MX.call(lx), mx, mx + mw)
		var b: float = clampf(MX.call(lx + step), mx, mx + mw)
		var l: String = rm.land_at(lx + step * 0.5)
		if b > a and l != "" and rm.known(lx + step * 0.5):
			draw_rect(Rect2(a, my + mh - 4, b - a, 4), Color(RoadMap.LAND_COL.get(l, Color.GRAY).lightened(0.15), 0.95))
		lx += step
	var nl: Array = rm.next_land(ref.x)
	if not nl.is_empty() and float(nl[0]) - ref.x < 6000.0:
		var nm: String = String(m.LANDS[nl[1]][0]).capitalize() if m.LANDS.has(nl[1]) else String(nl[1])
		draw_string_outline(font, Vector2(mx + 190, my + 12), "next: %s in %.1f km" % [nm, (float(nl[0]) - ref.x) / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, 200, 11, 3, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(mx + 190, my + 12), "next: %s in %.1f km" % [nm, (float(nl[0]) - ref.x) / 1000.0], HORIZONTAL_ALIGNMENT_LEFT, 200, 11, Color(RoadMap.LAND_COL.get(nl[1], Color.GRAY)).lightened(0.3))
	# pins: on the strip, or the nearest one ahead at its edge
	var ahead := {}
	for p in rm.pins:
		var px: float = float(p.x)
		if px >= x0 and px <= x1:
			var sx: float = MX.call(px)
			var sy: float = MY.call(m.sim.surface_height(px))
			draw_line(Vector2(sx, sy), Vector2(sx, sy - 12), RoadMap.PIN_COL, 1.5)
			draw_colored_polygon(PackedVector2Array([Vector2(sx, sy - 12), Vector2(sx + 6, sy - 10), Vector2(sx, sy - 8)]), RoadMap.PIN_COL)
		elif px > x1 and (ahead.is_empty() or px < float(ahead.x)):
			ahead = p
	if not ahead.is_empty():
		draw_string(font, Vector2(mx + mw - 160, my + 12), "%s %.1f km ▸" % [String(ahead.note), (float(ahead.x) - ref.x) / 1000.0], HORIZONTAL_ALIGNMENT_RIGHT, 156, 11, RoadMap.PIN_COL)
	# the fuel range
	var fr: float = rm.fuel_range()
	var fx: float = ref.x + fr
	var low: bool = fr < 1500.0
	if fx <= x1:
		var sx: float = MX.call(fx)
		draw_line(Vector2(sx, my + 2), Vector2(sx, my + mh - 4), Color(RoadMap.FUEL_COL, 0.85), 2.0)
		draw_string(font, Vector2(sx + 3, my + 22), "fuel", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, RoadMap.FUEL_COL)
	var ft := "fuel ~%.1f km%s · Tab: map" % [fr / 1000.0, " LOW" if low else ""]
	draw_string_outline(font, Vector2(mx + 4, my + 12), ft, HORIZONTAL_ALIGNMENT_LEFT, 180, 11, 3, Color(0, 0, 0, 0.8))
	draw_string(font, Vector2(mx + 4, my + 12), ft, HORIZONTAL_ALIGNMENT_LEFT, 180, 11, RoadMap.FUEL_COL if low else Color(0.85, 0.8, 0.7, 0.8))

## what the rig is standing on: the material just under the ground surface at its centre
static func _ground_here(main, pos: Vector2) -> String:
	var g: String = main.sim.ground_material(Vector2(pos.x, main.sim.surface_height(pos.x) - 0.15))
	if g == "":
		return "open"
	var soaked: bool = main.events != null and main.events.soak > 0.4 and g in ["Mud", "Topsoil", "Dirt", "Clay", "Sand"]
	return g.to_lower() + (" (soaked)" if soaked else "")
