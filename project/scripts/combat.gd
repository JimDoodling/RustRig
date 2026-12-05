class_name Combat
extends Node2D
## Combat, ported from the browser prototype with its tuning: rig weapons (turret, cannon, homing missile pod),
## raider outposts that alert, launch drones and roll out buggies inside their territory, enemy drones
## (scout, gunship, bomber), raider buggies (real Box2D vehicles in the sim core), bullets, bombs and explosions.
## Combat level uses the prototype formula for both sides: sqrt(dps x effective hp) / 7.
## Drawn in metres under the PPM-scaled world root.

const INK := Color("1a110b")
## rig weapons come from the catalog: Parts.def(t).weapon (range, cooldown, damage, projectile, ammo item)
const DRONE_T := {
	"scout":   {"hp": 8.0,  "spd": 1.0, "alt": 6.0, "cool": 1.3, "dmg": 1.0, "size": 1.0,  "col": Color("3c3f42"), "loot": [1, 0]},
	"gunship": {"hp": 22.0, "spd": 0.7, "alt": 7.5, "cool": 3.6, "dmg": 2.0, "size": 1.5,  "col": Color("5a2a26"), "burst": 4, "loot": [3, 1]},
	"bomber":  {"hp": 12.0, "spd": 1.2, "alt": 9.0, "cool": 4.0, "dmg": 0.0, "size": 1.25, "col": Color("4a4a2a"), "bomber": true, "loot": [2, 0]},
	"hunter":  {"hp": 14.0, "spd": 1.7, "alt": 4.5, "cool": 1.6, "dmg": 1.5, "size": 1.1,  "col": Color("2a3a4a"), "burst": 2, "loot": [2, 1]},
}
## warlords: armoured raider trucks guarding a big cache at 5, 10 and 15 km and just before the terminus
const WARLORD_X := [5000.0, 10000.0, 15000.0, 19600.0]
const WARLORD_HP := [140.0, 260.0, 400.0, 600.0]
var warlords_spawned := {}   # index -> true (saved)
## past the terminus a warlord waits every 5 km, each tougher than the last
static func warlord_x(i: int) -> float:
	return WARLORD_X[i] if i < WARLORD_X.size() else 20000.0 + 5000.0 * (i - WARLORD_X.size() + 1)
static func warlord_hp(i: int) -> float:
	return WARLORD_HP[i] if i < WARLORD_HP.size() else WARLORD_HP[-1] * (1.0 + 0.5 * (i - WARLORD_HP.size() + 1))
## New Game+ makes everything hostile tougher
func difficulty() -> float:
	var ng: float = 1.0 + 0.5 * float(main.ng_level) if main != null and main.get("ng_level") != null else 1.0
	return ng * GameTune.g("enemy_hp")
const LEASH := 62.0
const ALERT := 58.0
const RAIDER_HP := 16.0

var main
var sim: IronSim
var drones: Array = []
var raiders: Array = []
var outposts: Array = []
var _outpost_k_done := -1   # outposts 0.._outpost_k_done exist (reset when a save replaces the list)
var bullets: Array = []
var fx := WeaponFx.new()   # what the rounds look and sound like: muzzle flash, smoke, trails, impacts (weapon_fx.gd)
var flashes: Array = []  # [pos, radius, time_left]
var allies: Array = []   # combat drones and deployed turrets: {id, kind, pos, vel, hp, max, cool, aim, order, sel, ph}
var charges: Array = []  # thrown explosive charges: {pos, vel, t}
var mines: Array = []    # land mines: {pos, arm (s until armed), dmg}
var smokes: Array = []   # smoke clouds: [pos, radius, time_left]

## enemies cannot aim at anything inside a smoke cloud unless they are inside it too
func smoked(target: Vector2, shooter: Vector2) -> bool:
	for c in smokes:
		if target.distance_to(c[0]) < c[1] and shooter.distance_to(c[0]) > c[1]:
			return true
	# a brush fire's smoke bank between them
	var b = _brush()
	return b != null and b.is_line_occluded_by_smoke(shooter, target)

func _brush():
	return main.events.brush if main.events != null else null

## how each kind of enemy reacts to brush fire (one stateless FireReactionAI per kind, built on first use)
var _fire_ais := {}
func _fire_ai(kind: String) -> FireReactionAI:
	var b = _brush()
	if b == null:
		return null
	if not _fire_ais.has(kind):
		var a := FireReactionAI.new(FireReactionAI.AgentType.DRONE if kind == "drone" else FireReactionAI.AgentType.GROUND_VEHICLE, b)
		match kind:
			"rammer":   # built to plough through: rams wide bands and sits out more heat
				a.can_ram_through_fire = true
				a.max_ram_width = 10.0
				a.heat_tolerance = 0.6
			"scout":    # light and skittish: never crosses, bolts early, loves the smoke
				a.heat_tolerance = 0.3
				a.safe_standoff_distance = 10.0
			"gunner":   # holds off and shoots across
				a.safe_standoff_distance = 10.0
			"drone":
				pass
			_:          # the common buggy (and the big ones): punches through a thin line of flames
				a.can_ram_through_fire = true
				a.max_ram_width = 5.0
		_fire_ais[kind] = a
	return _fire_ais[kind]
var ally_id := 0
var t := 0.0
var rng := RandomNumberGenerator.new()

# ---------------- levels ----------------
static func level_of(dps: float, ehp: float) -> int:
	return maxi(1, int(round(sqrt(maxf(0.0, dps) * maxf(1.0, ehp)) / 7.0)))

func player_level() -> int:
	var dps := 0.0
	var ehp := 0.0
	for p in main.parts + main.welds:
		var wd: Dictionary = Parts.def(p.t).get("weapon", {})
		if not wd.is_empty():
			dps += wd.dmg * float(wd.get("volley", 1)) / wd.cool
		if p.has("a"):
			if Parts.live_weld(p):
				ehp += maxf(0.0, p.get("hp_left", Parts.def(p.t).hp))   # weld parts are hull too: they soak hits
			continue
		ehp += 40.0 if Parts.def(p.t).role == "cockpit" else maxf(0.0, p.get("hp_left", Parts.def(p.t).hp))
	return level_of(dps * 0.8, ehp * 0.35)

static func outpost_level(o: Dictionary) -> int:
	var dps: float = (1.1 + o.cap * 0.8 + o.rcap * 1.6) * 1.5
	var ehp: float = maxf(0.0, o.hp) + o.cap * 12.0 + o.rcap * 16.0
	return level_of(dps, ehp)

## green / yellow / orange / red relative to the player's level
func rel_color(lv: int) -> Color:
	var r: float = float(lv) / maxf(1.0, player_level())
	return Color("6fe06f") if r < 0.75 else Color("e0d040") if r < 1.25 else Color("ff9a40") if r < 1.75 else Color("ff4030")

const RoadLog = preload("res://scripts/road_log.gd")

# ---------------- outposts ----------------
## outposts are camps on the surface at random distances apart (0.5-2.4 km, seeded); outpost k's distance along the world
var _ox: Array = []
func outpost_x(k: int) -> float:
	while _ox.size() <= k:
		var i := _ox.size()
		# exponential gaps (a Poisson scatter): camps sometimes cluster, sometimes leave long empty country
		var u: float = minf(Wrecks.h1(i, 651), 0.97)
		_ox.append((260.0 + Wrecks.h1(0, 650) * 300.0) if i == 0 else float(_ox[i - 1]) + 600.0 - log(1.0 - u) * 1600.0)   # about 2.2 km apart on average
	return float(_ox[k])

func outpost_for(k: int) -> Dictionary:
	var x: float = outpost_x(k)
	var kd: float = x / 300.0   # toughness follows distance (as when an outpost stood every 300 m)
	if absf(x - RoadLog.END_X) < 260.0:
		x = RoadLog.END_X - 260.0 - Wrecks.h1(k, 502) * 60.0   # the terminus itself is safe ground
	var mult: float = 0.55 if k == 0 else 0.55 + Wrecks.h1(k, 620) * 0.65 + kd * 0.04
	# variants: a fortress (big garrison, tough walls, rich spoils) or a supply depot (thin guard, crates of loot)
	var variant := ""
	if k > 3:
		var vh := Wrecks.h1(k, 640)
		variant = "fortress" if vh < 0.12 else ("depot" if vh < 0.27 else "")
		if absf(x) > 10000.0 and Wrecks.h1(k, 641) < 0.22:
			variant = "stronghold"   # the far road's raider strongholds: walls, two towers, gun nests, hunter drones
	if variant == "stronghold":
		mult *= 2.6
	elif variant == "fortress":
		mult *= 1.8
	elif variant == "depot":
		mult *= 0.75
	var hp: float = round((120.0 + kd * 35.0) * mult * difficulty())
	return {"k": k, "x": x, "gy": sim.surface_height(x), "hidden": false, "leash": LEASH,   # ("hidden" kept for old saves' readers)
		"alert_r": 30.0 if k == 0 else ALERT, "hp": hp, "max": hp, "dead": false, "prod_t": 3.0, "rprod_t": 5.0,
		# the first outpost is the player's first fight: one drone at a time and no buggies rolling out
		"cool": 1.0, "aim": -1.6, "garrison": [], "cap": 1 if k == 0 else clampi(int(round((2.0 + kd / 1.5) * mult)), 1, 8),
		"rcap": 0 if k == 0 else clampi(int(round((1.0 + kd / 2.0) * mult * 0.8)), 0, 4), "warned": false, "alerted": false, "mult": mult,
		"variant": variant, "loot_mult": 2.5 if variant == "depot" else (2.4 if variant == "stronghold" else (1.6 if variant == "fortress" else 1.0))}

## outposts sit at fixed places along the route, created 400 m ahead of the player
func ensure_outposts(x: float) -> void:
	var k1 := 0
	while outpost_x(k1 + 1) < x + 400.0:
		k1 += 1
	if k1 <= _outpost_k_done:
		return   # nothing new ahead (the check below walks every outpost, so skip it on most frames)
	var have := {}
	for o in outposts:
		have[o.k] = true
	for k in range(0, k1 + 1):
		if not have.has(k):
			outposts.append(outpost_for(k))
	_outpost_k_done = k1

func hit_outpost(o: Dictionary, dmg: float) -> void:
	if o.dead:
		return
	o.hp -= dmg
	o.alerted = true
	if o.hp <= 0.0:
		o.dead = true
		main.road_log.count("outposts")
		if o.variant == "fortress" or o.variant == "stronghold":
			main.road_log.count("fortresses")
		revenge_t = rng.randf_range(60.0, 150.0)   # the raiders won't forget it
		explode(Vector2(o.x, o.gy + 2.0), 2.4, {"pdmg": 0.0, "no_outpost": true})
		var g: int = int(round((1 + int(o.k / 3)) * o.mult * 0.5))
		var fe: int = int(round((8 + o.k * 3) * o.mult * 0.5))
		var cu: int = int(round((4 + o.k * 2) * o.mult * 0.5))
		main.econ.add_cargo({"scrap_plate": fe, "copper_wire": cu, "bolts": cu, "gold_ore": g})
		main.research.add(Research.OUTPOST_RP)
		var w: Dictionary = main.wrecks.make_wreck(o.x + 3.0, "outpost", 2 + int(round(o.mult * 1.5 * float(o.get("loot_mult", 1.0)))))
		main.wrecks.list.append(w)
		main.hud.toast("Outpost destroyed! +%d scrap plate, +%d copper wire, +%d bolts, +%d gold ore, +%d research" % [fe, cu, cu, g, int(Research.OUTPOST_RP)])
		for d in o.garrison:
			d.home = null
			d.flee = true   # their outpost is gone: they break off (and are cleared once out of sight)
		for r in raiders:
			if r.home == o:
				r.home = null

func _update_outposts(dt: float, ref: Vector2) -> void:
	ensure_outposts(ref.x)
	for o in outposts:
		if o.dead or building():
			continue
		var dist: float = absf(ref.x - o.x)
		var d2: float = dist
		if not o.warned and ref.x < o.x and o.x - ref.x < 130.0:
			o.warned = true
			main.hud.toast("Raider outpost LV %d detected %d m ahead" % [outpost_level(o), int(o.x - ref.x)])
		if d2 < o.alert_r and not o.alerted:
			o.alerted = true
			main.hud.toast("Outpost alerted: drones launching!")
		o.garrison = o.garrison.filter(func(d): return d.hp > 0.0 and drones.has(d))
		if o.alerted and o.rcap > 0 and dist < LEASH + 20.0:
			o.rprod_t -= dt
			var mine: int = raiders.filter(func(r): return r.home == o).size()
			if o.rprod_t <= 0.0 and mine < o.rcap:
				o.rprod_t = 18.0
				spawn_raider(o.x + (4.0 if ref.x < o.x else -4.0), o)   # out of the far side of the outpost, not under the rig
				main.hud.toast("Raider buggy rolling out!")
		if o.alerted and d2 < o.leash + 20.0:
			o.prod_t -= dt
			if o.prod_t <= 0.0 and o.garrison.size() < o.cap:
				o.prod_t = maxf(6.0, 14.0 - o.k)
				var r := rng.randf()
				var type := "gunship" if o.k >= 2 and r < 0.25 else "bomber" if o.k >= 1 and r < 0.5 else "scout"
				if o.x > 8000.0 and rng.randf() < (0.6 if o.variant == "stronghold" else 0.35):
					type = "hunter"   # past ~8 km outposts launch fast hunter drones as well
				var d := make_drone(type, Vector2(o.x - 1.0, o.gy + 4.0))
				d.home = o
				d.slot = o.garrison.size() * 1.7
				drones.append(d)
				o.garrison.append(d)
		# outpost gun
		o.cool -= dt
		var gun := Vector2(o.x - 0.9, o.gy + (1.35 if WorldArt.tex("outpost", "gun_nest") != null else 3.7))   # the painted nest gun sits low
		var tref: Vector2 = _nearest_cand(gun, ref, Vector2.ZERO)[0]
		if gun.distance_to(tref) < 20.0:   # inside the starter MG's 22 m, so a rig can answer it
			o.aim = (tref - gun).angle()
			if o.cool <= 0.0 and o.alerted:
				o.cool = 0.9
				var a: float = o.aim + (rng.randf() - 0.5) * 0.08 * _storm_spread()
				_shoot(gun + Vector2.from_angle(a), Vector2.from_angle(a) * 24.0, 1.5, false, 1.0)

## enemies pick the nearest of the player/rig and allied units
func _nearest_cand(p: Vector2, ref: Vector2, ref_vel: Vector2) -> Array:
	var best := [ref, ref_vel]
	var bd: float = p.distance_to(ref)
	for a in allies:
		var ap: Vector2 = a.pos + (Vector2(0, 0.5) if a.kind == "turret" else Vector2.ZERO)
		var d: float = p.distance_to(ap)
		if d < bd:
			bd = d
			best = [ap, a.vel]
	return best

# ---------------- allied units ----------------
func make_ally(kind: String, at: Vector2) -> Dictionary:
	ally_id += 1
	var hp: float = 30.0 if kind == "turret" else 12.0
	var a := {"id": ally_id, "kind": kind, "pos": at, "vel": Vector2.ZERO, "hp": hp, "max": hp, "cool": 0.0, "aim": 0.0,
		"order": {"type": "escort"}, "sel": false, "ph": rng.randf() * 6.0}
	allies.append(a)
	return a

func nearest_enemy(p: Vector2, rng_m: float) -> Dictionary:
	var best := {}
	var bd := rng_m
	for q in _targets():
		var d: float = q.pos.distance_to(p)
		if d < bd:
			bd = d
			best = q
	return best

func _alive(e) -> bool:
	return e != null and e.hp > 0.0 and not e.get("dead", false) and (drones.has(e) or raiders.has(e) or outposts.has(e) or (main.get("wildlife") != null and main.wildlife.animals.has(e)))

func _aim_pt(e: Dictionary) -> Vector2:
	if e.has("type"):
		return e.pos
	if e.has("id") and e.has("wheels"):
		return e.pos + Vector2(0, 0.3)
	return Vector2(e.x, e.gy + 3.0)

func _update_allies(dt: float, rig: Vector2) -> void:
	var esc: Array = allies.filter(func(a): return a.kind == "drone" and a.order.type == "escort")
	for a in allies:
		a.cool -= dt
		a.ph += dt
		if a.kind == "drone":
			var o: Dictionary = a.order
			if o.type == "attack" and not _alive(o.get("target")):
				a.order = {"type": "escort"}
				o = a.order
			var tgt: Vector2
			if o.type == "escort":
				var i: int = esc.find(a)
				var n: int = maxi(1, esc.size())
				tgt = rig + Vector2((i - (n - 1) / 2.0) * 2.4 + sin(a.ph * 0.8) * 0.8, 4.0 + sin(a.ph * 1.3) * 0.5)
			elif o.type == "move":
				tgt = o.at + Vector2(sin(a.ph * 0.7) * 1.2, sin(a.ph * 1.1) * 0.6)
			else:
				tgt = _aim_pt(o.target) + Vector2(sin(a.ph * 0.6) * 6.0, 5.0)
			a.vel += (tgt - a.pos).clamp(Vector2(-6, -6), Vector2(6, 6)) * dt * 2.6 - a.vel * dt * 1.4
			_fly_move(a, dt, 0.35)
			var e = o.target if o.type == "attack" else null
			var ep: Vector2
			if e != null:
				ep = _aim_pt(e)
			else:
				var ne := nearest_enemy(a.pos, 16.0)
				if not ne.is_empty():
					ep = ne.pos
					e = ne.ref
			if e != null and a.cool <= 0.0 and a.pos.distance_to(ep) < 18.0:
				a.cool = 0.4
				var ang: float = (ep - a.pos).angle() + (rng.randf() - 0.5) * 0.06
				a.aim = ang
				_shoot(a.pos + Vector2(0, -0.1), Vector2.from_angle(ang) * 30.0, 0.9, true, 1.0)
		else:
			var gun: Vector2 = a.pos + Vector2(0, 0.6)
			var ne := nearest_enemy(gun, 21.0)
			if not ne.is_empty():
				a.aim = (ne.pos - gun).angle()
				if a.cool <= 0.0:
					a.cool = 0.3
					_shoot(gun + Vector2.from_angle(a.aim) * 0.6, Vector2.from_angle(a.aim) * 32.0, 1.0, true, 1.0)
	for i in range(allies.size() - 1, -1, -1):
		if allies[i].hp <= 0.0:
			flashes.append([allies[i].pos, 0.7, 0.35])
			main.hud.toast(("Turret" if allies[i].kind == "turret" else "Combat drone") + " lost")
			allies.remove_at(i)

## thrown charges bounce along the ground and go off after their fuse
func throw_charge(from: Vector2, at: Vector2) -> void:
	var d: Vector2 = at - from
	var sp: float = minf(11.0, d.length() * 2.2 + 3.0)
	var n: Vector2 = d.normalized() if d.length() > 0.01 else Vector2.RIGHT
	charges.append({"pos": from + Vector2(0, 0.4) + n * 0.5, "vel": n * sp + Vector2(0, 2), "t": 2.4})

func _update_charges(dt: float) -> void:
	for c in charges:
		c.t -= dt
		c.vel.y -= 9.8 * dt
		var np: Vector2 = c.pos + c.vel * dt
		if sim.is_solid(np):
			if sim.is_solid(Vector2(c.pos.x, np.y)):
				c.vel.y = -c.vel.y * 0.3
				c.vel.x *= 0.6
			if sim.is_solid(Vector2(np.x, c.pos.y)):
				c.vel.x = -c.vel.x * 0.3
		else:
			c.pos = np
		if c.t <= 0.0:
			explode(c.pos, 2.1)
	charges = charges.filter(func(c): return c.t > 0.0)

func _update_mines(dt: float) -> void:
	for m in mines:
		m.arm -= dt
		if m.arm > 0.0:
			continue
		for r in raiders:
			if r.pos.distance_to(m.pos) < 1.3:
				r.hp -= m.dmg
				m["boom"] = true
		if m.get("boom", false):
			explode(m.pos, 1.6, {"pdmg": 4.0})
	mines = mines.filter(func(m): return not m.get("boom", false))
	for c in smokes:
		c[2] -= dt
	smokes = smokes.filter(func(c): return c[2] > 0.0)

# ---------------- enemy drones ----------------
func make_drone(type: String, at: Vector2) -> Dictionary:
	var T: Dictionary = DRONE_T[type]
	return {"type": type, "pos": at, "vel": Vector2.ZERO, "hp": T.hp * difficulty(), "max": T.hp * difficulty(), "cool": 2.0 + rng.randf(), "ph": rng.randf() * 6.0,
		"burst": 0, "bt": 0.0, "jink": 0.0, "j": Vector2.ZERO, "home": null, "slot": 0.0, "flee": false}

## flight that respects the ground: climb when terrain is ahead or below, bounce off walls
func _fly_move(e: Dictionary, dt: float, r: float) -> void:
	var p: Vector2 = e.pos
	var v: Vector2 = e.vel
	if sim.is_solid(p + v * 0.55) or sim.is_solid(Vector2(p.x + v.x * 0.55, p.y - r - 0.2)):
		v.y += 16.0 * dt
	var nx: float = p.x + v.x * dt
	if sim.is_solid(Vector2(nx + signf(v.x if v.x != 0.0 else 1.0) * r, p.y)):
		v.x *= -0.25
		nx = p.x
	var ny: float = p.y + v.y * dt
	if sim.is_solid(Vector2(nx, ny + signf(v.y if v.y != 0.0 else 1.0) * r)):
		v.y = absf(v.y) * 0.25 if v.y < 0.0 else -absf(v.y) * 0.25
		ny = p.y
	e.pos = Vector2(nx, ny)
	e.vel = v

func _update_drones(dt: float, ref: Vector2, ref_vel: Vector2) -> void:
	var ref0 := ref
	var refv0 := ref_vel
	for d in drones:
		var cand := _nearest_cand(d.pos, ref0, refv0)
		ref = cand[0]
		ref_vel = cand[1]
		var T: Dictionary = DRONE_T[d.type]
		d.ph += dt
		d.jink -= dt
		if d.jink <= 0.0:
			d.jink = 0.6 + rng.randf() * 1.2
			d.j = Vector2((rng.randf() - 0.5) * 6.0, (rng.randf() - 0.5) * 3.0)
		var home = d.home if d.home != null and not d.home.dead else null
		var patrol: bool = home != null and Vector2(home.x, home.gy).distance_to(ref) > home.leash
		var tgt: Vector2
		if patrol:
			tgt = Vector2(home.x + sin(d.ph * 0.4 + d.slot) * 10.0, home.gy + 8.0 + sin(d.ph * 0.9) * 1.5)
		else:
			var sweep: float = sin(d.ph * 0.5) * 9.0 if T.has("bomber") else sin(d.ph * 0.7) * 7.0
			tgt = Vector2(ref.x + ref_vel.x * 0.8 + sweep + d.j.x, maxf(ref.y, sim.surface_height(ref.x)) + T.alt + sin(d.ph * 1.3) * 1.5 + d.j.y)
		# brush fire ahead or below: climb above the flames and their heat
		var frd := _fire_ai("drone")
		if frd != null:
			var react: Dictionary = frd.update_reaction(dt, d.pos, (tgt - d.pos).normalized(), ref)
			d["fire_state"] = react.tactical_state
			if react.tactical_state == "CLIMB_OVER_FIRE" or react.tactical_state == "EVADE_HEAT":
				tgt.y = maxf(tgt.y, sim.surface_height(d.pos.x) + frd.fire.max_flame_height + 5.0)
		var acc: float = 2.2 * T.spd
		var dv: Vector2 = (tgt - d.pos).clamp(Vector2(-7, -7), Vector2(7, 7)) * dt * acc - d.vel * dt * 0.9
		d.vel += dv
		_fly_move(d, dt, 0.45 * T.size)
		d.cool -= dt
		d.bt -= dt
		if patrol:
			continue
		# you're hiding on foot (and you're its target): it can't see you to shoot or bomb; after a short search it
		# gives up and flies off, like the raiders do
		if main.mode == "foot" and bool(main.get("hiding")) and cand[0] == ref0:
			if float(main.hide_t) > 3.0 + float(int(d.get("slot", 0)) % 3) and not d.flee:
				d.flee = true
			if not d.flee:
				continue
		if d.flee:
			d.vel += Vector2(signf(d.pos.x - ref.x) * dt * 6.0, dt * 2.0)
			continue
		var dd: float = d.pos.distance_to(ref)
		if T.has("bomber"):
			if d.cool <= 0.0 and absf(d.pos.x - ref.x - ref_vel.x * 0.35) < 1.6:
				d.cool = T.cool
				if not building():
					bullets.append({"pos": d.pos + Vector2(0, -0.4), "vel": Vector2(d.vel.x * 0.6, -1.0), "life": 6.0, "own": false, "bomb": true, "dmg": 0.0})
		else:
			if d.cool <= 0.0 and dd < 22.0:
				d.cool = T.cool + rng.randf() * 0.6
				d.burst = T.get("burst", 1)
			if d.burst > 0 and d.bt <= 0.0:
				d.burst -= 1
				d.bt = 0.11
				var lead: float = dd / 22.0
				var aim: Vector2 = ref + ref_vel * lead + Vector2(0, 0.2)
				var a: float = (aim - d.pos).angle() + (rng.randf() - 0.5) * 0.07 * _storm_spread()
				_shoot(d.pos + Vector2(0, -0.2), Vector2.from_angle(a) * 22.0, 2.0, false, T.dmg)
	for i in range(drones.size() - 1, -1, -1):
		var d: Dictionary = drones[i]
		var far_x: float = absf(d.pos.x - ref0.x)
		if d.hp > 0.0 and (far_x > 250.0 or (d.flee and far_x > 120.0)):
			if d.home != null and d.home.has("garrison"):
				d.home.garrison.erase(d)
			drones.remove_at(i)   # a patrol left far behind: its outpost can launch a fresh one if the rig comes back
			continue
		if d.hp <= 0.0:
			var T: Dictionary = DRONE_T[d.type]
			flashes.append([d.pos, 0.8 * T.size, 0.35])
			main.econ.add_cargo({"scrap_metal": T.loot[0] * 2, "copper_wire": T.loot[1]})
			main.hud.toast("%s down: +%d scrap metal%s" % [{"scout": "Drone", "gunship": "Gunship", "bomber": "Bomber", "hunter": "Hunter"}.get(d.type, "Drone"), T.loot[0] * 2, ", +%d copper wire" % T.loot[1] if T.loot[1] > 0 else ""])
			drones.remove_at(i)

# ---------------- raider buggies ----------------
# ---------------- random encounters ----------------
## Most fighting comes from encounters rolled at random while the rig travels: a raider squad, a drone flight, or
## (past 2.5 km, now and then) a warlord. Their size follows the rig's combat level and how far it has come; the
## gap between them is random (about 45-140 s at the default frequency). The start is quiet ground.
var _enc_t := 70.0
var _night_warned := false
var revenge_t := -1.0   # seconds until a revenge squad comes for the rig (after razing one of their camps)
var survivors: Array = []   # {x, ally}: distress-flare sites waiting for the rig

func _update_survivors(ref: Vector2) -> void:
	for sv in survivors.duplicate():
		if absf(ref.x - float(sv.x)) < 8.0:
			survivors.erase(sv)
			if sv.ally:
				make_ally("drone", Vector2(sv.x, sim.surface_height(sv.x) + 3.0))
				main.hud.toast("The survivors thank you: one of them joins with a combat drone", 5.0)
			else:
				main.hud.toast("The survivors share what they salvaged: help yourself to their rig", 5.0)
		elif absf(ref.x - float(sv.x)) > 400.0:
			survivors.erase(sv)
var _behind_warned := false
func _encounters(dt: float, ref: Vector2, ref_vel: Vector2) -> void:
	var rate: float = GameTune.g("encounter_rate")
	if rate <= 0.0 or absf(ref.x) < 250.0 or main.get("autotest"):
		return
	if revenge_t > 0.0:
		revenge_t -= dt
		if revenge_t <= 0.0:
			revenge_t = -1.0
			_revenge(ref, ref_vel)
	var dark: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	if dark > 0.6 and not _night_warned:
		_night_warned = true
		main.hud.toast("Night falls: raiders and hunting packs roam more after dark", 5.0)
	elif dark < 0.3:
		_night_warned = false
	# behind the frontier (land already passed) the raiders and beasts pick it over: trouble comes more often there
	var behind: float = main.frontier.danger(ref.x) if main.get("frontier") != null else 0.0
	if behind > 0.2 and not _behind_warned:
		_behind_warned = true
		main.hud.toast("Back over old ground: raiders and beasts pick over the land you've passed. Keep your guns handy", 6.0)
	elif behind <= 0.0:
		_behind_warned = false
	_enc_t -= dt * (1.0 if ref_vel.length() > 1.0 or behind > 0.0 else 0.35) * (1.0 + 0.6 * dark) * (1.0 + 1.5 * behind)   # mostly while on the move, more at night
	if _enc_t > 0.0:
		return
	# progression: the farther out and the stronger the rig, the more often trouble finds it (up to about twice as often)
	var prog: float = clampf(absf(ref.x) / 12000.0 + float(player_level()) / 30.0 + behind * 0.4, 0.0, 1.6)
	# random gaps (an exponential scatter) averaging three to four minutes on the road: long quiet drives, and now and
	# then trouble close on trouble's heels
	_enc_t = (40.0 - log(1.0 - minf(rng.randf(), 0.985)) * 170.0) / rate / (1.0 + prog)
	if raiders.size() + drones.size() > 9:
		return
	var r := rng.randf()
	# warlords are rare bosses rolled like anything else; the odds grow with distance and the rig's level
	var boss_p: float = clampf(0.04 + absf(ref.x) / 60000.0 + float(player_level()) * 0.004, 0.04, 0.16)
	if (absf(ref.x) > 2500.0 or (player_level() >= 6 and absf(ref.x) > 1500.0)) and r < boss_p and not raiders.any(func(q): return q.has("boss")):
		_spawn_encounter("warlord", ref, ref_vel)
		return
	_spawn_encounter(_roll_encounter(absf(ref.x)), ref, ref_vel)

## what turns up: a weighted roll, the heavier kinds opening up with distance (metres east)
const ENCOUNTERS := [
	# kind, weight, from (m)
	["raiders", 36.0, 0.0], ["drones", 22.0, 0.0], ["scouts", 12.0, 0.0], ["survivors", 6.0, 500.0], ["trader", 7.0, 300.0], ["caravan_raid", 5.0, 1500.0], ["scavengers", 6.0, 400.0],
	["rammers", 8.0, 1000.0], ["ambush", 7.0, 2000.0], ["convoy", 8.0, 3000.0], ["swarm", 6.0, 4000.0], ["titan", 1.5, 25000.0],
]
func _enc_weight(e: Array) -> float:
	var w: float = float(e[1])
	if e[0] == "trader" and main.get("mobile_base") != null and main.mobile_base.get("ok", false):
		w *= 3.0   # caravans seek out a mobile base
	if e[0] in ["raiders", "scouts", "rammers", "ambush"] and main.get("darkness") != null and float(main.darkness) > 0.6:
		w *= 1.5   # raiders like the dark
	if e[0] == "titan" and raiders.any(func(q): return q.has("titan")):
		w = 0.0    # one Titan at a time
	return w

func _roll_encounter(dist: float) -> String:
	var total := 0.0
	for e in ENCOUNTERS:
		if dist >= float(e[2]):
			total += _enc_weight(e)
	var u: float = rng.randf() * total
	for e in ENCOUNTERS:
		if dist < float(e[2]):
			continue
		u -= _enc_weight(e)
		if u <= 0.0:
			return String(e[0])
	return "raiders"

## a raider squad's mix: mostly regulars, with scouts, and gun trucks and rammers further out
func _squad_kind(dist: float) -> String:
	var u := rng.randf()
	if dist > 2000.0 and u < 0.15:
		return "gunner"
	if dist > 1000.0 and u < 0.22:
		return "rammer"
	if u < 0.42:
		return "scout"
	return "raider"

## a bigger squad, out for revenge, from behind
func _revenge(ref: Vector2, ref_vel: Vector2) -> void:
	var side: float = -signf(ref_vel.x) if absf(ref_vel.x) > 1.0 else -1.0
	var x: float = ref.x + side * rng.randf_range(50.0, 65.0)
	var n: int = clampi(encounter_n(ref) + 2, 3, 8)
	for k in n:
		spawn_raider(x + side * k * 3.5, null, 1.0, "gunner" if k == 0 else _squad_kind(absf(ref.x)))
	main.hud.toast("REVENGE! %d raiders are hunting you for the camp you razed" % n, 6.0)

## the early road is gentler: raider fire does half damage in the first 600 m, full damage from 2.5 km on
static func early_ease(x: float) -> float:
	return lerpf(0.5, 1.0, clampf((absf(x) - 600.0) / 1900.0, 0.0, 1.0))

## how many in an encounter at the rig's level and distance
func encounter_n(ref: Vector2) -> int:
	var n: float = (1.0 + player_level() * 0.25 + absf(ref.x) / 5000.0) * GameTune.g("encounter_size") * rng.randf_range(0.7, 1.3)
	return clampi(int(round(n)), 1, 7)

func _spawn_encounter(kind: String, ref: Vector2, ref_vel: Vector2) -> void:
	var side: float = 1.0 if rng.randf() < 0.7 else -1.0
	if absf(ref_vel.x) > 1.0:
		side *= signf(ref_vel.x)
	var x: float = ref.x + side * rng.randf_range(45.0, 60.0)
	var n := encounter_n(ref)
	match kind:
		"raiders":
			for k in n:
				spawn_raider(x + side * k * 3.5, null, 1.0, _squad_kind(absf(ref.x)))
			main.hud.toast("Raiders inbound %s! (%d)" % ["ahead" if side * (1.0 if ref_vel.x >= 0.0 else -1.0) > 0.0 else "behind", n], 4.0)
		"scouts":
			for k in clampi(n, 2, 5):
				spawn_raider(x + side * k * 3.0, null, 1.0, "scout")
			main.hud.toast("Scout bikes circling! They hit and run", 4.0)
		"rammers":
			for k in clampi(n - 1, 1, 4):
				spawn_raider(x + side * k * 4.0, null, 1.0, "rammer")
			main.hud.toast("RAMMERS! Spiked quads coming straight at you", 4.0)
		"convoy":
			# a gun truck with escorts, coming down the road from ahead
			var cx: float = ref.x + signf(ref_vel.x if absf(ref_vel.x) > 1.0 else 1.0) * rng.randf_range(70.0, 90.0)
			var cs: float = signf(cx - ref.x)
			spawn_raider(cx, null, 1.0, "gunner")
			for k in clampi(n, 2, 5):
				spawn_raider(cx + cs * (5.0 + k * 3.8), null, 1.0, "scout" if k % 2 == 1 else "raider")
			main.hud.toast("A raider CONVOY on the road ahead: a gun truck and %d escorts" % clampi(n, 2, 5), 5.0)
		"ambush":
			# they wait on the highest ground ahead, engines off, until the rig comes within 30 m
			var fwd: float = signf(ref_vel.x) if absf(ref_vel.x) > 1.0 else 1.0
			var best: float = ref.x + fwd * 90.0
			var bh := -1e9
			for k in 13:
				var px: float = ref.x + fwd * (70.0 + k * 5.0)
				var h: float = sim.surface_height(px)
				if h > bh:
					bh = h
					best = px
			for k in clampi(n, 2, 5):
				var q := spawn_raider(best + fwd * k * 3.2, null, 1.0, _squad_kind(absf(ref.x)))
				q["ambush"] = true
		"swarm":
			for k in clampi(n * 2, 5, 10):
				drones.append(make_drone("scout", Vector2(x + side * k * 1.4, sim.surface_height(x) + 7.0 + (k % 3) * 1.5)))
			main.hud.toast("DRONE SWARM! A cloud of scouts", 4.0)
		"titan":
			# the end-game boss: a land-fortress on wheels with a watchtower and gun nests on its back, launching drones
			var tw := spawn_raider(x + side * 10.0, null, 2.4, "gunner")
			tw.hp = 2200.0 * difficulty() * (1.0 + absf(ref.x) / 60000.0)
			tw.max = tw.hp
			tw["boss"] = 12
			tw["titan"] = true
			tw["launch"] = 8.0
			main.hud.toast("A raider TITAN rolls out: a fortress on wheels. Its guns and drones will take everything you have.", 8.0)
		"caravan_raid":
			# a caravan ahead is under attack: drive the raiders off before they burn it
			var fwd2: float = signf(ref_vel.x) if absf(ref_vel.x) > 1.0 else 1.0
			var cv: Dictionary = main.trade.spawn_caravan(ref.x + fwd2 * rng.randf_range(70.0, 90.0))
			cv.raid = true
			for k in clampi(n, 2, 4):
				var q := spawn_raider(float(cv.x) + (k - 1.5) * 4.0 + 6.0 * signf(k - 1.5), null, 1.0, _squad_kind(absf(ref.x)))
				q["besiege"] = int(cv.id)
			main.hud.toast("A caravan is under attack %d m ahead! Drive the raiders off before they burn it." % int(absf(float(cv.x) - ref.x)), 6.0)
		"scavengers":
			# raider scavengers race the rig to a wreck ahead: they strip it if they get there first
			var fwd3: float = signf(ref_vel.x) if absf(ref_vel.x) > 1.0 else 1.0
			var target := {}
			for w in main.wrecks.list:
				if w.kind in ["field", "cache"] and Wrecks.has_loot(w) and (w.x - ref.x) * fwd3 > 30.0 and (w.x - ref.x) * fwd3 < 160.0:
					if target.is_empty() or absf(w.x - ref.x) < absf(target.x - ref.x):
						target = w
			if target.is_empty():
				_spawn_encounter("scouts", ref, ref_vel)
				return
			for k in 2:
				var q := spawn_raider(float(target.x) + fwd3 * (35.0 + k * 4.0), null, 1.0, "scout")
				q["scavenge"] = target
				q["strip"] = 0.0
			main.hud.toast("Scavengers are racing you to a wreck %d m ahead!" % int(absf(target.x - ref.x)), 5.0)
		"trader":
			# friendly: a trader caravan pulls over on the road ahead
			var fwd: float = signf(ref_vel.x) if absf(ref_vel.x) > 1.0 else 1.0
			main.trade.spawn_caravan(ref.x + fwd * rng.randf_range(55.0, 75.0))
		"survivors":
			# friendly: a distress flare ahead; their wrecked rig holds salvage, and sometimes one joins you
			var fwd: float = signf(ref_vel.x) if absf(ref_vel.x) > 1.0 else 1.0
			var sx: float = ref.x + fwd * rng.randf_range(60.0, 80.0)
			main.wrecks.list.append(main.wrecks.make_wreck(sx, "cache", 2 + rng.randi_range(0, 2)))
			survivors.append({"x": sx, "ally": rng.randf() < 0.5})
			main.hud.toast("A distress flare %d m ahead: survivors by a wrecked rig" % int(absf(sx - ref.x)), 5.0)
		"drones":
			for k in n:
				var r := rng.randf()
				var type := "hunter" if absf(ref.x) > 8000.0 and r < 0.35 else ("gunship" if r < 0.5 and absf(ref.x) > 1500.0 else ("bomber" if r < 0.7 else "scout"))
				drones.append(make_drone(type, Vector2(x + side * k * 2.0, sim.surface_height(x) + 9.0 + k)))
			main.hud.toast("Drone flight incoming! (%d)" % n, 4.0)
		"warlord":
			var i := clampi(int(absf(ref.x) / 5000.0 + float(player_level()) / 12.0), 0, 12)
			var w := spawn_raider(x, null, WARLORD_SIZE)
			w.hp = warlord_hp(i) * difficulty()
			w.max = w.hp
			w["boss"] = i
			main.hud.toast("A raider WARLORD is hunting you! Armour up, it hits hard.", 6.0)

## developer tools: spawn an encounter now, or clear every enemy
func dev_encounter(kind: String) -> void:
	var st: Dictionary = main.sim.vehicle_state()
	_spawn_encounter(kind, st.com, st.vel)

func dev_clear() -> void:
	for r in raiders.duplicate():
		kill_raider(r, false)
	drones.clear()
	bullets.clear()

## a warlord comes out to meet the rig as it nears each warlord site (retired: warlords are random encounters now)
func _ensure_warlords(ref: Vector2) -> void:
	var n: int = WARLORD_X.size() + maxi(0, int((ref.x - 20000.0) / 5000.0) + 1)
	for i in n:
		var wx := warlord_x(i)
		if warlords_spawned.has(i) or ref.x < wx - 140.0 or ref.x > wx + 60.0:
			continue
		warlords_spawned[i] = true
		var r := spawn_raider(wx + 40.0, null)
		r.hp = warlord_hp(i) * difficulty()
		r.max = r.hp
		r["boss"] = i
		main.hud.toast("A raider WARLORD blocks the road ahead! Armour up, it hits hard.", 6.0)

const WARLORD_SIZE := 1.4   # a warlord's battle wagon: a bigger buggy in the sim, so its drawn wheels are its real ones
## raider kinds: size (sim buggy scale), hp and speed multipliers, painted body group, gun (0 = none, else damage
## multiplier), shots per volley, range; scouts circle at range and run when hurt, rammers charge through the rig,
## gun trucks hold off and fire bursts
const RAIDER_KIND := {
	"raider": {"size": 1.0, "hp": 1.0, "spd": 1.0, "look": "car", "gun": 1.0, "shots": 2, "range": 18.0},
	"scout": {"size": 0.85, "hp": 0.6, "spd": 1.5, "look": "bike", "gun": 0.8, "shots": 1, "range": 16.0},
	"rammer": {"size": 0.95, "hp": 1.3, "spd": 1.35, "look": "quad", "gun": 0.0, "shots": 0, "range": 0.0},
	"gunner": {"size": 1.15, "hp": 2.2, "spd": 0.7, "look": "truck", "gun": 1.6, "shots": 3, "range": 24.0},
}
func spawn_raider(x: float, home, size := 1.0, kind := "raider") -> Dictionary:
	var K: Dictionary = RAIDER_KIND.get(kind, RAIDER_KIND.raider)
	if size == 1.0:
		size = float(K.size)
	# never spawn inside or under the rig (or you on foot): a buggy that appears there is invisible behind the rig and
	# throws it about when the two bodies push apart. Move it clear, away from the rig
	for p in [main.sim.vehicle_state().get("pos", null), main.sim.player_state().get("pos", null)]:
		if p is Vector2 and absf(x - p.x) < 7.0 + 2.0 * size:
			x = p.x + (7.0 + 2.0 * size) * (1.0 if x >= p.x else -1.0)
	var gy: float = sim.ground_below(x, sim.surface_height(x) + 8.0, 30.0)
	var id: int = sim.spawn_raider(Vector2(x, gy + 1.05 * size), size)
	var hp: float = RAIDER_HP * float(K.hp) * difficulty()
	var r := {"id": id, "hp": hp, "max": hp, "home": home, "cool": 1.5, "aim": 0.0, "dir": -1.0, "flee": false,
		"pos": Vector2(x, gy + 1.05 * size), "vel": Vector2.ZERO, "angle": 0.0, "wheels": [], "size": size, "kind": kind, "ram_cool": 0.0}
	raiders.append(r)
	return r

func kill_raider(r: Dictionary, loot: bool) -> void:
	sim.remove_raider(r.id)
	raiders.erase(r)
	# a siege or a caravan raid is won by beating the raiders, not by waiting for them to drive out of range
	if loot and int(r.get("besiege_city", -1)) >= 0 and main.get("city") != null:
		main.city.siege_kills += 1
	if loot and int(r.get("besiege", -1)) >= 0:
		for cv in main.trade.caravans:
			if int(cv.id) == int(r.besiege):
				cv["kills"] = int(cv.get("kills", 0)) + 1
	if loot and r.has("titan"):
		main.road_log.count("titans")
		for k in 3:
			main.wrecks.list.append(main.wrecks.make_wreck(r.pos.x + (k - 1) * 4.0, "warlord", 10))
		main.hud.toast("THE TITAN FALLS! Its hull is a treasure trove of salvage.", 8.0)
	if loot and r.has("boss"):
		_enc_t = maxf(_enc_t, 180.0)   # with their warlord (or titan) gone the raiders regroup: the road goes quiet a while
		revenge_t = -1.0
	if loot and r.has("boss") and not r.has("titan"):
		main.road_log.count("warlords")
		var ww: Dictionary = main.wrecks.make_wreck(r.pos.x, "warlord", 8 + int(r.boss) * 3)
		# the first warlord carries a drone bay: otherwise one only drops (rarely) past 5 km, and the drone goal stalls
		if int(main.road_log.counts.get("dock_given", 0)) == 0 and not main.research.known.has("drone_dock_s"):
			ww.parts.append({"t": "drone_dock_s", "stars": 1})
			main.road_log.count("dock_given")
		main.wrecks.list.append(ww)
		main.hud.toast("WARLORD destroyed! Its war rig is full of salvage.", 6.0)
	if loot and r.has("boss"):
		flashes.append([r.pos, 2.0, 0.5])
		return   # a boss is counted and paid once, as a boss (not a raider too)
	if loot and (r.has("loot_mats") or r.has("loot_parts")):
		var w: Dictionary = main.wrecks.make_wreck(r.pos.x, "raider", 1)
		for k in r.get("loot_mats", {}):
			w.mats[k] = int(w.mats.get(k, 0)) + int(r.loot_mats[k])
		w.parts.append_array(r.get("loot_parts", []))
		main.wrecks.list.append(w)
		main.hud.toast("The stolen salvage spills from the scavenger's wreck")
	if loot:
		main.road_log.count("raiders")
		# beaten, the buggy explodes, sits and burns, or its crew bails and leaves it (weights: data/loot/sources.csv)
		var lk: Dictionary = raider_look_of(r)   # the wreck keeps its look: a car stays that car, a truck that truck
		# bikes and quads are painted with their rider on: nothing to abandon or leave burning, they always blow up
		var fate: String = "explode" if String(lk.get("g", "")) in ["bike", "quad"] or String(r.get("kind", "")) in ["scout", "rammer"] else Derelicts.raider_fate(rng.randf())
		match fate:
			"burn":
				flashes.append([r.pos, 0.8, 0.3])
				main.wrecks.list.append(Derelicts.make(main.wrecks, r.pos.x, "burning", "raider", 0.5, lk))
				main.hud.toast("Raider %s knocked out: it's burning (strip it once the fire dies)" % Derelicts.noun(lk))
			"abandon":
				main.wrecks.list.append(Derelicts.make(main.wrecks, r.pos.x, "abandoned", "raider", 0.65, lk))
				main.hud.toast("The raiders bailed out and ran: their %s is yours (on foot: E takes it over, hold F strips it)" % Derelicts.noun(lk), 5.0)
			_:
				flashes.append([r.pos, 2.0, 0.5])
				sim.explode(r.pos, 3.0, 18.0)
				if main.sfx != null:
					main.sfx.play_at("boom", r.pos, main.cam_m(), 0.8, 0.08)
				main.hud.toast("Raider buggy exploded: wreck left to salvage")
				main.wrecks.list.append(main.wrecks.make_wreck(r.pos.x, "raider", 1 + rng.randi_range(0, 1)))

## a buggy charging in fast: the recorded approach, started so its loudest (3.2 s in) lands as the buggy reaches you
## (or the rig). Once per run; it can charge again once it has backed off 30 m
func _drive_by(r: Dictionary, me: Vector2) -> void:
	var dx: float = r.pos.x - me.x
	var closing: float = -signf(dx) * float(r.vel.x)
	if r.get("passed", false):
		if absf(dx) > 30.0:
			r.erase("passed")
		return
	if closing > 5.0 and absf(dx) < 40.0 and absf(dx) / closing < 3.2 and absf(r.pos.y - me.y) < 14.0 and main.sfx != null:
		r["passed"] = true
		main.sfx.play("driveby", 0.85 * clampf(1.0 - absf(r.pos.y - me.y) / 18.0, 0.3, 1.0), 1.5)

func _update_raiders(dt: float, ref: Vector2) -> void:
	var states := {}
	for s in sim.raider_states():
		states[s.id] = s
	var ref0 := ref
	for r in raiders.duplicate():
		ref = _nearest_cand(r.pos, ref0, Vector2.ZERO)[0]
		if states.has(r.id):
			var s: Dictionary = states[r.id]
			r.pos = s.pos
			r.vel = s.vel
			r.angle = s.angle
			r.wheels = s.wheels
		if r.hp <= 0.0:
			kill_raider(r, true)
			continue
		_drive_by(r, ref0)
		if absf(r.pos.x - ref.x) > 220.0 or r.pos.y < -50.0:

			kill_raider(r, false)
			continue
		if float(r.get("stun", 0.0)) > 0.0:
			r["stun"] = float(r.stun) - dt                   # knocked out by an EMP: no drive, no fire
			sim.set_raider_drive(r.id, 0.0)
			continue
		var kind: String = String(r.get("kind", "raider"))
		var K: Dictionary = RAIDER_KIND.get(kind, RAIDER_KIND.raider)
		# you've hidden on foot: after a short search they lose you and drive off
		var lost_you: bool = main.mode == "foot" and bool(main.get("hiding"))
		if lost_you and float(main.hide_t) > 3.0 + float(r.id % 4) and not r.flee:
			r.flee = true
		# an ambush waits on its ridge, engines off, until the rig comes close
		if r.get("ambush", false):
			sim.set_raider_drive(r.id, 0.0)
			if absf(r.pos.x - ref.x) < 30.0:
				for q in raiders:
					q.erase("ambush")
				main.hud.toast("AMBUSH! Raiders roll down off the ridge", 4.0)
			continue
		var home = r.home if r.home != null and not r.home.dead else null
		var patrol: bool = home != null and absf(ref.x - home.x) > LEASH
		var side: float = signf(r.pos.x - ref.x) if r.pos.x != ref.x else 1.0
		if kind == "scout" and r.hp < r.max * 0.5:
			r.flee = true                                         # scouts break off once hurt
		var goal: float
		var siege: Array = []
		if int(r.get("besiege", -1)) >= 0:
			siege = main.trade.caravans.filter(func(cv): return int(cv.id) == int(r.besiege) and cv.raid)
		var scav = r.get("scavenge")
		if scav != null and not Wrecks.has_loot(scav):
			r.erase("scavenge")
			scav = null
		if scav != null and not r.flee:
			goal = float(scav.x)
			if absf(r.pos.x - float(scav.x)) < 2.5:
				r.strip = float(r.get("strip", 0.0)) + dt
				if r.strip > 6.0:
					# stripped: the loot rides away with them
					r["loot_mats"] = scav.mats.duplicate()
					r["loot_parts"] = scav.parts.duplicate()
					scav.mats = {}
					scav.parts = []
					r.erase("scavenge")
					r.flee = true
					main.hud.toast("The scavengers stripped the wreck! Catch them to get it back", 4.0)
		elif not siege.is_empty() and absf(r.pos.x - ref.x) > 35.0:
			goal = float(siege[0].x) + sin(t * 0.7 + r.id) * 6.0   # harrying the caravan
		elif int(r.get("besiege_city", -1)) >= 0 and main.get("city") != null and absf(r.pos.x - ref.x) > 35.0:
			goal = main.city.city_x(int(r.besiege_city)) + sin(t * 0.4 + r.id * 1.7) * MobileCity.LEN * 0.4   # swarming along the city
		elif r.flee:
			goal = r.pos.x + side * 60.0
		elif patrol:
			goal = home.x + sin(t * 0.3 + r.id) * 6.0
		elif kind == "scout":
			goal = ref.x + side * (13.0 + sin(t * 0.8 + r.id) * 5.0)   # circles at range, darting in and out
		elif kind == "rammer":
			goal = ref.x - side * 6.0                               # straight through the rig
		elif kind == "gunner":
			goal = ref.x + side * 15.0                              # holds off where its guns reach
		else:
			goal = ref.x + side * 8.0
		var dx: float = goal - r.pos.x
		var drive: float = signf(dx) if absf(dx) > 1.2 else 0.0
		if drive != 0.0:
			r.dir = drive
		# brush fire in the way, or smoke to hide in
		var fr := _fire_ai(kind)
		if fr != null:
			fr.seek_cover = bool(r.flee)
			var react: Dictionary = fr.update_reaction(dt, r.pos, Vector2(drive, 0), ref)
			r["fire_state"] = react.tactical_state
			r["concealed"] = react.is_concealed
			if react.tactical_state != "NORMAL":
				drive = clampf(float(react.move_dir.x) * float(react.throttle_multiplier), -1.5, 1.5)
		sim.set_raider_drive(r.id, drive * float(K.spd))
		r.cool -= dt
		# a rammer hits the rig when it closes fast: damage where it strikes, a shove, and a dent in itself
		r.ram_cool = float(r.get("ram_cool", 0.0)) - dt
		if kind == "rammer" and r.ram_cool <= 0.0 and r.pos.distance_to(ref) < 2.4 and absf(r.vel.x) > 3.5 and not building():
			r.ram_cool = 1.6
			main.damage_radius(ref.lerp(r.pos, 0.4), 1.6, 5.0 * float(r.size) * difficulty())
			sim.explode(r.pos, 2.0, 22.0)
			r.hp -= 4.0
			flashes.append([ref.lerp(r.pos, 0.5), 0.7, 0.25])
		if r.has("titan"):
			r.launch = float(r.get("launch", 8.0)) - dt
			if r.launch <= 0.0 and drones.size() < 8:
				r.launch = 9.0 + rng.randf() * 4.0
				drones.append(make_drone("gunship" if rng.randf() < 0.6 else "hunter", r.pos + Vector2(0, 5.0)))
		var gun: Vector2 = r.pos + Vector2(0, 0.75 * float(r.size))
		var boss: bool = r.has("boss")
		var reach: float = 18.0 if boss else float(K.range)
		if not patrol and not r.flee and not lost_you and reach > 0.0 and gun.distance_to(ref) < reach:
			r.aim = (ref - gun).angle()
			if r.cool <= 0.0:
				r.cool = (1.6 if boss else (1.8 if kind == "gunner" else 1.0)) + rng.randf() * 0.5
				var dmg: float = 2.5 if boss else float(K.gun)
				for k in (7 if r.has("titan") else (4 if boss else int(K.shots))):
					var a: float = r.aim + (rng.randf() - 0.5) * (0.18 if boss else 0.12) * _storm_spread()
					_shoot(gun + Vector2.from_angle(a) * 0.5, Vector2.from_angle(a) * 22.0, 1.4, false, dmg)

# ---------------- raider bands ----------------
## bands roam the world on their own, engage when they spot you and retreat when beaten (prototype logic)
var bands: Array = []
var band_next_x := 480.0

static func band_level(b: Dictionary) -> int:
	return level_of((b.n * 1.6 + b.nd * 0.8) * 1.5, b.n * 16.0 + b.nd * 10.0)

func ensure_bands(x: float) -> void:
	while false and band_next_x < x + 900.0:
		var k: int = bands.size()
		var tgt: float = player_level() * ((0.55 + Wrecks.h1(k, 801) * 0.3) if k == 0 else (0.45 + Wrecks.h1(k, 801) * 1.0))
		var n := 1
		while n < 6 and band_level({"n": n + 1, "nd": int(round((n + 1) * 0.4))}) <= tgt:
			n += 1
		var nd: int = int(round(n * 0.4 * (0.5 + Wrecks.h1(k, 802))))
		bands.append({"id": k, "x": band_next_x, "a": band_next_x - 140.0, "b": band_next_x + 180.0, "dir": -1.0 if Wrecks.h1(k, 803) < 0.5 else 1.0,
			"spd": 2.0 + Wrecks.h1(k, 804) * 2.0, "n": mini(6, n), "nd": mini(5, nd), "state": "roam", "members": [], "start": 0, "fleeing": false})
		band_next_x += 380.0 + Wrecks.h1(k, 805) * 520.0

func _update_bands(dt: float, ref: Vector2) -> void:
	ensure_bands(ref.x)
	for b in bands:
		if b.state == "dead":
			continue
		if b.state == "roam":
			b.x += b.dir * b.spd * dt
			if b.x < b.a or b.x > b.b:
				b.dir *= -1.0
			if absf(b.x - ref.x) < 60.0 and b.n + b.nd > 0:
				b.state = "engaged"
				b.members = []
				b.start = b.n + b.nd
				var side: float = signf(b.x - ref.x) if b.x != ref.x else 1.0
				var sx: float = ref.x + side * maxf(45.0, absf(b.x - ref.x))
				for i in b.n:
					var r := spawn_raider(sx + side * i * 3.2, null)
					r["band"] = b
					b.members.append(r)
				for i in b.nd:
					var d := make_drone("bomber" if i % 3 == 2 else "scout", Vector2(sx + side * i * 2.0, sim.surface_height(sx) + 9.0 + i))
					d["band"] = b
					drones.append(d)
					b.members.append(d)
				main.hud.toast("Raider band spotted: LV %d (%d buggies, %d drones)" % [band_level(b), b.n, b.nd])
		elif b.state == "engaged":
			b.members = b.members.filter(func(m): return raiders.has(m) or drones.has(m))
			var alive: int = b.members.size()
			if alive == 0:
				b.state = "dead"
				main.hud.toast("Raider band wiped out")
				continue
			if not b.fleeing and float(alive) / b.start < 0.45:
				b.fleeing = true
				for m in b.members:
					m.flee = true
				main.hud.toast("Raiders are retreating!")
			if b.members.all(func(m): return absf(m.pos.x - ref.x) > 110.0):
				b.n = b.members.filter(func(m): return raiders.has(m)).size()
				b.nd = b.members.size() - b.n
				for m in b.members:
					if raiders.has(m):
						kill_raider(m, false)
					else:
						drones.erase(m)
				b.members = []
				b.state = "roam"
				b.fleeing = false
				b.x = ref.x + (signf(b.x - ref.x) if b.x != ref.x else 1.0) * 130.0

# ---------------- rig weapons ----------------
func _targets() -> Array:
	var out := []
	for d in drones:
		out.append({"pos": d.pos, "ref": d, "vel": d.vel})
	for r in raiders:
		out.append({"pos": r.pos + Vector2(0, 0.3), "ref": r, "vel": r.vel})
	for o in outposts:
		if not o.dead and outpost_known(o):
			out.append({"pos": Vector2(o.x, o.gy + 3.0), "ref": o})
	if main.get("wildlife") != null:
		out.append_array(main.wildlife.targets())   # animals that attack are fair game
	return out

var autofire := false   # the weapon panel's AUTO switch: armed guns pick targets and fire on their own
var gun_preview: Array = []   # [muzzle, velocity, seconds]: the arc the first manual gun's rounds will fly

## one round from the gun's belt, loading a new belt from cargo as needed; false when it is out of ammo
func _take_round(p: Dictionary, W: Dictionary) -> bool:
	if W.ammo == "":
		return true
	if p.get("rounds", 0) <= 0:
		if main.econ.cargo.get(W.ammo, 0) <= 0:
			if not p.get("dry", false):
				p["dry"] = true
				main.hud.toast("%s out of ammo (%s)" % [Parts.def(p.t).name, Catalog.item_name(W.ammo)])
			return false
		main.econ.cargo[W.ammo] -= 1
		p["rounds"] = W.rounds
		p["dry"] = false
	p.rounds -= 1
	return true

## after a shot: the gun's cooldown. Volley weapons (rockets) wait only `gap` between the rockets of a volley,
## then the full cooldown once the last one is away. p.vl counts the rockets still to fly.
func _rearm(p: Dictionary, W: Dictionary) -> void:
	var n: int = int(W.get("volley", 1))
	if n <= 1:
		p.cool = W.cool
		return
	if int(p.get("vl", 0)) <= 0:
		p["vl"] = n
	p.vl = int(p.vl) - 1
	p.cool = float(W.gap) if p.vl > 0 else W.cool

func _update_weapons(dt: float, st: Dictionary) -> void:
	if st.is_empty():
		return
	var targets := _targets()
	# the guns are yours: from the cab they follow the mouse and fire while the left button is held (automated test
	# runs keep the old self-aiming gunners). Off the controls they hold their fire.
	var manual: bool = not main.testing
	var cursor: Vector2 = main.mouse_world()
	var trigger: bool = manual and main.mode == "drive" and not main.cmd_on and main.world_held(MOUSE_BUTTON_LEFT) 		and main.get_viewport().gui_get_hovered_control() == null
	gun_preview = []
	for p in main.parts + main.welds:
		var W: Dictionary = Parts.def(p.t).get("weapon", {})
		if W.is_empty():
			continue
		var piv: Array = Parts.gun_pivot(p)
		var tw: Vector2 = st.pos + Vector2(piv[0]).rotated(st.angle)   # the turret pivot; shots leave from the muzzle
		p["cool"] = p.get("cool", 0.0) - dt
		p["flash"] = p.get("flash", 0.0) - dt
		if manual and main.mode != "drive":
			continue
		# autofire (the AUTO switch on the weapon panel): the armed guns pick their own targets and fire, no trigger
		if manual and not (autofire and bool(p.get("armed", true))):
			var ma: float = (cursor - tw).angle()
			p["aim"] = ma - st.angle
			var arcs_m: bool = not W.has("homing") and WeaponFx.lobbed(String(p.t))
			if gun_preview.is_empty() and arcs_m:
				gun_preview = [tw + Vector2.from_angle(ma) * float(piv[1]), Vector2.from_angle(ma) * float(W.spd) + Vector2(st.get("vel", Vector2.ZERO)), minf(float(W.life), 1.5)]
			var mid_volley: bool = int(p.get("vl", 0)) > 0   # a volley, once started, flies all its rockets
			if not (trigger or mid_volley) or p.cool > 0.0 or not bool(p.get("armed", true)) or not _take_round(p, W):   # safe guns hold their fire
				continue
			_rearm(p, W)
			var hb = null
			if W.has("homing"):
				var hd := 1e9
				for q in targets:
					if q.pos.distance_to(cursor) < hd:
						hd = q.pos.distance_to(cursor)
						hb = q.ref
			var lk_m := WeaponFx.look_for(String(p.t))
			var mz: Vector2 = tw + Vector2.from_angle(ma) * float(piv[1])
			bullets.append({"pos": mz, "vel": Vector2.from_angle(ma) * W.spd + Vector2(st.get("vel", Vector2.ZERO)), "life": W.life, "own": true,
				"dmg": W.dmg, "big": W.has("big"), "target": hb, "spd": W.spd, "grav": arcs_m, "look": lk_m})
			fx.fire(lk_m, mz, Vector2.from_angle(ma), Vector2(st.get("vel", Vector2.ZERO)))
			p.flash = 0.1 if W.has("big") else 0.05
			continue
		var best = null
		var bd: float = W.range
		for q in targets:
			var dd: float = q.pos.distance_to(tw)
			if dd < bd:
				bd = dd
				best = q
		if best == null:
			continue
		# lead the target: aim where it will be when the shot gets there (drones jink, buggies drive)
		var aim_at: Vector2 = best.pos
		if best.has("vel") and not W.has("homing"):
			var tv: Vector2 = best.vel - st.get("vel", Vector2.ZERO)
			for it in 2:
				aim_at = best.pos + tv * (tw.distance_to(aim_at) / maxf(1.0, W.spd))
		# lobbed rounds fly an arc, so the barrel is laid for the drop over the range (bullets, beams and missiles aim straight)
		var arcs: bool = not W.has("homing") and WeaponFx.lobbed(String(p.t))
		var a: float = Parts.ballistic_angle(tw, aim_at, float(W.spd)) if arcs else (aim_at - tw).angle()
		p["aim"] = a - st.angle
		if p.cool <= 0.0:
			# ammunition: each catalog ammo item is good for `rounds` shots
			if W.ammo != "" and p.get("rounds", 0) <= 0:
				if main.econ.cargo.get(W.ammo, 0) <= 0:
					if not p.get("dry", false):
						p["dry"] = true
						main.hud.toast("%s out of ammo (%s)" % [Parts.def(p.t).name, Catalog.item_name(W.ammo)])
					continue
				main.econ.cargo[W.ammo] -= 1
				p["rounds"] = W.rounds
				p["dry"] = false
			if W.ammo != "":
				p.rounds -= 1
			_rearm(p, W)
			# missiles launch upward and home in
			var a2: float = Vector2(0.4 if cos(a) > 0.0 else -0.4, 1.0).angle() if W.has("homing") else a
			var b := {"pos": tw + Vector2.from_angle(a2) * float(piv[1]), "vel": Vector2.from_angle(a2) * W.spd + Vector2(st.get("vel", Vector2.ZERO)), "life": W.life, "own": true, "dmg": W.dmg,
				"big": W.has("big"), "target": best.ref if W.has("homing") else null, "spd": W.spd, "grav": arcs, "look": WeaponFx.look_for(String(p.t))}
			bullets.append(b)
			fx.fire(String(b.look), b.pos, Vector2.from_angle(a2), Vector2(st.get("vel", Vector2.ZERO)))
			p.flash = 0.1 if W.has("big") else 0.05

# ---------------- bullets and explosions ----------------
func _shoot(at: Vector2, vel: Vector2, life: float, own: bool, dmg: float, look := "") -> void:
	if not own and building():
		return   # no attacks while the player builds
	if not own and smoked(at + vel.normalized() * 18.0, at) and smoked(main.ref_pos, at):
		return
	if look == "":
		look = ("autocannon" if dmg > 1.5 else "tracer") if own else ("enemy_big" if dmg > 1.5 else "enemy")
	fx.fire(look, at, vel, Vector2.ZERO, own)
	if not own:
		dmg *= GameTune.g("enemy_dmg") * early_ease(at.x)
		# raiders shoot from bouncing buggies and drones: a scatter round their aim (wider on the early road)
		var spread: float = deg_to_rad(lerpf(7.0, 3.5, clampf(absf(at.x) / 3000.0, 0.0, 1.0)))
		vel = vel.rotated(rng.randf_range(-spread, spread))
	# bullets fly straight (only lobbed weapons and dropped bombs fall)
	bullets.append({"pos": at, "vel": vel, "life": life, "own": own, "dmg": dmg, "big": dmg > 1.0, "target": null, "grav": false, "look": look})

func _update_bullets(dt: float) -> void:
	if fx.combat == null:
		fx.combat = self
	for b in bullets:
		fx.trail(b, dt)
		var tg = b.get("target")
		if tg != null and tg.hp > 0.0:
			var tp: Vector2 = tg.pos if tg.has("pos") else Vector2(tg.x, tg.gy + 3.0)
			b.vel += ((tp - b.pos).normalized() * b.spd - b.vel) * dt * 3.5
		if b.get("bomb", false) or (b.get("grav", false) and b.get("target") == null):
			b.vel.y -= 9.8 * dt   # lobbed rounds and bombs fall: a true ballistic arc
		for s in 3:
			if b.life <= 0.0:
				break
			b.pos += b.vel * dt / 3.0
			if b.get("bomb", false):
				if sim.is_solid(b.pos) or main.rig_part_at(b.pos) >= 0 or main.player_hit_test(b.pos):
					explode(b.pos, 1.1, {"pdmg": 4.0, "enemy": true})
					b["hit"] = "none"
					b.life = 0.0
				break
			if sim.is_solid(b.pos):
				# (a bullet leaves the ground as it is: pocking it let a stream of fire tunnel through hills; only blasts dig)
				b["hit"] = "ground"
				b.life = 0.0
				break
			if b.own:
				_own_hit(b)
			else:
				_enemy_hit(b)
		b.life -= dt
		if b.life <= 0.0 and String(b.get("hit", "air")) != "none":
			fx.impact(b, b.pos, String(b.get("hit", "air")))
	bullets = bullets.filter(func(b): return b.life > 0.0)

func _own_hit(b: Dictionary) -> void:
	for o in outposts:
		if not o.dead and absf(b.pos.x - o.x) < 2.6 and b.pos.y > o.gy - 0.3 and b.pos.y < o.gy + 5.2:
			hit_outpost(o, b.dmg)
			b["hit"] = "metal"
			b.life = 0.0
			return
	for r in raiders:
		if r.pos.distance_to(b.pos - Vector2(0, 0.2)) < 1.1 * float(r.get("size", 1.0)):
			r.hp -= b.dmg
			b["hit"] = "metal"
			b.life = 0.0
			return
	if b.own and main.get("wildlife") != null and main.wildlife.hit(b.pos, b.dmg):
		b["hit"] = "flesh"
		b.life = 0.0
		return
	for d in drones:
		if d.pos.distance_to(b.pos) < (0.9 if b.target != null else 0.7):
			d.hp -= b.dmg
			b["hit"] = "metal"
			b.life = 0.0
			return

func _enemy_hit(b: Dictionary) -> void:
	for a in allies:
		var off: Vector2 = Vector2(0, 0.5) if a.kind == "turret" else Vector2.ZERO
		if (a.pos + off).distance_to(b.pos) < (0.8 if a.kind == "turret" else 0.55):
			a.hp -= b.dmg
			b["hit"] = "metal"
			b.life = 0.0
			return
	var ds: Dictionary = sim.drone_state()
	if not ds.is_empty() and ds.pos.distance_to(b.pos) < 0.45:
		main.drone.batt = maxf(0.0, main.drone.batt - 12.0)
		b["hit"] = "metal"
		b.life = 0.0
		return
	if main.player_hit_test(b.pos):
		main.hit_player(9.0 * b.dmg)
		b["hit"] = "flesh"
		b.life = 0.0
		return
	var wk: int = main.weld_hit(b.pos)
	if wk >= 0:
		main.damage_weld(wk, b.dmg)
		b["hit"] = "metal"
		b.life = 0.0
		return
	var i: int = main.rig_part_at(b.pos)
	if i >= 0:
		main.damage_part(i, b.dmg)
		b["hit"] = "metal"
		b.life = 0.0

func explode(at: Vector2, R: float, o: Dictionary = {}) -> void:
	if main.sfx != null:
		main.sfx.play_at("boom", at, main.cam_m(), clampf(R / 2.5, 0.4, 1.0), 0.08)
	sim.crater(at, R, R * 0.4, 4.0)   # a bowl in the ground; a second blast on it doesn't dig it deeper
	if main.vehicle_view != null and absf(main.sim.surface_height(at.x) - at.y) < R:
		main.vehicle_view.blast_dust(at, R)   # dust thrown up out of the ground
	sim.explode(at, R, 300.0)
	flashes.append([at, R, 0.4])
	main.damage_radius(at, R * 1.3, o.get("pdmg", 10.0))
	if main.get("wildlife") != null:
		main.wildlife.blast(at, R, 12.0)
	var pp: Dictionary = sim.player_state()
	if not pp.is_empty() and pp.pos.distance_to(at) < R * 1.4 and not bool(main.get("hiding")):   # in cover: the wreck takes the blast
		main.hit_player(50.0 * (1.0 - pp.pos.distance_to(at) / (R * 1.4)))
	if o.get("enemy", false):
		return
	for d in drones:
		if d.pos.distance_to(at) < R * 1.6:
			d.hp = 0.0
	if not o.get("no_outpost", false):
		for op in outposts:
			if not op.dead and absf(op.x - at.x) < R + 2.6 and at.y > op.gy - R and at.y < op.gy + 5.0 + R:
				hit_outpost(op, 25.0)
	for r in raiders:
		if r.pos.distance_to(at) < R * 1.6:
			r.hp -= 10.0

# ---------------- frame ----------------
## sandstorms make enemy fire wide
func _storm_spread() -> float:
	if main.get("events") == null:
		return 1.0
	return 1.0 + 2.5 * maxf(main.events.storm, main.events.rain * 0.8 if main.events.blizzard else 0.0)

## a ceasefire while the player builds: nothing new turns up, enemies hold their fire, rammers don't ram, outposts
## don't wake, and shots already in the air fizzle
func building() -> bool:
	return main.mode == "build"

func update(dt: float, ref: Vector2, ref_vel: Vector2, st: Dictionary) -> void:
	t += dt
	if building():
		bullets = bullets.filter(func(b): return b.own)
	else:
		_encounters(dt, ref, ref_vel)
	_update_survivors(ref)
	_update_outposts(dt, ref)
	_update_bands(dt, ref)
	_update_allies(dt, st.get("com", ref))
	_update_charges(dt)
	_update_mines(dt)
	_update_weapons(dt, st)
	_update_drones(dt, ref, ref_vel)
	_update_raiders(dt, ref)
	_update_bullets(dt)
	fx.step(dt)
	for f in flashes:
		f[2] -= dt
	flashes = flashes.filter(func(f): return f[2] > 0.0)
	queue_redraw()

func _draw_gun_preview() -> void:
	if gun_preview.size() < 3:
		return
	var p: Vector2 = gun_preview[0]
	var v: Vector2 = gun_preview[1]
	var k := 0
	var tt := 0.0
	while tt < float(gun_preview[2]):
		tt += 0.05
		v.y -= 9.8 * 0.05
		p += v * 0.05
		k += 1
		if k % 2 == 0:
			FastDraw.circle(self, p, 0.05, Color(1.0, 0.85, 0.45, 0.45 * (1.0 - tt / float(gun_preview[2]))))
		if sim.is_solid(p):
			FastDraw.circle(self, p, 0.16, Color(1.0, 0.6, 0.3, 0.6))
			break

func _draw() -> void:
	_draw_gun_preview()
	var _t0 := Time.get_ticks_usec()
	_draw_body()
	var m = Engine.get_main_loop().root.get_node_or_null("Main")
	if m != null and m.has_method("prof_add"):
		m.prof_add("combat_draw", Time.get_ticks_usec() - _t0)

func _draw_body() -> void:
	for o in outposts:
		_draw_outpost(o)
	for r in raiders:
		_draw_raider(r)
	for d in drones:
		_draw_drone(d)
	for a in allies:
		_draw_ally(a)
	for m in mines:
		draw_rect(Rect2(m.pos.x - 0.25, m.pos.y - 0.08, 0.5, 0.14), Color("3a3a2a"))
		FastDraw.circle(self, m.pos + Vector2(0, 0.08), 0.05, Color("ff4030") if m.arm <= 0.0 else Color("6a6a5a"))
	for c in smokes:
		var k: float = clampf(c[2] / 3.0, 0.0, 1.0)
		for j in 6:
			FastDraw.circle(self, c[0] + Vector2(cos(j * 1.05 + t * 0.2), sin(j * 1.3)) * c[1] * 0.45, c[1] * 0.55, Color(0.75, 0.75, 0.72, 0.22 * k))
	for c in charges:
		FastDraw.circle(self, c.pos, 0.13, Color("3a2a22"))
		if int(c.t * 8.0) % 2 == 0:
			FastDraw.circle(self, c.pos + Vector2(0, 0.12), 0.05, Color("ff4030"))
	if main.vehicle_view != null:
		fx.draw(self, bullets, main.vehicle_view._puff_texture())
	for f in flashes:
		var k: float = f[2] / 0.4
		FastDraw.circle(self, f[0], f[1] * (1.4 - k * 0.5), Color(1, 0.7, 0.3, 0.6 * k))
		FastDraw.circle(self, f[0], f[1] * 0.6 * (1.4 - k * 0.5), Color(1, 1, 0.8, 0.7 * k))

func _bar(at: Vector2, w: float, frac: float, col: Color) -> void:
	draw_rect(Rect2(at.x - w / 2, at.y, w, 0.16), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at.x - w / 2, at.y, w * clampf(frac, 0, 1), 0.16), col)

func outpost_known(_o: Dictionary) -> bool:
	return true   # outposts all stand on the surface now (the underground ones are gone)

## an outpost's painted layout, picked once from its index: [piece, x offset m, flip]; fortresses get a gate and more
## wall, depots more fuel and stores, and only camps that launch drones have a pad
func _outpost_look(o: Dictionary) -> Array:
	if o.has("look"):
		return o.look
	var k: int = int(o.k)
	var hh := func(n: int) -> float: return Wrecks.h1(k, 1300 + n)
	var L := [["barricade", -9.5, false], ["wall", -6.8, false], ["watchtower", -3.6, false], ["gun_nest", -0.9, false], ["shack", 2.4, hh.call(1) < 0.5]]
	L.append(["radar", 6.0, false] if hh.call(2) < 0.55 else ["antenna", 6.0, false])
	L.append(["banner", 8.6, false])
	if int(o.cap) > 2:
		L.append(["drone_pad", 4.4, false])
	if o.variant == "depot" or hh.call(3) < 0.35:
		L.append(["fuel_tanks", 10.8, false])
	if o.variant == "depot" or hh.call(4) < 0.35:
		L.append(["generator", -12.0, false])
	if o.variant == "fortress" or o.variant == "stronghold":
		L.append_array([["gate", -12.4, false], ["wall", 11.2, true], ["gun_nest", 13.6, true]])
	if o.variant == "stronghold":
		L.append_array([["watchtower", 15.8, true], ["wall", -15.0, false], ["barricade", -17.6, false], ["gun_nest", -14.0, false], ["banner", 18.4, false], ["fuel_tanks", 20.6, false]])
	# draw back to front: tall things first so the low ones stand in front of them
	L.sort_custom(func(a, b): return WorldArt.height("outpost", a[0]) > WorldArt.height("outpost", b[0]))
	o["look"] = L
	return L

func _draw_outpost(o: Dictionary) -> void:
	if not outpost_known(o):
		return
	var x: float = o.x
	var y: float = o.gy
	if WorldArt.tex("outpost", "shack") != null:
		# painted camp: each structure stands on the ground under it (sunk a little so its dirt mound beds in)
		var tint: Color = Color(0.32, 0.28, 0.26) if o.dead else Color.WHITE
		for e in _outpost_look(o):
			var px: float = x + float(e[1])
			WorldArt.draw(self, "outpost", String(e[0]), Vector2(px, sim.surface_height(px) - 0.12), -1.0, bool(e[2]), tint)
		if o.dead:
			return
		# the nest gun tracks the rig; the watchtower's window glows when the camp is alerted
		var gun := Vector2(x - 0.9, sim.surface_height(x - 0.9) + 1.35)
		draw_line(gun, gun + Vector2.from_angle(o.aim) * 1.2, INK, 0.16)
		FastDraw.circle(self, gun, 0.22, Color("3a3634"))
		if o.alerted:
			var wx: float = x - 3.6
			FastDraw.circle(self, Vector2(wx, sim.surface_height(wx) + 5.2), 0.5, Color(1.0, 0.55, 0.2, 0.35 + 0.25 * sin(t * 6.0)))
		_bar(Vector2(x, y + 7.2), 4.0, o.hp / o.max, Color("ff5040"))
		return
	var dark := Color("2a2220") if o.dead else Color("4a3a32")
	draw_colored_polygon(PackedVector2Array([Vector2(x - 2.6, y - 0.4), Vector2(x + 2.6, y - 0.4), Vector2(x + 2.2, y + 1.6), Vector2(x - 2.2, y + 1.6)]), dark)
	if o.dead:
		draw_line(Vector2(x - 1.2, y + 1.6), Vector2(x - 0.3, y + 2.6), INK, 0.12)
		return
	draw_rect(Rect2(x - 1.4, y + 1.6, 1.2, 2.6), Color("5a4438"))
	draw_rect(Rect2(x - 1.6, y + 4.2, 1.6, 0.4), Color("3a2e28"))
	for i in 3:
		draw_rect(Rect2(x - 2.0 + i * 1.4, y + 0.5, 0.5, 0.35), Color("ff9040") if o.alerted else Color("2a1e18"))
	var gun := Vector2(x - 0.9, y + 3.7)
	draw_line(gun, gun + Vector2.from_angle(o.aim) * 1.1, INK, 0.18)
	FastDraw.circle(self, gun, 0.3, Color("3a3634"))
	draw_line(Vector2(x + 1.6, y + 1.6), Vector2(x + 1.6, y + 4.6), INK, 0.06)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 1.6, y + 4.6), Vector2(x + 2.4, y + 4.35), Vector2(x + 1.6, y + 4.1)]), Color("a01818"))
	_bar(Vector2(x, y + 5.4), 4.0, o.hp / o.max, Color("ff5040"))


# ---------------- painted raiders (art/raiders, raiders.json) ----------------
## raiders are the enemy faction: burnt black metal, rust-red war paint, hazard stripes, spikes and pennants. Each raider
## buggy picks a body (car, truck, quad or bike) from its id; a warlord drives a battle wagon (tractor and trailer).
## Bodies are scaled to the raider's wheelbase and face the way it drives; spiked wheels turn under them (a bike's
## wheels are part of its painting). Drones get a painted drone per type.
const RAIDER_ART := "res://art/raiders/"
var _rart := {}          # group -> [Texture2D]
var _rart_ok := false
var _rfit := {}          # body texture -> [rear arch x, front arch x, wheel-centre y] in its pixels

func _raider_art() -> bool:
	if _rart_ok:
		return not _rart.is_empty()
	_rart_ok = true
	if not FileAccess.file_exists(RAIDER_ART + "raiders.json"):
		return false
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAIDER_ART + "raiders.json"))
	for g in man:
		var list := []
		# bodies whose two wheel arches were measured (ax, ay) are drawn fitted to the real wheels; the rest are left
		# out of a group that has fitted ones, since a fixed layout puts the wheels outside their arches
		var fitted: bool = man[g].any(func(e): return e.has("ax"))
		for e in man[g]:
			var path: String = RAIDER_ART + String(e.file)
			if ResourceLoader.exists(path) and (not fitted or e.has("ax")):
				var tex: Texture2D = load(path)
				list.append(tex)
				if e.has("ax"):
					_rfit[tex] = [float(e.ax[0]), float(e.ax[1]), float(e.ay)]
		if not list.is_empty():
			_rart[g] = list
	return not _rart.is_empty()

## a painted sprite with its bottom-centre at `foot` (in the frame set by draw_set_transform), `w` metres wide
func _sprite(tex: Texture2D, foot: Vector2, w: float, tint := Color.WHITE) -> void:
	var h: float = w * tex.get_height() / tex.get_width()
	draw_texture_rect(tex, Rect2(Vector2(foot.x - w * 0.5, foot.y), Vector2(w, -h)), false, tint)
	return

## which body a raider wears: groups weighted so cars and trucks are the common ones
func _raider_look(r: Dictionary) -> Array:
	var h: int = int(r.id) * 7919 + 13
	var kind: String = String(r.get("kind", "raider"))
	var g: String = String(RAIDER_KIND[kind].look) if kind != "raider" and RAIDER_KIND.has(kind) else ["car", "car", "car", "truck"][absi(h) % 4]
	var list: Array = _rart.get(g, _rart.get("car", []))
	return [g, list[absi(h / 7) % list.size()]] if not list.is_empty() else [g, null]

## a raider's painted body in the current transform (the raider's own frame: x = 0 the wheelbase middle, y = 0 its
## centre) on canvas `c`, `sz` its size, tinted (a burnt-out wreck is darker)
func _raider_body(c: CanvasItem, g: String, tex: Texture2D, sz: float, tint := Color.WHITE) -> Rect2:
	var rect := _raider_rect(g, tex, sz)
	c.draw_texture_rect(tex, rect, false, tint)
	# a negative height flips the picture (the world is y-up) but the rect still runs up from its position
	return Rect2(rect.position, rect.size.abs())

## where a raider's painted body goes in its own frame (a negative height: drawn flipped for the y-up world)
func _raider_rect(g: String, tex: Texture2D, sz: float) -> Rect2:
	var span: float = 1.56 * sz
	var axle_y: float = -0.47 * sz
	var wr: float = 0.38 * sz
	var rect: Rect2
	if _rfit.has(tex):
		# fitted: scale so the painted arches are the real wheelbase apart, and set the arches over the axles
		var fit: Array = _rfit[tex]
		var k: float = span / (fit[1] - fit[0])          # metres per pixel
		var bw2: float = tex.get_width() * k
		var bh: float = tex.get_height() * k
		var cx: float = ((fit[0] + fit[1]) * 0.5) * k     # the wheelbase middle, from the sprite's left edge
		var foot: float = axle_y - (tex.get_height() - fit[2]) * k   # its bottom edge, so the wheel centre is on the axle line
		rect = Rect2(Vector2(-cx, foot), Vector2(bw2, -bh))
	else:
		var wmul: float = {"car": 1.55, "truck": 1.6, "quad": 1.45, "bike": 1.6}.get(g, 1.5)
		var drop: float = {"bike": 0.95, "quad": 0.7}.get(g, 0.55)
		var w: float = span * wmul
		var h: float = w * tex.get_height() / tex.get_width()
		var f := Vector2(0, axle_y - wr * drop)
		rect = Rect2(Vector2(f.x - w * 0.5, f.y), Vector2(w, -h))
	return rect

## what a beaten raider looked like, kept on its wreck (Derelicts) so it stays the same vehicle: body group, the
## painted body's path, the way it faced, its size
func raider_look_of(r: Dictionary) -> Dictionary:
	if r.has("boss") or not _raider_art():
		return {}
	var look: Array = _raider_look(r)
	if look[1] == null:
		return {}
	var face: float = -1.0 if r.vel.x < -0.3 or (absf(r.vel.x) <= 0.3 and r.dir < 0.0) else 1.0
	return {"g": String(look[0]), "tex": String((look[1] as Texture2D).resource_path), "face": face, "size": float(r.get("size", 1.0))}

## the box a still raider's painted body fills in world metres, its centre at `pos` (Derelicts: E, F, fire, labels)
func still_raider_box(look: Dictionary, pos: Vector2) -> Rect2:
	if not _raider_art() or not ResourceLoader.exists(String(look.get("tex", ""))):
		return Rect2()
	var r := _raider_rect(String(look.get("g", "car")), load(String(look.tex)), float(look.get("size", 1.0)))
	r = Rect2(r.position, r.size.abs())
	if float(look.get("face", 1.0)) < 0.0:
		r = Rect2(Vector2(-r.end.x, r.position.y), r.size)
	return Rect2(pos + r.position, r.size)

## a raider's wreck standing still (Derelicts): its painted body level on the ground at `pos` (its centre), on its
## wheels (while it still has some); returns the body's box in world metres
func draw_still_raider(c: CanvasItem, look: Dictionary, pos: Vector2, tint: Color, wheels: bool) -> Rect2:
	if not _raider_art() or not ResourceLoader.exists(String(look.get("tex", ""))):
		return Rect2()
	var tex: Texture2D = load(String(look.tex))
	var g: String = String(look.get("g", "car"))
	var sz: float = float(look.get("size", 1.0))
	var face: float = float(look.get("face", 1.0))
	var wr: float = 0.38 * sz
	if wheels and g != "bike" and _rart.has("wheel"):
		for sx in [-0.5, 0.5]:
			c.draw_set_transform(pos + Vector2(1.56 * sz * sx, -0.47 * sz), 0.0, Vector2.ONE)
			c.draw_texture_rect(_rart.wheel[0], Rect2(Vector2(-wr, -wr), Vector2(wr * 2.0, -wr * 2.0)), false, tint)
	c.draw_set_transform(pos, 0.0, Vector2(face, 1.0))
	var r: Rect2 = _raider_body(c, g, tex, sz, tint)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if face < 0.0:
		r = Rect2(Vector2(-r.end.x, r.position.y), r.size)
	return Rect2(pos + r.position, r.size)

func _draw_painted_raider(r: Dictionary) -> bool:
	if not _raider_art():
		return false
	var boss: bool = r.has("boss")
	var look: Array = ["wagon", null] if boss else _raider_look(r)
	var g: String = look[0]
	# the body is fixed to the chassis: the design wheelbase and the axle line at rest, in the raider's own frame (the
	# wheels move on their springs under it; following the wheels themselves made the body sag, shrink and jitter)
	var sz: float = float(r.get("size", 1.0))
	var span: float = 1.56 * sz
	var axle_y: float = -0.47 * sz
	var face: float = -1.0 if r.vel.x < -0.3 or (absf(r.vel.x) <= 0.3 and r.dir < 0.0) else 1.0
	var wr: float = 0.38 * sz
	# wheels first, behind the body (not for a bike: its wheels are painted on)
	if g != "bike" and _rart.has("wheel"):
		for w in r.wheels:
			draw_set_transform(w.pos, w.angle, Vector2.ONE)
			_sprite(_rart.wheel[0], Vector2(0, -wr), wr * 2.0)
	draw_set_transform(r.pos, r.angle, Vector2(face, 1.0))
	if boss and _rart.has("tractor") and _rart.has("trailer"):
		# battle wagon: the tractor over the front axle, its trailer hitched behind, both on the axle line
		var k: int = int(r.boss)
		var tr: Texture2D = _rart.tractor[k % _rart.tractor.size()]
		var tl: Texture2D = _rart.trailer[k % _rart.trailer.size()]
		var tw: float = span * 0.75
		var lw: float = span * 1.05
		_sprite(tl, Vector2(-span * 0.32, axle_y - wr * 0.55), lw)
		_sprite(tr, Vector2(span * 0.38, axle_y - wr * 0.6), tw)
		if r.has("titan") and WorldArt.tex("outpost", "watchtower") != null:
			# a raider camp welded on top: watchtower, gun nests and banner riding the trailer deck
			# the deck is the trailer sprite's own top (its foot plus its painted height), sunk a little so they bed in
			var deck: float = axle_y - wr * 0.55 + lw * float(tl.get_height()) / float(tl.get_width()) - 0.25
			WorldArt.draw(self, "outpost", "watchtower", Vector2(-span * 0.4, deck), 4.6)
			WorldArt.draw(self, "outpost", "gun_nest", Vector2(-span * 0.05, deck), 1.5)
			WorldArt.draw(self, "outpost", "gun_nest", Vector2(-span * 0.72, deck), 1.5)
			WorldArt.draw(self, "outpost", "banner", Vector2(span * 0.08, deck), 3.0)
	elif look[1] != null:
		_raider_body(self, g, look[1], sz)
	# at night their headlights cut through the dark ahead of them
	var dk: float = float(main.darkness) if main.get("darkness") != null else 0.0
	if dk > 0.3 and g != "wagon":
		var hx: float = span * 0.62
		var hy: float = axle_y + wr * 1.5
		var a: float = 0.32 * (dk - 0.3) / 0.7
		draw_colored_polygon(PackedVector2Array([Vector2(hx, hy + 0.15), Vector2(hx + 11.0, hy + 1.6), Vector2(hx + 11.0, hy - 2.4), Vector2(hx, hy - 0.15)]), Color(1.0, 0.88, 0.55, a))
		FastDraw.circle(self, Vector2(hx, hy), 0.16, Color(1.0, 0.95, 0.75, 0.9 * dk))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var bw: float = 2.8 if boss else 1.6
	if r.hp < r.max or boss:
		_bar(r.pos + Vector2(0, 2.4 if boss else 1.9), bw, r.hp / r.max, Color("ff3020") if boss else Color("ff5040"))
	return true

const DRONE_ART := {"scout": 6, "gunship": 0, "bomber": 4, "hunter": 3}
func _draw_painted_drone(d: Dictionary) -> bool:
	if not _raider_art() or not _rart.has("drone"):
		return false
	var T: Dictionary = DRONE_T[d.type]
	var s: float = T.size
	var list: Array = _rart.drone
	var tex: Texture2D = list[int(DRONE_ART.get(d.type, 0)) % list.size()]
	var face: float = -1.0 if d.get("vel", Vector2.ZERO).x < 0.0 else 1.0
	var bob: float = sin(t * 3.0 + d.ph) * 0.05
	draw_set_transform(d.pos + Vector2(0, bob), 0.0, Vector2(face, 1.0))
	var w: float = 1.25 * s
	var h: float = w * tex.get_height() / tex.get_width()
	_sprite(tex, Vector2(0, -h * 0.5), w)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if d.hp < d.max:
		_bar(d.pos + Vector2(0, 0.5 * s + 0.2), 0.9 * s, d.hp / d.max, Color("ff5040"))
	return true

func _draw_raider(r: Dictionary) -> void:
	if _draw_painted_raider(r):
		return
	if r.has("boss"):
		_draw_warlord(r)
		return
	for w in r.wheels:
		FastDraw.circle(self, w.pos, 0.38, Color("181615"))
		FastDraw.circle(self, w.pos, 0.18, Color("6a6a6a"))
		draw_line(w.pos, w.pos + Vector2.from_angle(w.angle) * 0.3, INK, 0.05)
	draw_set_transform(r.pos, r.angle, Vector2.ONE)
	var body := PackedVector2Array([Vector2(-1, -0.25), Vector2(1, -0.25), Vector2(1.25, 0.05), Vector2(0.3, 0.42), Vector2(-0.95, 0.35)])
	draw_colored_polygon(body, Color("7a3a22"))
	body.append(body[0])
	FastDraw.polyline(self, body, INK, 0.05)
	draw_rect(Rect2(-0.2, 0.4, 0.3, 0.38), Color("5a2a2a"))
	FastDraw.circle(self, Vector2(-0.05, 0.9), 0.13, Color("d0c4a8"))
	draw_line(Vector2(-0.85, 0.35), Vector2(-0.85, 1.5), Color("222222"), 0.04)
	draw_colored_polygon(PackedVector2Array([Vector2(-0.85, 1.5), Vector2(-0.4, 1.4), Vector2(-0.85, 1.28)]), Color("a01818"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var gun: Vector2 = r.pos + Vector2(0, 0.75)
	draw_line(gun, gun + Vector2.from_angle(r.aim) * 0.6, INK, 0.08)
	if r.hp < r.max:
		_bar(r.pos + Vector2(0, 1.7), 1.6, r.hp / r.max, Color("ff5040"))

## the warlord: a raider truck under welded armour plates, a spiked ram, twin guns and a banner
func _draw_warlord(r: Dictionary) -> void:
	var sz: float = float(r.get("size", 1.0))
	for w in r.wheels:
		FastDraw.circle(self, w.pos, 0.38 * sz, Color("141210"))
		FastDraw.circle(self, w.pos, 0.18 * sz, Color("4a4a4a"))
		draw_line(w.pos, w.pos + Vector2.from_angle(w.angle) * 0.32 * sz, INK, 0.07)
	draw_set_transform(r.pos, r.angle, Vector2.ONE)
	var body := PackedVector2Array([Vector2(-1.5, -0.3), Vector2(1.5, -0.3), Vector2(1.9, 0.1), Vector2(1.3, 0.9), Vector2(-1.3, 1.0), Vector2(-1.6, 0.4)])
	draw_colored_polygon(body, Color("4a2418"))
	for k in 4:
		draw_rect(Rect2(-1.3 + k * 0.65, 0.05, 0.55, 0.75), Color("5a3020"))
		draw_rect(Rect2(-1.3 + k * 0.65, 0.05, 0.55, 0.75), INK, false, 0.04)
	body.append(body[0])
	FastDraw.polyline(self, body, INK, 0.06)
	for k in 3:
		draw_colored_polygon(PackedVector2Array([Vector2(1.9, 0.1 + k * 0.22), Vector2(2.35, 0.2 + k * 0.22), Vector2(1.85, 0.3 + k * 0.22)]), Color("9a9a92"))
	draw_line(Vector2(-1.2, 1.0), Vector2(-1.2, 2.6), Color("222222"), 0.06)
	draw_colored_polygon(PackedVector2Array([Vector2(-1.2, 2.6), Vector2(-0.4, 2.4), Vector2(-1.2, 2.15)]), Color("b01010"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var gun: Vector2 = r.pos + Vector2(0, 0.95)
	for o in [-0.12, 0.12]:
		draw_line(gun + Vector2(0, o), gun + Vector2(0, o) + Vector2.from_angle(r.aim) * 0.9, INK, 0.1)
	_bar(r.pos + Vector2(0, 2.2), 2.8, r.hp / r.max, Color("ff3020"))

func _draw_drone(d: Dictionary) -> void:
	if _draw_painted_drone(d):
		return
	var T: Dictionary = DRONE_T[d.type]
	var s: float = T.size
	var p: Vector2 = d.pos
	draw_rect(Rect2(p.x - 0.35 * s, p.y - 0.15 * s, 0.7 * s, 0.3 * s), T.col)
	draw_rect(Rect2(p.x - 0.35 * s, p.y - 0.15 * s, 0.7 * s, 0.3 * s), INK, false, 0.04)
	var spin: float = 0.35 * s * absf(sin(t * 38.0 + d.ph))
	for sx in [-0.4, 0.4]:
		draw_line(Vector2(p.x + sx * s, p.y + 0.15 * s), Vector2(p.x + sx * s, p.y + 0.28 * s), INK, 0.04)
		draw_line(Vector2(p.x + sx * s - spin, p.y + 0.3 * s), Vector2(p.x + sx * s + spin, p.y + 0.3 * s), Color("2a2d30"), 0.05)
	FastDraw.circle(self, Vector2(p.x, p.y - 0.18 * s), 0.07 * s, Color("ff4030"))
	if d.hp < d.max:
		_bar(p + Vector2(0, 0.5 * s), 0.9 * s, d.hp / d.max, Color("ff5040"))

func _draw_ally(a: Dictionary) -> void:
	var p: Vector2 = a.pos
	var col := Color("5ff0e0")
	if a.kind == "turret":
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 0.5, p.y), Vector2(p.x + 0.5, p.y), Vector2(p.x + 0.25, p.y + 0.5), Vector2(p.x - 0.25, p.y + 0.5)]), Color("3a4a50"))
		var gun: Vector2 = p + Vector2(0, 0.6)
		draw_line(gun, gun + Vector2.from_angle(a.aim) * 0.6, INK, 0.1)
		FastDraw.circle(self, gun, 0.18, Color("2e3a40"))
		FastDraw.circle(self, gun, 0.06, col)
	else:
		draw_rect(Rect2(p.x - 0.3, p.y - 0.12, 0.6, 0.24), Color("2e4a50"))
		draw_rect(Rect2(p.x - 0.3, p.y - 0.12, 0.6, 0.24), INK, false, 0.03)
		var spin: float = 0.3 * absf(sin(t * 40.0 + a.ph))
		for sx in [-0.35, 0.35]:
			draw_line(Vector2(p.x + sx - spin, p.y + 0.2), Vector2(p.x + sx + spin, p.y + 0.2), Color("2a2d30"), 0.05)
		FastDraw.circle(self, Vector2(p.x, p.y - 0.14), 0.06, col)
	if a.sel:
		FastDraw.arc(self, p + (Vector2(0, 0.3) if a.kind == "turret" else Vector2.ZERO), 0.6, 0, TAU, 20, col, 0.05)
	if a.hp < a.max:
		_bar(p + Vector2(0, 0.9), 0.9, a.hp / a.max, col)
