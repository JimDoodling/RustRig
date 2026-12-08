class_name ObstacleCanvas
extends Control
## The drawing of one obstacle's shape (Obstacles), seen from the side as the drive is: the ground as it lay
## runs across the middle, the drive goes from left to right. Hold the mouse down and draw: the ground follows
## the mouse. The two other tools smooth what is under the mouse, or ease it back to the ground. The two ends
## always stay on the ground. Heights are drawn taller than they are long, by as much as the panel says.

signal drawn   # the shape was changed, and the mouse let go

enum { DRAW, SMOOTH, FLATTEN }
const INSET := 10.0   # pixels kept between the drawing and the canvas's edge
const BRUSH := 0.07   # smoothing and flattening reach this share of the length to each side of the mouse
const UNDOS := 40
const PAPER := Color(0.05, 0.05, 0.06, 0.85)
const GRID := Color(0.93, 0.9, 0.84, 0.12)
const EARTH := Color(0.62, 0.42, 0.27)
const TYRE_M := 1.0   # a tyre this far across is drawn for scale

var tool := DRAW
var kind := {}
var earth := EARTH        # the colour of what it is made of
var _undo: Array[PackedFloat32Array] = []
var _held := false
var _last := Vector2.ZERO   # where the stroke last was: (share of the way along, height from -1 to 1)


func _init() -> void:
	custom_minimum_size = Vector2(420.0, 200.0)
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	focus_mode = Control.FOCUS_NONE


## Draw this kind from now on.
func show_kind(of: Dictionary) -> void:
	kind = of
	_undo.clear()
	_held = false
	queue_redraw()


## Take back the last stroke. False if there is none to take back.
func undo() -> bool:
	if _undo.is_empty() or kind.is_empty():
		return false
	kind["shape"] = _undo.pop_back()
	queue_redraw()
	return true


## Change the whole shape at once: `by` is given each height and its share of the way along, and gives the new height.
func reshape(by: Callable) -> void:
	if kind.is_empty():
		return
	_remember()
	var before: PackedFloat32Array = kind["shape"]
	var shape := before.duplicate()
	for n in range(1, Obstacles.SAMPLES):
		shape[n] = clampf(by.call(before, n), -1.0, 1.0)
	kind["shape"] = shape
	queue_redraw()


## How many times taller than it is long the drawing shows the shape.
func stretch() -> float:
	if kind.is_empty():
		return 1.0
	var area := _area()
	return (0.5 * area.size.y / kind["tall"]) / (area.size.x / kind["length"])


## One stroke of the tool in hand, from one place on the drawing to another: (share of the way along, height from -1 to 1).
func stroke(from: Vector2, to: Vector2) -> void:
	var shape: PackedFloat32Array = kind["shape"]
	if tool == DRAW:
		var first := clampi(roundi(minf(from.x, to.x) * Obstacles.SAMPLES), 1, Obstacles.SAMPLES - 1)
		var last := clampi(roundi(maxf(from.x, to.x) * Obstacles.SAMPLES), 1, Obstacles.SAMPLES - 1)
		for n in range(first, last + 1):
			var across := 0.0 if is_equal_approx(from.x, to.x) else clampf((float(n) / Obstacles.SAMPLES - from.x) / (to.x - from.x), 0.0, 1.0)
			shape[n] = clampf(lerpf(from.y, to.y, across), -1.0, 1.0)
	else:
		var before := shape.duplicate()
		for n in range(1, Obstacles.SAMPLES):
			var near := 1.0 - absf(float(n) / Obstacles.SAMPLES - to.x) / BRUSH
			if near <= 0.0:
				continue
			if tool == SMOOTH:
				shape[n] = lerpf(before[n], 0.25 * before[n - 1] + 0.5 * before[n] + 0.25 * before[n + 1], near)
			else:
				shape[n] = before[n] * (1.0 - 0.25 * near)
	kind["shape"] = shape
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if kind.is_empty():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_remember()
			_held = true
			_last = _on_paper(event.position)
			stroke(_last, _last)
		elif _held:
			_held = false
			drawn.emit()
		accept_event()
	elif event is InputEventMouseMotion and _held:
		var now := _on_paper(event.position)
		stroke(_last, now)
		_last = now
		accept_event()


func _remember() -> void:
	_undo.append(PackedFloat32Array(kind["shape"]).duplicate())
	if _undo.size() > UNDOS:
		_undo.pop_front()


func _area() -> Rect2:
	return Rect2(Vector2(INSET, INSET), size - 2.0 * Vector2(INSET, INSET))


func _on_paper(at: Vector2) -> Vector2:
	var area := _area()
	return Vector2(clampf((at.x - area.position.x) / area.size.x, 0.0, 1.0), clampf(1.0 - 2.0 * (at.y - area.position.y) / area.size.y, -1.0, 1.0))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	if kind.is_empty():
		return
	var area := _area()
	var middle := area.position.y + 0.5 * area.size.y
	var long: float = kind["length"]
	var tall: float = kind["tall"]
	var per_m := area.size.x / long
	var up_per_m := 0.5 * area.size.y / tall
	# a line to each metre along (to each 5 or 10 on a long one), and to each half metre or metre up
	var apart := 1.0 if long <= 16.0 else 5.0 if long <= 40.0 else 10.0
	for n in range(0, floori(long / apart) + 1):
		var x := area.position.x + n * apart * per_m
		draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), GRID, 1.0)
	var up_apart := 0.25 if tall <= 0.6 else 0.5 if tall <= 2.0 else 1.0
	for n in range(-floori(tall / up_apart), floori(tall / up_apart) + 1):
		draw_line(Vector2(area.position.x, middle - n * up_apart * up_per_m), Vector2(area.end.x, middle - n * up_apart * up_per_m), GRID, 1.0)
	# the ground: what stands above where it lay and what is dug out of it
	var steps := Obstacles.SAMPLES * 4
	var top := PackedVector2Array()
	for n in steps + 1:
		top.append(Vector2(area.position.x + area.size.x * n / steps, middle - Obstacles.high(kind, float(n) / steps) * up_per_m))
	for n in steps:   # (in slices: a polygon that folded over itself would not be drawn)
		draw_colored_polygon(PackedVector2Array([top[n], top[n + 1], Vector2(top[n + 1].x, size.y), Vector2(top[n].x, size.y)]), earth)
	draw_rect(Rect2(0.0, middle, area.position.x, size.y - middle), earth)
	draw_rect(Rect2(area.end.x, middle, size.x - area.end.x, size.y - middle), earth)
	draw_line(Vector2(0.0, middle), Vector2(size.x, middle), PanelKit.DIM, 1.0)   # the ground as it lay
	draw_polyline(top, PanelKit.INK, 2.0, true)
	# a tyre for scale, standing on the ground as it lay at the near end
	var tyre := PackedVector2Array()
	for n in 33:
		tyre.append(Vector2(area.position.x + (0.5 + 0.5 * cos(TAU * n / 32.0)) * TYRE_M * per_m, middle - (0.5 + 0.5 * sin(TAU * n / 32.0)) * TYRE_M * up_per_m))
	draw_polyline(tyre, PanelKit.AMBER, 1.5, true)
	var font := get_theme_default_font()
	draw_string(font, Vector2(area.position.x + 2.0, area.position.y + 12.0), "%s m up" % _number(tall), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, PanelKit.DIM)
	draw_string(font, Vector2(area.position.x + 2.0, area.end.y - 3.0), "%s m down" % _number(tall), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, PanelKit.DIM)
	draw_string(font, Vector2(area.end.x - 150.0, area.position.y + 12.0), "the drive goes this way  >", HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 12, PanelKit.DIM)
	draw_string(font, Vector2(area.end.x - 150.0, area.end.y - 3.0), "%s m long" % _number(long), HORIZONTAL_ALIGNMENT_RIGHT, 150.0, 12, PanelKit.DIM)


static func _number(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")
