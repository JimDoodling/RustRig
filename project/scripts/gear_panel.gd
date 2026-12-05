class_name GearPanel
extends Control
## The driver's gearbox controls, on the dash while driving: the gear (1-4, R in reverse), the engine revs, and
## buttons to shift up and down, pick HI or LO range and switch the gearbox between AUTOMATIC and MANUAL. The arrow
## keys do the same: up/down shift (manual), left = LO, right = HI. The automatic shifts by itself near redline and
## when the revs sag; the manual stays in the gear you pick, so a hill or sand needs a downshift.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const RED := Color("ff6040")
const W := 214.0
const H := 104.0

var main = null
var _btns: Array = []   # [Rect2, action]
var telemetry := false  # F3: the drivetrain's numbers over the panel (gear, range, revs, torque, slip, grip)

var dash_off := false    # true: draw the old gearbox panel too (no dash)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # clicks go to the dash underneath
	size = Vector2(W, H)

func _process(_dt: float) -> void:
	var on: bool = main != null and main.mode == "drive" and not main.parts.is_empty() and main.sim != null and not (main.esc_menu != null and main.esc_menu.visible)   # hidden behind the title / menu
	if on and main.dt_profile.is_empty():
		main.apply_drivetrain()   # a new game's rig: its drivetrain profile from its parts, once
	# the gearbox's controls are on the dash (DashControls); this panel keeps act() for them and the arrow keys,
	# and shows only the F3 telemetry, above the dash's control panel
	visible = on and telemetry
	if not visible:
		return
	var dc: Control = main.dash_controls
	if dc == null:
		return
	# it rides above the dash's control panel, wherever that was moved
	var cs: Vector2 = DashControls.TEX.get_size() * DashControls.S * dc.scale.x
	position = Vector2(dc.position.x + cs.x - W, maxf(0.0, dc.position.y - 4.0 - H))
	queue_redraw()

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for b in _btns:
			if b[0].has_point(event.position):
				act(String(b[1]))
				break
		accept_event()

## a gearbox control, from a click or a key: "up", "down", "low", "high", "auto"
func act(what: String) -> void:
	if main == null:
		return
	var dt: Dictionary = main.drivetrain
	match what:
		"up", "down":
			if bool(dt.get("auto", true)):
				main.hud.toast("The gearbox is on AUTOMATIC: click AUTO (or Esc > Settings) for MANUAL to shift yourself")
				return
			main.sim.shift_gear(1 if what == "up" else -1)
		"low", "high":
			main.try_set_low(what == "low")   # needs a transfer case, and the rig (nearly) stopped
		"park":
			dt["park"] = not bool(dt.get("park", false))
			main.hud.toast("Parking brake ON: the rig stays put, even with nobody in it" if dt.park else "Parking brake off")
		"auto":
			if String(main.dt_profile.get("transmission", {}).get("type", "automatic")) == "manual":
				main.hud.toast("%s: a manual gearbox, shifted by hand (arrow keys up/down or the buttons)" % main.dt_profile.transmission.name, 3.0)
				return
			dt["auto"] = not bool(dt.get("auto", true))
			main.apply_drivetrain()
			main.hud.toast("Gearbox: AUTOMATIC" if dt.auto else "Gearbox: MANUAL · arrow up/down or the buttons shift")
	queue_redraw()

func _button(r: Rect2, label: String, action: String, lit := false) -> void:
	HudSkin.button(self, r, lit)
	draw_string(get_theme_default_font(), Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 5.0), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, TEXT if lit else DIM)
	_btns.append([r, action])

func _draw() -> void:
	_btns.clear()
	if main == null or main.sim == null:
		return
	if not dash_off:
		_draw_telemetry(get_theme_default_font(), main.sim.gearbox_state(), main.sim.vehicle_state())
		return
	var gs: Dictionary = main.sim.gearbox_state()
	var font := get_theme_default_font()
	HudSkin.panel(self, Rect2(Vector2.ZERO, size), 6.0)   # compact: a thin frame keeps clear of the readouts
	var st: Dictionary = main.sim.vehicle_state()
	var rev: bool = not st.is_empty() and float(st.get("vel", Vector2.ZERO).x) * main.facing < -0.3 and Input.is_key_pressed(main.keys.key_for(KEY_A if main.facing > 0.0 else KEY_D))   # backing up: away from the rig's front
	var g: String = "R" if rev else str(int(gs.get("gear", 1)))
	draw_string(font, Vector2(10, 44), g, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, AMBER if not gs.get("shifting", false) else DIM)
	draw_string(font, Vector2(42, 22), "GEAR %d/%d · %s" % [int(gs.get("gear", 1)), int(gs.get("gears", 4)), "LO" if gs.get("low", false) else "HI"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, TEXT)
	# the rev counter: green in the pulling band, red at the limiter
	var rpm: float = clampf(float(gs.get("rpm", 0.0)), 0.28, 1.1)   # a running engine idles at about 840 rpm
	var bar := Rect2(42, 30, W - 54, 10)
	draw_rect(bar, Color(0.15, 0.13, 0.11))
	var col: Color = RED if rpm > 0.92 else (Color("8fd18a") if rpm > 0.4 else Color("d0b050"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(1.0, rpm), bar.size.y)), col)
	draw_rect(Rect2(bar.position.x + bar.size.x * 0.92, bar.position.y, bar.size.x * 0.08, bar.size.y), Color(RED, 0.35))
	draw_string(font, Vector2(42, 54), "%d rpm" % int(float(gs.get("rpm_abs", rpm * 3000.0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	draw_string(font, Vector2(110, 54), "F3 data", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(DIM, 0.6))
	var auto: bool = bool(main.drivetrain.get("auto", true))
	var low: bool = bool(main.drivetrain.get("low", false))
	_button(Rect2(8, 66, 34, 28), "▲", "up", not auto)
	_button(Rect2(46, 66, 34, 28), "▼", "down", not auto)
	_button(Rect2(88, 66, 34, 28), "HI", "high", not low)
	if bool(main.dt_profile.get("transfer", false)):
		_button(Rect2(124, 66, 34, 28), "LO", "low", low)
	else:
		# no transfer case: LO is greyed out (a click says what it needs)
		var lr := Rect2(124, 66, 34, 28)
		HudSkin.button(self, lr, false, AMBER, true)
		draw_string(font, Vector2(lr.position.x, lr.position.y + 19.0), "LO", HORIZONTAL_ALIGNMENT_CENTER, lr.size.x, 13, Color(DIM, 0.35))
		_btns.append([lr, "low"])
	_button(Rect2(164, 66, 42, 28), "AUTO" if auto else "MAN", "auto", true)
	# the parking brake, top right: lit red while it's on
	var park: bool = bool(main.drivetrain.get("park", false))
	var pr := Rect2(W - 58, 6, 50, 20)
	HudSkin.button(self, pr, park, RED)
	draw_string(font, Vector2(pr.position.x, pr.position.y + 15.0), "PARK", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 12, Color("ffd0c0") if park else DIM)
	_btns.append([pr, "park"])
	if telemetry:
		_draw_telemetry(font, gs, st)

## the drivetrain's numbers (F3), in a box over the panel: what's fitted, gear and range, revs, the torque at the
## wheels, the driven tyres' slip ratio and grip, and each tyre's own
func _draw_telemetry(font: Font, gs: Dictionary, st: Dictionary) -> void:
	var wheels: Array = st.get("wheels", [])
	var pf: Dictionary = main.dt_profile
	var rows := []   # [text, colour]
	rows.append(["DRIVETRAIN  (F3 hides)", AMBER])
	rows.append(["%s · final drive %.1f%s" % [String(pf.get("transmission", {}).get("name", "?")), float(gs.get("final_drive", 0.0)), " · transfer case" if pf.get("transfer", false) else " · no transfer case"], TEXT])
	rows.append(["Gear %d/%d (ratio %.2f) · Range %s · %s" % [int(gs.get("gear", 1)), int(gs.get("gears", 3)), float(gs.get("ratio", 1.0)), "L" if gs.get("low", false) else "H", "auto" if gs.get("auto", true) else "manual"], TEXT])
	rows.append(["Engine %d rpm (idle %d, redline %d) · peak %d N m" % [int(gs.get("rpm_abs", 0.0)), int(gs.get("idle_rpm", 0.0)), int(gs.get("max_rpm", 0.0)), int(pf.get("engine", {}).get("peak_torque", 0.0))], TEXT])
	rows.append(["Wheel torque %d N m" % int(gs.get("wheel_torque", 0.0)), TEXT])
	var sl: float = float(gs.get("slip", 0.0))
	rows.append(["Slip ratio %+.2f%s · Surface grip %.2f (%s)" % [sl, "  SPINNING" if absf(sl) > 0.25 else "", float(gs.get("grip", 0.0)), String(gs.get("surface", "-"))], RED if absf(sl) > 0.25 else TEXT])
	for k in mini(6, wheels.size()):
		var w: Dictionary = wheels[k]
		var nm: String = ""
		var src: int = main.sim_src[int(w.part)] if int(w.part) < main.sim_src.size() else -1
		var t: String = String(main.parts[src].t) if src >= 0 and src < main.parts.size() else String(main.sim_wheel_t.get(int(w.part), ""))
		if t != "":
			nm = DrivetrainProfile.TREADS[DrivetrainProfile.tread_of(t)].name
		rows.append(["  tyre %d  %s · slip %+.2f · grip %.2f %s · sink %.2f m" % [k + 1, nm, float(w.get("slip_ratio", 0.0)), float(w.get("mu", 0.0)), String(w.get("surface", "")), float(w.get("sink_offset", 0.0))], RED if w.get("slipping", false) else DIM])
	# above the gearbox, its right edge level with the panel's (the cluster is bottom-centre: room above, not beside)
	var th: float = 10.0 + 14.0 * rows.size()
	var r := Rect2(W - 330.0, H - th, 330.0, th)
	HudSkin.panel(self, r.grow(4.0))
	for k in rows.size():
		draw_string(font, Vector2(r.position.x + 8.0, r.position.y + 16.0 + 14.0 * k), String(rows[k][0]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 14.0, 11, rows[k][1])
