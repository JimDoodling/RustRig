class_name Hud
extends Control
## Minimal HUD for the vertical slice: status panel, cargo, build bar, toasts.

const AMBER := Color("ffb347")
var lines_left: Array = []
var lines_right: Array = []
var bottom := ""
var toasts: Array = []  # [text, time_left]
var dump_lines: Array = []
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
		"Fuel   %d / %d" % [int(main.econ.fuel), int(main.econ.stats.get("fuel_max", 100))],
		"Ore    %d / %d" % [Economy.ore_count(main.econ.cargo), main.econ.stats.get("cap", 20)] + ("  · smelting" if main.econ.smelting else ""),
	]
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
			lines_right.append("%s %s" % [Parts.DEFS[it.t].name, "*".repeat(it.stars)])
	if main.mode == "build":
		var names := []
		for i in Parts.BUILD_LIST.size():
			var t: String = Parts.BUILD_LIST[i]
			var nm: String = Parts.DEFS[t].name + (" (S)" if main.econ.stock_index(t) >= 0 else "")
			if i == main.build_sel:
				names.append("[%s]" % nm)
			elif absi(i - main.build_sel) <= 3:
				names.append(nm)
		bottom = "  ".join(names) + "     wheel/1-0 select · R rotate · LMB place · RMB remove · B exit"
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
		bottom = "A/D drive · SPACE brake · SHIFT thrust · F drill · T winch · Q drone · C workshop · J dump · Z command · E exit · B build · H help · F5 save"
	dump_lines = []
	if main.craft_open:
		dump_lines.append("WORKSHOP · number to craft · C close")
		for i in Economy.RECIPES.size():
			var r: Dictionary = Economy.RECIPES[i]
			var cost := []
			for k in r.cost:
				cost.append("%d %s" % [r.cost[k], Catalog.item_name(k)])
			var ok: bool = main.econ.affordable(r.cost)
			dump_lines.append("%d  %s   [%s]%s" % [i + 1, r.n, ", ".join(cost), "" if ok else "  - short"])
	if main.dump_open:
		dump_lines.append("DUMP CARGO · number dumps 5, SHIFT+number dumps all · J close")
		var di: Array = main.econ.dump_items()
		for i in di.size():
			var k: String = di[i]
			dump_lines.append("%d  %-13s %d" % [i + 1, Catalog.item_name(k), main.econ.cargo.get(k, 0)])
	labels = []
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
		var d: Dictionary = Parts.DEFS[p.t]
		if p.t == "cockpit":
			continue
		full += d.hp
		have += maxf(0.0, p.get("hp_left", d.hp))
	return int(100.0 * have / maxf(full, 1.0))

func _panel(r: Rect2) -> void:
	draw_rect(r, Color(0.06, 0.05, 0.04, 0.8))
	draw_rect(r, Color(AMBER, 0.5), false, 1.0)

func _draw() -> void:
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
	if dump_lines.size() > 0:
		var r := Rect2(size.x / 2 - 330, size.y / 2 - 140, 660, 30 + dump_lines.size() * 24)
		_panel(r)
		for i in dump_lines.size():
			draw_string(font, r.position + Vector2(18, 26 + i * 24), dump_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if i == 0 else 13, AMBER if i == 0 else Color("e8dcc8"))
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
