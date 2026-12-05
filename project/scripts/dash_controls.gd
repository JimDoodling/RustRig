class_name DashControls
extends Control
## The driving dash, right half: a patched panel in a rebar frame (art/ui/dash/ctrl.png) bottom-right, just above the
## toolbar, with six riveted plates of controls (art/ui/dash/*.png, a Krea Turbo parts sheet, cut from white):
##   GEAR   an H-gate with the knob in the gear you're in (click a slot to shift there, on MANUAL)
##   AUTO / MAN and PARK, two toggles
##   DRIVE  a 2H / 4H / 4L knob (click to turn: 4WD and the transfer case's low range)
##   SHOCK  a screen with a bar per wheel for how hard its spring is working (red on the bump stops)
##   HEIGHT the ride height on a three-lamp strip, raised and lowered by its two buttons
##   STIFF ... SOFT  a knob for the spring rate (click a side, or scroll on it)
## The arrow keys and Esc > Settings do the same; the suspension tab still has damping.

const TEX := preload("res://art/ui/dash/ctrl.png")
const GATE := preload("res://art/ui/dash/gate.png")
const SHIFT := preload("res://art/ui/dash/shift_knob.png")
const TOGGLE := preload("res://art/ui/dash/toggle.png")
const KNOB_BIG := preload("res://art/ui/dash/knob_big.png")
const KNOB_SMALL := preload("res://art/ui/dash/knob_small.png")
const SCREEN := preload("res://art/ui/dash/screen.png")
const STRIP := preload("res://art/ui/dash/lamp_strip.png")
const S := 0.74            # ctrl.png px -> screen px
const AMBER := Color("ffb347")
const TEXT := Color("f0e4cc")
const INK := Color(0.12, 0.09, 0.07)
const RED := Color("ff4a2a")
const GREEN := Color("8fd18a")
# the six plates' centres, in ctrl.png px (top row, bottom row; left to right)
const PLATES := [Vector2(184.5, 121.5), Vector2(400.0, 121.5), Vector2(619.5, 121.5), Vector2(184.5, 235.0), Vector2(400.0, 235.0), Vector2(619.5, 235.0)]
# the H-gate's slot ends, in gate.png px: columns, and the top and bottom ends
const GATE_COLS := [39.0, 61.0, 84.5, 107.0, 129.5]
const GATE_TOP := 40.0
const GATE_BOT := 120.0
const GATE_S := 0.62

var main = null
var _hits: Array = []   # [Rect2 in ctrl.png px, action]
var grip := PanelGrip.new("dash_controls", "zoom")   # drag the frame to move it, its corner to scale it

## what each control does, shown when the mouse rests on it
const TIPS := {
	"gear": "Gear shifter: the knob sits in the gear you're in. On MANUAL, click a slot to shift there (or use the up and down arrow keys). R is reverse: just hold A",
	"auto": "AUTO / MANUAL: AUTO shifts gears for you. MANUAL lets you pick the gear yourself",
	"park": "PARK / ROLL: PARK holds the rig still with the parking brake. ROLL lets it roll free",
	"drive": "Drive knob, click to turn it. 2H: rear wheels driven. 4H: all wheels driven. 4L: all wheels in low range, slow but strong, for steep hills and mud (needs a transfer case and the rig almost stopped)",
	"shock": "Shock screen: one bar per wheel for how hard its spring is working. Red means it's hitting the bump stops",
	"lift": "Ride height: raise or lower the rig on its suspension. Higher clears rocks, lower is steadier",
	"stiff": "Springs: click STIFF or SOFT, or scroll on the knob. Stiff springs carry heavy loads and lean less, soft ones soak up bumps",
}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = TEX.get_size() * S

func _process(_dt: float) -> void:
	visible = main != null and main.mode == "drive" and not main.parts.is_empty() and main.sim != null and not (main.esc_menu != null and main.esc_menu.visible)
	if not visible:
		return
	grip.place(self, DashGauges.cluster_pos(get_viewport_rect().size, "controls", size), size)
	queue_redraw()

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseButton and event.pressed:
		var p: Vector2 = event.position / S
		var hit := false
		for h in _hits:
			if h[0].has_point(p) and not h[1] in ["gear", "shock", "lift"]:   # those are for the tooltip only: a click there drags the panel
				hit = true
				var a: String = h[1]
				if event.button_index == MOUSE_BUTTON_WHEEL_UP and a.begins_with("stiff"):
					_stiff(0.05)
				elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and a.begins_with("stiff"):
					_stiff(-0.05)
				elif event.button_index == MOUSE_BUTTON_LEFT:
					act(a)
				break
		if not hit:
			grip.start_move(self, event)   # the frame between the plates
		accept_event()

## the description of the control under the mouse (Godot shows it as a tooltip when the mouse rests)
func _get_tooltip(at: Vector2) -> String:
	var p: Vector2 = at / S
	for h in _hits:
		if h[0].has_point(p):
			var a: String = h[1]
			for k in TIPS:
				if a.begins_with(k):
					return TIPS[k]
	return ""

func _make_custom_tooltip(for_text: String) -> Object:
	return HudSkin.tooltip(for_text)

## a dash control, from a click: "gear:<n>" (0 = R), "auto", "park", "drive", "lift+", "lift-", "stiff+", "stiff-"
func act(a: String) -> void:
	if main == null:
		return
	if a.begins_with("gear:"):
		var want: int = int(a.substr(5))
		var gs: Dictionary = main.sim.gearbox_state()
		if want == 0:
			main.hud.toast("Reverse: hold A (the gearbox finds it by itself)")
		elif bool(main.drivetrain.get("auto", true)):
			main.gear_panel.act("up")   # says it's on AUTOMATIC
		else:
			var d: int = want - int(gs.get("gear", 1))
			for k in absi(d):
				main.sim.shift_gear(signi(d))
	elif a == "auto" or a == "park":
		main.gear_panel.act(a)
	elif a == "drive":
		_turn_drive()
	elif a == "lift+" or a == "lift-":
		var v: float = float(main.suspension.get("lift", 0.0)) + (0.02 if a == "lift+" else -0.02)
		main.susp_widget.set_value("lift", v)
	elif a == "stiff+" or a == "stiff-":
		_stiff(0.1 if a == "stiff+" else -0.1)
	queue_redraw()

func _stiff(d: float) -> void:
	main.susp_widget.set_value("stiff", float(main.suspension.get("stiff", 1.0)) + d)

## 2H -> 4H -> 4L -> 2H. Low range needs a transfer case and the rig (nearly) stopped: try_set_low says why not
func _turn_drive() -> void:
	var dt: Dictionary = main.drivetrain
	var awd: bool = bool(dt.get("awd", true))
	var low: bool = bool(dt.get("low", false))
	if not awd:
		dt["awd"] = true
		main.apply_drivetrain()
		main.hud.toast("4H: all wheels driven")
	elif not low:
		main.try_set_low(true)
	else:
		main.try_set_low(false)
		dt["awd"] = false
		main.apply_drivetrain()
		main.hud.toast("2H: rear wheels driven, high range")

func _label(font: Font, p: Vector2, t: String, sz := 13, col := TEXT, w := 120.0) -> void:
	draw_string_outline(font, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_CENTER, w, sz, 4, INK)
	draw_string(font, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_CENTER, w, sz, col)

func _tex(t: Texture2D, c: Vector2, sc: float, rot := 0.0, flip_v := false) -> void:
	var sz := t.get_size() * sc
	draw_set_transform(c * S, rot, Vector2(S * sc, S * sc * (-1.0 if flip_v else 1.0)))
	draw_texture(t, -t.get_size() * 0.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(S, S))

func _draw() -> void:
	_hits.clear()
	if main == null or main.sim == null:
		return
	var font := get_theme_default_font()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(S, S))   # everything below in ctrl.png px
	draw_texture(TEX, Vector2.ZERO)
	var gs: Dictionary = main.sim.gearbox_state()
	var st: Dictionary = main.sim.vehicle_state()
	var dt: Dictionary = main.drivetrain
	_draw_gear(font, PLATES[0], gs, st)
	_draw_switches(font, PLATES[1], dt)
	_draw_drive(font, PLATES[2], dt)
	_draw_shock(font, PLATES[3], st)
	_draw_height(font, PLATES[4])
	_draw_stiff(font, PLATES[5])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if mouse_over() or grip.drag != "":
		PanelGrip.draw_corner(self, size)

## gear g's slot end in the gate: R top-left, then 1 up / 2 down in the next column, 3 / 4 in the next...
func _slot(g: int) -> Vector2:
	if g <= 0:
		return Vector2(GATE_COLS[0], GATE_TOP)
	var col: int = mini(1 + (g - 1) / 2, GATE_COLS.size() - 1)
	return Vector2(GATE_COLS[col], GATE_TOP if g % 2 == 1 else GATE_BOT)

func _draw_gear(font: Font, c: Vector2, gs: Dictionary, st: Dictionary) -> void:
	var gc := c + Vector2(-34, 0)
	_tex(GATE, gc, GATE_S)
	var org: Vector2 = gc - GATE.get_size() * GATE_S * 0.5
	var gears: int = int(gs.get("gears", 4))
	var rev: bool = not st.is_empty() and float(st.get("vel", Vector2.ZERO).x) * main.facing < -0.3 and Input.is_key_pressed(main.keys.key_for(KEY_A if main.facing > 0.0 else KEY_D))   # backing up: away from the rig's front
	var g: int = 0 if rev else int(gs.get("gear", 1))
	# the gate has room for 8 forward slots: a bigger box is shown in banks of 8 (like a truck's range splitter),
	# the bank the gear is in on the gate, the gear's own number in the window beside it
	var bank: int = maxi(0, (g - 1) / 8) if g > 0 else 0
	for k in mini(gears, 8) + 1:
		var gn: int = 0 if k == 0 else bank * 8 + k
		if gn > gears:
			continue
		var sp: Vector2 = org + _slot(k) * GATE_S
		_hits.append([Rect2(sp - Vector2(10, 16), Vector2(20, 32)), "gear:%d" % gn])
	_tex(SHIFT, org + _slot(0 if g == 0 else (g - 1) % 8 + 1) * GATE_S + Vector2(0, -4), 0.42)
	var auto: bool = bool(main.drivetrain.get("auto", true))
	_label(font, c + Vector2(58, -4), "R" if g == 0 else str(g), 34, AMBER if not gs.get("shifting", false) else TEXT, 50)
	_label(font, c + Vector2(58, 18), "AUTO" if auto else "MANUAL", 15, TEXT, 60)
	_label(font, c + Vector2(58, 34), "%d gears" % gears, 14, TEXT, 60)
	_hits.append([Rect2(c - Vector2(95, 50), Vector2(190, 100)), "gear"])   # the rest of the plate, for its tooltip

func _toggle(font: Font, c: Vector2, up: bool, top: String, bot: String, action: String, lamp: Color) -> void:
	_tex(TOGGLE, c, 0.5, 0.0, not up)
	_label(font, c + Vector2(0, -38), top, 15, lamp if up else TEXT, 70)
	_label(font, c + Vector2(0, 50), bot, 15, TEXT if up else lamp, 70)
	_hits.append([Rect2(c - Vector2(30, 42), Vector2(60, 84)), action])

func _draw_switches(font: Font, c: Vector2, dt: Dictionary) -> void:
	var auto: bool = bool(dt.get("auto", true))
	var park: bool = bool(dt.get("park", false))
	_toggle(font, c + Vector2(-42, 4), auto, "AUTO", "MANUAL", "auto", AMBER)
	_toggle(font, c + Vector2(42, 4), park, "PARK", "ROLL", "park", RED)
	if park:
		draw_circle(c + Vector2(42, -12), 26.0, Color(RED, 0.18))

func _draw_drive(font: Font, c: Vector2, dt: Dictionary) -> void:
	var awd: bool = bool(dt.get("awd", true))
	var low: bool = bool(dt.get("low", false))
	var pos: int = 0 if not awd else (2 if low else 1)
	var names := ["2H", "4H", "4L"]
	var kc := c + Vector2(0, 10)
	for k in 3:
		var a: float = deg_to_rad(-90.0 + (k - 1) * 50.0)
		_label(font, kc + Vector2.from_angle(a) * 52.0 + Vector2(0, 6), names[k], 17, AMBER if k == pos else TEXT, 40)
	_tex(KNOB_BIG, kc, 0.62, deg_to_rad((pos - 1) * 50.0))
	_label(font, c + Vector2(-78, 8), "DRIVE", 14, TEXT, 50)
	if not bool(main.dt_profile.get("transfer", false)):
		_label(font, c + Vector2(-78, 22), "no LO", 12, Color(TEXT, 0.6), 50)
	_hits.append([Rect2(c - Vector2(95, 50), Vector2(190, 100)), "drive"])

func _draw_shock(font: Font, c: Vector2, st: Dictionary) -> void:
	_tex(SCREEN, c + Vector2(0, 2), 0.62)
	var inner := Rect2(c + Vector2(-44, -26), Vector2(88, 52))
	var wheels: Array = st.get("wheels", [])
	var n: int = mini(8, wheels.size())
	if n > 0:
		var bw: float = inner.size.x / n
		for k in n:
			var wh: Dictionary = wheels[k]
			var u := clampf(inverse_lerp(0.75, 0.2, (wh.mount - wh.pos).length()), 0.0, 1.0)   # strut length: long = drooped, short = squashed
			var col: Color = RED if u > 0.92 else (Color("d0b050") if u > 0.7 else GREEN)
			var hgt: float = inner.size.y * maxf(0.06, u)
			draw_rect(Rect2(inner.position.x + k * bw + 2, inner.end.y - hgt, bw - 4, hgt), Color(col, 0.85))
	_label(font, c + Vector2(0, 56), "SHOCK", 15, TEXT, 80)
	_hits.append([Rect2(c - Vector2(60, 40), Vector2(120, 104)), "shock"])   # for its tooltip only: a click does nothing

func _draw_height(font: Font, c: Vector2) -> void:
	var lift: float = float(main.suspension.get("lift", 0.0))
	var lc := c + Vector2(-10, 2)
	_tex(STRIP, lc, 0.72)
	var lvl: int = 2 if lift > 0.035 else (0 if lift < -0.035 else 1)
	var names := ["High", "Med", "Low"]
	for k in 3:
		var lp: Vector2 = lc + Vector2(0, (k - 1) * 22.0)
		var on: bool = (2 - k) == lvl
		if on:
			draw_circle(lp, 13.0, Color(AMBER, 0.3))
			draw_rect(Rect2(lp - Vector2(8, 8), Vector2(16, 16)), Color(1.0, 0.75, 0.3, 0.9))
		_label(font, lp + Vector2(-44, 5), names[k], 15, AMBER if on else TEXT, 50)
	_label(font, c + Vector2(0, 58), "HEIGHT %+.2f m" % lift, 14, TEXT, 120)
	for k in 2:
		var br := Rect2(c + Vector2(32, -36 + k * 40), Vector2(36, 32))
		HudSkin.button(self, br, false)
		_label(font, br.position + Vector2(18, 23), "▲" if k == 0 else "▼", 17, TEXT, 36)
		_hits.append([br, "lift+" if k == 0 else "lift-"])
	_hits.append([Rect2(c - Vector2(95, 50), Vector2(190, 116)), "lift"])   # the rest of the plate, for its tooltip

func _draw_stiff(font: Font, c: Vector2) -> void:
	var v: float = float(main.suspension.get("stiff", 1.0))
	var f: float = inverse_lerp(0.4, 2.5, v)   # 0 soft .. 1 stiff
	var kc := c + Vector2(0, 2)
	for k in 7:
		var a: float = deg_to_rad(-90.0 + (0.5 - k / 6.0) * 240.0)
		draw_line(kc + Vector2.from_angle(a) * 40.0, kc + Vector2.from_angle(a) * 46.0, TEXT, 2.0)
	_tex(KNOB_SMALL, kc, 0.95, deg_to_rad((0.5 - f) * 240.0))
	_label(font, c + Vector2(-70, 8), "STIFF", 16, TEXT if f < 0.6 else AMBER, 50)
	_label(font, c + Vector2(70, 8), "SOFT", 16, TEXT if f > 0.4 else AMBER, 50)
	_label(font, c + Vector2(0, 58), "SPRINGS %.2fx" % v, 14, TEXT, 120)
	_hits.append([Rect2(c - Vector2(95, 50), Vector2(95, 100)), "stiff+"])
	_hits.append([Rect2(c - Vector2(0, 50), Vector2(95, 100)), "stiff-"])
