class_name UiIcon
extends Control
## A small drawn sign on a button: fold, unfold, lock, unlock, close, more, menu, plus, up, down, eye.
## Drawn with lines so it is sharp at any size and needs no font that has the sign.

@export var shape := "close"
var colour := UiTheme.DIM


static func make(shape_name: String, pixels := 14.0) -> UiIcon:
	var icon := UiIcon.new()
	icon.shape = shape_name
	icon.custom_minimum_size = Vector2(pixels, pixels)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## A small square button showing a sign, for a panel's bar.
static func button(shape_name: String, tip: String, pressed: Callable, pixels := 26.0) -> Button:
	var made := Button.new()
	made.theme_type_variation = "Flat"
	made.focus_mode = Control.FOCUS_NONE
	made.custom_minimum_size = Vector2(pixels, pixels)
	made.tooltip_text = tip
	made.pressed.connect(pressed)
	var icon := make(shape_name, pixels * 0.5)
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	made.add_child(icon)
	made.mouse_entered.connect(func() -> void:
		icon.colour = UiTheme.INK
		icon.queue_redraw())
	made.mouse_exited.connect(func() -> void:
		icon.colour = UiTheme.DIM
		icon.queue_redraw())
	return made


func set_shape(to: String) -> void:
	shape = to
	queue_redraw()


func _draw() -> void:
	var s := size
	var w := maxf(1.6, s.x * 0.13)
	var c := colour
	match shape:
		"close":
			draw_line(Vector2(0.2, 0.2) * s, Vector2(0.8, 0.8) * s, c, w, true)
			draw_line(Vector2(0.8, 0.2) * s, Vector2(0.2, 0.8) * s, c, w, true)
		"fold":   # pointing down: open
			draw_polyline(PackedVector2Array([Vector2(0.2, 0.35) * s, Vector2(0.5, 0.65) * s, Vector2(0.8, 0.35) * s]), c, w, true)
		"unfold":   # pointing right: folded away
			draw_polyline(PackedVector2Array([Vector2(0.35, 0.2) * s, Vector2(0.65, 0.5) * s, Vector2(0.35, 0.8) * s]), c, w, true)
		"up":
			draw_polyline(PackedVector2Array([Vector2(0.2, 0.65) * s, Vector2(0.5, 0.35) * s, Vector2(0.8, 0.65) * s]), c, w, true)
		"down":
			draw_polyline(PackedVector2Array([Vector2(0.2, 0.35) * s, Vector2(0.5, 0.65) * s, Vector2(0.8, 0.35) * s]), c, w, true)
		"lock", "unlock":
			draw_rect(Rect2(Vector2(0.2, 0.48) * s, Vector2(0.6, 0.42) * s), c)
			var top := 0.48 if shape == "lock" else 0.3
			var shackle := PackedVector2Array()
			for n in 9:
				var a := PI + PI * n / 8.0
				shackle.append(Vector2(0.5 + 0.2 * cos(a), 0.38 + 0.2 * sin(a)) * s)
			if shape == "unlock":
				for n in shackle.size():
					shackle[n] -= Vector2(0.0, 0.1 * s.y)
			draw_polyline(shackle, c, w * 0.9, true)
			draw_line(Vector2(0.3, 0.38 - (0.0 if shape == "lock" else 0.1)) * s, Vector2(0.3, top) * s, c, w * 0.9, true)
			if shape == "lock":
				draw_line(Vector2(0.7, 0.38) * s, Vector2(0.7, 0.48) * s, c, w * 0.9, true)
		"more":
			for n in 3:
				draw_circle(Vector2(0.2 + 0.3 * n, 0.5) * s, s.x * 0.08, c, true, -1.0, true)
		"menu":
			for n in 3:
				draw_line(Vector2(0.15, 0.25 + 0.25 * n) * s, Vector2(0.85, 0.25 + 0.25 * n) * s, c, w, true)
		"plus":
			draw_line(Vector2(0.5, 0.15) * s, Vector2(0.5, 0.85) * s, c, w, true)
			draw_line(Vector2(0.15, 0.5) * s, Vector2(0.85, 0.5) * s, c, w, true)
		"panels":   # three small windows
			draw_rect(Rect2(Vector2(0.1, 0.12) * s, Vector2(0.5, 0.4) * s), c, false, w * 0.8)
			draw_rect(Rect2(Vector2(0.4, 0.45) * s, Vector2(0.5, 0.42) * s), c, false, w * 0.8)
		"help":
			draw_arc(Vector2(0.5, 0.36) * s, s.x * 0.2, PI * 1.0, PI * 2.35, 10, c, w, true)
			draw_line(Vector2(0.5, 0.52) * s, Vector2(0.5, 0.66) * s, c, w, true)
			draw_circle(Vector2(0.5, 0.82) * s, s.x * 0.07, c, true, -1.0, true)
		"gear":
			draw_arc(s * 0.5, s.x * 0.24, 0.0, TAU, 16, c, w, true)
			for n in 6:
				var a := TAU * n / 6.0
				draw_line(s * 0.5 + Vector2(cos(a), sin(a)) * s.x * 0.3, s * 0.5 + Vector2(cos(a), sin(a)) * s.x * 0.45, c, w * 1.3, true)
