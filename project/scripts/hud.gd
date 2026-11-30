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

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func toast(t: String) -> void:
	toasts.append([t, 3.0])
	if toasts.size() > 5:
		toasts.pop_front()

func refresh(main, st: Dictionary) -> void:
	var v: Vector2 = st.get("vel", Vector2.ZERO)
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	lines_left = [
		{"drive": "DRIVING · IRONROAD SLICE", "build": "BUILD MODE · rig on jack stands", "foot": "ON FOOT · jetpack %d%%" % int(main.sim.player_state().get("jet", 0.0) * 100), "drone": "DRONE · battery %d%% · hold %d/%d" % [int(main.drone.batt / main._drone_bmax() * 100), Economy.ore_count(main.drone.hold), main.DRONE_CAP]}[main.mode],
		"Speed  %d km/h" % int(abs(v.x) * 3.6),
		"Mass   %d kg" % int(st.get("mass", 0)),
		"Torque %d N·m" % int(st.get("torque", 0)),
		"Zone   %s" % ["plains", "rolling hills", "rock garden", "badlands"][main.sim.zone_at(pos.x)],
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
	for k in ["iron", "copper", "coal", "iron_ore", "copper_ore", "gold", "crystal"]:
		lines_right.append("%-11s %4d" % [k.replace("_", " "), main.econ.cargo.get(k, 0)])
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
	dump_lines = []
	if main.dump_open:
		dump_lines.append("DUMP CARGO · number dumps 5, SHIFT+number dumps all · J close")
		for i in Economy.DUMP_ITEMS.size():
			var k: String = Economy.DUMP_ITEMS[i]
			dump_lines.append("%d  %-13s %d" % [i + 1, Economy.LABEL[k], main.econ.cargo.get(k, 0)])
	labels = []
	var ref: Vector2 = main.sim.player_state().get("pos", pos) if main.mode == "foot" else pos
	for w in main.wrecks.list:
		if not Wrecks.has_loot(w) or absf(w.x - ref.x) > 14.0:
			continue
		var what := ""
		match w.kind:
			"pile": what = "DUMPED CARGO"
			"lost": what = "YOUR LOST PARTS"
			_: what = "WRECK"
		var inside := "scrap" if Wrecks.mats_total(w) > 0 else "picked over"
		if w.kind == "pile":
			var bits := []
			for k in w.mats:
				if w.mats[k] > 0:
					bits.append("%d %s" % [w.mats[k], Economy.LABEL[k]])
			inside = ", ".join(bits)
		var txt := what + " · " + inside + (" + something intact" if w.parts.size() > 0 else "")
		var sp: Vector2 = main.world_to_screen(Vector2(w.x, main.wrecks.wreck_y(w) + 1.4))
		labels.append([sp, txt, Color("ffd080")])
		if main.mode == "foot" and main.wrecks.nearest(ref) == w:
			labels.append([sp + Vector2(0, -16), "Hold F to salvage" + (" %d%%" % int(main.salvage_t / Wrecks.SALVAGE_TIME * 100) if main.salvage_t > 0 else ""), Color("6fe06f")])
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
	for l in labels:
		draw_string(font, l[0] - Vector2(200, 0), l[1], HORIZONTAL_ALIGNMENT_CENTER, 400, 12, l[2])
	if dump_lines.size() > 0:
		var r := Rect2(size.x / 2 - 230, size.y / 2 - 120, 460, 30 + dump_lines.size() * 24)
		_panel(r)
		for i in dump_lines.size():
			draw_string(font, r.position + Vector2(18, 26 + i * 24), dump_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if i == 0 else 13, AMBER if i == 0 else Color("e8dcc8"))
	for i in toasts.size():
		draw_string(font, Vector2(0, 90 + i * 24), toasts[i][0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(1, 0.85, 0.6, clampf(toasts[i][1], 0, 1)))
