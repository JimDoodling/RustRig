extends Node2D
## Road events and hazards, drawn in world metres:
## - sandstorms in desert and salt flats: dust closes in for about 35 s, enemies shoot wide (Combat._storm_spread),
##   the wind roars;
## - rockfall in the mountains: boulders tumble down onto the road ahead (loose physics bodies that hit like crashes);
## - hot vents on volcanic ground: glowing fissures every so often that scorch any rig part over them;
## - rain in green, wet and mountain country: it soaks the ground over a minute or so (tyres sink deeper, soaked fields
##   drag, mud gets worse) and the ground dries out again over a few minutes after it stops.
## - thunderstorms: heavy rain in green or high country can turn electric. Bolts fork down around the rig, the world
##   lights up for an instant, thunder follows (later the farther off it struck), and now and then a bolt finds the rig
##   itself and burns its highest part.
## - fog banks in wet country (most often after rain, and around dawn and dusk): beyond about 15 m of the rig the land
##   fades into haze, so raiders and beasts are on you before you see them.

var main
var storm := 0.0          # 0..1 intensity now
var _storm_left := 0.0
var _storm_next := 90.0
var _rock_next := 40.0
var _rocks: Array = []    # [loose id, seconds left]
var _t := 0.0
var rain := 0.0           # 0..1 how hard it is raining now
var blizzard := false     # this shower is a blizzard (cold country past BLIZZARD_X): heavy snow, gusts, enemies shoot wide
var gust := 0.0           # m/s2 the wind leans on the rig now
const BLIZZARD_X := 6000.0
## dust devils: whirlwinds that wander dry country; one passing over the rig shoves it about
var devils: Array = []    # {x, vx, t, life}
var _devil_next := 60.0
var soak := 0.0           # 0..1 how soaked the ground is (fed to the sim's wetness)
var _rain_left := 0.0
var _rain_next := 120.0
const RAINY := {"jungle": 1.6, "forest": 1.0, "grassland": 0.8, "mountains": 0.7, "tundra": 0.5, "ocean_shelf": 1.2,
	"highway": 0.6, "town": 0.8, "ruins": 0.7}

const VENT_STEP := 37.0
var thunder := false      # this shower is a thunderstorm
var flash := 0.0          # 0..1 the lightning's flash now (main lifts the night's tint by it)
var bolts: Array = []     # {pts: PackedVector2Array, life}
var _bolt_next := 8.0
var _reflash := 0.0
var _rumbles: Array = []  # [seconds until heard, x, volume]
var fog := 0.0            # 0..1 how thick the fog is now
var _fog_left := 0.0
var _fog_next := 160.0
const FOGGY := {"ocean_shelf": 1.5, "jungle": 1.4, "forest": 1.2, "grassland": 0.7, "tundra": 0.6, "mountains": 0.5,
	"town": 0.9, "ruins": 1.1, "highway": 0.6}
const FOG_CLEAR := 14.0   # clear air around the rig (m); full haze FOG_CLEAR + FOG_RAMP out
const FOG_RAMP := 20.0
var _fog_layer: Node2D
## wildfires: now and then dry, grassy country ahead catches. The fire itself is a BrushFireSystem (brush_fire.gd): a
## 1D grid of brush along the ground where fire spreads cell to cell, faster downwind and uphill, dies in the rain and
## the wet, and stops at firebreaks (dug ground, water, rock, ash). Driving through the flames scorches the rig's low
## parts; on foot they burn you. The smoke banks hide what is in them (combat.smoked).
var brush: BrushFireSystem
var scorched := 0.0       # fire damage dealt to the rig so far (tests)
var _fire_next := 600.0   # the first wildfire no sooner than ~10 min in (grassland)
var wind := 0.0           # -1..1 the wind the fire and smoke feel (+ east); wanders slowly
var wind_fixed := false   # tests: hold `wind` where it is set
var _brush_seed := -1
const FIREY := {"grassland": 1.0, "forest": 0.7, "highway": 0.6, "town": 0.5, "desert": 0.35, "wreck_fields": 0.3,
	"jungle": 0.2, "ruins": 0.3}

func _ready() -> void:
	# the fog draws over everything in the world (raiders and beasts included), under the HUD
	_fog_layer = Node2D.new()
	_fog_layer.z_as_relative = false
	_fog_layer.z_index = 45
	_fog_layer.draw.connect(_draw_fog)
	add_child(_fog_layer)
	brush = BrushFireSystem.new()
	add_child(brush)

func _process(dt: float) -> void:
	if main != null and main.has_method("is_frozen") and main.is_frozen():
		return   # paused (P) or the controls sheet up: the world waits
	if main == null or main.sim == null or get_tree().paused:
		return
	_t += dt
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return
	var x: float = st.pos.x
	var biome: String = main.sim.biome_at(x)
	_update_storm(dt, biome)
	_update_rain(dt, biome)
	_update_fog(dt, biome)
	_update_lightning(dt, st)
	_update_devils(dt, biome, st)
	_update_rocks(dt, biome, st)
	_update_vents(dt, biome, st)
	_update_fires(dt, biome, st)
	queue_redraw()

func _update_storm(dt: float, biome: String) -> void:
	var dusty := biome == "desert" or biome == "salt_flats"
	if _storm_left > 0.0:
		_storm_left -= dt
		storm = minf(1.0, storm + dt * 0.25) if _storm_left > 4.0 else maxf(0.0, storm - dt * 0.25)
		if _storm_left <= 0.0:
			main.hud.toast("The sandstorm blows over")
		return
	storm = maxf(0.0, storm - dt * 0.25)
	if not dusty:
		return
	_storm_next -= dt
	if _storm_next <= 0.0:
		_storm_next = 150.0 + randf() * 150.0
		_storm_left = 35.0
		main.hud.toast("SANDSTORM! Visibility drops, and raiders shoot wide in the dust", 6.0)

## rain: rolls in now and then where the land is green or high (most often in jungle), never over desert, salt or
## volcanic ground; while it falls the ground soaks up, afterwards it dries (faster in hot country)
func _update_rain(dt: float, biome: String) -> void:
	if _rain_left > 0.0:
		_rain_left -= dt
		rain = minf(1.0, rain + dt * 0.12) if _rain_left > 8.0 else maxf(0.0, rain - dt * 0.12)
		if _rain_left <= 0.0:
			main.hud.toast("The rain stops; the ground will take a while to dry")
	else:
		rain = maxf(0.0, rain - dt * 0.12)
		var odds: float = float(RAINY.get(biome, 0.0))
		if odds > 0.0 and storm < 0.05 and not main.testing:   # automated runs stay dry (deterministic); dev panel can call it
			_rain_next -= dt * odds
			if _rain_next <= 0.0:
				_rain_next = 220.0 + randf() * 260.0
				_rain_left = 50.0 + randf() * 50.0
				var x: float = main.ref_pos.x
				blizzard = biome in ["tundra", "mountains"] and absf(x) > BLIZZARD_X
				thunder = not blizzard and biome in ["jungle", "forest", "grassland", "mountains", "ocean_shelf", "town", "highway"] and randf() < 0.35
				if thunder:
					main.hud.toast("THUNDERSTORM rolling in: lightning seeks out tall rigs", 6.0)
				if blizzard:
					_rain_left += 30.0
					main.hud.toast("BLIZZARD! White-out and gale: the wind shoves the rig, raiders shoot wide", 6.0)
				else:
					main.hud.toast("RAIN rolling in: the ground will soften and tyres sink deeper", 6.0)
	# a blizzard's gusts: a slow swell and a sharper flutter, mostly from the west
	if blizzard and rain > 0.05:
		gust = rain * (1.2 + 1.6 * sin(_t * 0.35) + 0.8 * sin(_t * 1.7))
	else:
		gust = 0.0
		if rain <= 0.01:
			blizzard = false
	main.sim.set_wind(gust + _devil_push + storm * (0.9 + 0.7 * sin(_t * 0.5)))   # blizzard, dust devils, sandstorm
	var dry: float = 1.0 / (300.0 if biome in ["tundra", "mountains"] else 200.0) * (2.0 if biome in ["desert", "salt_flats", "volcanic"] else 1.0)
	soak = clampf(soak + rain * dt / 90.0 - (1.0 - rain) * dry * dt, 0.0, 1.0)
	main.sim.set_weather_wet(soak)

## lightning: while a thunderstorm's rain is heavy, a bolt every few seconds somewhere around the rig (now and then on
## it: the highest part takes the hit)
func _update_lightning(dt: float, st: Dictionary) -> void:
	flash = maxf(0.0, flash - dt * 2.6)
	if _reflash > 0.0:
		_reflash -= dt
		if _reflash <= 0.0:
			flash = maxf(flash, 0.8)   # lightning flickers: a second pulse a moment after the first
	for b in bolts:
		b.life -= dt
	bolts = bolts.filter(func(b): return b.life > 0.0)
	for r in _rumbles:
		r[0] -= dt
		if r[0] <= 0.0 and main.sfx != null:
			main.sfx.play_at("boom", Vector2(r[1], main.sim.surface_height(r[1])), main.cam_m(), r[2], 0.0)
	_rumbles = _rumbles.filter(func(r): return r[0] > 0.0)
	if not thunder or rain < 0.5:
		if rain <= 0.01:
			thunder = false
		return
	_bolt_next -= dt
	if _bolt_next > 0.0:
		return
	_bolt_next = 3.0 + randf() * 9.0
	var rx: float = float(st.pos.x)
	var on_rig: bool = randf() < 0.1
	var x: float = rx if on_rig else rx + randf_range(-70.0, 70.0)
	strike(x, on_rig)

## a bolt down to x (dev: call it to see one); on_rig: it hits the rig's highest part
func strike(x: float, on_rig := false) -> void:
	var g: float = main.sim.surface_height(x)
	var top := Vector2(x + randf_range(-12.0, 12.0), g + 55.0)
	var hit_y: float = g
	var hi := -1
	if on_rig:
		var st: Dictionary = main.sim.vehicle_state()
		var best := -1e9
		for i in main.parts.size():
			var c: Vector2 = Vector2(st.pos) + (Parts.center(main.parts[i])).rotated(float(st.angle))
			if c.y > best:
				best = c.y
				hi = i
				x = c.x
		hit_y = best
	# a jagged line from the cloud to the strike: zig-zags about the straight path, so it always lands where it hits
	var pts := PackedVector2Array([top])
	var n: int = 16
	for i in range(1, n):
		var t: float = float(i) / float(n)
		pts.append(Vector2(lerpf(top.x, x, t) + randf_range(-1.6, 1.6), lerpf(top.y, hit_y, t)))
	pts.append(Vector2(x, hit_y))
	bolts.append({"pts": pts, "life": 0.45})
	# a fork or two off the main bolt
	for kf in randi_range(1, 2):
		var k0: int = randi_range(3, n - 6)
		var fp := PackedVector2Array([pts[k0]])
		var dir: float = -1.0 if randf() < 0.5 else 1.0
		var q: Vector2 = pts[k0]
		for j in randi_range(3, 6):
			q += Vector2(dir * randf_range(1.0, 2.6), -randf_range(1.8, 3.2))
			fp.append(q)
		bolts.append({"pts": fp, "life": 0.3})
	flash = 1.0
	_reflash = 0.12
	var d: float = absf(x - main.ref_pos.x)
	_rumbles.append([0.15 + d / 340.0 * 4.0, x, clampf(1.2 - d / 120.0, 0.35, 1.0)])   # sound lags the flash
	if on_rig and hi >= 0:
		var pname: String = Parts.def(main.parts[hi].t).name
		main.damage_part(hi, 35.0)
		main.hud.toast("LIGHTNING strikes the rig: %s takes the hit" % pname, 5.0)

## fog: banks drift in over wet country now and then, far more often over soaked ground and in the half-light of
## dawn and dusk; a minute or two of it, then it lifts
func _update_fog(dt: float, biome: String) -> void:
	if _fog_left > 0.0:
		_fog_left -= dt
		fog = minf(1.0, fog + dt * 0.1) if _fog_left > 10.0 else maxf(0.0, fog - dt * 0.1)
		if _fog_left <= 0.0:
			main.hud.toast("The fog lifts")
	else:
		fog = maxf(0.0, fog - dt * 0.1)
		var odds: float = float(FOGGY.get(biome, 0.0))
		if odds > 0.0 and storm < 0.05 and rain < 0.3 and not main.testing:
			var dk: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
			var half_light: float = 1.0 - absf(dk - 0.5) * 2.0          # 1 at dusk and dawn, 0 at noon and midnight
			_fog_next -= dt * odds * (1.0 + 2.0 * soak + 1.0 * half_light)
			if _fog_next <= 0.0:
				_fog_next = 260.0 + randf() * 300.0
				_fog_left = 60.0 + randf() * 90.0
				main.hud.toast("FOG rolling in: you won't see raiders or beasts until they are close", 6.0)
	_fog_layer.queue_redraw()

func _draw_fog() -> void:
	if main == null or main.camera == null:
		return
	# lightning bolts: drawn over the world, at full brightness whatever the night's tint
	var cm: Color = main.canvas_mod.color if main.get("canvas_mod") != null else Color.WHITE
	for b in bolts:
		var a: float = clampf(b.life / 0.45, 0.0, 1.0) * (1.0 if fmod(b.life, 0.12) > 0.03 else 0.4)
		var core := Color(0.95 / maxf(0.05, cm.r), 0.97 / maxf(0.05, cm.g), 1.0 / maxf(0.05, cm.b), a)
		var glow := Color(0.6 / maxf(0.05, cm.r), 0.7 / maxf(0.05, cm.g), 1.0 / maxf(0.05, cm.b), 0.35 * a)
		_fog_layer.draw_polyline(b.pts, glow, 0.6)
		_fog_layer.draw_polyline(b.pts, core, 0.18)
	if fog <= 0.01:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 4.0
	var hh: float = get_viewport().get_visible_rect().size.y / main.PPM / main.camera.zoom.y * 0.5 + 4.0
	var rx: float = float(main.ref_pos.x)
	var dk: float = float(main.get("darkness")) if main.get("darkness") != null else 0.0
	var col: Color = Color(0.80, 0.80, 0.80).lerp(Color(0.16, 0.17, 0.24), dk)
	# thin over all, thick beyond the clear air around the rig: one smooth gradient band (no seams)
	var xs := PackedFloat32Array()
	var x: float = cam.x - half
	while x < cam.x + half + 2.0:
		xs.append(x)
		x += 2.0
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		var c0 := col
		var c1 := col
		c0.a = fog * (0.18 + 0.72 * smoothstep(FOG_CLEAR, FOG_CLEAR + FOG_RAMP, absf(x0 - rx)))
		c1.a = fog * (0.18 + 0.72 * smoothstep(FOG_CLEAR, FOG_CLEAR + FOG_RAMP, absf(x1 - rx)))
		_fog_layer.draw_polygon(PackedVector2Array([Vector2(x0, cam.y - hh), Vector2(x1, cam.y - hh), Vector2(x1, cam.y + hh), Vector2(x0, cam.y + hh)]),
			PackedColorArray([c0, c1, c1, c0]))
	# slow drifting wisps at ground height
	for k in 14:
		var wx: float = cam.x - half + fposmod(k * 23.0 + _t * (1.2 + 0.3 * (k % 3)), half * 2.0)
		var gy: float = main.sim.surface_height(wx) + 0.6 + float(k % 4) * 0.5
		var w := col
		w.a = fog * 0.18
		_fog_layer.draw_circle(Vector2(wx, gy), 2.2 + float(k % 3), w)

## dev: a thunderstorm now (rain, and lightning), or stop it
func dev_thunder(on: bool) -> void:
	if on:
		_rain_left = 90.0
		rain = maxf(rain, 0.6)
		thunder = true
		_bolt_next = 0.5
		main.hud.toast("Dev: thunderstorm")
	else:
		thunder = false
		_rain_left = 0.0

## dev: fog now, or clear it
func dev_fog(on: bool) -> void:
	if on:
		_fog_left = 90.0
		main.hud.toast("Dev: fog rolls in")
	else:
		_fog_left = 0.0
		fog = 0.0

## dev: start a shower now, or stop it (the ground still dries at its own pace)
func dev_rain(on: bool) -> void:
	if on:
		_rain_left = 60.0
		main.hud.toast("Dev: rain for 60 s")
	else:
		_rain_left = 0.0
		rain = 0.0
		main.hud.toast("Dev: rain stopped (soak %d%%)" % int(soak * 100.0))

var _devil_push := 0.0
func _update_devils(dt: float, biome: String, st: Dictionary) -> void:
	_devil_push = 0.0
	for d in devils.duplicate():
		d.t += dt
		d.x += d.vx * dt + sin(d.t * 0.9) * 0.8 * dt
		if d.t > d.life or absf(d.x - st.pos.x) > 200.0:
			devils.erase(d)
			continue
		var dx: float = st.pos.x - d.x
		if absf(dx) < 5.0:
			# inside the whirl: it shoves across its spin, hardest at the eye's edge
			_devil_push += signf(dx if dx != 0.0 else 1.0) * 6.0 * (1.0 - absf(dx) / 5.0) * minf(1.0, d.t / 2.0)
	if not biome in ["desert", "salt_flats", "volcanic"] or main.testing:
		return
	_devil_next -= dt
	if _devil_next <= 0.0 and devils.size() < 2:
		_devil_next = 70.0 + randf() * 110.0
		var side: float = 1.0 if randf() < 0.6 else -1.0
		devils.append({"x": st.pos.x + side * (40.0 + randf() * 30.0), "vx": -side * (2.5 + randf() * 3.0), "t": 0.0, "life": 40.0 + randf() * 30.0})
		main.hud.toast("A dust devil is crossing your path", 4.0)

func _update_fires(dt: float, biome: String, st: Dictionary) -> void:
	_brush_sync(st)
	# the flames burn what's in them: the rig's low parts, and you on foot
	var hurt_t := fmod(_t, 1.0) < dt
	if hurt_t and brush.any_burning():
		# which parts burn, first (scorching one can break parts off and reshape the list), then each found again.
		# The heat is the flames' in the cell under the part, from a metre under the burning surface to the flame
		# top: a rig down in a pit or a cave below the fire is untouched
		var burning := []
		for p in main.parts:
			var wp: Vector2 = Vector2(st.pos) + Parts.center(p).rotated(float(st.angle))
			var h: float = brush.get_heat_at_point(wp)
			if h >= brush.ignite_entity_threshold:
				burning.append([p, h])
		for b in burning:
			var i: int = main.parts.find(b[0])
			if i >= 0:
				main.damage_part(i, 3.0 * float(b[1]))
				scorched += 3.0 * float(b[1])
		if not burning.is_empty():
			main.hud.toast("The rig is driving through fire!", 2.0)
		var ps: Dictionary = main.sim.player_state()
		if not ps.is_empty():
			var ph: float = brush.get_heat_at_point(Vector2(ps.pos) + Vector2(0, 0.5))
			if ph >= brush.ignite_entity_threshold:
				main.hit_player(9.0 * ph)
	if main.testing or not FIREY.has(biome) or rain > 0.05 or soak > 0.3:
		return
	_fire_next -= dt * float(FIREY[biome])
	if _fire_next <= 0.0 and not brush.any_burning():
		_fire_next = 900.0 + randf() * 600.0   # then one every 15-25 min in grassland (rarer elsewhere)
		var dir: float = signf(st.vel.x) if absf(st.vel.x) > 1.0 else 1.0
		start_fire(st.pos.x + dir * (70.0 + randf() * 60.0))
		main.hud.toast("Smoke on the horizon: a wildfire is burning across the road ahead", 5.0)

## keep the brush grid on the rig, fed the world's terrain, wind and rain, and told what is on screen
func _brush_sync(st: Dictionary) -> void:
	if _brush_seed != int(main.world_seed):
		_brush_seed = int(main.world_seed)
		brush.reset()
		brush.set_seed(_brush_seed)
		brush.get_terrain_height_at_x = main.sim.surface_height
		brush.get_fuel_at_x = fuel_at
		brush.is_dug_at_x = func(x: float) -> bool: return not main.sim.is_solid(Vector2(x, main.sim.surface_height(x) - 0.3))
	brush.focus(float(st.pos.x))
	if not wind_fixed:
		# a slow wander between breezes either way, pushed harder by a storm or a blizzard's gale
		wind = clampf(sin(_t * 0.011 + _brush_seed) * 0.55 + sin(_t * 0.047) * 0.2 + signf(gust) * minf(1.0, absf(gust) * 0.3) + storm * 0.3, -1.0, 1.0)
	brush.wind_velocity = wind
	brush.set_rain_intensity(rain)
	if main.camera != null:
		var cam: Vector2 = main.cam_m()
		var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 4.0
		brush.view_x0 = cam.x - half
		brush.view_x1 = cam.x + half

## 0..100 how much brush grows at x: by country, none on water, rock, sand, salt or road
func fuel_at(x: float) -> float:
	var biome: String = main.sim.biome_at(x)
	var base: float = 100.0 * float(FIREY.get(biome, 0.15))
	if base <= 0.0:
		return 0.0
	var g: float = main.sim.surface_height(x)
	if main.sim.water_level(x) > g - 0.05:
		return 0.0
	if not String(main.sim.ground_material(Vector2(x, g - 0.15))) in ["Topsoil", "Dirt", "Clay", "Mud", "Snow"]:
		return base * 0.15   # stony or paved: a few weeds in the cracks
	return base

## light a wildfire at x (the world events, lightning, tests). `life` is kept for old callers: the fire now burns
## until it runs out of brush, meets a break, or the rain puts it out
func start_fire(x: float, _life := -1.0) -> void:
	brush.focus_if_unset(x)
	brush.ignite_at(x, 1.5, 1.0)

## 0..1 how hard the ground at x is burning
func flame_at(x: float) -> float:
	return brush.flame_at(x)

## the ground at x has burned: grass and brush are gone, only ash
func burned(x: float) -> bool:
	return brush.burned_at(x)

## dev and tests: a dust devil at x, drifting at vx
func dev_devil(x: float, vx: float) -> void:
	devils.append({"x": x, "vx": vx, "t": 3.0, "life": 60.0})

func _update_rocks(dt: float, biome: String, st: Dictionary) -> void:
	for r in _rocks.duplicate():
		r[1] -= dt
		if r[1] <= 0.0:
			main.sim.remove_loose(r[0])
			_rocks.erase(r)
	if biome != "mountains" or absf(st.vel.x) < 1.0:
		return
	_rock_next -= dt
	if _rock_next > 0.0:
		return
	_rock_next = 50.0 + randf() * 70.0
	var dir := signf(st.vel.x)
	var x: float = st.pos.x + dir * (22.0 + randf() * 8.0)
	var g: float = main.sim.surface_height(x)
	for k in 2 + randi() % 3:
		var half := Vector2(0.35 + randf() * 0.35, 0.3 + randf() * 0.3)
		var id: int = main.sim.add_loose_box(Vector2(x + k * 1.3, g + 10.0 + k * 2.0), half, 250.0 + randf() * 350.0, randf() * TAU)
		_rocks.append([id, 25.0, half])
	main.hud.toast("ROCKFALL ahead! Brake or floor it", 4.0)

## vents: one per VENT_STEP metres of volcanic ground where the hash says so; a part over one takes heat damage
func _vent_at(i: int) -> float:
	var x := (i + 0.5) * VENT_STEP
	if Wrecks.h1(x, 1210) > 0.45 or absf(x) < 300.0:
		return NAN
	return x + (Wrecks.h1(x, 1211) - 0.5) * VENT_STEP * 0.6

func _update_vents(dt: float, biome: String, st: Dictionary) -> void:
	if biome != "volcanic":
		return
	var i0 := int(floor(st.pos.x / VENT_STEP))
	for i in range(i0 - 1, i0 + 2):
		var vx := _vent_at(i)
		if is_nan(vx) or main.sim.biome_at(vx) != "volcanic":
			continue
		var g: float = main.sim.surface_height(vx)
		if absf(st.pos.x - vx) < 4.0:
			main.damage_radius(Vector2(vx, g + 0.5), 1.1, 1.5 * dt)

func _draw() -> void:
	if main == null or main.camera == null:
		return
	var cam: Vector2 = main.cam_m()
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 4.0
	# vents
	for i in range(int(floor((cam.x - half) / VENT_STEP)), int(floor((cam.x + half) / VENT_STEP)) + 1):
		var vx := _vent_at(i)
		if is_nan(vx) or main.sim.biome_at(vx) != "volcanic":
			continue
		var g: float = main.sim.surface_height(vx)
		var p := 0.6 + 0.4 * sin(_t * 3.0 + vx)
		draw_line(Vector2(vx - 0.6, g + 0.02), Vector2(vx + 0.6, g + 0.02), Color(1.0, 0.45, 0.1, 0.8 * p), 0.12)
		draw_circle(Vector2(vx, g + 0.1), 0.9, Color(1.0, 0.4, 0.1, 0.12 * p))
		for k in 3:
			var u := fmod(_t * 0.5 + k / 3.0, 1.0)
			draw_circle(Vector2(vx + sin(u * 6.0 + k) * 0.3, g + 0.3 + u * 3.0), 0.2 + u * 0.5, Color(0.5, 0.45, 0.42, 0.35 * (1.0 - u)))
	# boulders
	var ls := {}
	for s in main.sim.loose_states():
		ls[s.id] = s
	for r in _rocks:
		if not ls.has(r[0]):
			continue
		var s: Dictionary = ls[r[0]]
		draw_set_transform(s.pos, s.angle, Vector2.ONE)
		var h: Vector2 = r[2]
		draw_colored_polygon(PackedVector2Array([Vector2(-h.x, -h.y * 0.6), Vector2(-h.x * 0.4, -h.y), Vector2(h.x * 0.7, -h.y), Vector2(h.x, -h.y * 0.2), Vector2(h.x * 0.6, h.y), Vector2(-h.x * 0.6, h.y * 0.9)]), Color("7d756c"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# wildfires: the flames, smoke and embers are the brush system's own meshes and particles; here only the charred
	# stalks left on burned ground (the ground itself is the terrain's top layer, charred by sim.scorch_ground), on
	# fixed spots so they stay put as the view moves
	if brush != null and brush.char_any:
		for k in range(int(floor((cam.x - half) / 0.9)), int(floor((cam.x + half) / 0.9)) + 1):
			var sx: float = k * 0.9 + 0.6 * fmod(absf(float(k)) * 0.618, 1.0)
			if not brush.burned_at(sx):
				continue
			var hh: float = 0.15 + 0.35 * fmod(absf(float(k)) * 0.731, 1.0)
			var gy: float = main.sim.surface_height(sx)
			draw_line(Vector2(sx, gy), Vector2(sx + 0.05, gy + hh), Color(0.08, 0.07, 0.06, 0.9), 0.05)
	# rain: a grey veil and slanting streaks falling past the view (snowflakes in the cold)
	if rain > 0.01:
		var cold: bool = blizzard or main.sim.biome_at(cam.x) == "tundra"
		draw_rect(Rect2(cam.x - half, cam.y - 30.0, half * 2.0, 60.0), Color(0.82, 0.86, 0.9, 0.42 * rain) if blizzard else Color(0.3, 0.34, 0.4, 0.34 * rain))
		if cold:
			_draw_snow(cam, half)
		else:
			_draw_rain(cam, half)
	# dust devils: a leaning, spinning column of dust and grit
	for d in devils:
		var g: float = main.sim.surface_height(d.x)
		var fade: float = minf(1.0, d.t / 2.0) * minf(1.0, (d.life - d.t) / 3.0)
		for k in 46:
			var u: float = float(k) / 46.0
			var hgt: float = u * 16.0
			var r: float = 1.0 + u * 2.8
			var a: float = _t * (7.0 - u * 3.0) + float(k) * 1.7
			var p := Vector2(d.x + cos(a) * r + sin(_t * 0.7 + u * 3.0) * u * 1.5, g + hgt)
			draw_circle(p, 0.7 + u * 0.7, Color(0.62, 0.5, 0.34, 0.3 * fade * (1.0 - u * 0.6)))
		# the skirt of dust it kicks up where it meets the ground
		for k in 9:
			var a3: float = _t * 5.0 + float(k) * 0.7
			draw_circle(Vector2(d.x + cos(a3) * 2.2, g + 0.3 + absf(sin(a3)) * 0.5), 0.9, Color(0.66, 0.54, 0.38, 0.28 * fade))
		for k in 10:
			var a2: float = _t * 9.0 + float(k) * 0.63
			draw_circle(Vector2(d.x + cos(a2) * (0.8 + k * 0.25), g + 0.3 + k * 0.5), 0.07, Color(0.35, 0.28, 0.2, 0.7 * fade))
	# sandstorm: a dust veil over the view with streaks
	if storm > 0.01:
		var top: float = cam.y + 30.0
		draw_rect(Rect2(cam.x - half, cam.y - 30.0, half * 2.0, 60.0), Color(0.72, 0.55, 0.32, 0.45 * storm))
		for k in 40:
			var sx := fmod(k * 13.7 - _t * 22.0, half * 2.0)
			if sx < 0.0:
				sx += half * 2.0
			var sy := fmod(k * 7.3, 26.0) - 13.0
			draw_line(Vector2(cam.x - half + sx, cam.y + sy), Vector2(cam.x - half + sx + 3.0, cam.y + sy - 0.3), Color(0.85, 0.7, 0.45, 0.3 * storm), 0.05)
		top = top


## a repeatable random number 0..1 for a drop (no lattice: every drop and every fall through the view gets its own)
func _h(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.0)

## rain in three depth layers (far: thin, faint, slow and drifting past slower; near: long, bright, fast). Each drop
## falls through the view at its own speed and slant and comes back at a new random spot every time, so there are no
## rows; the slant sways with the wind; near drops splash where they meet the ground
func _draw_rain(cam: Vector2, half: float) -> void:
	var W := half * 2.0
	var H := 60.0
	var top := cam.y + 30.0
	var wind := -2.2 + 1.4 * sin(_t * 0.21) + 0.6 * sin(_t * 0.67)   # m/s sideways: a slow, uneven sway
	# [share of the drops, fall m/s, streak length per m/s, width m, alpha, parallax]
	var layers := [[0.5, 17.0, 0.024, 0.04, 0.3, 0.55], [0.32, 23.0, 0.028, 0.055, 0.42, 0.8], [0.18, 30.0, 0.032, 0.075, 0.58, 1.0]]
	var total := minf(3000.0, 0.6 * W * H) * rain * (0.85 + 0.15 * sin(_t * 0.13))   # by the area in view; thickens and eases
	for li in layers.size():
		var L: Array = layers[li]
		for k in int(total * float(L[0])):
			var id := float(k) * 3.0 + float(li) + 0.5
			var spd: float = float(L[1]) * (0.8 + 0.4 * _h(id + 0.11))
			var ph: float = _h(id + 0.23) * H + _t * spd
			var cyc: float = floor(ph / H)
			var fallen: float = ph - cyc * H
			var vx: float = wind * (0.7 + 0.6 * _h(id + 0.37))
			var x: float = cam.x - half + fposmod(_h(id + cyc * 1.618) * W + vx * fallen / spd - cam.x * float(L[5]), W)
			var p := Vector2(x, top - fallen)
			if p.y < main.sim.surface_height(p.x) + 0.05:
				continue   # it has landed: no rain falling through the ground
			var dir := Vector2(vx, -spd).normalized()
			var a: float = float(L[4]) * rain * (0.7 + 0.3 * _h(id + 0.51))
			draw_line(p, p - dir * spd * float(L[2]), Color(0.78, 0.84, 0.94, a), float(L[3]))
	# splashes: a short crown of spray where a drop hits, each at a new random spot every time
	for k in int(minf(260.0, 2.2 * W) * rain):
		var id := float(k) + 900.5
		var period: float = 0.5 + 0.9 * _h(id)
		var ph: float = _t / period + _h(id + 0.3)
		var cyc: float = floor(ph)
		var u: float = (ph - cyc) * period / 0.22   # 0..1 over the splash's life
		if u > 1.0:
			continue
		var x: float = cam.x - half + _h(id + cyc * 2.414) * W
		var g: float = main.sim.surface_height(x)
		if g < cam.y - 30.0 or g > top:
			continue
		var c := Color(0.82, 0.88, 0.96, 0.55 * rain * (1.0 - u))
		var r: float = 0.08 + 0.22 * u
		var up: float = 0.16 * sin(u * PI)
		draw_line(Vector2(x, g), Vector2(x - r, g + up), c, 0.03)
		draw_line(Vector2(x, g), Vector2(x + r, g + up), c, 0.03)
		draw_line(Vector2(x - r * 0.4, g), Vector2(x + r * 0.4, g), c, 0.025)

## snow (and a blizzard's driven snow): flakes at random spots that drift and sway, near ones bigger and faster
func _draw_snow(cam: Vector2, half: float) -> void:
	var W := half * 2.0
	var H := 60.0
	var top := cam.y + 30.0
	var n := int(minf(2000.0, (0.25 if blizzard else 0.14) * W * H) * rain)
	for k in n:
		var id := float(k) + 0.5
		var near: float = _h(id + 0.7)
		var spd: float = (2.0 + 3.5 * near) * (1.6 if blizzard else 1.0)
		var ph: float = _h(id + 0.2) * H + _t * spd
		var cyc: float = floor(ph / H)
		var fallen: float = ph - cyc * H
		var drift: float = (-14.0 if blizzard else -0.8) * (0.6 + 0.8 * near)
		var x: float = cam.x - half + fposmod(_h(id + cyc * 1.618) * W + drift * fallen / spd - cam.x * (0.5 + 0.5 * near), W)
		x += sin(_t * (1.2 + _h(id + 0.4)) + id) * 0.25 * (1.0 - near * 0.5)
		var p := Vector2(x, top - fallen)
		if p.y < main.sim.surface_height(p.x) + 0.05:
			continue
		var a: float = (0.45 + 0.45 * near) * rain
		if blizzard:
			draw_line(p, p + Vector2(-0.3 - 0.4 * near, 0.08), Color(0.95, 0.97, 1.0, a), 0.03 + 0.05 * near)   # driven sideways
		else:
			draw_circle(p, 0.035 + 0.06 * near, Color(0.95, 0.97, 1.0, a))
