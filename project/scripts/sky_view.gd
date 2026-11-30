class_name SkyView
extends Node2D
## Screen-space sky gradient, sun and three parallax mesa layers.

var cam_x := 0.0

func _hash(i: float, s: float) -> float:
	var v: float = sin(i * 127.1 + s * 311.7) * 43758.5453
	return v - floorf(v)

func _vn(x: float, s: float) -> float:
	var i: float = floorf(x)
	var f: float = x - i
	f = f * f * (3.0 - 2.0 * f)
	return lerpf(_hash(i, s), _hash(i + 1.0, s), f)

func _fbm(x: float, s: float) -> float:
	var a := 0.0
	var amp := 1.0
	var n := 0.0
	var f := 1.0
	for k in 4:
		a += amp * _vn(x * f, s + k * 13)
		n += amp
		amp *= .5
		f *= 2.0
	return a / n

func _draw() -> void:
	var size := get_viewport_rect().size
	var top := Color("2a1c38")
	var mid := Color("a5503c")
	var bot := Color("f2ad66")
	var bands := 48
	for i in bands:
		var t := float(i) / bands
		var c: Color = top.lerp(mid, t * 2.0) if t < .5 else mid.lerp(bot, (t - .5) * 2.0)
		draw_rect(Rect2(0, size.y * t, size.x, size.y / bands + 1), c)
	var sun := Vector2(size.x * .78, size.y * .32)
	for k in range(8, 0, -1):
		draw_circle(sun, 46 + k * 22, Color(1, .88, .7, .035))
	draw_circle(sun, 46, Color("ffe2b0"))
	var layers := [[.08, .62, .3, Color("8d5a52"), true], [.2, .72, .26, Color("6b3d35"), true], [.4, .8, .14, Color("47282a"), false]]
	for L in layers:
		var pts := PackedVector2Array()
		pts.append(Vector2(0, size.y))
		var x := 0.0
		while x <= size.x + 8:
			var wx: float = (x + cam_x * L[0]) / 34.0
			var n: float = _fbm(wx * .06, L[0] * 100.0)
			var hh: float = (clampf((n - .42) * 7.0, 0, 1) + _fbm(wx * .4, L[0] * 50.0) * .12) if L[4] else n
			pts.append(Vector2(x, size.y * L[1] - hh * size.y * L[2]))
			x += 8
		pts.append(Vector2(size.x, size.y))
		draw_colored_polygon(pts, L[3])
