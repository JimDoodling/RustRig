class_name DevPanel
extends Control
## Developer tools (F12): unlock everything, free building, refuel and repair; teleport the rig to any biome or a
## distance along the world; jump to another world seed (the rig, research and cargo come along); and tune the
## suspension and handling live. The panel drags by its grip bar (or any empty spot), resizes from the bottom-right
## corner and scrolls with the mouse wheel; place, size and tuning are kept in user://dev_panel.cfg.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const GOOD := Color("8fd18a")
const GRIP_H := 16.0
const CORNER := 18.0
const ROW_H := 28.0
const CFG := "user://dev_panel.cfg"
const BIOMES := ["grassland", "forest", "jungle", "desert", "salt_flats", "tundra", "mountains", "volcanic"]
## tunable value: [key, label, step, min, max, default]
const TUNES := [
	["susp_hz", "Spring rate (Hz)", 0.1, 0.3, 6.0, 1.45],
	["susp_zeta", "Damping ratio", 0.05, 0.05, 2.0, 0.4],
	["susp_preload", "Spring preload at full droop (x load)", 0.02, 0.0, 1.0, 0.12],
	["susp_ride", "Ride height on the strut (m)", 0.02, -0.5, 0.3, -0.06],
	["susp_lower", "Droop limit (m)", 0.05, -2.0, 0.0, -0.55],
	["susp_upper", "Bump limit (m)", 0.05, 0.0, 2.0, 0.32],
	["susp_travel", "Bottom-out warning (m)", 0.02, 0.05, 1.5, 0.27],
	["grip", "Tyre grip x", 0.1, 0.1, 5.0, 1.0],
	["torque", "Drive torque x", 0.1, 0.1, 10.0, 1.0],
	["gravity", "Gravity (m/s²)", 0.5, 0.5, 30.0, 9.8],
]

var main = null
var pw := 520.0
var ph := 560.0
var pos := Vector2(40, 60)
var scroll := 0.0
var tuning := {}
var time_scale := 1.0
var _buttons: Array = []      # [Rect2, action]
var _content_h := 0.0
var _drag := ""
var _drag_from := Vector2.ZERO
var _drag_start := Vector2.ZERO
var _inside := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var cf := ConfigFile.new()
	if cf.load(CFG) == OK:
		pw = float(cf.get_value("panel", "w", pw))
		ph = float(cf.get_value("panel", "h", ph))
		pos = cf.get_value("panel", "pos", pos)
		tuning = cf.get_value("tuning", "values", {})
		GameTune.values = cf.get_value("game", "values", {})
		GameTune.god = bool(cf.get_value("game", "god", false))
	if main != null and main.testing:
		GameTune.values = {}
		GameTune.god = false
	if not tuning.is_empty() and main != null and not main.testing:
		main.sim.set_tuning(tuning)

func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("panel", "w", pw)
	cf.set_value("panel", "h", ph)
	cf.set_value("panel", "pos", pos)
	cf.set_value("game", "values", GameTune.values)
	cf.set_value("game", "god", GameTune.god)
	cf.set_value("tuning", "values", tuning)
	cf.save(CFG)

func mouse_over() -> bool:
	return visible and (_inside or _drag != "")

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_inside = true
	elif what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_VISIBILITY_CHANGED:
		_inside = false

func _process(_dt: float) -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	pw = clampf(pw, 360.0, maxf(360.0, vp.x - 8.0))
	ph = clampf(ph, 200.0, maxf(200.0, vp.y - 8.0))
	size = Vector2(pw, ph)
	position = Vector2(clampf(pos.x, 0.0, maxf(0.0, vp.x - pw)), clampf(pos.y, 0.0, vp.y - GRIP_H - 4.0)).floor()
	scroll = clampf(scroll, 0.0, maxf(0.0, _content_h - (ph - GRIP_H - 8.0)))
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _drag != "":
		var d: Vector2 = event.global_position - _drag_from
		if _drag == "move":
			pos = _drag_start + d
		else:
			pw = _drag_start.x + d.x
			ph = _drag_start.y + d.y
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _drag != "":
			_drag = ""
			_save()
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed:
		var at: Vector2 = event.position
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				scroll -= 40.0
			MOUSE_BUTTON_WHEEL_DOWN:
				scroll += 40.0
			MOUSE_BUTTON_LEFT:
				if Rect2(size - Vector2(CORNER, CORNER), Vector2(CORNER, CORNER)).has_point(at):
					_drag = "size"
					_drag_from = event.global_position
					_drag_start = size
				else:
					var hit := false
					for b in _buttons:
						if b[0].has_point(at):
							_act(b[1])
							hit = true
							break
					if not hit:
						_drag = "move"
						_drag_from = event.global_position
						_drag_start = position
	accept_event()

func _act(a: String) -> void:
	var sim = main.sim
	match a:
		"close":
			visible = false
		"unlock":
			Catalog.ensure()
			main.research.salvage = false   # leave salvage progression: the whole catalog opens up
			for id in Catalog.nodes:
				main.research.done[id] = true
			main.hud.toast("Dev: every part unlocked (salvage progression off for this game)")
		"mats":
			Catalog.ensure()
			for id in Catalog.items:
				main.econ.cargo[id] = int(main.econ.cargo.get(id, 0)) + 500
			main.econ.weightless = true
			main.hud.toast("Dev: +500 of every material (weightless cargo is on: the rig drives as if empty)")
		"weightless":
			main.econ.weightless = not main.econ.weightless
			main.hud.toast("Dev: weightless cargo " + ("ON: what the rig carries weighs nothing" if main.econ.weightless else "off: cargo weighs what it should"))
		"nosnap":
			main.dev_no_snap = not main.dev_no_snap
			main.hud.toast("Dev: no snapping " + ("ON: every part goes on freely, anywhere, at any angle (R / Shift+R turn 15°, Ctrl for 1°, F flips, L swaps layer). Placed this way, parts are welded on: wheels and engines don't drive. Tracks, joints, pistons and legs still lock to the grid" if main.dev_no_snap else "off: parts lock to the grid again"), 8.0)
		"free":
			main.dev_free_build = not main.dev_free_build
			main.hud.toast("Dev: free build " + ("on (no cost, no machine needed)" if main.dev_free_build else "off"))
		_ when a.begins_with("sink:"):
			var dv: float = float(a.substr(5))
			main.dev_tire_sink = 0.0 if dv == 0.0 else clampf(main.dev_tire_sink + dv, 0.0, 0.6)
			main._rebuild()
			main.hud.toast("Dev: tyres sink %.0f mm" % (main.dev_tire_sink * 1000.0))
		_ when a.begins_with("clip:"):
			var k: float = float(a.substr(5))
			main.mud_clip = 1.0 if k == 0.0 else clampf(main.mud_clip + k, 0.0, 3.0)
			main.sim.set_mud_clip(main.mud_clip)
			main.hud.toast("Dev: tyres sink into mud x%.2f" % main.mud_clip)
		"drive_tune":
			main.drive_tuner.toggle()
		"refuel":
			main.econ.fuel = float(main.econ.stats.get("fuel_max", 100.0))
			main.hud.toast("Dev: refuelled")
		"repair":
			for p in main.parts:
				p["hp_left"] = Parts.def(p.t).hp
			main._rebuild()
			main.hud.toast("Dev: rig repaired")
		"tp_start":
			main.dev_teleport(0.0)
		"world_default":
			main.dev_world(main.SEED)
		"world_prev":
			main.dev_world(maxi(1, main.world_seed - 1))
		"world_next":
			main.dev_world(main.world_seed + 1)
		"world_random":
			main.dev_world(randi_range(1, 999999))
		"god":
			GameTune.god = not GameTune.god
			_save()
		"game_reset":
			GameTune.values = {}
			GameTune.god = false
			_save()
		"spawn_raiders":
			main.combat.dev_encounter("raiders")
		"spawn_drones":
			main.combat.dev_encounter("drones")
		"spawn_warlord":
			main.combat.dev_encounter("warlord")
		"encounter":
			var px: float = main.sim.vehicle_state().get("pos", Vector2.ZERO).x
			var kind: String = main.combat._roll_encounter(absf(px) + 5000.0)
			main.combat.dev_encounter(kind)
			main.hud.toast("Dev: encounter " + kind)
		"titan":
			main.combat.dev_encounter("titan")
		"animals":
			var px: float = main.sim.vehicle_state().get("pos", Vector2.ZERO).x
			var ks: Array = Wildlife.KIND.keys()
			var kk: String = ks[randi() % ks.size()]
			main.wildlife.spawn(kk, px + 18.0)
			main.hud.toast("Dev: " + kk)
		"rain":
			main.events.dev_rain(main.events.rain < 0.05)
		"fog":
			main.events.dev_fog(main.events.fog < 0.05)
		"thunder":
			main.events.dev_thunder(not main.events.thunder)
		"clear_enemies":
			main.combat.dev_clear()
		"test_course":
			main.dev_test_course()
		"clear_course":
			main.dev_clear_course()
		"heal":
			main.player_hp = 100.0
		"fuel_full":
			main.econ.cargo["diesel"] = int(main.econ.cargo.get("diesel", 0)) + 100
		"reveal":
			main.sim.reveal(main.sim.vehicle_state().com + Vector2(0, -8), 24.0)
		"tune_reset":
			tuning = {}
			var d := {}
			for tv in TUNES:
				d[tv[0]] = tv[5]
			sim.set_tuning(d)
			time_scale = 1.0
			Engine.time_scale = 1.0
			_save()
		_:
			if a.begins_with("biome:"):
				var b := a.substr(6)
				var x: float = main.dev_find_biome(b)
				if is_nan(x):
					main.hud.toast("Dev: no %s within 100 km" % b.replace("_", " "))
				else:
					main.dev_teleport(x)
			elif a == "lake_shore" or a == "lake_mid":
				var lk: Array = main.dev_find_lake()
				if lk.is_empty():
					main.hud.toast("Dev: no lake within 60 km")
				else:
					main.dev_teleport(lk[0] if a == "lake_shore" else lk[1])
			elif a.begins_with("tp:"):
				main.dev_teleport(float(sim.vehicle_state().pos.x) + float(a.substr(3)))
			elif a.begins_with("game:"):
				var gp := a.split(":")
				for gv in GameTune.DEFS:
					if gv[0] == gp[1]:
						GameTune.values[gp[1]] = clampf(snappedf(GameTune.g(gp[1]) + float(gp[2]) * float(gv[2]), 0.001), float(gv[3]), float(gv[4]))
				_save()
			elif a.begins_with("tune:"):
				var parts := a.split(":")
				var k: String = parts[1]
				var dir := float(parts[2])
				var cur: Dictionary = sim.get_tuning()
				for tv in TUNES:
					if tv[0] == k:
						var v: float = clampf(snappedf(float(cur[k]) + dir * float(tv[2]), 0.001), float(tv[3]), float(tv[4]))
						tuning[k] = v
						sim.set_tuning({k: v})
				_save()
			elif a.begins_with("speed:"):
				time_scale = clampf(time_scale + float(a.substr(6)), 0.25, 4.0)
				Engine.time_scale = time_scale

func _draw() -> void:
	var font := ThemeDB.fallback_font
	_buttons = []
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.05, 0.04, 0.96))
	draw_rect(Rect2(Vector2.ZERO, size), Color(AMBER, 0.5), false, 1.0)
	# content (scrolled, clipped below the grip bar)
	var top := GRIP_H + 6.0
	var y := top - scroll
	var x0 := 12.0
	var cw := size.x - 24.0
	var sim = main.sim
	var st: Dictionary = sim.vehicle_state()
	y = _heading("UNLOCK", y, cw)
	y = _flow(x0, y, cw, [["Unlock all research", "unlock"], ["+500 every material", "mats"], ["Weightless cargo: " + ("ON" if main.econ.weightless else "off"), "weightless"], ["Free build: " + ("ON" if main.dev_free_build else "off"), "free"], ["No snapping: " + ("ON" if main.dev_no_snap else "off"), "nosnap"],
		["Refuel", "refuel"], ["Repair rig", "repair"], ["Drive tuning (F11)", "drive_tune"]], top)
	y = _heading("TYRE SINK", y, cw)
	_text(Vector2(x0, y + 14), "Tyres settle %.0f mm into the ground: the rig rides lower and the full-size tyre is drawn pressed in (on top of mud, snow and sand)" % (main.dev_tire_sink * 1000.0), DIM, top)
	y += 22.0
	y = _flow(x0, y, cw, [["Sink -10 mm", "sink:-0.01"], ["Sink -1 mm", "sink:-0.001"], ["Sink +1 mm", "sink:0.001"], ["Sink +10 mm", "sink:0.01"], ["Reset", "sink:0"]], top)
	y = _heading("MUD", y, cw)
	_text(Vector2(x0, y + 14), "The physics tyre sinks x%.2f into mud, sand and snow below the drawn one; the mud stands in front of the tyre" % main.mud_clip, DIM, top)
	y += 22.0
	y = _flow(x0, y, cw, [["Sink less", "clip:-0.25"], ["Sink more", "clip:0.25"], ["Reset", "clip:0"]], top)
	y = _heading("TELEPORT", y, cw)
	var px: float = st.get("pos", Vector2.ZERO).x
	_text(Vector2(x0, y + 14), "Rig at %.0f m · %s" % [px, String(sim.biome_at(px)).replace("_", " ")], DIM, top)
	y += 22.0
	var bl := []
	for b in BIOMES:
		bl.append([String(b).replace("_", " ").capitalize(), "biome:" + b])
	y = _flow(x0, y, cw, bl, top)
	y = _flow(x0, y, cw, [["Lake shore", "lake_shore"], ["Into a lake", "lake_mid"]], top)
	y = _flow(x0, y, cw, [["-1 km", "tp:-1000"], ["-100 m", "tp:-100"], ["+100 m", "tp:100"], ["+1 km", "tp:1000"], ["+10 km", "tp:10000"], ["Back to start", "tp_start"]], top)
	y = _heading("WORLD", y, cw)
	_text(Vector2(x0, y + 14), "Seed %d  (your rig, research and cargo come along; the camp stays behind)" % main.world_seed, DIM, top)
	y += 22.0
	y = _flow(x0, y, cw, [["Default world", "world_default"], ["< Prev seed", "world_prev"], ["Next seed >", "world_next"], ["Random world", "world_random"]], top)
	y = _heading("COMBAT AND SPAWNS", y, cw)
	y = _flow(x0, y, cw, [["God mode: " + ("ON" if GameTune.god else "off"), "god"], ["Spawn raiders", "spawn_raiders"], ["Drone flight", "spawn_drones"],
		["Warlord", "spawn_warlord"], ["Clear enemies", "clear_enemies"], ["Rain on/off", "rain"], ["Fog on/off", "fog"], ["Thunderstorm", "thunder"], ["Random encounter", "encounter"], ["Animals", "animals"], ["Titan", "titan"], ["Heal driver", "heal"], ["Fill fuel", "fuel_full"], ["Reveal ground", "reveal"],
		["Test course", "test_course"], ["Clear course", "clear_course"]], top)
	y = _heading("GAME FEEL (live)", y, cw)
	for gv in GameTune.DEFS:
		var gk: String = gv[0]
		var gval: float = GameTune.g(gk)
		_text(Vector2(x0, y + 18), String(gv[1]), TEXT, top)
		_text(Vector2(x0 + cw - 150, y + 18), "%.2f" % gval, GOOD if absf(gval - float(gv[5])) > 0.0005 else AMBER, top)
		_btn(Rect2(x0 + cw - 90, y + 2, 40, ROW_H - 4), "-", "game:%s:-1" % gk, top)
		_btn(Rect2(x0 + cw - 44, y + 2, 40, ROW_H - 4), "+", "game:%s:1" % gk, top)
		y += ROW_H
	y = _flow(x0, y, cw, [["Reset game feel", "game_reset"]], top)
	y = _heading("TUNING (live)", y, cw)
	var cur: Dictionary = sim.get_tuning()
	for tv in TUNES:
		var k: String = tv[0]
		var changed: bool = absf(float(cur.get(k, tv[5])) - float(tv[5])) > 0.0005
		_text(Vector2(x0, y + 18), String(tv[1]), TEXT, top)
		_text(Vector2(x0 + cw - 150, y + 18), "%.2f" % float(cur.get(k, 0.0)), GOOD if changed else AMBER, top)
		_btn(Rect2(x0 + cw - 90, y + 2, 40, ROW_H - 4), "-", "tune:%s:-1" % k, top)
		_btn(Rect2(x0 + cw - 44, y + 2, 40, ROW_H - 4), "+", "tune:%s:1" % k, top)
		y += ROW_H
	_text(Vector2(x0, y + 18), "Game speed", TEXT, top)
	_text(Vector2(x0 + cw - 150, y + 18), "%.2fx" % time_scale, GOOD if time_scale != 1.0 else AMBER, top)
	_btn(Rect2(x0 + cw - 90, y + 2, 40, ROW_H - 4), "-", "speed:-0.25", top)
	_btn(Rect2(x0 + cw - 44, y + 2, 40, ROW_H - 4), "+", "speed:0.25", top)
	y += ROW_H + 4.0
	y = _flow(x0, y, cw, [["Reset tuning", "tune_reset"]], top)
	_content_h = y + scroll - top + 10.0
	# grip bar, close button and resize corner drawn last, over the content
	draw_rect(Rect2(0, 0, size.x, GRIP_H), Color(0.12, 0.09, 0.05))
	draw_string(font, Vector2(8, 12), "DEV TOOLS (F12) · drag to move · corner to resize · wheel scrolls", HORIZONTAL_ALIGNMENT_LEFT, size.x - 40, 10, AMBER)
	var cr := Rect2(size.x - 18, 1, 16, GRIP_H - 2)
	draw_string(font, Vector2(cr.position.x + 4, 12), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
	_buttons.append([cr, "close"])
	var cn := Rect2(size - Vector2(CORNER, CORNER), Vector2(CORNER, CORNER))
	for k in 3:
		var o := 4.0 + k * 4.5
		draw_line(Vector2(cn.end.x - o, cn.end.y - 2), Vector2(cn.end.x - 2, cn.end.y - o), Color(AMBER, 0.7), 1.5)

func _heading(label: String, y: float, cw: float) -> float:
	var top := GRIP_H + 6.0
	if y + 20 > top and y < size.y:
		draw_line(Vector2(12, y + 4), Vector2(12 + cw, y + 4), Color(AMBER, 0.25), 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(12, y + 20), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER)
	return y + 28.0

func _text(at: Vector2, s: String, col: Color, top: float) -> void:
	if at.y - 12 > top and at.y < size.y - 4:
		draw_string(ThemeDB.fallback_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, size.x - at.x - 12, 12, col)

## a row of buttons that wraps at the panel width; returns the y below it
func _flow(x0: float, y: float, cw: float, items: Array, top: float) -> float:
	var font := ThemeDB.fallback_font
	var x := x0
	for it in items:
		var w: float = font.get_string_size(String(it[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		if x + w > x0 + cw and x > x0:
			x = x0
			y += ROW_H
		_btn(Rect2(x, y, w, ROW_H - 4), it[0], it[1], top)
		x += w + 6.0
	return y + ROW_H + 4.0

func _btn(r: Rect2, label: String, action: String, top: float) -> void:
	if r.position.y < top or r.end.y > size.y - 2:
		return                                   # scrolled out of view
	var on: bool = (action == "free" and main.dev_free_build) or (action == "weightless" and main.econ.weightless) or (action == "nosnap" and main.dev_no_snap)
	draw_rect(r, Color(AMBER, 0.22) if on else Color(1, 1, 1, 0.05))
	draw_rect(r, Color(AMBER, 0.9) if on else Color(AMBER, 0.35), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.position.y + r.size.y / 2.0 + 4.0), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, AMBER if on else TEXT)
	_buttons.append([r, action])
