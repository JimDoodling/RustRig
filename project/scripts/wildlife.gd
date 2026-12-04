class_name Wildlife
extends Node2D
## Wildlife: now and then (a random roll while the rig travels, never at fixed spacing) a group of animals that suit
## the land turns up off-screen ahead or behind: grazing boar and two-headed oxen, wolf packs, wild dogs, desert
## scorpions and lizards, snakes, jungle beetles, rad-rat swarms, and vultures circling overhead. Grazers and the small
## ones scatter from the rig; hunters (wolves, dogs, scorpions, beetles, snakes) come at it and bite, and boar charge
## when hurt. Hostile animals are targets for the rig's guns (combat._targets). Kinematic: they walk along the ground
## surface, drawn from the painted creature sheet (art/world/wild).

const KIND := {
	# biomes, group size [min, max], hp, speed m/s, bite damage (0 = harmless), behaviour, height m (WorldArt)
	"boar": {"biomes": ["grassland", "forest", "jungle"], "n": [2, 4], "hp": 14.0, "spd": 5.5, "dmg": 3.0, "act": "graze"},
	"ox": {"biomes": ["grassland", "tundra", "forest"], "n": [2, 5], "hp": 30.0, "spd": 3.5, "dmg": 0.0, "act": "graze"},
	"wolf": {"biomes": ["tundra", "forest", "mountains"], "n": [3, 5], "hp": 10.0, "spd": 7.5, "dmg": 2.0, "act": "hunt"},
	"dog": {"biomes": ["grassland", "desert", "salt_flats"], "n": [2, 4], "hp": 7.0, "spd": 7.0, "dmg": 1.5, "act": "hunt"},
	"scorpion": {"biomes": ["desert", "salt_flats", "volcanic"], "n": [1, 3], "hp": 16.0, "spd": 3.0, "dmg": 4.0, "act": "hunt"},
	"lizard": {"biomes": ["desert", "salt_flats", "volcanic"], "n": [1, 3], "hp": 4.0, "spd": 6.0, "dmg": 0.0, "act": "skitter"},
	"snake": {"biomes": ["desert", "grassland", "jungle"], "n": [1, 2], "hp": 5.0, "spd": 1.2, "dmg": 3.0, "act": "lurk"},
	"beetle": {"biomes": ["jungle", "volcanic", "forest"], "n": [1, 3], "hp": 22.0, "spd": 2.6, "dmg": 3.0, "act": "hunt"},
	"rat": {"biomes": ["grassland", "desert", "forest", "jungle", "tundra", "mountains", "salt_flats", "volcanic"], "n": [3, 6], "hp": 2.0, "spd": 5.0, "dmg": 0.0, "act": "skitter"},
	"vulture": {"biomes": ["desert", "salt_flats", "grassland", "mountains", "volcanic"], "n": [1, 3], "hp": 6.0, "spd": 4.0, "dmg": 0.0, "act": "circle"},
}
const MAX_ALIVE := 16

var main
var animals: Array = []   # {kind, pos, vel, hp, max, dir, cool, ph, home, hostile, hurt}
var rng := RandomNumberGenerator.new()
var _next := 35.0
var _t := 0.0

func _process(dt: float) -> void:
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	if main == null or get_tree().paused:
		return
	_t += dt
	var st: Dictionary = main.sim.vehicle_state()
	# on foot the beasts come for the driver (they used to chew the parked rig while you salvaged beside it)
	var ref: Vector2 = st.com if not st.is_empty() and main.mode != "foot" else main.ref_pos
	var vel: Vector2 = st.get("vel", Vector2.ZERO) if not st.is_empty() else Vector2.ZERO
	_roll(dt, ref, vel)
	for a in animals.duplicate():
		_step(a, dt, ref)
	queue_redraw()

func _roll(dt: float, ref: Vector2, vel: Vector2) -> void:
	if main.testing or absf(ref.x) < 150.0 or GameTune.g("encounter_rate") <= 0.0:
		return
	_next -= dt * (1.0 if vel.length() > 1.0 else 0.4)
	if _next > 0.0:
		return
	_next = rng.randf_range(40.0, 110.0)
	if animals.size() >= MAX_ALIVE:
		return
	var biome: String = main.sim.biome_at(ref.x)
	var pool := []
	var dark: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	for k in KIND:
		if biome in KIND[k].biomes:
			pool.append(k)
			if dark > 0.6 and k in ["wolf", "dog"]:
				pool.append(k)   # packs hunt by night
	if pool.is_empty():
		return
	var side: float = (signf(vel.x) if absf(vel.x) > 1.0 else 1.0) * (1.0 if rng.randf() < 0.75 else -1.0)
	spawn(pool[rng.randi() % pool.size()], ref.x + side * rng.randf_range(45.0, 65.0))

## a group of `kind` around x (also the dev panel's and tests' way in)
func spawn(kind: String, x: float, n := -1) -> Array:
	var K: Dictionary = KIND[kind]
	if n < 0:
		n = rng.randi_range(int(K.n[0]), int(K.n[1]))
	var out := []
	var scale: float = 1.0 + log(1.0 + absf(x) / 20000.0) / log(2.0)   # further east, tougher beasts: twice as tough by 20 km, and on (slower) without end
	for i in n:
		var px: float = x + (i - n * 0.5) * rng.randf_range(1.2, 2.2)
		var a := {"kind": kind, "pos": Vector2(px, main.sim.surface_height(px)), "vel": Vector2.ZERO, "hp": float(K.hp) * scale,
			"max": float(K.hp) * scale, "dir": -1.0 if rng.randf() < 0.5 else 1.0, "cool": rng.randf() * 1.5, "ph": rng.randf() * TAU,
			"home": px, "hostile": float(K.dmg) > 0.0 and K.act != "graze", "hurt": 0.0}
		if K.act == "circle":
			a.pos.y += 9.0 + rng.randf() * 5.0
		animals.append(a)
		out.append(a)
	if kind in ["wolf", "dog"]:
		main.hud.toast("A %s pack is hunting nearby" % ("wolf" if kind == "wolf" else "wild dog"), 4.0)
	return out

func _step(a: Dictionary, dt: float, ref: Vector2) -> void:
	var K: Dictionary = KIND[a.kind]
	if a.hp <= 0.0:
		animals.erase(a)
		main.combat.flashes.append([a.pos, 0.5, 0.25])
		return
	var d: float = ref.x - a.pos.x
	if absf(d) > 220.0:
		animals.erase(a)
		return
	a.cool -= dt
	a.hurt = maxf(0.0, a.hurt - dt)
	# the gait: one stride for about 1.6 body heights travelled, so the legs keep pace with the ground
	a["gait"] = fmod(float(a.get("gait", 0.0)) + dt * absf(a.vel.x) / (WorldArt.height("wild", a.kind) * 1.6), 1.0)
	var spd: float = float(K.spd)
	var goal: float = a.home + sin(_t * 0.15 + a.ph) * 6.0   # wander about their spot
	var near: bool = absf(d) < 26.0
	match String(K.act):
		"graze":
			if a.hurt > 0.0 and a.kind == "boar":
				goal = ref.x                      # a hurt boar charges
				a.hostile = true
			elif near:
				goal = a.pos.x - signf(d) * 30.0  # spooked: away from the rig
		"skitter":
			if absf(d) < 14.0:
				goal = a.pos.x - signf(d) * 25.0
				spd *= 1.3
		"hunt":
			if absf(d) < 60.0:
				goal = ref.x + sin(_t * 1.3 + a.ph) * 1.5
		"lurk":
			if absf(d) < 6.0:
				goal = ref.x
	if K.act == "circle":
		# vultures wheel over the ground ahead of the rig
		var c := Vector2(a.home, main.sim.surface_height(a.home) + 11.0)
		var target: Vector2 = c + Vector2(cos(_t * 0.4 + a.ph) * 9.0, sin(_t * 0.8 + a.ph) * 2.0)
		if a.hurt > 0.0:
			target = a.pos + Vector2(-signf(d) * 20.0, 12.0)
		a.vel = a.vel.lerp((target - a.pos).limit_length(spd * 1.6), minf(1.0, dt * 2.0))
		a.pos += a.vel * dt
		a.dir = signf(a.vel.x) if absf(a.vel.x) > 0.2 else a.dir
		if a.hurt <= 0.0 and absf(d) > 60.0:
			a.home = lerpf(a.home, ref.x + 25.0 * signf(-d), dt * 0.05)
		return
	var dx: float = goal - a.pos.x
	var v: float = clampf(dx, -spd, spd) if absf(dx) > 0.4 else 0.0
	a.vel.x = lerpf(a.vel.x, v, minf(1.0, dt * 4.0))
	if absf(a.vel.x) > 0.2:
		a.dir = signf(a.vel.x)
	var nx: float = a.pos.x + a.vel.x * dt
	a.pos = Vector2(nx, main.sim.surface_height(nx))
	# bite
	if a.hostile and float(K.dmg) > 0.0 and a.cool <= 0.0 and a.pos.distance_to(ref) < 2.2 and main.mode != "build":   # no attacks while building
		a.cool = 1.2 + rng.randf() * 0.6
		if main.mode == "foot" and not main.sim.player_state().is_empty() and a.pos.distance_to(Vector2(main.sim.player_state().pos)) < 2.2:
			main.hit_player(float(K.dmg) * 3.0 * GameTune.g("enemy_dmg"))
		else:
			main.damage_radius(a.pos + Vector2(0, 0.5), 1.3, float(K.dmg) * GameTune.g("enemy_dmg"))
		main.combat.flashes.append([a.pos + Vector2(a.dir * 0.4, 0.5), 0.25, 0.15])

## a bullet at `p`: hits an animal there; true if one was hit
func hit(p: Vector2, dmg: float) -> bool:
	for a in animals:
		var h: float = WorldArt.height("wild", a.kind)
		if absf(p.x - a.pos.x) < maxf(0.5, h * 0.8) and p.y > a.pos.y - 0.2 and p.y < a.pos.y + h + 0.2:
			_hurt(a, dmg)
			return true
	return false

func blast(at: Vector2, r: float, dmg: float) -> void:
	for a in animals:
		if a.pos.distance_to(at) < r * 1.6:
			_hurt(a, dmg)

## what a carcass renders down to: fat for crude oil (refines to diesel), resin from the armoured bugs
const YIELD := {"ox": {"crude_oil": 4}, "boar": {"crude_oil": 2}, "wolf": {"crude_oil": 1}, "dog": {"crude_oil": 1},
	"beetle": {"latex_sap": 2}, "scorpion": {"latex_sap": 1}}

func _hurt(a: Dictionary, dmg: float) -> void:
	var was: float = a.hp
	a.hp -= dmg
	a.hurt = 4.0
	var yielded := false
	if was > 0.0 and a.hp <= 0.0 and YIELD.has(a.kind) and main.get("econ") != null:
		var got: Dictionary = YIELD[a.kind]
		# crude only once you could refine it: before that it just filled the one tank the diesel needs
		if not (got.has("crude_oil") and not ["refinery_mk1", "refinery_mk2"].any(func(t): return main.research.part_unlocked(t) or main.econ.stock_index(t) >= 0)):
			yielded = true
			var left: Dictionary = main.econ.add_cargo(got)
			var k: String = got.keys()[0]
			var kept: int = int(got[k]) - int(left.get(k, 0))
			if kept > 0:
				main.hud.toast("%s down: +%d %s from the carcass" % [String(a.kind).capitalize(), kept, Catalog.item_name(k)])
			else:
				main.hud.toast("%s down. Its fat would render to %s, but there's no tank room: fit a fluid tank" % [String(a.kind).capitalize(), Catalog.item_name(k)])
	if a.hp <= 0.0 and a.hostile and not a.get("counted", false):
		a["counted"] = true
		if not yielded:
			main.hud.toast("%s down" % String(a.kind).capitalize())
		if main.get("road_log") != null:
			main.road_log.count("beasts")

func targets() -> Array:
	var out := []
	for a in animals:
		if a.hostile and a.hp > 0.0:
			out.append({"pos": a.pos + Vector2(0, WorldArt.height("wild", a.kind) * 0.5), "ref": a, "vel": a.vel})
	return out

func _draw() -> void:
	if main == null or WorldArt.tex("wild", "boar") == null:
		return
	for a in animals:
		var K: Dictionary = KIND[a.kind]
		var h: float = WorldArt.height("wild", a.kind)
		var tint: Color = Color(1.0, 0.6, 0.6) if a.hurt > 3.7 else Color.WHITE
		var r: Dictionary = _rig_of(a.kind)
		if K.act == "circle":
			_draw_flyer(a, h, r, tint)
		elif r.is_empty():
			WorldArt.draw(self, "wild", a.kind, a.pos + Vector2(0, -0.04), h, a.dir < 0.0, tint)
		else:
			_draw_rig(a, h, r, tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if a.hp < a.max and a.hp > 0.0:
			var bp: Vector2 = a.pos + Vector2(0, h + 0.3)
			draw_rect(Rect2(bp.x - 0.5, bp.y, 1.0, 0.12), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(bp.x - 0.5, bp.y, 1.0 * clampf(a.hp / a.max, 0.0, 1.0), 0.12), Color("ff5040"))


# --- animation: the painted animals cut into a body and legs (tools/art_pipeline/animal_rig.py -> art/world/wild_rig)
const RIG_DIR := "res://art/world/wild_rig/"
static var _rig: Dictionary = {}
static var _rig_tex: Dictionary = {}

static func _rig_of(kind: String) -> Dictionary:
	if _rig.is_empty():
		var f := FileAccess.open(RIG_DIR + "rig.json", FileAccess.READ)
		_rig = JSON.parse_string(f.get_as_text()) if f != null else {"_": {}}
	return _rig.get(kind, {})

static func _rtex(file: String) -> Texture2D:
	if not _rig_tex.has(file):
		var path := RIG_DIR + file
		_rig_tex[file] = load(path) if ResourceLoader.exists(path) else null
	return _rig_tex[file]

## the transform from the source picture's pixels (y down) to the world (metres, y up) for an animal standing on
## `foot`, `h` m tall, facing its way (mirrored when it faces left)
func _pix(a: Dictionary, foot: Vector2, h: float, r: Dictionary) -> Transform2D:
	var W: float = float(r.size[0])
	var H: float = float(r.size[1])
	var s: float = h / H
	var d: float = -1.0 if a.dir < 0.0 else 1.0
	return Transform2D(Vector2(d * s, 0.0), Vector2(0.0, -s), Vector2(foot.x - d * W * s * 0.5, foot.y + h))

## walking animals (legs cut out, swung about the hip and shoulder) and the small ones whose legs can't be cut
## (ripple: the band under the belly paddles in slices; slither: the snake's coils ripple)
func _draw_rig(a: Dictionary, h: float, r: Dictionary, tint: Color) -> void:
	var W: float = float(r.size[0])
	var H: float = float(r.size[1])
	var tex: Texture2D = WorldArt.tex("wild", a.kind)
	var spd: float = absf(a.vel.x)
	var run: float = clampf(spd / (h * 2.5), 0.0, 1.0)        # 0 standing .. 1 a full run
	var g: float = float(a.get("gait", 0.0)) * TAU
	# a bob twice a stride while moving; a slow breath when standing
	var bob: float = (absf(sin(g)) * 0.035 * run + (sin(_t * 1.7 + a.ph) * 0.5 + 0.5) * 0.008) * H
	var T: Transform2D = _pix(a, a.pos + Vector2(0, -0.04), h, r)
	var up := Transform2D(0.0, Vector2(0.0, -bob))
	match String(r.mode):
		"legs":
			var amp: float = lerpf(0.0, 0.45, run) + (0.08 if spd > 0.2 else 0.0)
			for l in r.legs:
				var lt: Texture2D = _rtex(l.file)
				if lt == null:
					continue
				var piv := Vector2(float(l.px), float(l.py))
				var ang: float = sin(g + TAU * float(l.phase)) * amp
				var L := Transform2D(0.0, piv) * Transform2D(ang, Vector2.ZERO) * Transform2D(0.0, -piv)
				draw_set_transform_matrix(T * up * L)
				var c: Color = tint * (Color(0.62, 0.62, 0.62) if l.far else Color.WHITE)
				draw_texture_rect(lt, Rect2(float(l.x), float(l.y), float(l.w), float(l.h)), false, c)
			var bt: Texture2D = _rtex(r.body)
			draw_set_transform_matrix(T * up)
			if bt != null:
				draw_texture_rect(bt, Rect2(0, 0, W, H), false, tint)
		"ripple":
			if tex == null:
				return
			var yb: float = float(r.belly)
			var n := 10
			var k_amp: float = 0.55 * run + (0.06 if spd > 0.2 else 0.0)
			for i in n:
				var x0: float = W * i / n
				var sw: float = W / n + 1.0
				var k: float = sin(g * 2.0 - i * 1.1) * k_amp
				var Sk := Transform2D(Vector2(1, 0), Vector2(k, 1), Vector2(-k * yb, 0))
				draw_set_transform_matrix(T * Sk)
				draw_texture_rect_region(tex, Rect2(x0, yb - 2.0, sw, H - yb + 2.0), Rect2(x0, yb - 2.0, sw, H - yb + 2.0), tint)
			draw_set_transform_matrix(T * up)
			draw_texture_rect_region(tex, Rect2(0, 0, W, yb), Rect2(0, 0, W, yb), tint)
		"slither":
			if tex == null:
				return
			var n := 14
			var wav: float = (0.025 * run + 0.006) * H
			var ph: float = _t * (2.0 + 6.0 * run) + a.ph
			for i in n:
				var x0: float = W * i / n
				var sw: float = W / n + 1.0
				var dy: float = sin(ph - i * 0.8) * wav
				draw_set_transform_matrix(T * Transform2D(0.0, Vector2(0.0, dy - wav)))
				draw_texture_rect_region(tex, Rect2(x0, 0, sw, H), Rect2(x0, 0, sw, H), tint)
		_:
			draw_set_transform_matrix(T * up)
			if tex != null:
				draw_texture_rect(tex, Rect2(0, 0, W, H), false, tint)

## a soaring bird: tilted with its turn, gliding, now and then a few wing beats (the wings: the painted part above
## the shoulder line, behind the head, squashed down about the shoulder)
func _draw_flyer(a: Dictionary, h: float, r: Dictionary, tint: Color) -> void:
	var tex: Texture2D = WorldArt.tex("wild", a.kind)
	if tex == null:
		return
	if r.is_empty() or not r.has("wing"):
		var beat: float = 1.0 + sin(_t * 5.0 + a.ph) * 0.08
		draw_set_transform(a.pos, a.vel.x * 0.03, Vector2(-1.0 if a.dir < 0.0 else 1.0, beat))
		WorldArt.draw(self, "wild", a.kind, Vector2(0, -h * 0.5), h, false, tint)
		return
	var W: float = float(r.size[0])
	var H: float = float(r.size[1])
	var wy: float = float(r.wing.y)
	var T: Transform2D = Transform2D(a.vel.x * 0.03, a.pos) * _pix(a, Vector2(0, -h * 0.5), h, r)
	var flapping: float = smoothstep(0.55, 0.8, sin(_t * 0.45 + a.ph))
	var beat: float = (0.5 + 0.5 * sin(_t * 8.0 + a.ph)) * flapping
	var sy: float = 1.0 - 0.75 * beat
	var hx: float = W * 0.58                           # the head and neck start about here: they don't beat
	draw_set_transform_matrix(T)
	draw_texture_rect_region(tex, Rect2(0, wy, W, H - wy), Rect2(0, wy, W, H - wy), tint)
	draw_texture_rect_region(tex, Rect2(hx, 0, W - hx, wy), Rect2(hx, 0, W - hx, wy), tint)
	var S := Transform2D(Vector2(1, 0), Vector2(0, sy), Vector2(0, wy * (1.0 - sy)))
	draw_set_transform_matrix(T * S)
	draw_texture_rect_region(tex, Rect2(0, 0, hx + 1.0, wy + 1.0), Rect2(0, 0, hx + 1.0, wy + 1.0), tint)
