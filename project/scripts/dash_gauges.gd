class_name DashGauges
extends Control
## The driving dash, left half: a salvaged gauge pod (art/ui/dash/pod.png, Krea Turbo, cut from white) bottom-left,
## just above the toolbar. The painted faces are left blank and the live readings are drawn over them: the rev counter
## (x1000 rpm, red past the redline) with the speed in a window under its hub; three small dials, FUEL, HULL and
## POWER; and the TILT porthole, a little rig held level against a horizon that tilts the other way.
## The right half is DashControls (shifter, switches, suspension); the guns' panel sits beside the pod.
## cluster_pos() places all three.

const TEX := preload("res://art/ui/dash/pod.png")
const S := 0.72            # pod.png px -> screen px
const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const RED := Color("ff4a2a")
const FACE := Color(0.06, 0.055, 0.05)
const LIFT := 116.0        # the dash's bottom, up from the screen's: clear of the toolbar (its top is 108 up)
const MARGIN := 12.0
const GAP := 8.0
# where the painted faces are, in pod.png px
const TACH := Vector3(213.5, 128.0, 77.0)            # centre x, y, face radius
const SMALL := [Vector3(122.75, 273.5, 29.0), Vector3(213.25, 273.5, 29.0), Vector3(304.25, 273.5, 29.0)]
const PORT := Vector4(489.0, 152.5, 33.0, 50.0)      # centre x, y, radius x, y

var main = null
var grip := PanelGrip.new("dash_pod", "zoom")   # drag the pod to move it, its corner to scale it

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP   # a click on the dash doesn't fire the guns
	size = TEX.get_size() * S

## what each gauge shows, when the mouse rests on it
func _get_tooltip(at: Vector2) -> String:
	var p: Vector2 = at / S
	if p.distance_to(Vector2(TACH.x, TACH.y)) < TACH.z:
		return "Rev counter: how fast the engine is turning. Past the red line it hits the rev limiter.\nThe window under it is your speed in km/h"
	var tips := ["FUEL: diesel left, against what the rig's tanks can hold", "HULL: how much of the rig is still in one piece", "POWER: whether your engines and generators keep up with what the rig's machines and weapons want"]
	for i in SMALL.size():
		if p.distance_to(Vector2(SMALL[i].x, SMALL[i].y)) < SMALL[i].z + 8.0:
			return tips[i]
	if absf(p.x - PORT.x) < PORT.z and absf(p.y - PORT.y) < PORT.w:
		return "TILT: how far the rig is leaning nose up or down. Red past 30 degrees, careful of flipping"
	return ""

func _make_custom_tooltip(for_text: String) -> Object:
	return HudSkin.tooltip(for_text)

## where a dash piece of size `sz` goes, its bottom on the dash line: "pod" bottom-left, "controls" bottom-right,
## "guns" beside the pod
static func cluster_pos(vs: Vector2, which: String, sz: Vector2) -> Vector2:
	var bottom: float = vs.y - LIFT
	match which:
		"controls":
			return Vector2(vs.x - MARGIN - sz.x, bottom - sz.y)
		"guns":
			return Vector2(MARGIN + TEX.get_width() * S + GAP, bottom - sz.y)
	return Vector2(MARGIN, bottom - sz.y)

func _process(_dt: float) -> void:
	visible = main != null and main.mode == "drive" and not main.parts.is_empty() and main.sim != null and not (main.esc_menu != null and main.esc_menu.visible)
	if not visible:
		return
	grip.place(self, cluster_pos(get_viewport_rect().size, "pod", size), size)
	queue_redraw()

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

func _gui_input(event: InputEvent) -> void:
	if not grip.drag_input(self, event):
		grip.start_move(self, event)   # the pod has nothing to click: any press on it moves it
	accept_event()

## a needle dial's angle: 0 at lower left, sweeping clockwise through the top to lower right (270 degrees)
static func _ang(f: float) -> float:
	return deg_to_rad(135.0 + 270.0 * clampf(f, 0.0, 1.05))

func _needle(c: Vector2, r: float, f: float, w: float) -> void:
	var d := Vector2.from_angle(_ang(f))
	draw_line(c - d * r * 0.18, c + d * r, Color(0, 0, 0, 0.5), w + 2.0)
	draw_line(c - d * r * 0.18, c + d * r, RED, w)
	draw_circle(c, w * 1.8, Color(0.12, 0.11, 0.1))
	draw_circle(c, w * 1.1, Color(0.55, 0.55, 0.52))

func _small(font: Font, g: Vector3, f: float, label: String, low_red: bool) -> void:
	var c := Vector2(g.x, g.y)
	var r: float = g.z
	draw_circle(c, r, FACE)
	for k in 9:
		var t := k / 8.0
		var d := Vector2.from_angle(_ang(t))
		var red: bool = (t < 0.2) if low_red else false
		draw_line(c + d * r * (0.72 if k % 2 == 0 else 0.8), c + d * r * 0.92, RED if red else Color(TEXT, 0.8), 1.6 if k % 2 == 0 else 1.0)
	draw_string(font, c + Vector2(-r, r * 0.62), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 13, DIM)
	_needle(c, r * 0.8, f, 2.0)

func _draw() -> void:
	if main == null or main.sim == null:
		return
	var font := get_theme_default_font()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(S, S))   # everything below in pod.png px
	draw_texture(TEX, Vector2.ZERO)
	var st: Dictionary = main.sim.vehicle_state()
	var gs: Dictionary = main.sim.gearbox_state()
	# the rev counter: x1000 rpm, the redline band red
	var c := Vector2(TACH.x, TACH.y)
	var r: float = TACH.z
	draw_circle(c, r, FACE)
	# a slow diesel (redline 2000-3000) reads in hundreds, a fast engine in thousands: about 5-8 numbers either way
	var top: float = maxf(1000.0, float(gs.get("max_rpm", 3000.0)))
	var unit: float = 100.0 if top <= 3000.0 else 1000.0
	var step: float = 500.0 if top <= 3000.0 else 1000.0
	var n: int = int(ceil(top / step))
	var red_from: float = clampf(top * 0.92 / (n * step), 0.5, 1.0)
	FastDraw.arc(self, c, r * 0.86, _ang(red_from), _ang(1.0), 16, Color(RED, 0.8), 5.0)
	for k in n * 2 + 1:
		var t: float = k / float(n * 2)
		var d := Vector2.from_angle(_ang(t))
		var major: bool = k % 2 == 0
		draw_line(c + d * r * (0.74 if major else 0.8), c + d * r * 0.9, RED if t >= red_from else TEXT, 2.4 if major else 1.4)
		if major:
			var lp: Vector2 = c + d * r * 0.58
			draw_string(font, lp + Vector2(-14, 7), str(int(k / 2 * step / unit)), HORIZONTAL_ALIGNMENT_CENTER, 28, 17, RED if t >= red_from else TEXT)
	draw_string(font, c + Vector2(-30, -r * 0.16), "RPM x%d" % int(unit), HORIZONTAL_ALIGNMENT_CENTER, 60, 10, DIM)
	# the speed, in a window under the hub
	var kmh: int = int(absf(float(st.get("vel", Vector2.ZERO).x)) * 3.6)
	var win := Rect2(c + Vector2(-30, r * 0.28), Vector2(60, 30))
	draw_rect(win, Color(0.02, 0.02, 0.02))
	draw_rect(win, Color(0.35, 0.33, 0.3), false, 1.5)
	draw_string(font, Vector2(win.position.x, win.position.y + 23), str(kmh), HORIZONTAL_ALIGNMENT_CENTER, win.size.x, 22, AMBER)
	draw_string(font, c + Vector2(-30, r * 0.28 + 44), "km/h", HORIZONTAL_ALIGNMENT_CENTER, 60, 13, DIM)
	var rpm_f: float = float(gs.get("rpm_abs", 0.0)) / (n * step)
	_needle(c, r * 0.84, rpm_f, 3.2)
	# fuel (the diesel against the rig's fluid room), hull, power
	var fuel: float = float(main.econ.cargo.get("diesel", 0)) / maxf(1.0, float(main.econ.fluid_cap))
	var hull: float = main.hud._hull(main.parts) / 100.0
	var pw: Dictionary = main.production.site_power.rig
	var pr: float = float(pw.get("ratio", 1.0)) if float(pw.get("demand", 0.0)) > 0.0 else 1.0
	_small(font, SMALL[0], fuel, "FUEL", true)
	_small(font, SMALL[1], hull, "HULL", true)
	_small(font, SMALL[2], pr, "POWER", true)
	_draw_tilt(font, st)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if mouse_over() or grip.drag != "":
		PanelGrip.draw_corner(self, size)

## the TILT porthole: sky over ground, the horizon turned against the rig's pitch, a rig silhouette held level
func _draw_tilt(font: Font, st: Dictionary) -> void:
	var c := Vector2(PORT.x, PORT.y)
	var ell := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		ell.append(c + Vector2(cos(a) * PORT.z, sin(a) * PORT.w))
	draw_colored_polygon(ell, Color(0.55, 0.7, 0.72))
	var ang: float = float(st.get("angle", 0.0))
	var dn := Vector2.from_angle(PI * 0.5 - ang)   # "down" in the rig's frame: the ground side of the horizon
	var along := dn.orthogonal()
	var h := c + dn * 6.0
	var half := PackedVector2Array([h + along * 200.0, h + along * 200.0 + dn * 200.0, h - along * 200.0 + dn * 200.0, h - along * 200.0])
	for g in Geometry2D.intersect_polygons(ell, half):
		draw_colored_polygon(g, Color(0.55, 0.4, 0.24))
	draw_line(h + along * 60.0, h - along * 60.0, Color(0.2, 0.14, 0.08), 2.0)
	# the rig, level: a body and two wheels on the centre line
	var body := Rect2(c + Vector2(-17, -4), Vector2(34, 8))
	draw_rect(body, Color(0.12, 0.1, 0.09))
	draw_rect(Rect2(c + Vector2(-4, -11), Vector2(12, 7)), Color(0.12, 0.1, 0.09))
	draw_circle(c + Vector2(-11, 6), 5.0, Color(0.08, 0.07, 0.06))
	draw_circle(c + Vector2(11, 6), 5.0, Color(0.08, 0.07, 0.06))
	var deg: int = int(round(rad_to_deg(-ang)))
	draw_string(font, c + Vector2(-PORT.z, PORT.w * 0.72), "%+d°" % deg, HORIZONTAL_ALIGNMENT_CENTER, PORT.z * 2.0, 15, RED if absi(deg) > 30 else Color(0.1, 0.08, 0.06))
	draw_string(font, c + Vector2(-PORT.z, -PORT.w * 0.55), "TILT", HORIZONTAL_ALIGNMENT_CENTER, PORT.z * 2.0, 13, Color(0.1, 0.08, 0.06))
	# a glint on the glass
	FastDraw.arc(self, c + Vector2(-4, -6), PORT.z * 0.75, deg_to_rad(200), deg_to_rad(250), 8, Color(1, 1, 1, 0.35), 3.0)
