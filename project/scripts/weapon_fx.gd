class_name WeaponFx
extends RefCounted
## What every weapon's rounds look and sound like: the round itself (size, colour, shape), the muzzle flash, the
## smoke off the barrel, a trail behind rockets and rail slugs, and what happens where a round lands (sparks off
## metal, dirt kicked out of the ground, a small blast for shells and grenades, a splash for the water cannon, fire
## for the flamer, a black puff for flak bursting in the air). Combat owns one, spawns from it when a gun fires and
## when a round stops, and draws it in world metres (y up) after the rounds.
##
## Looks are picked per part id first (the painted guns each have their own), then by the weapon's family.

const LOOKS := {
	# small arms: a bright tracer streak, a quick star of flash, a wisp of smoke, sparks where it lands
	"tracer":   {"kind": "tracer", "r": 0.03, "len": 0.022, "col": Color("fff2b0"), "glow": Color("ffc040"), "flash": 0.35, "smoke": 0.2, "impact": "spark", "snd": "gun_light", "hit": "ricochet"},
	"gatling":  {"kind": "tracer", "r": 0.026, "len": 0.026, "col": Color("fff6c8"), "glow": Color("ffb030"), "flash": 0.3, "smoke": 0.15, "impact": "spark", "snd": "gatling", "hit": "ricochet"},
	"heavy_mg": {"kind": "tracer", "r": 0.04, "len": 0.024, "col": Color("ffe890"), "glow": Color("ff9a30"), "flash": 0.5, "smoke": 0.3, "impact": "spark", "snd": "gun", "hit": "ricochet"},
	"autocannon": {"kind": "tracer", "r": 0.055, "len": 0.02, "col": Color("ffd070"), "glow": Color("ff7a20"), "flash": 0.7, "smoke": 0.5, "impact": "pop", "snd": "autocannon", "hit": "thud"},
	# guns that throw a real shell: a dark round with a hot base, a big flash and a cloud of smoke, a blast where it lands
	"shell":    {"kind": "shell", "r": 0.085, "len": 0.012, "col": Color("3a352c"), "glow": Color("ff8a30"), "flash": 1.0, "smoke": 1.0, "impact": "blast", "snd": "cannon", "hit": "boom_s"},
	"long_shell": {"kind": "shell", "r": 0.075, "len": 0.016, "col": Color("4a4436"), "glow": Color("ffb050"), "flash": 1.2, "smoke": 1.1, "impact": "blast", "snd": "cannon", "hit": "boom_s"},
	"recoilless": {"kind": "shell", "r": 0.09, "len": 0.012, "col": Color("50503c"), "glow": Color("ff9040"), "flash": 0.9, "smoke": 0.8, "back": 1.3, "impact": "blast", "snd": "recoilless", "hit": "boom_s"},
	"mortar":   {"kind": "shell", "r": 0.1, "len": 0.008, "col": Color("3c4030"), "glow": Color("ff7020"), "flash": 0.7, "smoke": 1.0, "impact": "blast", "snd": "thump", "hit": "boom_s"},
	"grenade":  {"kind": "grenade", "r": 0.085, "col": Color("4e5a30"), "glow": Color("c8d070"), "flash": 0.5, "smoke": 0.6, "impact": "blast_s", "snd": "thump", "hit": "boom_s"},
	"flak":     {"kind": "shell", "r": 0.06, "len": 0.02, "col": Color("5a5a56"), "glow": Color("ffd080"), "flash": 0.8, "smoke": 0.7, "impact": "airburst", "air": true, "snd": "flak", "hit": "boom_s"},
	# thrown iron: a wooden shaft with a steel head and fletching, no fire at all, a twang
	"bolt":     {"kind": "bolt", "r": 0.03, "L": 0.85, "col": Color("7a5a36"), "glow": Color("b8b8b0"), "flash": 0.0, "smoke": 0.0, "dust": 0.4, "impact": "stick", "snd": "twang", "hit": "thunk"},
	"spear":    {"kind": "bolt", "r": 0.035, "L": 1.2, "col": Color("6a4c2e"), "glow": Color("c0c0b8"), "flash": 0.0, "smoke": 0.0, "dust": 0.3, "impact": "stick", "snd": "twang", "hit": "thunk"},
	"harpoon":  {"kind": "harpoon", "r": 0.035, "L": 1.0, "col": Color("707070"), "glow": Color("d0d0c8"), "flash": 0.25, "smoke": 0.4, "impact": "stick", "snd": "harpoon", "hit": "clang"},
	# rockets and missiles: a body with a flickering motor, a long smoke trail, a blast
	"rocket":   {"kind": "rocket", "r": 0.06, "L": 0.45, "col": Color("c8c4b8"), "glow": Color("ffb040"), "flash": 0.8, "smoke": 1.2, "back": 1.0, "trail": "smoke", "impact": "blast", "snd": "whoosh", "hit": "boom_s"},
	# energy and fluids
	"laser":    {"kind": "beam", "r": 0.04, "L": 2.6, "col": Color("ffe0e0"), "glow": Color("ff3030"), "flash": 0.3, "flash_col": Color("ff6060"), "smoke": 0.0, "impact": "scorch", "snd": "laser", "hit": "sizzle"},
	"laser_big": {"kind": "beam", "r": 0.06, "L": 3.2, "col": Color("e8f4ff"), "glow": Color("40a0ff"), "flash": 0.5, "flash_col": Color("80c0ff"), "smoke": 0.0, "impact": "scorch", "snd": "laser_big", "hit": "sizzle"},
	"slug":     {"kind": "slug", "r": 0.045, "L": 2.4, "col": Color("ffffff"), "glow": Color("70d8ff"), "flash": 0.9, "flash_col": Color("a0e8ff"), "smoke": 0.3, "trail": "ion", "impact": "spark_big", "snd": "rail", "hit": "clang"},
	"flame":    {"kind": "flame", "r": 0.12, "col": Color("ffe080"), "glow": Color("ff5010"), "flash": 0.0, "smoke": 0.0, "trail": "fire", "impact": "fire", "snd": "flame", "hit": ""},
	"water":    {"kind": "water", "r": 0.1, "col": Color("d8f0ff"), "glow": Color("4a90c8"), "flash": 0.0, "smoke": 0.0, "trail": "spray", "impact": "splash", "snd": "hiss", "hit": "splat"},
	# the raiders' guns: red tracers
	"enemy":    {"kind": "tracer", "r": 0.035, "len": 0.02, "col": Color("ffb090"), "glow": Color("ff3a20"), "flash": 0.35, "smoke": 0.2, "impact": "spark", "snd": "gun", "hit": "ricochet"},
	"enemy_big": {"kind": "shell", "r": 0.07, "len": 0.014, "col": Color("3a2a22"), "glow": Color("ff4020"), "flash": 0.8, "smoke": 0.8, "impact": "blast", "snd": "cannon", "hit": "boom_s"},
}

## the painted guns, each its own look
const BY_PART := {
	"pp_gatling": "gatling", "pp_twin_mg": "tracer", "pp_mg": "heavy_mg", "pp_heavy_cannon": "shell", "pp_cannon_turret": "shell",
	"pp_long_cannon": "long_shell", "pp_recoilless": "recoilless", "pp_mortar": "mortar", "pp_grenade_launcher": "grenade",
	"pp_flak": "flak", "pp_ballista": "bolt", "pp_spear_rack": "spear", "pp_harpoon": "harpoon", "pp_rocket_rail": "rocket",
	"pp_rocket_pod": "rocket", "pp_laser_turret": "laser", "pp_laser_cannon": "laser_big", "pp_railgun": "slug",
	"pp_flamer_tank": "flame", "pp_water_cannon": "water",
}
## everything else by weapon family
const BY_SUB := {"gun": "tracer", "autocannon": "autocannon", "cannon": "shell", "missile": "rocket", "artillery": "mortar",
	"laser": "laser", "flamer": "flame", "flak": "flak", "railgun": "slug"}

static func look_for(t: String) -> String:
	var st: Dictionary = Parts.def(t).get("stats", {})
	if String(st.get("w_look", "")) != "" or String(st.get("w_sound", "")) != "" or String(st.get("w_hit_sound", "")) != "":
		return "part:" + t   # its own effect and sounds (look() builds it)
	return base_look_for(t)

## the look a gun gets without its own effect and sounds
static func base_look_for(t: String) -> String:
	if BY_PART.has(t):
		return BY_PART[t]
	var d: Dictionary = Parts.def(t)
	if t.begins_with("mg_heavy"):
		return "heavy_mg"
	return BY_SUB.get(String(d.get("sub", "")), "tracer")

## lobbed weapons (mortars, grenades, bolts, spears, harpoons, water, bombs, mines, firebombs, bows) fly an arc and
## fall; bullets, shells, rockets and beams fly straight
const LOBBED_LOOKS := ["mortar", "grenade", "bolt", "spear", "harpoon", "water"]
const LOBBED_WORDS := ["molotov", "bomb", "mine", "bow", "sling", "catapult", "trebuchet", "javelin", "grenade", "mortar"]
static func lobbed(t: String) -> bool:
	# the Asset Studio's Weapon box can set it per item: "bullet" (straight) or "lobbed" (arcs); "auto" guesses
	var how := String(Parts.def(t).get("stats", {}).get("w_ballistics", "auto"))
	if how == "bullet":
		return false
	if how == "lobbed":
		return true
	if look_for(t) in LOBBED_LOOKS or String(Parts.def(t).get("sub", "")) == "artillery":
		return true
	for w in LOBBED_WORDS:
		if w in t:
			return true
	return false

static var _part_looks := {}
static func look(id: String) -> Dictionary:
	if id.begins_with("part:"):
		if not _part_looks.has(id):
			# an item's own effect (a stock look) with its own fire and hit sounds: a sound is a stock name or a file
			var t := id.substr(5)
			var st: Dictionary = Parts.def(t).get("stats", {})
			var lk := String(st.get("w_look", ""))
			var L: Dictionary = LOOKS.get(lk if lk != "" else base_look_for(t), LOOKS.tracer).duplicate()
			if String(st.get("w_sound", "")) != "":
				L["snd"] = String(st.w_sound)
			if String(st.get("w_hit_sound", "")) != "":
				L["hit"] = String(st.w_hit_sound)
			_part_looks[id] = L
		return _part_looks[id]
	return LOOKS.get(id, LOOKS.tracer)

# ---------------- particles ----------------
# each: [pos, vel, age, life, r0, r1, kind, colour, drag, gravity]
enum {P_SMOKE, P_FLAME, P_SPARK, P_FLASH, P_DEBRIS, P_DROP, P_GLOW, P_RING, P_STUCK}
const MAX := 1400
var parts: Array = []
var _seed := 1
var combat   # the Combat node (sim, main, sfx)

func _r() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x7fffffff)

func _add(pos: Vector2, vel: Vector2, life: float, r0: float, r1: float, kind: int, col: Color, drag := 0.0, grav := 0.0) -> void:
	parts.append([pos, vel, 0.0, life, r0, r1, kind, col, drag, grav])

func _sfx(name: String, at: Vector2, vol: float, gap := 0.03) -> void:
	if name == "" or combat == null or combat.main == null or combat.main.sfx == null:
		return
	combat.main.sfx.play_at(name, at, combat.main.cam_m(), vol, gap)

## a gun fires a round of look `id` from `at` along `dir`, the shooter moving at `vel`: flash, smoke, backblast, sound
func fire(id: String, at: Vector2, dir: Vector2, vel: Vector2, own := true) -> void:
	var L: Dictionary = look(id)
	dir = dir.normalized()
	var fl: float = float(L.get("flash", 0.3))
	if fl > 0.0:
		var fc: Color = L.get("flash_col", Color(1.0, 0.85, 0.45))
		_add(at, dir, 0.06 + fl * 0.04, fl * 0.35, fl * 0.5, P_FLASH, fc)
		for k in int(2 + fl * 4.0):
			var v := (dir * (4.0 + _r() * 7.0) + Vector2(_r() - 0.5, _r() - 0.5) * 3.0) * (0.5 + fl * 0.6) + vel
			_add(at, v, 0.08 + _r() * 0.1, 0.03 + fl * 0.05, 0.09 + fl * 0.18, P_FLAME, Color.WHITE, 6.0)
	var sm: float = float(L.get("smoke", 0.2))
	for k in int(sm * 9.0 + (1 if sm > 0.0 else 0)):
		var v := dir * (0.6 + _r() * 2.5) * (0.6 + sm) + Vector2((_r() - 0.5) * 0.8, 0.2 + _r() * 0.5) + vel * 0.6
		_add(at + dir * _r() * 0.3, v, 0.9 + _r() * 1.4 * sm, 0.05 + sm * 0.06, 0.25 + sm * 0.55 * (0.5 + _r()), P_SMOKE, Color(0.82, 0.8, 0.76), 1.8, -0.4)
	var back: float = float(L.get("back", 0.0))
	if back > 0.0:   # recoilless rifles and rocket rails blow a cone of smoke and fire out of the back
		for k in int(back * 10.0):
			var v := -dir * (3.0 + _r() * 6.0) * back + Vector2((_r() - 0.5) * 2.0, (_r() - 0.5) * 2.0) + vel
			_add(at - dir * 0.6, v, 0.6 + _r() * 1.2, 0.08, 0.35 + _r() * 0.5 * back, P_SMOKE, Color(0.78, 0.76, 0.72), 2.5, -0.3)
		for k in 4:
			_add(at - dir * 0.6, -dir * (6.0 + _r() * 6.0) + vel, 0.1 + _r() * 0.08, 0.06, 0.22, P_FLAME, Color.WHITE, 5.0)
	var du: float = float(L.get("dust", 0.0))
	for k in int(du * 6.0):   # a ballista's string slaps: a little dust off the frame
		_add(at - dir * 0.3, Vector2((_r() - 0.5) * 1.2, _r() * 0.8) + vel, 0.6 + _r() * 0.5, 0.04, 0.16, P_SMOKE, Color(0.72, 0.66, 0.56), 2.0)
	if id == "flame":
		for k in 3:
			_add(at, dir * (8.0 + _r() * 5.0) + Vector2(_r() - 0.5, _r() - 0.5) * 2.0 + vel, 0.25 + _r() * 0.2, 0.08, 0.35, P_FLAME, Color.WHITE, 2.0, 1.5)
	if id == "water":
		for k in 4:
			_add(at, dir * (6.0 + _r() * 6.0) + Vector2(_r() - 0.5, _r() - 0.5) * 2.5 + vel, 0.4 + _r() * 0.3, 0.025, 0.04, P_DROP, Color(0.8, 0.9, 1.0, 0.8), 0.5, -9.8)
	_sfx(String(L.get("snd", "gun")), at, 0.85 if own else 0.55, 0.035 if L.kind == "tracer" else 0.06)

## a round in flight leaves something behind it this frame (rocket smoke, the rail slug's ion trail, flame, spray)
func trail(b: Dictionary, dt: float) -> void:
	var L: Dictionary = look(String(b.get("look", "tracer")))
	var tr := String(L.get("trail", ""))
	if tr == "":
		return
	var p: Vector2 = b.pos
	var v: Vector2 = b.vel
	match tr:
		"smoke":
			for k in 2:
				_add(p - v * dt * _r(), Vector2((_r() - 0.5) * 0.6, (_r() - 0.5) * 0.6) - v * 0.04, 1.2 + _r() * 1.4, 0.07, 0.3 + _r() * 0.35, P_SMOKE, Color(0.86, 0.84, 0.8), 1.2, -0.25)
			_add(p - v.normalized() * 0.3, -v * 0.2, 0.07, 0.05, 0.12, P_FLAME, Color.WHITE, 4.0)
		"ion":
			_add(p, Vector2.ZERO, 0.45, 0.05, 0.02, P_GLOW, L.glow, 0.0)
			if _r() < 0.5:
				_add(p, Vector2((_r() - 0.5), (_r() - 0.5)) * 0.4, 0.8, 0.03, 0.12, P_SMOKE, Color(0.85, 0.92, 1.0), 1.0, -0.2)
		"fire":
			_add(p, v * 0.3 + Vector2((_r() - 0.5) * 1.5, _r() * 1.2), 0.22 + _r() * 0.15, 0.1, 0.32, P_FLAME, Color.WHITE, 3.0, 2.0)
			if _r() < 0.35:
				_add(p, v * 0.15 + Vector2(0, 0.6), 0.9 + _r() * 0.8, 0.12, 0.45, P_SMOKE, Color(0.3, 0.27, 0.25), 1.0, -0.5)
		"spray":
			if _r() < 0.7:
				_add(p, v * 0.85 + Vector2((_r() - 0.5) * 1.5, (_r() - 0.5) * 1.5), 0.4, 0.02, 0.035, P_DROP, Color(0.82, 0.92, 1.0, 0.75), 0.3, -9.8)

## a round stops at `at`: `what` is "ground", "metal" (rigs, drones, outposts), "flesh" (beasts, people) or "air"
## (it ran out of life in flight). Sparks, dirt, a blast, a splash or fire, and the sound of it.
func impact(b: Dictionary, at: Vector2, what: String) -> void:
	var id := String(b.get("look", "tracer"))
	var L: Dictionary = look(id)
	var imp := String(L.get("impact", "spark"))
	var dir: Vector2 = Vector2(b.vel).normalized()
	if what == "air":
		if not L.get("air", false):
			if L.kind == "rocket":   # a rocket at the end of its motor bursts where it is
				imp = "blast"
			else:
				return
		else:
			imp = "airburst"
	var dirt: Color = _dirt_at(at)
	match imp:
		"spark", "spark_big", "pop":
			var big: float = 2.0 if imp == "spark_big" else (1.4 if imp == "pop" else 1.0)
			if what == "ground":
				for k in int(5 * big):
					var v := (-dir * 0.4 + Vector2(0, 1)).rotated((_r() - 0.5) * 1.6) * (2.0 + _r() * 3.5) * big
					_add(at, v, 0.5 + _r() * 0.5, 0.025 + _r() * 0.03, 0.0, P_DEBRIS, dirt.darkened(_r() * 0.3), 0.3, 9.8)
				_add(at, Vector2(0, 0.6), 0.8 + _r() * 0.5, 0.06, 0.3 * big, P_SMOKE, dirt.lightened(0.15), 1.5, -0.2)
			else:
				for k in int(6 * big):
					var v := (-dir).rotated((_r() - 0.5) * 2.4) * (3.0 + _r() * 6.0) * sqrt(big)
					_add(at, v, 0.15 + _r() * 0.25, 0.02, 0.0, P_SPARK, Color(1.0, 0.85, 0.45), 1.0, 9.8)
				_add(at, Vector2.ZERO, 0.06, 0.08 * big, 0.14 * big, P_GLOW, Color(1.0, 0.9, 0.6), 0.0)
			if imp == "pop":
				_add(at, Vector2.ZERO, 0.12, 0.1, 0.35, P_FLASH, Color(1.0, 0.75, 0.4))
				_add(at, Vector2(0, 0.4), 1.0, 0.1, 0.45, P_SMOKE, Color(0.35, 0.33, 0.3), 1.5, -0.3)
		"blast", "blast_s", "airburst":
			var s: float = 1.0 if imp == "blast" else 0.7
			_add(at, Vector2.ZERO, 0.12, 0.25 * s, 0.9 * s, P_FLASH, Color(1.0, 0.8, 0.45))
			_add(at, Vector2.ZERO, 0.3, 0.1, 1.4 * s, P_RING, Color(1.0, 0.95, 0.85, 0.5))
			for k in int(6 * s):
				_add(at, Vector2(_r() - 0.5, _r() - 0.2) * 4.0 * s, 0.18 + _r() * 0.15, 0.12, 0.45 * s, P_FLAME, Color.WHITE, 4.0, 1.0)
			var smoke_col := Color(0.22, 0.21, 0.2) if imp == "airburst" else Color(0.42, 0.38, 0.34)
			for k in int(8 * s):
				_add(at + Vector2(_r() - 0.5, _r() - 0.3) * 0.5 * s, Vector2((_r() - 0.5) * 2.0, 0.4 + _r() * 1.6) * s, 1.4 + _r() * 1.6, 0.15, (0.5 + _r() * 0.5) * s, P_SMOKE, smoke_col, 1.2, -0.3)
			if what == "ground":
				for k in int(12 * s):
					var v := Vector2((_r() - 0.5) * 1.4, 0.6 + _r()).normalized() * (3.0 + _r() * 6.0) * s
					_add(at, v, 0.9 + _r() * 0.8, 0.03 + _r() * 0.05, 0.0, P_DEBRIS, dirt.darkened(_r() * 0.35), 0.2, 9.8)
				for k in int(5 * s):
					_add(at, Vector2((_r() - 0.5) * 3.0, 1.0 + _r() * 2.0) * s, 1.6 + _r(), 0.2, (0.6 + _r() * 0.5) * s, P_SMOKE, dirt.lightened(0.1), 1.0, -0.15)
			else:
				for k in int(8 * s):
					_add(at, Vector2(_r() - 0.5, _r() - 0.3).normalized() * (4.0 + _r() * 6.0), 0.3 + _r() * 0.4, 0.02, 0.0, P_SPARK, Color(1.0, 0.75, 0.35), 0.8, 9.8)
		"stick":
			# the bolt bites in and stays a moment, quivering, then drops away; a puff of dirt or splinters of metal
			_add(at - dir * float(L.get("L", 0.9)) * 0.45, dir, 2.5, float(L.get("L", 0.9)), float(L.get("r", 0.03)), P_STUCK, L.col)
			for k in 4:
				var v := (-dir).rotated((_r() - 0.5) * 2.0) * (1.5 + _r() * 2.5)
				if what == "ground":
					_add(at, v, 0.5 + _r() * 0.4, 0.03, 0.0, P_DEBRIS, dirt, 0.3, 9.8)
				else:
					_add(at, v, 0.15 + _r() * 0.15, 0.02, 0.0, P_SPARK, Color(1.0, 0.9, 0.6), 1.0, 9.8)
			if what == "ground":
				_add(at, Vector2(0, 0.4), 0.8, 0.05, 0.25, P_SMOKE, dirt.lightened(0.15), 1.5, -0.2)
		"scorch":
			_add(at, Vector2.ZERO, 0.18, 0.08, 0.3, P_GLOW, L.glow, 0.0)
			for k in 5:
				_add(at, (-dir).rotated((_r() - 0.5) * 2.6) * (2.0 + _r() * 4.0), 0.2 + _r() * 0.2, 0.018, 0.0, P_SPARK, L.glow.lightened(0.4), 1.0, 6.0)
			_add(at, Vector2(0, 0.5), 0.9, 0.04, 0.22, P_SMOKE, Color(0.3, 0.3, 0.3), 1.0, -0.3)
		"fire":
			for k in 3:
				_add(at + Vector2(_r() - 0.5, 0) * 0.4, Vector2((_r() - 0.5) * 0.8, 1.2 + _r() * 1.5), 0.35 + _r() * 0.35, 0.12, 0.3, P_FLAME, Color.WHITE, 2.0, 1.5)
			_add(at, Vector2(0, 0.8), 1.2, 0.12, 0.5, P_SMOKE, Color(0.25, 0.23, 0.22), 0.8, -0.4)
		"splash":
			for k in 7:
				var v := ((-dir) * 0.5 + Vector2(0, 1)).rotated((_r() - 0.5) * 1.8) * (2.0 + _r() * 3.0)
				_add(at, v, 0.5 + _r() * 0.4, 0.025, 0.05, P_DROP, Color(0.82, 0.92, 1.0, 0.85), 0.3, 9.8)
			_add(at, Vector2(0, 0.3), 0.7, 0.08, 0.4, P_SMOKE, Color(0.9, 0.95, 1.0), 1.5, -0.1)
	var hv: float = 0.7 if b.get("own", true) else 0.5
	_sfx(String(L.get("hit", "")), at, hv * (1.2 if imp.begins_with("blast") or imp == "airburst" else 0.8), 0.05)
	if parts.size() > MAX:
		parts = parts.slice(parts.size() - MAX)

func _dirt_at(at: Vector2) -> Color:
	if combat != null and combat.main != null and combat.main.vehicle_view != null:
		return combat.main.vehicle_view._dust_colour(at.x)
	return Color("a8885a")

func step(dt: float) -> void:
	for f in parts:
		f[2] += dt
		if f[6] == P_FLASH or f[6] == P_GLOW or f[6] == P_RING or f[6] == P_STUCK:
			continue
		f[1] = f[1] * maxf(0.0, 1.0 - float(f[8]) * dt)
		f[1].y -= float(f[9]) * dt
		f[0] += f[1] * dt
	parts = parts.filter(func(f): return f[2] < f[3])

# ---------------- drawing ----------------
## the rounds in flight, then smoke, then sparks and debris, flame and flashes on top
func draw(ci: CanvasItem, bullets: Array, puff: Texture2D) -> void:
	for f in parts:
		if f[6] == P_SMOKE:
			var k: float = f[2] / f[3]
			var rad: float = lerpf(f[4], f[5], sqrt(k))
			var c: Color = f[7]
			c.a = 0.55 * (1.0 - k) * minf(1.0, f[2] * 10.0)
			ci.draw_texture_rect(puff, Rect2(f[0] - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false, c)
		elif f[6] == P_STUCK:
			var k: float = f[2] / f[3]
			var c: Color = f[7]
			c.a = minf(1.0, (f[3] - f[2]) * 2.0)
			var d: Vector2 = Vector2(f[1]).rotated(sin(f[2] * 40.0) * 0.06 * maxf(0.0, 1.0 - f[2] * 2.0))
			ci.draw_line(f[0] - d * f[4] * 0.5, f[0] + d * f[4] * 0.45, c, f[5] * 2.0)
			ci.draw_line(f[0] - d * f[4] * 0.5, f[0] - d * f[4] * 0.38, Color(0.85, 0.82, 0.7, c.a), f[5] * 3.0)
	for b in bullets:
		_draw_round(ci, b, puff)
	for f in parts:
		var k: float = f[2] / f[3]
		match f[6]:
			P_DEBRIS:
				var c: Color = f[7]
				c.a = minf(1.0, (f[3] - f[2]) * 4.0)
				FastDraw.circle(ci, f[0], f[4], c)
			P_DROP:
				var c: Color = f[7]
				c.a *= 1.0 - k
				FastDraw.circle(ci, f[0], lerpf(f[4], f[5], k), c)
			P_SPARK:
				var c: Color = f[7]
				c.a = 1.0 - k
				ci.draw_line(f[0], f[0] - Vector2(f[1]) * 0.03, c, f[4] * 1.5)
			P_GLOW:
				var c: Color = f[7]
				c.a = 0.8 * (1.0 - k)
				var rad: float = lerpf(f[4], f[5], k) * 2.5
				ci.draw_texture_rect(puff, Rect2(f[0] - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false, c)
			P_RING:
				var c: Color = f[7]
				c.a *= 1.0 - k
				ci.draw_arc(f[0], lerpf(f[4], f[5], sqrt(k)), 0.0, TAU, 24, c, 0.06 * (1.0 - k) + 0.01)
	for f in parts:
		var k: float = f[2] / f[3]
		if f[6] == P_FLAME:
			var c := Color(1.0, 0.9, 0.55).lerp(Color(0.9, 0.3, 0.05), k)
			c.a = 0.9 * (1.0 - k)
			FastDraw.circle(ci, f[0], lerpf(f[4], f[5], k), c)
		elif f[6] == P_FLASH:
			_draw_flash(ci, f[0], Vector2(f[1]), lerpf(f[4], f[5], k), f[7], 1.0 - k)

## a muzzle flash: a hot round core and three or four spikes thrown forward along the barrel
func _draw_flash(ci: CanvasItem, at: Vector2, dir: Vector2, s: float, col: Color, a: float) -> void:
	var c := col
	c.a = 0.85 * a
	if dir.length() < 0.1:   # an impact: a burst of spikes all round, no barrel to throw them along
		for k in 7:
			var sd := Vector2.from_angle(k * TAU / 7.0 + s * 3.0)
			var sn := sd.orthogonal()
			ci.draw_colored_polygon(PackedVector2Array([at + sn * s * 0.18, at + sd * s * 1.4, at - sn * s * 0.18]), c)
		FastDraw.circle(ci, at, s * 0.6, Color(1, 1, 0.9, 0.95 * a))
		return
	var n := dir.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([at + n * s * 0.35, at + dir * s * 2.2, at - n * s * 0.35]), c)
	ci.draw_colored_polygon(PackedVector2Array([at, at + (dir * 1.2 + n * 0.7) * s, at + dir * s * 0.4]), c)
	ci.draw_colored_polygon(PackedVector2Array([at, at + (dir * 1.2 - n * 0.7) * s, at + dir * s * 0.4]), c)
	FastDraw.circle(ci, at + dir * s * 0.3, s * 0.45, Color(1, 1, 0.9, 0.95 * a))

func _draw_round(ci: CanvasItem, b: Dictionary, puff: Texture2D) -> void:
	if b.get("bomb", false):
		FastDraw.circle(ci, b.pos, 0.16, Color("2a2a2a"))
		FastDraw.circle(ci, b.pos + Vector2(0.05, 0.05), 0.04, Color(1, 1, 1, 0.25))
		return
	var L: Dictionary = look(String(b.get("look", "enemy" if not b.get("own", true) else "tracer")))
	var v: Vector2 = b.vel
	var d: Vector2 = v.normalized() if v.length() > 0.01 else Vector2.RIGHT
	var p: Vector2 = b.pos
	var r: float = float(L.r)
	var gl: Color = L.glow
	match String(L.kind):
		"tracer":
			var tail: Vector2 = p - v * float(L.len)
			var g := gl
			g.a = 0.35
			ci.draw_line(p, tail, g, r * 4.0)
			ci.draw_line(p, tail.lerp(p, 0.3), L.col, r * 2.0)
			FastDraw.circle(ci, p, r * 1.2, Color(1, 1, 0.95))
		"shell":
			var tail: Vector2 = p - v * float(L.len)
			var g := gl
			g.a = 0.4
			ci.draw_line(p - d * r, tail, g, r * 1.6)
			var n := d.orthogonal() * r * 0.75
			ci.draw_colored_polygon(PackedVector2Array([p + d * r * 1.6, p + d * r * 0.4 + n, p - d * r * 1.2 + n, p - d * r * 1.2 - n, p + d * r * 0.4 - n]), L.col)
			FastDraw.circle(ci, p - d * r * 1.2, r * 0.5, gl)
		"grenade":
			FastDraw.circle(ci, p, r, L.col)
			var sp: Vector2 = Vector2.from_angle(float(b.get("life", 0.0)) * 25.0) * r * 0.8
			ci.draw_line(p - sp, p + sp, Color(0.2, 0.22, 0.14), r * 0.4)
			FastDraw.circle(ci, p - d * r * 0.9, r * 0.3, Color(gl, 0.7))
		"bolt", "harpoon":
			var Lm: float = float(L.L)
			var head: Vector2 = p
			var butt: Vector2 = p - d * Lm
			var n := d.orthogonal()
			ci.draw_line(butt, head - d * r * 3.0, L.col, r * 1.6)
			ci.draw_colored_polygon(PackedVector2Array([head + d * r * 1.5, head - d * r * 3.0 + n * r * 1.8, head - d * r * 3.0 - n * r * 1.8]), gl)
			if L.kind == "harpoon":
				ci.draw_line(head - d * r * 3.0, head - d * r * 5.5 + n * r * 2.2, gl, r * 0.8)
				ci.draw_line(head - d * r * 3.0, head - d * r * 5.5 - n * r * 2.2, gl, r * 0.8)
				# the line paying out behind it
				var rope := PackedVector2Array()
				for k in 8:
					var q: float = float(k) / 7.0
					rope.append(butt - d * q * 1.6 + n * sin(q * 6.0 + float(b.get("life", 0.0)) * 30.0) * 0.06 * q)
				ci.draw_polyline(rope, Color(0.75, 0.7, 0.55, 0.8), 0.025)
			else:
				ci.draw_colored_polygon(PackedVector2Array([butt, butt + d * r * 6.0 + n * r * 0.6, butt + n * r * 2.5]), Color("c8b8a0"))
				ci.draw_colored_polygon(PackedVector2Array([butt, butt + d * r * 6.0 - n * r * 0.6, butt - n * r * 2.5]), Color("c8b8a0"))
		"rocket":
			var Lm: float = float(L.L)
			var n := d.orthogonal() * r
			var tail: Vector2 = p - d * Lm
			ci.draw_colored_polygon(PackedVector2Array([p + d * r * 2.0, p + n, tail + n, tail - n, p - n]), L.col)
			ci.draw_colored_polygon(PackedVector2Array([tail + d * r * 1.5 + n, tail + n * 2.0 - d * r * 0.5, tail + n]), Color("6a6a60"))
			ci.draw_colored_polygon(PackedVector2Array([tail + d * r * 1.5 - n, tail - n * 2.0 - d * r * 0.5, tail - n]), Color("6a6a60"))
			var fl: float = 0.7 + 0.3 * sin(float(b.get("life", 0.0)) * 90.0)
			ci.draw_colored_polygon(PackedVector2Array([tail + n * 0.8, tail - d * r * 7.0 * fl, tail - n * 0.8]), Color(1.0, 0.7, 0.25, 0.9))
			FastDraw.circle(ci, tail - d * r, r * 0.9, Color(1, 1, 0.85))
		"beam":
			var Lm: float = float(L.L)
			var tail: Vector2 = p - d * Lm
			var g := gl
			g.a = 0.3
			ci.draw_line(p, tail, g, r * 5.0)
			g.a = 0.7
			ci.draw_line(p, tail, g, r * 2.2)
			ci.draw_line(p, tail, L.col, r * 0.8)
		"slug":
			var Lm: float = float(L.L)
			var tail: Vector2 = p - d * Lm
			var g := gl
			g.a = 0.35
			ci.draw_line(p, tail, g, r * 4.0)
			ci.draw_line(p, tail.lerp(p, 0.5), L.col, r * 1.4)
			FastDraw.circle(ci, p, r * 1.6, Color(1, 1, 1))
		"flame":
			var age: float = 1.0 - clampf(float(b.life) / 0.6, 0.0, 1.0)
			var rad: float = r * (1.0 + age * 3.0)
			var c := Color(1.0, 0.72, 0.22).lerp(Color(0.85, 0.22, 0.04), age)
			c.a = 0.85 * (1.0 - age * 0.6)
			ci.draw_texture_rect(puff, Rect2(p - Vector2(rad, rad) * 1.6, Vector2(rad, rad) * 3.2), false, c)
			ci.draw_circle(p, rad * 0.5, Color(1.0, 0.95, 0.7, 0.8 * (1.0 - age)))
		"water":
			ci.draw_line(p, p - v * 0.03, Color(0.7, 0.85, 1.0, 0.45), r * 1.4)
			for k in 4:
				var q: Vector2 = p - v * 0.012 * k
				FastDraw.circle(ci, q, r * (1.0 - k * 0.15), Color(0.75, 0.88, 1.0, 0.8 - k * 0.15))
			FastDraw.circle(ci, p, r * 0.5, Color(1, 1, 1, 0.8))
