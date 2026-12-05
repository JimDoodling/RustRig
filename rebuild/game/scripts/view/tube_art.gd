class_name TubeArt
## Draws round steel tube and the things made of it. Positions and sizes are canvas pixels.


static func tube(canvas: CanvasItem, a: Vector2, b: Vector2, radius: float, paint: Color) -> void:
	var up := (b - a).orthogonal().normalized()
	if up.y > 0.0:
		up = -up
	canvas.draw_line(a, b, paint.darkened(0.6), radius * 2.0 + 2.5, true)
	canvas.draw_line(a, b, paint, radius * 2.0, true)
	canvas.draw_line(a - up * radius * 0.55, b - up * radius * 0.55, paint.darkened(0.28), radius * 0.6, true)
	canvas.draw_line(a + up * radius * 0.4, b + up * radius * 0.4, paint.lightened(0.3), radius * 0.45, true)


static func joint(canvas: CanvasItem, at: Vector2, radius: float, paint: Color) -> void:
	canvas.draw_circle(at, radius + 1.25, paint.darkened(0.6), true, -1.0, true)
	canvas.draw_circle(at, radius, paint, true, -1.0, true)
	canvas.draw_circle(at + Vector2(-0.25, -0.3) * radius, radius * 0.4, paint.lightened(0.25), true, -1.0, true)


static func bolt(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	canvas.draw_circle(at, radius, Color(0.12, 0.12, 0.13), true, -1.0, true)
	canvas.draw_circle(at, radius * 0.55, Color(0.62, 0.62, 0.6), true, -1.0, true)
