class_name DriveTuner
extends PanelContainer
## Dev: driving feel (F11, or the dev panel's "Drive tuning" button). Every drivetrain number the sim uses (top speed,
## gear ratios, when the automatic shifts, low range, the rev limiter, torque, grip, suspension) as a row with a
## slider and a box you can type into, plus a reset per row and for all. Changes go to the sim at once
## (IronSim.set_tuning) and are kept with the dev panel's tuning in user://dev_panel.cfg. A live readout shows what
## the gearbox is doing as you drive.

## key, label, min, max, step, default, group
const ROWS := [
	["drv_vmul", "Top speed x (every rig: what its engine can push it to)", 0.2, 6.0, 0.05, 1.0, "Speed"],
	["drv_vmax", "Top speed cap (km/h, no rig goes faster)", 10.0, 200.0, 1.0, 50.4, "Speed"],
	["drv_vmin", "Top speed floor (km/h)", 1.0, 60.0, 0.5, 5.4, "Speed"],
	["drv_roll", "Rolling resistance (power-to-speed; lower = faster)", 0.02, 0.5, 0.005, 0.11, "Speed"],
	["torque", "Drive torque x", 0.1, 10.0, 0.05, 1.0, "Power"],
	["drv_curve", "Torque curve hump (0 flat, 1 peaky)", 0.0, 1.0, 0.01, 0.25, "Power"],
	["drv_lug", "Torque left when lugging (high gear, low revs)", 0.0, 1.0, 0.01, 0.35, "Power"],
	["drv_idle", "Idle revs (fraction of redline)", 0.05, 0.8, 0.01, 0.28, "Power"],
	["drv_limit", "Rev limiter starts at (x redline)", 0.8, 1.6, 0.01, 1.05, "Power"],
	["drv_limit_w", "Rev limiter cut over (x redline)", 0.02, 1.0, 0.01, 0.2, "Power"],
	["drv_coast", "Engine braking off throttle", 0.0, 2.0, 0.02, 0.3, "Power"],
	["drv_g1", "Gear 1 ratio", 0.5, 8.0, 0.05, 3.0, "Gears"],
	["drv_g2", "Gear 2 ratio", 0.5, 8.0, 0.05, 1.9, "Gears"],
	["drv_g3", "Gear 3 ratio", 0.3, 6.0, 0.05, 1.35, "Gears"],
	["drv_g4", "Gear 4 ratio (top)", 0.3, 4.0, 0.05, 1.0, "Gears"],
	["drv_up", "Auto upshift at (fraction of the gear's top speed)", 0.3, 1.2, 0.01, 0.8, "Shifting"],
	["drv_down", "Auto downshift below (fraction)", 0.05, 0.9, 0.01, 0.42, "Shifting"],
	["drv_shift_t", "Shift gap (s, no drive)", 0.0, 2.0, 0.01, 0.35, "Shifting"],
	["drv_hold_up", "Hold a gear after upshift (s)", 0.0, 5.0, 0.05, 0.5, "Shifting"],
	["drv_hold_down", "Hold a gear after downshift (s)", 0.0, 5.0, 0.05, 1.2, "Shifting"],
	["drv_slip", "No upshift while wheels spin faster than ground x", 1.0, 5.0, 0.05, 1.8, "Shifting"],
	["drv_low_spd", "Low range speed x", 0.1, 1.0, 0.01, 0.42, "Low range"],
	["drv_low_tq", "Low range torque x", 1.0, 6.0, 0.05, 2.6, "Low range"],
	["drv_bog", "High range torque in soft ground x", 0.1, 1.0, 0.01, 0.85, "Ground"],
	["drv_mud_drag", "Mud drag", 0.0, 1.0, 0.01, 0.14, "Ground"],
	["grip", "Tyre grip x", 0.1, 5.0, 0.05, 1.0, "Ground"],
	["susp_hz", "Spring rate (Hz)", 0.3, 6.0, 0.05, 1.45, "Suspension"],
	["susp_zeta", "Damping ratio", 0.05, 2.0, 0.01, 0.4, "Suspension"],
	["susp_ride", "Ride height on the strut (m)", -0.5, 0.3, 0.01, -0.06, "Suspension"],
	["gravity", "Gravity (m/s²)", 0.5, 30.0, 0.1, 9.8, "World"],
]
## a longer explanation of each row, shown when the mouse rests on it
const TIPS := {
	"drv_vmul": "Multiplies every rig's top speed. Raise it to make everything faster",
	"drv_vmax": "The hard speed limit: no rig goes faster than this, however strong its engine",
	"drv_vmin": "The slowest a rig's top speed can be, even if it's badly underpowered",
	"drv_roll": "How much the ground and tyres hold the rig back. Lower means more speed from the same engine",
	"torque": "Multiplies the pulling power at the wheels. Higher climbs hills and pulls loads better",
	"drv_curve": "0 gives the same power at all revs. 1 gives a strong peak in the middle and weak ends",
	"drv_lug": "How much power is left when the engine is slow in a high gear. Lower makes the rig bog down, so you have to shift down",
	"drv_idle": "How fast the engine turns at rest, as a share of its maximum",
	"drv_limit": "The revs where the rev limiter starts to cut power, as a share of the redline",
	"drv_limit_w": "How quickly the rev limiter cuts power once it starts. Small values cut hard",
	"drv_coast": "How strongly the engine slows the rig when you let off the throttle",
	"drv_g1": "First gear. A bigger number is a shorter gear: more pull, lower top speed",
	"drv_g2": "Second gear. A bigger number is a shorter gear: more pull, lower top speed",
	"drv_g3": "Third gear. A bigger number is a shorter gear: more pull, lower top speed",
	"drv_g4": "Top gear. A bigger number is a shorter gear: more pull, lower top speed",
	"drv_up": "On AUTO, shift up once the rig reaches this share of the gear's top speed",
	"drv_down": "On AUTO, shift down once the rig drops below this share of the gear's top speed",
	"drv_shift_t": "How long each gear change takes, with no drive to the wheels",
	"drv_hold_up": "After shifting up, AUTO waits this long before shifting again",
	"drv_hold_down": "After shifting down, AUTO waits this long before shifting again",
	"drv_slip": "AUTO won't shift up while the wheels spin this much faster than the rig moves",
	"drv_low_spd": "In 4L, the top speed of each gear is multiplied by this",
	"drv_low_tq": "In 4L, the pulling power is multiplied by this",
	"drv_bog": "In high range on sand or mud, the pulling power is multiplied by this. Lower makes 4L more worthwhile",
	"drv_mud_drag": "How much mud holds the rig back",
	"grip": "Multiplies how well the tyres hold the ground. Higher means less wheelspin and sliding",
	"susp_hz": "How stiff the springs are. Higher is stiffer and bouncier, lower is softer and floatier",
	"susp_zeta": "How quickly the shocks stop the bouncing. 0 bounces for ages, 1 settles at once without bouncing",
	"susp_ride": "Where the rig rides on its struts, in metres",
	"gravity": "How strongly everything falls. Earth is 9.8",
}
const KMH := ["drv_vmax", "drv_vmin"]   # shown in km/h, kept in m/s

var main = null
var _sliders := {}
var _boxes := {}
var _live: Label
var _quiet := false
var grip := PanelGrip.new("drive_tuning", "size", Vector2(420, 240))   # drag an empty spot to move, the corner to resize

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.05, 0.94)
	sb.border_color = Color("ffb347")
	sb.set_border_width_all(1)
	sb.set_content_margin_all(10)
	sb.content_margin_bottom = 16.0   # room for the resize corner
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var title := Label.new()
	title.text = "DRIVE TUNING  (F11)"
	title.add_theme_color_override("font_color", Color("ffb347"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var all := Button.new()
	all.text = "Reset all"
	all.tooltip_text = "Put every number back to its default"
	all.pressed.connect(_reset_all)
	top.add_child(all)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func(): visible = false)
	top.add_child(close)
	_live = Label.new()
	_live.add_theme_color_override("font_color", Color("8fd18a"))
	_live.add_theme_font_size_override("font_size", 12)
	_live.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live.custom_minimum_size = Vector2(300, 34)
	v.add_child(_live)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(300, 80)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL   # the list takes whatever height the window is given
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var g := VBoxContainer.new()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(g)
	var group := ""
	for r in ROWS:
		if r[6] != group:
			group = r[6]
			var h := Label.new()
			h.text = group.to_upper()
			h.add_theme_color_override("font_color", Color("ffb347"))
			g.add_child(h)
		var lab := Label.new()
		lab.text = r[1]
		lab.add_theme_font_size_override("font_size", 12)
		lab.add_theme_color_override("font_color", Color("e8dcc8"))
		var tip: String = "%s\nDefault: %s" % [_wrap(TIPS.get(r[0], r[1])), str(r[5])]
		lab.tooltip_text = tip
		lab.mouse_filter = Control.MOUSE_FILTER_PASS   # a label ignores the mouse, so it would never show its tooltip
		g.add_child(lab)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(row)
		var s := HSlider.new()
		s.min_value = r[2]
		s.max_value = r[3]
		s.step = r[4]
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.custom_minimum_size = Vector2(140, 20)
		s.tooltip_text = tip
		var k: String = r[0]
		s.value_changed.connect(func(x): set_value(k, x, s))
		row.add_child(s)
		var b := SpinBox.new()
		b.min_value = r[2]
		b.max_value = r[3]
		b.step = r[4]
		b.allow_greater = true
		b.allow_lesser = true
		b.custom_minimum_size = Vector2(110, 0)
		b.tooltip_text = tip
		b.value_changed.connect(func(x): set_value(k, x, b))
		row.add_child(b)
		var rs := Button.new()
		rs.text = "↺"
		rs.tooltip_text = "Back to the default (%s)" % str(r[5])
		rs.pressed.connect(func(): set_value(k, float(r[5]), null))
		row.add_child(rs)
		_sliders[k] = s
		_boxes[k] = b
		for c in [s, b, b.get_line_edit()]:
			_wheel_scrolls(c, sc)

## Godot's tooltips are one long line: break a description into lines of about 60 letters
static func _wrap(t: String, n := 60) -> String:
	var out := ""
	var line := ""
	for w in t.split(" "):
		if line != "" and line.length() + 1 + w.length() > n:
			out += line + "\n"
			line = w
		else:
			line = w if line == "" else line + " " + w
	return out + line

func toggle() -> void:
	visible = not visible
	if visible:
		_pull()
		_layout()
		PanelGrip.bring_to_front(self)

## default: the right side, under the map strip, clear of the dash; or where the player put it
func _layout() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var sz := grip.size_for(self, Vector2(580, clampf(vs.y - 330.0, 260.0, 640.0)))
	grip.place(self, Vector2(maxf(0.0, vs.x - sz.x - 20.0), 70.0), sz)

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event) or grip.start_move(self, event):
		return

func _draw() -> void:
	PanelGrip.draw_corner(self, size)

## the sim's current numbers into the controls
func _pull() -> void:
	if main == null or main.sim == null:
		return
	var t: Dictionary = main.sim.get_tuning()
	_quiet = true
	for r in ROWS:
		var k: String = r[0]
		var val: float = float(t.get(k, r[5]))
		if k in KMH:
			val *= 3.6
		_sliders[k].value = val
		_boxes[k].value = val
	_quiet = false

func set_value(k: String, x: float, from) -> void:
	if _quiet or main == null:
		return
	_quiet = true
	if from != _sliders[k]:
		_sliders[k].value = x
	if from != _boxes[k]:
		_boxes[k].value = x
	_quiet = false
	var v: float = x / 3.6 if k in KMH else x
	main.sim.set_tuning({k: v})
	if main.dev_panel != null:
		main.dev_panel.tuning[k] = v
		main.dev_panel._save()

func _reset_all() -> void:
	for r in ROWS:
		set_value(String(r[0]), float(r[5]), null)

func _process(_dt: float) -> void:
	if not visible or main == null or main.sim == null:
		return
	_layout()
	var t: Dictionary = main.sim.get_tuning()
	var gs: Dictionary = main.sim.gearbox_state()
	var st: Dictionary = main.sim.vehicle_state()
	var spd: float = absf(float(st.get("vel", Vector2.ZERO).x)) * 3.6
	_live.text = "now: %.0f km/h · gear %d%s · revs %.0f%% · this gear tops at %.0f km/h, rig tops at %.0f km/h · at %.0f%% of the gear · wheelspin %.1f m/s" % [
		spd, int(gs.get("gear", 1)), " LO" if gs.get("low", false) else "", float(gs.get("rpm", 0.0)) * 100.0,
		float(t.get("live_vgear", 0.0)) * 3.6, float(t.get("live_vmax", 0.0)) * 3.6, float(t.get("live_gfrac", 0.0)) * 100.0, float(t.get("live_slip", 0.0))]

## the mouse wheel over a slider or a number box scrolls the list, as anywhere else on it (Godot's own controls
## would take the wheel and change their value, every field the pointer passes on the way down)
func _wheel_scrolls(c: Control, sc: ScrollContainer) -> void:
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:
				sc.scroll_vertical += int(sc.get_v_scroll_bar().page * 0.12 * (e.factor if e.factor > 0.0 else 1.0)) * (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			c.accept_event())
