class_name Props
extends Node2D
## Ground scatter, drawn in the world just behind the rig, all generated art (art/world/journey):
## - the old world in the highway, town and ruined-city lands: wrecked cars, guardrails, signs, lamp posts,
##   billboards, bus shelters;
## - sagebrush, tumbleweed and cactus in dry country;
## - tall lit grass and cattails in green country;
## - rusted scrap anywhere, now and then.
## Each kind sits at seeded, scattered spots along the ground (the same each time you pass), never in water.

var main
## kind -> [art names, height range (m), mean gap (m), biomes]
const KINDS := {
	"ruin": [["ruin_0", "ruin_1", "ruin_2", "ruin_3", "ruin_4", "ruin_5"], [1.0, 1.0], 11.0, ["highway", "town", "ruins"]],
	"sage": [["sage_0", "sage_1", "sage_2", "sage_3", "sage_4", "sage_5", "sage_6"], [0.6, 1.2], 5.0,
		["desert", "salt_flats", "wreck_fields", "volcanic", "mountains"]],
	"grass": [["grass_0", "grass_1", "grass_2", "grass_3", "grass_4", "grass_5", "grass_6", "grass_7"], [0.9, 1.6], 3.2,
		["grassland", "forest", "jungle", "highway", "town", "ocean_shelf"]],
	"scrap": [["scrap_0", "scrap_1", "scrap_2", "scrap_3", "scrap_4", "scrap_5", "scrap_6", "scrap_7"], [0.4, 0.9], 40.0, []],
}
## the old world's pieces have heights of their own (m)
const RUIN_H := {"ruin_0": 1.5, "ruin_1": 0.9, "ruin_2": 2.4, "ruin_3": 4.4, "ruin_4": 4.8, "ruin_5": 2.6}

func _process(_dt: float) -> void:
	queue_redraw()

## cover to hide behind on foot: the nearest ground scatter big enough to crouch behind (a wrecked car, a ruin,
## sagebrush, a scrap heap) within r of x, the same seeded spots the drawing uses. Returns its x, or NAN
func cover_near(x: float, r: float) -> float:
	var best := NAN
	var ki := 0
	for kind in KINDS:
		ki += 1
		if kind == "grass":
			continue
		var K: Array = KINDS[kind]
		var gap: float = float(K[2])
		for i in range(int(floor((x - r) / gap)) - 1, int(floor((x + r) / gap)) + 2):
			if _h(i, 600 + ki) > 0.55:
				continue
			var cx: float = (float(i) + _h(i, 610 + ki)) * gap
			var biomes: Array = K[3]
			if not biomes.is_empty() and not biomes.has(main.sim.biome_at(cx)):
				continue
			if main.sim.water_level(cx) > main.sim.surface_height(cx):
				continue
			if absf(cx - x) <= r and (is_nan(best) or absf(cx - x) < absf(best - x)):
				best = cx
	return best

static func _h(i: int, s: int) -> float:
	var v: float = sin(float(i) * 127.1 + float(s) * 311.7) * 43758.5453
	return v - floorf(v)

func _draw() -> void:
	if main == null or main.camera == null or main.sim == null or main.sky == null or not main.sky.detail:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 6.0
	var dk: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	var ki := 0
	for kind in KINDS:
		ki += 1
		var K: Array = KINDS[kind]
		var gap: float = float(K[2])
		# one candidate per gap-sized slot, placed at random within it, kept by chance: a scattered, uneven spread
		var i0: int = int(floor((cam.x - half) / gap))
		var i1: int = int(floor((cam.x + half) / gap))
		for i in range(i0, i1 + 1):
			if _h(i, 600 + ki) > 0.55:
				continue
			var x: float = (float(i) + _h(i, 610 + ki)) * gap
			var biomes: Array = K[3]
			var b: String = main.sim.biome_at(x)
			if not biomes.is_empty() and not biomes.has(b):
				continue
			var g: float = main.sim.surface_height(x)
			if main.sim.water_level(x) > g:
				continue
			if (kind == "grass" or kind == "sage") and main.events != null and main.events.burned(x):
				continue   # burned off by a wildfire
			if (kind == "grass" or kind == "sage") and main.sim.rut_at(x) > 0.03:
				continue   # flattened by a tyre
			var names: Array = K[0]
			var n: String = names[int(_h(i, 620 + ki) * names.size()) % names.size()]
			var tex: Texture2D = WorldArt.tex("journey", n)
			if tex == null:
				continue
			var hr: Array = K[1]
			var h: float = float(RUIN_H.get(n, lerpf(float(hr[0]), float(hr[1]), _h(i, 630 + ki))))
			var w: float = h * tex.get_width() / tex.get_height()
			var flip: bool = _h(i, 640 + ki) < 0.5
			var tint := Color.WHITE.lerp(Color(0.85, 0.85, 0.9), dk * 0.3)
			if flip:
				draw_set_transform(Vector2(x, g - 0.12), 0.0, Vector2(-1.0, 1.0))
				draw_texture_rect(tex, Rect2(-w * 0.5, 0.0, w, -h), false, tint)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_texture_rect(tex, Rect2(x - w * 0.5, g - 0.12, w, -h), false, tint)
