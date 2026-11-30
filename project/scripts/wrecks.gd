class_name Wrecks
extends Node2D
## Salvage in the world: field wrecks along the road, parts torn off the rig, and dumped cargo piles.
## Field wrecks hold mostly materials; an intact part is rare (7%), as in the prototype.
## Drawn in metres under the PPM-scaled world root.

const INK := Color("1a110b")
const SALVAGE_POOL := {
	"field": ["frame", "wheel", "plate", "armor", "engine", "cargo", "wedge"],
	"raider": ["wheel", "wheel", "frame", "armor", "turret", "plate"],
	"outpost": ["cannon", "missile", "armor", "engine", "turret", "battery", "winch"],
	"cache": ["bigwheel", "treadwheel", "thruster", "winch", "radar", "engine", "fueltank", "battery", "cannon"],
}
const PART_CHANCE := {"field": 0.07, "raider": 0.1, "outpost": 0.55, "cache": 0.85}
const SALVAGE_TIME := 1.8

var list: Array = []   # {x, y, kind, parts: [{t, stars}], mats: {}}
var next_x := 60.0
var sim: IronSim

static func h1(x: float, s: int) -> float:
	var n: int = int(floor(x * 1000.0)) * 374761393 + s * 668265263
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffffff) / float(0x1000000)

func make_wreck(x: float, kind: String, n: int) -> Dictionary:
	var r := func(q: int) -> float: return h1(x * 7.13 + q * 3.7, 900 + q)
	var mats := {"iron": maxi(1, int(round(n * (0.8 + r.call(1) * 1.6))))}
	if r.call(2) < 0.4:
		mats["copper"] = 1 + int(floor(r.call(3) * n * 0.7))
	var parts := []
	if kind == "outpost" and r.call(4) < 0.5:
		mats["gold"] = 1
	if r.call(5) < PART_CHANCE.get(kind, 0.08):
		var pool: Array = SALVAGE_POOL.get(kind, SALVAGE_POOL["field"])
		parts.append({"t": pool[int(r.call(6) * pool.size()) % pool.size()], "stars": 1 + int(floor(r.call(7) * r.call(8) * 3.0))})
	return {"x": x, "y": null, "kind": kind, "parts": parts, "mats": mats}

## procedural field wrecks ahead of the player, deterministic by position
func ensure(x: float) -> void:
	while next_x < x + 300.0:
		if h1(next_x, 990) < 0.55:
			list.append(make_wreck(next_x, "field", 1 + int(floor(h1(next_x, 991) * 3.0))))
		next_x += 90.0 + h1(next_x, 992) * 160.0

func add(x: float, kind: String, parts: Array, mats: Dictionary) -> Dictionary:
	# merge into a nearby pile of the same kind so repeated dumps stack
	for w in list:
		if w.kind == kind and absf(w.x - x) < 2.0:
			w.parts.append_array(parts)
			for k in mats:
				w.mats[k] = w.mats.get(k, 0) + mats[k]
			return w
	var w := {"x": x, "y": null, "kind": kind, "parts": parts, "mats": mats}
	list.append(w)
	return w

static func mats_total(w: Dictionary) -> int:
	var t := 0
	for k in w.mats:
		t += int(w.mats[k])
	return t

static func has_loot(w: Dictionary) -> bool:
	return w.parts.size() > 0 or mats_total(w) > 0

func wreck_y(w: Dictionary) -> float:
	if w.y == null:
		var s: float = sim.surface_height(w.x)
		w.y = sim.ground_below(w.x, s + 6.0, 40.0)
	return w.y

func nearest(p: Vector2, r: float = 2.6) -> Dictionary:
	var best := {}
	var bd := r
	for w in list:
		if not has_loot(w):
			continue
		var d: float = Vector2(w.x, wreck_y(w) + 0.5).distance_to(p)
		if d < bd:
			bd = d
			best = w
	return best

func _draw() -> void:
	for w in list:
		if not has_loot(w):
			continue
		var y: float = wreck_y(w)
		var x: float = w.x
		if w.kind == "pile":
			for c in [[-0.5, 0.0], [-0.05, 0.0], [-0.27, 0.36]]:
				var r := Rect2(x + c[0], y + c[1], 0.42, 0.36)
				draw_rect(r, Color("6a5a3a"))
				draw_rect(r, INK, false, 0.04)
			continue
		var rust := Color("6b4a32")
		# a bent frame lying on the ground, a loose wheel, and scattered plates
		var pts := PackedVector2Array([Vector2(x - 1.3, y), Vector2(x + 1.1, y), Vector2(x + 0.8, y + 0.55), Vector2(x - 0.6, y + 0.75), Vector2(x - 1.3, y + 0.35)])
		draw_colored_polygon(pts, rust)
		pts.append(pts[0])
		draw_polyline(pts, INK, 0.05)
		draw_line(Vector2(x - 1.0, y + 0.1), Vector2(x + 0.6, y + 0.6), Color(0, 0, 0, 0.35), 0.05)
		draw_line(Vector2(x - 0.4, y + 0.7), Vector2(x + 0.7, y + 0.05), Color(0, 0, 0, 0.35), 0.05)
		draw_circle(Vector2(x + 1.45, y + 0.4), 0.4, Color("181615"))
		draw_circle(Vector2(x + 1.45, y + 0.4), 0.2, Color("5a5f63"))
		draw_rect(Rect2(x - 2.0, y, 0.5, 0.12), Color("7d6a55"))
		if w.parts.size() > 0:
			draw_circle(Vector2(x, y + 1.0), 0.09, Color(0.44, 0.88, 0.44, 0.9))
