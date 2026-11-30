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
}
const LEASH := 62.0
const ALERT := 58.0
const RAIDER_HP := 16.0

var main
var sim: IronSim
var drones: Array = []
var raiders: Array = []
var outposts: Array = []
var bullets: Array = []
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
	return false
var ally_id := 0
var t := 0.0
var rng := RandomNumberGenerator.new()

# ---------------- levels ----------------
static func level_of(dps: float, ehp: float) -> int:
	return maxi(1, int(round(sqrt(maxf(0.0, dps) * maxf(1.0, ehp)) / 7.0)))

func player_level() -> int:
	var dps := 0.0
	var ehp := 0.0
	for p in main.parts:
		var wd: Dictionary = Parts.def(p.t).get("weapon", {})
		if not wd.is_empty():
			dps += wd.dmg / wd.cool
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

# ---------------- outposts ----------------
## some sites are dug into the rock 16-26 m down: hidden outposts, found with ground radar or by stumbling in
func hidden_site(k: int) -> Dictionary:
	if k < 1 or Wrecks.h1(k, 610) > 0.45:
		return {}
	var x: float = 150.0 + k * 300.0 + Wrecks.h1(k, 501) * 120.0
	var cy: float = sim.base_surface_height(x) - (16.0 + Wrecks.h1(k, 611) * 10.0)
	return {"x": x, "cy": cy, "gy": cy - 3.6}

func outpost_for(k: int) -> Dictionary:
	var hs := hidden_site(k)
	var hidden := not hs.is_empty()
	var x: float = hs.x if hidden else 150.0 + k * 300.0 + Wrecks.h1(k, 501) * 120.0
	if hidden:
		sim.add_cavity(Vector2(hs.x, hs.cy), Vector2(13.0, 4.4))
	var mult: float = (1.2 + Wrecks.h1(k, 620) * 1.4) if hidden else (0.55 if k == 0 else 0.55 + Wrecks.h1(k, 620) * 0.65 + k * 0.04)
	var hp: float = round((120.0 + k * 35.0) * mult)
	return {"k": k, "x": x, "gy": hs.gy if hidden else sim.surface_height(x), "hidden": hidden, "leash": 34.0 if hidden else LEASH,
		"alert_r": 14.0 if hidden else (30.0 if k == 0 else ALERT), "hp": hp, "max": hp, "dead": false, "prod_t": 3.0, "rprod_t": 5.0,
		"cool": 1.0, "aim": -1.6, "garrison": [], "cap": clampi(int(round((2.0 + k / 1.5) * mult)), 1, 8),
		"rcap": 0 if hidden else clampi(int(round((1.0 + k / 2.0) * mult * 0.8)), 0, 4), "warned": false, "alerted": false, "mult": mult}

## outposts sit at fixed places along the route, created 400 m ahead of the player
func ensure_outposts(x: float) -> void:
	var k1 := int(floor((x + 400.0 - 150.0) / 300.0))
	for k in range(0, k1 + 1):
		var found := false
		for o in outposts:
			if o.k == k:
				found = true
				break
		if not found:
			outposts.append(outpost_for(k))

func hit_outpost(o: Dictionary, dmg: float) -> void:
	if o.dead:
		return
	o.hp -= dmg
	o.alerted = true
	if o.hp <= 0.0:
		o.dead = true
		explode(Vector2(o.x, o.gy + 2.0), 2.4, {"pdmg": 0.0, "no_outpost": true})
		var g: int = int(round((1 + int(o.k / 3)) * o.mult * 0.5))
		var fe: int = int(round((8 + o.k * 3) * o.mult * 0.5))
		var cu: int = int(round((4 + o.k * 2) * o.mult * 0.5))
		main.econ.add_cargo({"scrap_plate": fe, "copper_wire": cu, "bolts": cu, "gold_ore": g})
		main.research.add(Research.OUTPOST_RP)
		var w: Dictionary = main.wrecks.make_wreck(o.x + 3.0, "outpost", 2 + int(round(o.mult * 1.5)))
		main.wrecks.list.append(w)
		main.hud.toast("Outpost destroyed! +%d scrap plate, +%d copper wire, +%d bolts, +%d gold ore, +%d research" % [fe, cu, cu, g, int(Research.OUTPOST_RP)])
		for d in o.garrison:
			d.home = null
		for r in raiders:
			if r.home == o:
				r.home = null

func _update_outposts(dt: float, ref: Vector2) -> void:
	ensure_outposts(ref.x)
	for o in outposts:
		if o.dead:
			continue
		var dist: float = absf(ref.x - o.x)
		var d2: float = Vector2(o.x, o.gy).distance_to(ref) if o.hidden else dist
		if not o.warned and not o.hidden and ref.x < o.x and o.x - ref.x < 130.0:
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
				spawn_raider(o.x + (-3.0 if ref.x < o.x else 3.0), o)
				main.hud.toast("Raider buggy rolling out!")
		if o.alerted and d2 < o.leash + 20.0:
			o.prod_t -= dt
			if o.prod_t <= 0.0 and o.garrison.size() < o.cap:
				o.prod_t = maxf(6.0, 14.0 - o.k)
				var r := rng.randf()
				var type := "gunship" if o.k >= 2 and r < 0.25 else "bomber" if o.k >= 1 and r < 0.5 else "scout"
				var d := make_drone(type, Vector2(o.x - 1.0, o.gy + 4.0))
				d.home = o
				d.slot = o.garrison.size() * 1.7
				drones.append(d)
				o.garrison.append(d)
		# outpost gun
		o.cool -= dt
		var gun := Vector2(o.x - 0.9, o.gy + 3.7)
		var tref: Vector2 = _nearest_cand(gun, ref, Vector2.ZERO)[0]
		if gun.distance_to(tref) < 24.0:
			o.aim = (tref - gun).angle()
			if o.cool <= 0.0 and o.alerted:
				o.cool = 0.9
				var a: float = o.aim + (rng.randf() - 0.5) * 0.08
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
	return e != null and e.hp > 0.0 and not e.get("dead", false) and (drones.has(e) or raiders.has(e) or outposts.has(e))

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
	return {"type": type, "pos": at, "vel": Vector2.ZERO, "hp": T.hp, "max": T.hp, "cool": 2.0 + rng.randf(), "ph": rng.randf() * 6.0,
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
			tgt = Vector2(home.x + sin(d.ph * 0.4 + d.slot) * (8.0 if home.hidden else 10.0), home.gy + (3.0 if home.hidden else 8.0) + sin(d.ph * 0.9) * 1.5)
		else:
			var sweep: float = sin(d.ph * 0.5) * 9.0 if T.has("bomber") else sin(d.ph * 0.7) * 7.0
			tgt = Vector2(ref.x + ref_vel.x * 0.8 + sweep + d.j.x, maxf(ref.y, sim.surface_height(ref.x)) + T.alt + sin(d.ph * 1.3) * 1.5 + d.j.y)
		var acc: float = 2.2 * T.spd
		var dv: Vector2 = (tgt - d.pos).clamp(Vector2(-7, -7), Vector2(7, 7)) * dt * acc - d.vel * dt * 0.9
		d.vel += dv
		_fly_move(d, dt, 0.45 * T.size)
		d.cool -= dt
		d.bt -= dt
		if patrol:
			continue
		if d.flee:
			d.vel += Vector2(signf(d.pos.x - ref.x) * dt * 6.0, dt * 2.0)
			continue
		var dd: float = d.pos.distance_to(ref)
		if T.has("bomber"):
			if d.cool <= 0.0 and absf(d.pos.x - ref.x - ref_vel.x * 0.35) < 1.6:
				d.cool = T.cool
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
				var a: float = (aim - d.pos).angle() + (rng.randf() - 0.5) * 0.07
				_shoot(d.pos + Vector2(0, -0.2), Vector2.from_angle(a) * 22.0, 2.0, false, T.dmg)
	for i in range(drones.size() - 1, -1, -1):
		var d: Dictionary = drones[i]
		if d.hp <= 0.0:
			var T: Dictionary = DRONE_T[d.type]
			flashes.append([d.pos, 0.8 * T.size, 0.35])
			main.econ.add_cargo({"scrap_metal": T.loot[0] * 2, "copper_wire": T.loot[1]})
			main.hud.toast("%s down: +%d scrap metal%s" % [{"scout": "Drone", "gunship": "Gunship", "bomber": "Bomber"}[d.type], T.loot[0] * 2, ", +%d copper wire" % T.loot[1] if T.loot[1] > 0 else ""])
			drones.remove_at(i)

# ---------------- raider buggies ----------------
func spawn_raider(x: float, home) -> Dictionary:
	var gy: float = sim.ground_below(x, sim.surface_height(x) + 8.0, 30.0)
	var id: int = sim.spawn_raider(Vector2(x, gy + 1.05))
	var r := {"id": id, "hp": RAIDER_HP, "max": RAIDER_HP, "home": home, "cool": 1.5, "aim": 0.0, "dir": -1.0, "flee": false,
		"pos": Vector2(x, gy + 1.05), "vel": Vector2.ZERO, "angle": 0.0, "wheels": []}
	raiders.append(r)
	return r

func kill_raider(r: Dictionary, loot: bool) -> void:
	sim.remove_raider(r.id)
	raiders.erase(r)
	if loot:
		flashes.append([r.pos, 1.2, 0.4])
		main.hud.toast("Raider buggy destroyed: wreck left to salvage")
		main.wrecks.list.append(main.wrecks.make_wreck(r.pos.x, "raider", 1 + rng.randi_range(0, 1)))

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
		if absf(r.pos.x - ref.x) > 220.0 or r.pos.y < -50.0:
			kill_raider(r, false)
			continue
		var home = r.home if r.home != null and not r.home.dead else null
		var patrol: bool = home != null and absf(ref.x - home.x) > LEASH
		var side: float = signf(r.pos.x - ref.x) if r.pos.x != ref.x else 1.0
		var goal: float = r.pos.x + side * 60.0 if r.flee else (home.x + sin(t * 0.3 + r.id) * 6.0 if patrol else ref.x + side * 8.0)
		var dx: float = goal - r.pos.x
		var drive: float = signf(dx) if absf(dx) > 1.2 else 0.0
		if drive != 0.0:
			r.dir = drive
		sim.set_raider_drive(r.id, drive)
		r.cool -= dt
		var gun: Vector2 = r.pos + Vector2(0, 0.75)
		if not patrol and not r.flee and gun.distance_to(ref) < 18.0:
			r.aim = (ref - gun).angle()
			if r.cool <= 0.0:
				r.cool = 1.0 + rng.randf() * 0.5
				for k in 2:
					var a: float = r.aim + (rng.randf() - 0.5) * 0.12
					_shoot(gun + Vector2.from_angle(a) * 0.5, Vector2.from_angle(a) * 22.0, 1.4, false, 1.0)

# ---------------- raider bands ----------------
## bands roam the world on their own, engage when they spot you and retreat when beaten (prototype logic)
var bands: Array = []
var band_next_x := 480.0

static func band_level(b: Dictionary) -> int:
	return level_of((b.n * 1.6 + b.nd * 0.8) * 1.5, b.n * 16.0 + b.nd * 10.0)

func ensure_bands(x: float) -> void:
	while band_next_x < x + 900.0:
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
		out.append({"pos": d.pos, "ref": d})
	for r in raiders:
		out.append({"pos": r.pos + Vector2(0, 0.3), "ref": r})
	for o in outposts:
		if not o.dead and outpost_known(o):
			out.append({"pos": Vector2(o.x, o.gy + 3.0), "ref": o})
	return out

func _update_weapons(dt: float, st: Dictionary) -> void:
	if st.is_empty():
		return
	var targets := _targets()
	for p in main.parts:
		var W: Dictionary = Parts.def(p.t).get("weapon", {})
		if W.is_empty():
			continue
		var tw: Vector2 = st.pos + (Parts.center(p) + Vector2(0, 0.2)).rotated(st.angle)
		p["cool"] = p.get("cool", 0.0) - dt
		p["flash"] = p.get("flash", 0.0) - dt
		var best = null
		var bd: float = W.range
		for q in targets:
			var dd: float = q.pos.distance_to(tw)
			if dd < bd:
				bd = dd
				best = q
		if best == null:
			continue
		var a: float = (best.pos - tw).angle()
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
			p.cool = W.cool
			# missiles launch upward and home in
			var a2: float = Vector2(0.4 if cos(a) > 0.0 else -0.4, 1.0).angle() if W.has("homing") else a
			var b := {"pos": tw + Vector2.from_angle(a2) * 0.5, "vel": Vector2.from_angle(a2) * W.spd, "life": W.life, "own": true, "dmg": W.dmg,
				"big": W.has("big"), "target": best.ref if W.has("homing") else null, "spd": W.spd}
			bullets.append(b)
			p.flash = 0.1 if W.has("big") else 0.05

# ---------------- bullets and explosions ----------------
func _shoot(at: Vector2, vel: Vector2, life: float, own: bool, dmg: float) -> void:
	if not own and smoked(at + vel.normalized() * 18.0, at) and smoked(main.ref_pos, at):
		return
	bullets.append({"pos": at, "vel": vel, "life": life, "own": own, "dmg": dmg, "big": dmg > 1.0, "target": null})

func _update_bullets(dt: float) -> void:
	for b in bullets:
		var tg = b.get("target")
		if tg != null and tg.hp > 0.0:
			var tp: Vector2 = tg.pos if tg.has("pos") else Vector2(tg.x, tg.gy + 3.0)
			b.vel += ((tp - b.pos).normalized() * b.spd - b.vel) * dt * 3.5
		if b.get("bomb", false):
			b.vel.y -= 9.8 * dt
		for s in 3:
			if b.life <= 0.0:
				break
			b.pos += b.vel * dt / 3.0
			if b.get("bomb", false):
				if sim.is_solid(b.pos) or main.rig_part_at(b.pos) >= 0 or main.player_hit_test(b.pos):
					explode(b.pos, 1.1, {"pdmg": 4.0, "enemy": true})
					b.life = 0.0
				break
			if sim.is_solid(b.pos):
				sim.dig(b.pos, 0.2 if b.own else 0.38, 9.0, 2.0 if b.own else 3.0)
				b.life = 0.0
				break
			if b.own:
				_own_hit(b)
			else:
				_enemy_hit(b)
		b.life -= dt
	bullets = bullets.filter(func(b): return b.life > 0.0)

func _own_hit(b: Dictionary) -> void:
	for o in outposts:
		if not o.dead and absf(b.pos.x - o.x) < 2.6 and b.pos.y > o.gy - 0.3 and b.pos.y < o.gy + 5.2:
			hit_outpost(o, b.dmg)
			b.life = 0.0
			return
	for r in raiders:
		if r.pos.distance_to(b.pos - Vector2(0, 0.2)) < 1.1:
			r.hp -= b.dmg
			b.life = 0.0
			return
	for d in drones:
		if d.pos.distance_to(b.pos) < (0.9 if b.target != null else 0.7):
			d.hp -= b.dmg
			b.life = 0.0
			return

func _enemy_hit(b: Dictionary) -> void:
	for a in allies:
		var off: Vector2 = Vector2(0, 0.5) if a.kind == "turret" else Vector2.ZERO
		if (a.pos + off).distance_to(b.pos) < (0.8 if a.kind == "turret" else 0.55):
			a.hp -= b.dmg
			b.life = 0.0
			return
	var ds: Dictionary = sim.drone_state()
	if not ds.is_empty() and ds.pos.distance_to(b.pos) < 0.45:
		main.drone.batt = maxf(0.0, main.drone.batt - 12.0)
		b.life = 0.0
		return
	if main.player_hit_test(b.pos):
		main.hit_player(9.0 * b.dmg)
		b.life = 0.0
		return
	var i: int = main.rig_part_at(b.pos)
	if i >= 0:
		main.damage_part(i, b.dmg)
		b.life = 0.0

func explode(at: Vector2, R: float, o: Dictionary = {}) -> void:
	sim.dig(at, R, 99.0, 4.0)
	sim.explode(at, R, 300.0)
	flashes.append([at, R, 0.4])
	main.damage_radius(at, R * 1.3, o.get("pdmg", 10.0))
	var pp: Dictionary = sim.player_state()
	if not pp.is_empty() and pp.pos.distance_to(at) < R * 1.4:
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
func update(dt: float, ref: Vector2, ref_vel: Vector2, st: Dictionary) -> void:
	t += dt
	_update_outposts(dt, ref)
	_update_bands(dt, ref)
	_update_allies(dt, st.get("com", ref))
	_update_charges(dt)
	_update_mines(dt)
	_update_weapons(dt, st)
	_update_drones(dt, ref, ref_vel)
	_update_raiders(dt, ref)
	_update_bullets(dt)
	for f in flashes:
		f[2] -= dt
	flashes = flashes.filter(func(f): return f[2] > 0.0)
	queue_redraw()

func _draw() -> void:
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
		draw_circle(m.pos + Vector2(0, 0.08), 0.05, Color("ff4030") if m.arm <= 0.0 else Color("6a6a5a"))
	for c in smokes:
		var k: float = clampf(c[2] / 3.0, 0.0, 1.0)
		for j in 6:
			draw_circle(c[0] + Vector2(cos(j * 1.05 + t * 0.2), sin(j * 1.3)) * c[1] * 0.45, c[1] * 0.55, Color(0.75, 0.75, 0.72, 0.22 * k))
	for c in charges:
		draw_circle(c.pos, 0.13, Color("3a2a22"))
		if int(c.t * 8.0) % 2 == 0:
			draw_circle(c.pos + Vector2(0, 0.12), 0.05, Color("ff4030"))
	for b in bullets:
		if b.get("bomb", false):
			draw_circle(b.pos, 0.16, Color("2a2a2a"))
		elif b.target != null:
			draw_line(b.pos, b.pos - b.vel.normalized() * 0.5, Color("d0d0d0"), 0.12)
			draw_circle(b.pos, 0.08, Color("ff9040"))
		else:
			var c := Color("fff0a0") if b.own else Color("ff6040")
			draw_line(b.pos, b.pos - b.vel * 0.02, c, 0.12 if b.big else 0.06)
	for f in flashes:
		var k: float = f[2] / 0.4
		draw_circle(f[0], f[1] * (1.4 - k * 0.5), Color(1, 0.7, 0.3, 0.6 * k))
		draw_circle(f[0], f[1] * 0.6 * (1.4 - k * 0.5), Color(1, 1, 0.8, 0.7 * k))

func _bar(at: Vector2, w: float, frac: float, col: Color) -> void:
	draw_rect(Rect2(at.x - w / 2, at.y, w, 0.16), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at.x - w / 2, at.y, w * clampf(frac, 0, 1), 0.16), col)

func outpost_known(o: Dictionary) -> bool:
	if not o.hidden:
		return true
	var ref: Vector2 = main.ref_pos
	return o.alerted or (main.gpr_range() > 0.0 and absf(o.x - ref.x) < 300.0) or Vector2(o.x, o.gy).distance_to(ref) < 16.0

func _draw_outpost(o: Dictionary) -> void:
	if not outpost_known(o):
		return
	var x: float = o.x
	var y: float = o.gy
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
	draw_circle(gun, 0.3, Color("3a3634"))
	draw_line(Vector2(x + 1.6, y + 1.6), Vector2(x + 1.6, y + 4.6), INK, 0.06)
	draw_colored_polygon(PackedVector2Array([Vector2(x + 1.6, y + 4.6), Vector2(x + 2.4, y + 4.35), Vector2(x + 1.6, y + 4.1)]), Color("a01818"))
	_bar(Vector2(x, y + 5.4), 4.0, o.hp / o.max, Color("ff5040"))

func _draw_raider(r: Dictionary) -> void:
	for w in r.wheels:
		draw_circle(w.pos, 0.38, Color("181615"))
		draw_circle(w.pos, 0.18, Color("6a6a6a"))
		draw_line(w.pos, w.pos + Vector2.from_angle(w.angle) * 0.3, INK, 0.05)
	draw_set_transform(r.pos, r.angle, Vector2.ONE)
	var body := PackedVector2Array([Vector2(-1, -0.25), Vector2(1, -0.25), Vector2(1.25, 0.05), Vector2(0.3, 0.42), Vector2(-0.95, 0.35)])
	draw_colored_polygon(body, Color("7a3a22"))
	body.append(body[0])
	draw_polyline(body, INK, 0.05)
	draw_rect(Rect2(-0.2, 0.4, 0.3, 0.38), Color("5a2a2a"))
	draw_circle(Vector2(-0.05, 0.9), 0.13, Color("d0c4a8"))
	draw_line(Vector2(-0.85, 0.35), Vector2(-0.85, 1.5), Color("222222"), 0.04)
	draw_colored_polygon(PackedVector2Array([Vector2(-0.85, 1.5), Vector2(-0.4, 1.4), Vector2(-0.85, 1.28)]), Color("a01818"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	var gun: Vector2 = r.pos + Vector2(0, 0.75)
	draw_line(gun, gun + Vector2.from_angle(r.aim) * 0.6, INK, 0.08)
	if r.hp < r.max:
		_bar(r.pos + Vector2(0, 1.7), 1.6, r.hp / r.max, Color("ff5040"))

func _draw_drone(d: Dictionary) -> void:
	var T: Dictionary = DRONE_T[d.type]
	var s: float = T.size
	var p: Vector2 = d.pos
	draw_rect(Rect2(p.x - 0.35 * s, p.y - 0.15 * s, 0.7 * s, 0.3 * s), T.col)
	draw_rect(Rect2(p.x - 0.35 * s, p.y - 0.15 * s, 0.7 * s, 0.3 * s), INK, false, 0.04)
	var spin: float = 0.35 * s * absf(sin(t * 38.0 + d.ph))
	for sx in [-0.4, 0.4]:
		draw_line(Vector2(p.x + sx * s, p.y + 0.15 * s), Vector2(p.x + sx * s, p.y + 0.28 * s), INK, 0.04)
		draw_line(Vector2(p.x + sx * s - spin, p.y + 0.3 * s), Vector2(p.x + sx * s + spin, p.y + 0.3 * s), Color("2a2d30"), 0.05)
	draw_circle(Vector2(p.x, p.y - 0.18 * s), 0.07 * s, Color("ff4030"))
	if d.hp < d.max:
		_bar(p + Vector2(0, 0.5 * s), 0.9 * s, d.hp / d.max, Color("ff5040"))

func _draw_ally(a: Dictionary) -> void:
	var p: Vector2 = a.pos
	var col := Color("5ff0e0")
	if a.kind == "turret":
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 0.5, p.y), Vector2(p.x + 0.5, p.y), Vector2(p.x + 0.25, p.y + 0.5), Vector2(p.x - 0.25, p.y + 0.5)]), Color("3a4a50"))
		var gun: Vector2 = p + Vector2(0, 0.6)
		draw_line(gun, gun + Vector2.from_angle(a.aim) * 0.6, INK, 0.1)
		draw_circle(gun, 0.18, Color("2e3a40"))
		draw_circle(gun, 0.06, col)
	else:
		draw_rect(Rect2(p.x - 0.3, p.y - 0.12, 0.6, 0.24), Color("2e4a50"))
		draw_rect(Rect2(p.x - 0.3, p.y - 0.12, 0.6, 0.24), INK, false, 0.03)
		var spin: float = 0.3 * absf(sin(t * 40.0 + a.ph))
		for sx in [-0.35, 0.35]:
			draw_line(Vector2(p.x + sx - spin, p.y + 0.2), Vector2(p.x + sx + spin, p.y + 0.2), Color("2a2d30"), 0.05)
		draw_circle(Vector2(p.x, p.y - 0.14), 0.06, col)
	if a.sel:
		draw_arc(p + (Vector2(0, 0.3) if a.kind == "turret" else Vector2.ZERO), 0.6, 0, TAU, 20, col, 0.05)
	if a.hp < a.max:
		_bar(p + Vector2(0, 0.9), 0.9, a.hp / a.max, col)
