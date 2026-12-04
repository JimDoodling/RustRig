extends Node2D
## Road landmarks, drawn in world metres: a rusted kilometre post every km (distance done and left to the end of the
## Ironroad), and the terminus at the end, a derelict rail terminal with a gantry, a water tower and a beacon.

var main
const END_X := 20000.0
const INK := Color("1a110b")
const RUST := Color("7a4a2a")
const STEEL := Color("5a5f63")
var _t := 0.0

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

func _visible_range() -> Vector2:
	var cam_m: float = main.camera.position.x / main.PPM
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 12.0
	return Vector2(cam_m - half, cam_m + half)

func _draw() -> void:
	if main == null or main.sim == null:
		return
	var r := _visible_range()
	var k0 := int(ceil(r.x / 1000.0))
	var k1 := int(floor(r.y / 1000.0))
	for k in range(maxi(1, k0), k1 + 1):
		var x := k * 1000.0
		if x >= END_X:
			continue
		_post(x, k)
	if r.y > END_X - 40.0 and r.x < END_X + 60.0:
		_terminus(END_X)

func _post(x: float, k: int) -> void:
	var g: float = main.sim.surface_height(x)
	if g < main.sim.water_level(x):
		return
	draw_rect(Rect2(x - 0.07, g - 0.3, 0.14, 2.3), RUST)
	draw_rect(Rect2(x - 0.07, g - 0.3, 0.14, 2.3), INK, false, 0.03)
	var sign := Rect2(x - 0.7, g + 1.55, 1.4, 0.7)
	draw_rect(sign, Color("c8b07a"))
	draw_rect(sign, INK, false, 0.04)
	draw_rect(Rect2(sign.position.x + 0.06, sign.end.y - 0.1, sign.size.x - 0.12, 0.05), Color("8a3a20"))
	# the numbers are drawn flipped back up (the world is y-up)
	var font := ThemeDB.fallback_font
	draw_set_transform(Vector2(x, g + 1.95), 0.0, Vector2(0.018, -0.018))
	draw_string(font, Vector2(-40, 0), "KM %d" % k, HORIZONTAL_ALIGNMENT_CENTER, 80, 16, INK)
	draw_string(font, Vector2(-60, 16), "END %d" % int((END_X - x) / 1000.0), HORIZONTAL_ALIGNMENT_CENTER, 120, 11, Color("5a2a16"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _terminus(x: float) -> void:
	var g: float = main.sim.surface_height(x)
	# platform
	draw_rect(Rect2(x - 2.0, g - 0.2, 30.0, 0.7), Color("6a6258"))
	draw_rect(Rect2(x - 2.0, g + 0.4, 30.0, 0.12), INK)
	# gantry over the end of the road
	for px in [x + 2.0, x + 14.0]:
		draw_rect(Rect2(px, g + 0.5, 0.5, 9.0), STEEL)
		for j in 8:
			draw_line(Vector2(px, g + 0.5 + j * 1.1), Vector2(px + 0.5, g + 1.6 + j * 1.1), INK, 0.05)
	draw_rect(Rect2(x + 1.6, g + 9.5, 13.4, 1.0), RUST)
	for j in 12:
		draw_line(Vector2(x + 1.8 + j * 1.1, g + 9.5), Vector2(x + 2.9 + j * 1.1, g + 10.5), INK, 0.05)
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(x + 4.5, g + 7.6, 8.0, 1.6), Color("2a2622"))
	draw_set_transform(Vector2(x + 8.5, g + 8.05), 0.0, Vector2(0.03, -0.03))
	draw_string(font, Vector2(-120, 0), "IRONROAD TERMINUS", HORIZONTAL_ALIGNMENT_CENTER, 240, 18, Color("ffb347"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# water tower
	var tx := x + 20.0
	for lx in [tx - 1.2, tx + 1.2]:
		draw_line(Vector2(lx, g + 0.5), Vector2(tx + (lx - tx) * 0.6, g + 7.0), STEEL, 0.18)
	draw_rect(Rect2(tx - 1.8, g + 7.0, 3.6, 3.0), RUST)
	draw_colored_polygon(PackedVector2Array([Vector2(tx - 2.0, g + 10.0), Vector2(tx + 2.0, g + 10.0), Vector2(tx, g + 11.4)]), Color("5a3a22"))
	# beacon on the gantry
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(Vector2(x + 8.5, g + 11.0), 0.35, Color(1.0, 0.75, 0.3, 0.6 + 0.4 * pulse))
	draw_circle(Vector2(x + 8.5, g + 11.0), 1.2 + pulse * 0.6, Color(1.0, 0.7, 0.3, 0.12))
