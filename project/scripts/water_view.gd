extends Node2D
## Lakes (see Terrain::lake_in_slot): drawn twice in world metres. The back layer is deep water behind the terrain,
## so it shows through wherever the ground is open below the surface (dug holes flood too); the front layer is a
## thin translucent sheet over the rig, so whatever is under the surface looks submerged, with a moving surface line.

var main
var front := false
var _cache := {}   # lake x0 -> Array of front-sheet polygons (surface down to the lake bed)
var _t := 0.0

const DEEP := Color(0.10, 0.22, 0.27, 1.0)
const SHEET := Color(0.22, 0.46, 0.55, 0.38)
const FOAM := Color(0.72, 0.86, 0.88, 0.85)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _lakes() -> Array:
	var cam_m: float = main.camera.position.x / main.PPM
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 10.0
	return main.sim.lakes_between(cam_m - half, cam_m + half)

## the front sheet: one polygon per stretch where the lake bed is below the surface (an island splits it)
func _sheets(l: Dictionary) -> Array:
	var key := "%d:%d" % [int(l.x0 * 10.0), l.rev]
	if _cache.has(key):
		return _cache[key]
	var out: Array = []
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var x: float = l.fx0
	while x <= l.fx1 + 0.01:
		# the real ground under the surface (dug holes and channels included); open ground at the surface level
		# means a bank stands there
		var g: float = l.level + 1.0 if main.sim.is_solid(Vector2(x, l.level - 0.02)) else main.sim.ground_below(x, l.level, l.depth + 14.0)
		if g < l.level:
			top.append(Vector2(x, l.level))
			bot.append(Vector2(x, g - 0.05))
		if (g >= l.level or x + 0.5 > l.fx1 + 0.01) and top.size() >= 2:
			var poly := PackedVector2Array(top)
			bot.reverse()
			poly.append_array(bot)
			out.append(poly)
		if g >= l.level or x + 0.5 > l.fx1 + 0.01:
			top = PackedVector2Array()
			bot = PackedVector2Array()
		x += 0.5
	if _cache.size() > 16:
		_cache.clear()
	_cache[key] = out
	return out

func _draw() -> void:
	if main == null or main.sim == null:
		return
	for l in _lakes():
		if not front:
			draw_rect(Rect2(l.fx0, l.bottom - 12.0, l.fx1 - l.fx0, l.level - l.bottom + 12.0), DEEP)
			continue
		for poly in _sheets(l):
			# one quad per column: a sheet whose bed nearly meets its surface would not triangulate as one polygon
			var n: int = poly.size() / 2
			var cols := PackedColorArray([SHEET, SHEET, SHEET, SHEET])
			for i in n - 1:
				var q := PackedVector2Array([poly[i], poly[i + 1], poly[poly.size() - 2 - i], poly[poly.size() - 1 - i]])
				draw_primitive(q, cols, PackedVector2Array())
			var line := PackedVector2Array()
			for i in poly.size() / 2:
				var p: Vector2 = poly[i]
				line.append(Vector2(p.x, p.y + sin(p.x * 1.7 + _t * 2.2) * 0.035 + sin(p.x * 0.6 - _t * 1.3) * 0.03))
			FastDraw.polyline(self, line, FOAM, 0.07)
