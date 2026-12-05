class_name WeaponPanel
extends Control
## On the dash while driving, above the gearbox: the fuel left, and each gun on the rig (grid parts and welded ones)
## with what it has left: the rounds in its belt (a bar) and the boxes of its ammo in cargo. Each gun is armed or safe:
## the left mouse button fires the armed ones only. Click a gun's row, or press its number (1-9), to arm or safe it.
## A gun that needs no ammo (a laser) shows "power". The AUTO switch at the foot makes the armed guns pick their own
## targets and fire without the trigger held (safe guns still hold their fire).

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const RED := Color("ff6040")
const GREEN := Color("8fd18a")
const W := 214.0
const ROW := 24.0
const TOP := 40.0

var main = null
var _rows: Array = []   # [Rect2, gun dict]
var _auto_r := Rect2()   # the AUTO switch
var grip := PanelGrip.new("guns", "zoom")   # drag an empty spot to move, the corner to scale it

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

## the rig's guns, in the order their numbers go: grid parts first, then the welded ones
func guns() -> Array:
	var out := []
	if main == null:
		return out
	for p in main.parts + main.welds:
		if not Parts.def(String(p.t)).get("weapon", {}).is_empty():
			out.append(p)
	return out

func _process(_dt: float) -> void:
	visible = main != null and main.mode == "drive" and not main.parts.is_empty() and main.sim != null and not (main.esc_menu != null and main.esc_menu.visible)   # hidden behind the title / menu
	if not visible:
		return
	var n: int = guns().size()
	var sz := Vector2(W, TOP + maxi(1, n) * ROW + ROW + 8.0)
	var vs: Vector2 = get_viewport_rect().size
	grip.place(self, DashGauges.cluster_pos(vs, "guns", sz), sz)   # the dash: beside the gauge pod
	queue_redraw()

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _auto_r.has_point(event.position):
			toggle_auto()
			accept_event()
			return
		var hit := false
		for r in _rows:
			if r[0].has_point(event.position):
				toggle_gun(r[1])
				hit = true
				break
		if not hit:
			grip.start_move(self, event)
		accept_event()

## arm or safe the n-th gun (0-based), from its number key
func toggle(i: int) -> bool:
	var g := guns()
	if i < 0 or i >= g.size():
		return false
	toggle_gun(g[i])
	return true

func toggle_gun(p: Dictionary) -> void:
	p["armed"] = not bool(p.get("armed", true))
	main.hud.toast("%s: %s" % [Parts.def(String(p.t)).name, "ARMED" if p.armed else "SAFE (holds its fire)"], 2.0)
	queue_redraw()

## the AUTO switch: the armed guns fire on their own at whatever is nearest in range
func toggle_auto() -> void:
	main.combat.autofire = not main.combat.autofire
	main.hud.toast("Autofire %s" % ("ON: armed guns fire at will" if main.combat.autofire else "OFF: fire with the left mouse button"), 2.0)
	queue_redraw()

func _bar(r: Rect2, frac: float, col: Color) -> void:
	draw_rect(r, Color(0.15, 0.13, 0.11))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), col)

func _draw() -> void:
	_rows.clear()
	if main == null:
		return
	var font := get_theme_default_font()
	HudSkin.panel(self, Rect2(Vector2.ZERO, size), 6.0)   # compact: a thin frame keeps clear of the readouts
	# fuel: the diesel in the tank, against the rig's fluid room (shared with water and the rest), and the solid fuel
	var diesel: int = int(main.econ.cargo.get("diesel", 0))
	var cap: int = maxi(1, int(main.econ.fluid_cap))
	var solid: int = int(main.econ.cargo.get("coal", 0)) + int(main.econ.cargo.get("coke", 0)) + int(main.econ.cargo.get("wood", 0))
	draw_string(font, Vector2(8, 16), "FUEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AMBER)
	var fcol: Color = RED if diesel < 5 else (Color("d0b050") if diesel < 15 else GREEN)
	_bar(Rect2(46, 7, W - 54, 10), float(diesel) / float(cap), fcol)
	draw_string(font, Vector2(46, 32), "%d L diesel · %d coal/wood" % [diesel, solid], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM if diesel > 0 else RED)
	var g := guns()
	# the AUTO switch, under the guns: a toggle with a lamp
	var on: bool = main.combat != null and main.combat.autofire
	_auto_r = Rect2(4, TOP + maxi(1, g.size()) * ROW + 2.0, W - 8, ROW - 4)
	draw_rect(_auto_r, Color(0.35, 0.12, 0.06, 0.7) if on else Color(0.1, 0.09, 0.08, 0.6))
	draw_rect(_auto_r, Color(RED if on else DIM, 0.8), false, 1.0)
	draw_circle(_auto_r.position + Vector2(12, _auto_r.size.y * 0.5), 4.5, RED if on else Color(0.25, 0.22, 0.2))
	draw_string(font, _auto_r.position + Vector2(24, 14), "AUTOFIRE  " + ("ON" if on else "OFF"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TEXT if on else DIM)
	draw_string(font, _auto_r.position + Vector2(_auto_r.size.x - 70, 14), "armed guns", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, DIM)
	if g.is_empty():
		draw_string(font, Vector2(8, TOP + 16), "No guns on the rig", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		return
	for i in g.size():
		var p: Dictionary = g[i]
		var d := Parts.def(String(p.t))
		var Wp: Dictionary = d.get("weapon", {})
		var armed: bool = bool(p.get("armed", true))
		var y: float = TOP + i * ROW
		var r := Rect2(4, y, W - 8, ROW - 2)
		_rows.append([r, p])
		draw_rect(r, Color(0.3, 0.2, 0.08, 0.6) if armed else Color(0.1, 0.09, 0.08, 0.6))
		if armed:
			draw_rect(r, Color(AMBER, 0.7), false, 1.0)
		draw_string(font, Vector2(9, y + 16), str(i + 1) if i < 9 else "·", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER if armed else DIM)
		var nm := String(d.get("name", p.t))
		if nm.length() > 16:
			nm = nm.substr(0, 15) + "…"
		draw_string(font, Vector2(24, y + 11), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TEXT if armed else DIM)
		var ammo: String = String(Wp.get("ammo", ""))
		if ammo == "":
			draw_string(font, Vector2(24, y + 21), "power" if armed else "SAFE", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, DIM)
			continue
		var per: int = maxi(1, int(Wp.get("rounds", 1)))
		var left: int = int(p.get("rounds", 0))
		var boxes: int = int(main.econ.cargo.get(ammo, 0))
		var acol: Color = RED if left + boxes * per == 0 else (Color("d0b050") if boxes == 0 else GREEN)
		_bar(Rect2(24, y + 15, 92, 5), float(left) / float(per), acol)
		var txt: String = ("%d + %d box%s" % [left, boxes, "" if boxes == 1 else "es"]) if left + boxes > 0 else "EMPTY"
		draw_string(font, Vector2(122, y + 21), txt if armed else "SAFE · " + txt, HORIZONTAL_ALIGNMENT_LEFT, W - 126, 10, acol if armed else DIM)
	PanelGrip.draw_corner(self, size)
