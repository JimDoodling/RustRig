extends Node2D
class_name BrushFireSystem
## Brush fires on a 1D grid along the ground. Each cell (CELL m wide) holds fuel, heat, flame intensity, char,
## wetness and smoke; fire spreads cell to cell, faster downwind and uphill, slows and dies in the wet, stops at
## firebreaks (dug ground, water, bare rock, burned land). The grid is a window of N cells that slides with the rig,
## so a fire left far behind is forgotten like the land itself.
##
## World units: metres, y up (the node sits in the world layer, like events.gd draws). The terrain height comes from
## `get_terrain_height_at_x` (main sets it to sim.surface_height); fuel from `get_fuel_at_x` (biome and ground).
##
## AI queries (all O(1) or bounded): get_heat_at_point, get_smoke_density_at_point, is_line_occluded_by_smoke,
## find_fire_spans_in_range, find_nearest_smoke_cover. Actions: ignite_at, apply_water_at, clear_fuel_at,
## set_rain_intensity.

const CELL := 0.5               # m per cell
const N := 2048                 # cells in the window (about 1 km)
const TICK := 0.05              # simulation step (s): 20 Hz, whatever the frame rate
const RECENTER := 96.0          # m the focus may wander from the window centre before the window slides

# ---- tuning (exported so a scene or the dev panel can poke them) ----
@export var ignition_threshold := 0.35       # heat at which fuel catches
@export var spread_rate := 0.62              # heat a burning cell gives each neighbour per second (at intensity 1)
@export var self_heat := 0.9                 # heat a burning cell keeps building in itself per second
@export var cool_rate := 0.12                # heat lost per second (more when wet or raining)
@export var burn_rate := 11.0                # fuel burned per second at intensity 1 (100 fuel: about 9 s of flames)
@export var wind_spread := 0.85              # downwind boost (upwind is cut by half that)
@export var slope_spread_factor := 0.6       # uphill boost per metre of rise between cells (per cell width)
@export var firebreak_dig_threshold := 0.45  # m the ground may change under a cell before it counts as dug out
@export var max_flame_height := 3.4          # m, at intensity 1
@export var smoke_rate := 0.55               # smoke made per second at intensity 1
@export var smoke_decay := 0.035             # fraction of smoke lost per second
@export var smoke_height := 14.0             # m the smoke bank reaches above the ground
@export var ignite_entity_threshold := 0.25  # intensity at which a cell sets things in it alight (damage)
@export var patchiness := 1.0                # 0: even brush everywhere; 1: thick and thin patches with bare gaps

var get_terrain_height_at_x: Callable        # (x: float) -> float
var get_fuel_at_x: Callable                  # (x: float) -> float 0..100 (optional; noise fallback)
var is_dug_at_x: Callable                    # (x: float) -> bool: the ground under x has been dug away (optional);
                                             # a trench or pit holds no brush and the fire can't cross it

var wind_velocity := 0.0                     # -1..1: + blows east
var rain_intensity := 0.0                    # 0..1

# ---- the grid ----
var origin_x := 0.0                          # world x of cell 0's left edge
var x_pos := PackedFloat32Array()
var surface_y := PackedFloat32Array()
var fuel := PackedFloat32Array()
var heat := PackedFloat32Array()
var intensity := PackedFloat32Array()
var char_amount := PackedFloat32Array()
var wetness := PackedFloat32Array()
var smoke := PackedFloat32Array()
var _filled := PackedByteArray()             # 1 once a cell has its terrain and fuel
var _amin := N                               # active range (cells with heat, flames or smoke)
var _amax := -1
var _acc := 0.0
var _t := 0.0
var _scorch_lo := INF                        # ground newly burned, sent to the terrain in batches
var _scorch_hi := -INF
var _scorch_t := 0.0
var _noise := FastNoiseLite.new()
var _ready_grid := false
var char_any := false                        # some ground in the window has burned (events draws charred stalks)

# ---- drawing ----
var flame_ribbon: MeshInstance2D
var flame_glow: MeshInstance2D
var smoke_layer: MeshInstance2D
var ember_particles: GPUParticles2D
var smoke_particles: GPUParticles2D
var steam_particles: GPUParticles2D
var view_x0 := -INF                          # what is on screen (main sets it each frame), metres
var view_x1 := INF

func _init() -> void:
	x_pos.resize(N); surface_y.resize(N); fuel.resize(N); heat.resize(N); intensity.resize(N)
	char_amount.resize(N); wetness.resize(N); smoke.resize(N)
	_filled.resize(N)
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.012          # patches of thick and thin brush tens of metres across
	_noise.fractal_octaves = 2

func _ready() -> void:
	# the smoke bank first, so the flames draw in front of its foot
	smoke_layer = MeshInstance2D.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/smoke_occlusion.gdshader")
	smoke_layer.material = sm
	add_child(smoke_layer)
	# a soft additive glow behind the flames (same mesh): lights the ground and the smoke's foot at night without
	# blowing the flames themselves out to white against a bright sky
	flame_glow = MeshInstance2D.new()
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/brush_fire_glow.gdshader")
	flame_glow.material = gm
	add_child(flame_glow)
	flame_ribbon = MeshInstance2D.new()
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/brush_fire.gdshader")
	flame_ribbon.material = fm
	add_child(flame_ribbon)
	ember_particles = _make_particles(Color(1.0, 0.55, 0.15), 0.16, 3.5, 6.0, 200, true)
	smoke_particles = _make_particles(Color(0.25, 0.23, 0.22, 0.5), 0.9, 6.0, 1.8, 90, false)
	steam_particles = _make_particles(Color(0.92, 0.94, 0.96, 0.55), 0.5, 1.6, 2.5, 60, false)
	steam_particles.one_shot = true
	steam_particles.emitting = false

## seed the noise from the world seed so the brush pattern is the same every visit
func set_seed(s: int) -> void:
	_noise.seed = s

# ---------------- the window ----------------
## keep the window around x (the rig): slides it, keeping what is still inside
func focus(x: float) -> void:
	if not _ready_grid:
		origin_x = snappedf(x - N * CELL * 0.5, CELL)
		_ready_grid = true
		return
	var centre: float = origin_x + N * CELL * 0.5
	if absf(x - centre) < RECENTER:
		return
	var shift: int = int(round((x - centre) / CELL))
	_slide(shift)

func _slide(shift: int) -> void:
	if shift == 0:
		return
	# (each array by name: packed arrays held in a plain Array literal may be copies)
	if absf(shift) >= N:
		x_pos.fill(0.0); surface_y.fill(0.0); fuel.fill(0.0); heat.fill(0.0); intensity.fill(0.0)
		char_amount.fill(0.0); wetness.fill(0.0); smoke.fill(0.0)
		_filled.fill(0)
	else:
		x_pos = _shifted(x_pos, shift); surface_y = _shifted(surface_y, shift); fuel = _shifted(fuel, shift)
		heat = _shifted(heat, shift); intensity = _shifted(intensity, shift); char_amount = _shifted(char_amount, shift)
		wetness = _shifted(wetness, shift); smoke = _shifted(smoke, shift)
		_filled = _shifted_bytes(_filled, shift)
	origin_x += shift * CELL
	_amin = clampi(_amin - shift, 0, N)
	_amax = clampi(_amax - shift, -1, N - 1)

## the array moved s cells toward 0 (s > 0) or away (s < 0), zeros coming in (slice + pad: native, no GDScript loop)
static func _shifted(a: PackedFloat32Array, s: int) -> PackedFloat32Array:
	var n := a.size()
	var pad := PackedFloat32Array()
	pad.resize(absi(s))
	if s > 0:
		var out := a.slice(s)
		out.append_array(pad)
		return out
	var out2 := pad
	out2.append_array(a.slice(0, n + s))
	return out2

static func _shifted_bytes(a: PackedByteArray, s: int) -> PackedByteArray:
	var n := a.size()
	var pad := PackedByteArray()
	pad.resize(absi(s))
	if s > 0:
		var out := a.slice(s)
		out.append_array(pad)
		return out
	var out2 := pad
	out2.append_array(a.slice(0, n + s))
	return out2

func cell_of(x: float) -> int:
	return int(floor((x - origin_x) / CELL))

func in_grid(i: int) -> bool:
	return i >= 0 and i < N

## a cell's terrain and fuel, filled the first time anything needs it
func _fill(i: int) -> void:
	if _filled[i] == 1:
		return
	_filled[i] = 1
	var x: float = origin_x + (i + 0.5) * CELL
	x_pos[i] = x
	surface_y[i] = _terrain(x)
	var f: float
	if get_fuel_at_x.is_valid():
		f = float(get_fuel_at_x.call(x))
	else:
		f = 100.0
	# patchy: thick brush, thin grass and bare gaps (natural breaks), from the noise
	var patch: float = lerpf(1.0, clampf(0.55 + _noise.get_noise_1d(x) * 0.9, 0.0, 1.0), patchiness)
	fuel[i] = f * patch
	if is_dug_at_x.is_valid() and bool(is_dug_at_x.call(x)):
		fuel[i] = 0.0   # a trench or a pit: a firebreak
	heat[i] = 0.0
	intensity[i] = 0.0
	char_amount[i] = 0.0
	wetness[i] = 0.0
	smoke[i] = 0.0

func _terrain(x: float) -> float:
	return float(get_terrain_height_at_x.call(x)) if get_terrain_height_at_x.is_valid() else 0.0

func _wake(i: int) -> void:
	_amin = mini(_amin, maxi(0, i - 1))
	_amax = maxi(_amax, mini(N - 1, i + 1))

# ---------------- simulation ----------------
func _physics_process(delta: float) -> void:
	if not _ready_grid:
		return
	var m = get_parent().get("main") if get_parent() != null else null
	if m != null and m.has_method("is_frozen") and m.is_frozen():
		return
	_acc += delta
	var steps := 0
	while _acc >= TICK and steps < 4:
		_acc -= TICK
		steps += 1
		_tick(TICK)
	if steps == 4:
		_acc = 0.0   # a long hitch: drop the backlog rather than spiral

func _tick(dt: float) -> void:
	_t += dt
	if _amax < _amin:
		_flush_scorch(dt)
		return
	var lo: int = maxi(0, _amin - 1)
	var hi: int = mini(N - 1, _amax + 1)
	for i in range(lo, hi + 1):
		_fill(i)
	var new_lo := N
	var new_hi := -1
	var w: float = clampf(wind_velocity, -1.0, 1.0)
	var eff_rain: float = rain_intensity
	# heat flows on a copy, so the order cells are visited in doesn't bias the spread
	var add := PackedFloat32Array()
	add.resize(hi - lo + 1)
	for i in range(lo, hi + 1):
		var k: int = i - lo
		# surface and firebreaks: ground dug away (or filled) under a cell takes its fuel with it
		if intensity[i] > 0.0 or heat[i] > 0.0:
			var ny: float = _terrain(x_pos[i])
			if absf(ny - surface_y[i]) > firebreak_dig_threshold or (fuel[i] > 0.0 and is_dug_at_x.is_valid() and bool(is_dug_at_x.call(x_pos[i]))):
				fuel[i] = 0.0
				heat[i] = 0.0
				intensity[i] = 0.0
			surface_y[i] = ny
		# weather: rain soaks the brush, dry air dries it out
		wetness[i] = clampf(wetness[i] + (eff_rain * 0.35 - 0.006) * dt, 0.0, 1.0)
		var I: float = intensity[i]
		if I > 0.0:
			# burning: eats its fuel, chars the ground, makes smoke, heats itself and its neighbours
			var burn: float = I * burn_rate * dt
			fuel[i] = maxf(0.0, fuel[i] - burn)
			char_amount[i] = minf(1.0, char_amount[i] + burn / 60.0)
			if char_amount[i] > 0.3:
				char_any = true
			smoke[i] += I * smoke_rate * dt
			add[k] += I * self_heat * dt
			for side in [-1, 1]:
				var j: int = i + side
				if j < lo or j > hi:
					continue
				var f: float = 1.0 + (w * wind_spread if float(side) * w > 0.0 else w * float(side) * wind_spread * 0.5)
				var rise: float = (surface_y[j] - surface_y[i]) / CELL
				f *= clampf(1.0 + rise * slope_spread_factor, 0.3, 2.5)   # flames lick uphill, creep down
				add[j - lo] += I * spread_rate * maxf(0.05, f) * dt
			# flames build while there is fuel and die back without it or in the rain
			if fuel[i] > 1.0 and heat[i] > ignition_threshold * 0.5:
				intensity[i] = minf(1.0, I + dt * (0.9 - eff_rain * 2.0) * (1.0 - wetness[i]))
			else:
				intensity[i] = maxf(0.0, I - dt * 0.6)
			intensity[i] = maxf(0.0, intensity[i] - eff_rain * dt * 0.8)
			if char_amount[i] > 0.5:
				_scorch_lo = minf(_scorch_lo, x_pos[i] - CELL * 0.5)
				_scorch_hi = maxf(_scorch_hi, x_pos[i] + CELL * 0.5)
	for i in range(lo, hi + 1):
		var k: int = i - lo
		heat[i] = clampf(heat[i] + add[k] - cool_rate * dt * (1.0 + wetness[i] * 3.0 + rain_intensity * 6.0), 0.0, 1.0)
		var eff_ign: float = ignition_threshold + wetness[i] * 0.5
		if intensity[i] <= 0.0 and heat[i] >= eff_ign and fuel[i] > 12.0:
			intensity[i] = 0.25
		# smoke drifts with the wind (a share passes to the downwind cell each tick) and thins out
		if smoke[i] > 0.001:
			var drift: float = clampf(absf(w) * 0.8 * dt / CELL, 0.0, 0.5)
			var j: int = i + (1 if w > 0.0 else -1)
			if drift > 0.0 and j >= 0 and j < N:
				_fill(j)
				var moved: float = smoke[i] * drift
				smoke[j] += moved
				smoke[i] -= moved
			# spread a little both ways too, so a bank widens as it ages
			smoke[i] *= 1.0 - (smoke_decay + rain_intensity * 0.15) * dt
			if smoke[i] < 0.002:
				smoke[i] = 0.0
		if intensity[i] > 0.0 or heat[i] > 0.0 or smoke[i] > 0.0:
			new_lo = mini(new_lo, i)
			new_hi = maxi(new_hi, i)
	# the smoke one cell past the range moved into it this tick: include it
	if new_hi >= 0:
		_amin = maxi(0, new_lo)
		_amax = mini(N - 1, new_hi + 1)
		while _amax > _amin and smoke[_amax] <= 0.0 and heat[_amax] <= 0.0 and intensity[_amax] <= 0.0:
			_amax -= 1
	else:
		_amin = N
		_amax = -1
	_flush_scorch(dt)

## burned ground goes to the terrain (its top layer draws charred) a couple of times a second, not every tick
func _flush_scorch(dt: float) -> void:
	_scorch_t += dt
	if _scorch_t < 0.5 or _scorch_hi < _scorch_lo:
		return
	_scorch_t = 0.0
	var m = get_parent().get("main") if get_parent() != null else null
	if m != null and m.sim != null:
		m.sim.scorch_ground(_scorch_lo, _scorch_hi)
	_scorch_lo = INF
	_scorch_hi = -INF

# ---------------- actions ----------------
func ignite_at(world_x: float, radius: float, heat_amount: float = 1.0) -> void:
	focus_if_unset(world_x)
	for i in range(cell_of(world_x - radius), cell_of(world_x + radius) + 1):
		if not in_grid(i):
			continue
		_fill(i)
		heat[i] = clampf(heat[i] + heat_amount, 0.0, 1.0)
		if fuel[i] > 12.0:
			intensity[i] = maxf(intensity[i], 0.35 * heat_amount)
		_wake(i)

func apply_water_at(world_x: float, radius: float, water_amount: float = 1.0) -> void:
	var hissed := 0.0
	for i in range(cell_of(world_x - radius), cell_of(world_x + radius) + 1):
		if not in_grid(i):
			continue
		_fill(i)
		hissed += intensity[i] + heat[i] * 0.5
		heat[i] = maxf(0.0, heat[i] - water_amount)
		intensity[i] = maxf(0.0, intensity[i] - water_amount * 1.5)
		wetness[i] = minf(1.0, wetness[i] + water_amount * 0.8)
		_wake(i)
	if hissed > 0.05 and steam_particles != null:
		steam_particles.position = Vector2(world_x, _terrain(world_x) + 0.5)
		steam_particles.amount_ratio = clampf(hissed / 4.0, 0.2, 1.0)
		steam_particles.restart()
		steam_particles.emitting = true

## trenching or bulldozing: the brush is gone, the fire can't cross
func clear_fuel_at(world_x: float, radius: float) -> void:
	for i in range(cell_of(world_x - radius), cell_of(world_x + radius) + 1):
		if not in_grid(i):
			continue
		_fill(i)
		fuel[i] = 0.0
		intensity[i] = 0.0
		heat[i] = 0.0

func set_rain_intensity(amount: float) -> void:
	rain_intensity = clampf(amount, 0.0, 1.0)

func focus_if_unset(x: float) -> void:
	if not _ready_grid:
		focus(x)

## forget everything: a new world (the window re-centres on the next focus)
func reset() -> void:
	_slide(N * 2)
	_ready_grid = false
	char_any = false
	_amin = N
	_amax = -1
	_scorch_lo = INF
	_scorch_hi = -INF

## put out every fire (dev)
func clear_all() -> void:
	heat.fill(0.0)
	intensity.fill(0.0)
	smoke.fill(0.0)
	_amin = N
	_amax = -1

# ---------------- queries ----------------
## 0..1 heat at a world point: the flames' intensity in the cell under it, full up to the flame top, fading above
## (a rig in a pit below the burning surface is out of it)
func get_heat_at_point(world_pos: Vector2) -> float:
	var i := cell_of(world_pos.x)
	if not in_grid(i) or _filled[i] == 0:
		return 0.0
	var I: float = intensity[i]
	if I <= 0.0:
		return 0.0
	var above: float = world_pos.y - surface_y[i]
	if above < -1.0:
		return 0.0
	var top: float = 0.4 + max_flame_height * I
	if above <= top:
		return I
	return I * clampf(1.0 - (above - top) / 3.0, 0.0, 1.0)

## 0..1 how thick the smoke is at a world point: the column's density, thickest a few metres up, thinning to the top
func get_smoke_density_at_point(world_pos: Vector2) -> float:
	var i := cell_of(world_pos.x)
	if not in_grid(i) or _filled[i] == 0:
		return 0.0
	var s: float = smoke[i]
	if s <= 0.0:
		return 0.0
	var d: float = smoke_density(s)
	var h: float = (world_pos.y - surface_y[i]) / bank_top(d)
	if h < -0.1 or h > 1.0:
		return 0.0
	var prof: float = clampf(h * 4.0 + 0.35, 0.0, 1.0) * clampf((1.0 - h) * 2.0, 0.0, 1.0)
	return clampf(d * prof, 0.0, 1.0)

## smoke amount -> 0..1 density: thickens fast, then saturates (a bank over a big fire is simply opaque)
static func smoke_density(s: float) -> float:
	return 1.0 - exp(-s * 1.2)

## how high the bank stands where it is this thick: thin haze hugs the ground, a thick column towers
func bank_top(d: float) -> float:
	return smoke_height * (0.45 + 0.55 * d)

## the smoke blocks the view between two points (samples along the segment)
func is_line_occluded_by_smoke(from_pos: Vector2, to_pos: Vector2, threshold: float = 0.6) -> bool:
	if _amax < _amin:
		return false
	var a := cell_of(minf(from_pos.x, to_pos.x))
	var b := cell_of(maxf(from_pos.x, to_pos.x))
	if b < _amin or a > _amax:
		return false
	var acc := 0.0
	for k in 8:
		var u: float = (float(k) + 0.5) / 8.0
		acc += get_smoke_density_at_point(from_pos.lerp(to_pos, u))
	return acc / 8.0 * 2.2 >= threshold or acc >= threshold * 3.0

## contiguous burning stretches between min_x and max_x: {start_x, end_x, center_x, max_intensity, avg_fuel}
func find_fire_spans_in_range(min_x: float, max_x: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var a: int = maxi(maxi(0, _amin), cell_of(min_x))
	var b: int = mini(mini(N - 1, _amax), cell_of(max_x))
	var cur := {}
	var n := 0
	var fsum := 0.0
	for i in range(a, b + 1):
		if intensity[i] > 0.05:
			if cur.is_empty():
				cur = {"start_x": x_pos[i] - CELL * 0.5, "max_intensity": 0.0}
				n = 0
				fsum = 0.0
			cur.end_x = x_pos[i] + CELL * 0.5
			cur.max_intensity = maxf(float(cur.max_intensity), intensity[i])
			n += 1
			fsum += fuel[i]
		elif not cur.is_empty():
			cur.center_x = (float(cur.start_x) + float(cur.end_x)) * 0.5
			cur.avg_fuel = fsum / maxf(1.0, float(n))
			out.append(cur)
			cur = {}
	if not cur.is_empty():
		cur.center_x = (float(cur.start_x) + float(cur.end_x)) * 0.5
		cur.avg_fuel = fsum / maxf(1.0, float(n))
		out.append(cur)
	return out

## the nearest smoke thick enough to hide in, over ground that isn't burning: {found, target_x, density}
func find_nearest_smoke_cover(origin_x: float, search_radius: float, min_density: float = 0.45) -> Dictionary:
	var c := cell_of(origin_x)
	var r: int = int(ceil(search_radius / CELL))
	for d in r + 1:
		for side in ([0] if d == 0 else [-1, 1]):
			var i: int = c + d * side
			if not in_grid(i) or i < _amin or i > _amax or _filled[i] == 0:
				continue
			# density at head height in the bank
			var dens: float = get_smoke_density_at_point(Vector2(x_pos[i], surface_y[i] + 1.5))
			if dens >= min_density and heat[i] < 0.2 and intensity[i] <= 0.0:
				return {"found": true, "target_x": x_pos[i], "density": dens}
	return {"found": false, "target_x": origin_x, "density": 0.0}

## 0..1 flame intensity at x (the old events.flame_at)
func flame_at(x: float) -> float:
	var i := cell_of(x)
	return intensity[i] if in_grid(i) and _filled[i] == 1 else 0.0

## the ground at x has burned
func burned_at(x: float) -> bool:
	var i := cell_of(x)
	return in_grid(i) and _filled[i] == 1 and char_amount[i] > 0.3

## how far the fire around x0 has reached on each side: [west m, east m] (tests, the HUD)
func reach_from(x0: float) -> Vector2:
	var c := cell_of(x0)
	if not in_grid(c):
		return Vector2.ZERO
	var w := 0
	while c - w - 1 >= 0 and (char_amount[c - w - 1] > 0.05 or intensity[c - w - 1] > 0.0):
		w += 1
	var e := 0
	while c + e + 1 < N and (char_amount[c + e + 1] > 0.05 or intensity[c + e + 1] > 0.0):
		e += 1
	return Vector2(w * CELL, e * CELL)

func any_burning() -> bool:
	if _amax < _amin:
		return false
	for i in range(_amin, _amax + 1):
		if intensity[i] > 0.0:
			return true
	return false

# ---------------- drawing ----------------
func _process(_delta: float) -> void:
	_build_meshes()

func _build_meshes() -> void:
	if not _ready_grid or _amax < _amin:
		flame_ribbon.mesh = null
		flame_glow.mesh = null
		smoke_layer.mesh = null
		ember_particles.emitting = false
		smoke_particles.emitting = false
		return
	var a: int = maxi(_amin, cell_of(view_x0) - 2)
	var b: int = mini(_amax, cell_of(view_x1) + 2)
	# flame ribbon: a quad per burning cell, bottom on the ground, top at the flame height; the shader makes tongues
	var fv := PackedVector2Array()
	var fuv := PackedVector2Array()
	var fc := PackedColorArray()
	# smoke: a tall quad per smoky cell, alpha from the density; neighbours share edges so the bank is smooth
	var sv := PackedVector2Array()
	var suv := PackedVector2Array()
	var sc := PackedColorArray()
	var fire_lo := INF
	var fire_hi := -INF
	var fire_sum := 0.0
	for i in range(a, b + 1):
		if _filled[i] == 0:
			continue
		var x0: float = x_pos[i] - CELL * 0.5
		var x1: float = x_pos[i] + CELL * 0.5
		var y0: float = surface_y[i]
		var y1: float = surface_y[mini(i + 1, N - 1)] if _filled[mini(i + 1, N - 1)] == 1 else y0
		var I: float = intensity[i]
		if I > 0.02:
			# intensities blurred (3 taps) and each edge shared with its neighbour, so the band rises and tapers
			# smoothly instead of in cell-wide steps
			var il: float = (_soft_i(i - 1) + _soft_i(i)) * 0.5
			var ir: float = (_soft_i(i) + _soft_i(i + 1)) * 0.5
			_quad(fv, fuv, fc, Vector2(x0, y0 - 0.05), Vector2(x1, y1 - 0.05), max_flame_height * (0.15 + 0.85 * il), max_flame_height * (0.15 + 0.85 * ir), x0, x1, il, ir, wind_velocity * 0.6)
			fire_lo = minf(fire_lo, x0)
			fire_hi = maxf(fire_hi, x1)
			fire_sum += I
		elif char_amount[i] > 0.3 and heat[i] > 0.04:
			# smouldering ash behind the front: low glowing licks that die as the ground cools
			var g: float = clampf(heat[i] * 0.5, 0.0, 0.18)
			_quad(fv, fuv, fc, Vector2(x0, y0 - 0.05), Vector2(x1, y1 - 0.05), 0.35, 0.35, x0, x1, g, g, 0.0)
		var s: float = smoke[i]
		if s > 0.01:
			var s1: float = smoke[mini(i + 1, N - 1)]
			var d0: float = smoke_density(s)
			var d1: float = smoke_density(s1)
			_quad_smoke(sv, suv, sc, x0, x1, y0, y1, bank_top(d0), bank_top(d1), d0, d1, wind_velocity * 0.5)
	flame_ribbon.mesh = _mesh(fv, fuv, fc)
	flame_glow.mesh = flame_ribbon.mesh
	smoke_layer.mesh = _mesh(sv, suv, sc)
	var mat := smoke_layer.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("wind", wind_velocity)
	# embers and soot over the fire on screen
	if fire_hi > fire_lo:
		var mid: float = (fire_lo + fire_hi) * 0.5
		var gy: float = _terrain(mid)
		for p in [ember_particles, smoke_particles]:
			p.position = Vector2(mid, gy + 0.6)
			(p.process_material as ParticleProcessMaterial).emission_box_extents = Vector3((fire_hi - fire_lo) * 0.5, 0.4, 0)
			(p.process_material as ParticleProcessMaterial).direction = Vector3(wind_velocity * 0.6, 1.0, 0)
			(p.process_material as ParticleProcessMaterial).gravity = Vector3(wind_velocity * 3.0, 0.6 if p == ember_particles else 0.3, 0)
			p.amount_ratio = clampf(fire_sum / 30.0, 0.15, 1.0)
			p.emitting = true
	else:
		ember_particles.emitting = false
		smoke_particles.emitting = false

static func _quad(v: PackedVector2Array, uv: PackedVector2Array, c: PackedColorArray, b0: Vector2, b1: Vector2, h0: float, h1: float, u0: float, u1: float, i0: float, i1: float, lean: float) -> void:
	# lean: the tops blow downwind by this much per metre of height
	var t0 := b0 + Vector2(lean * h0, h0)
	var t1 := b1 + Vector2(lean * h1, h1)
	v.append_array([b0, b1, t1, b0, t1, t0])
	# u: world metres (the shader's noise follows the ground, not the screen); v: 0 at the base, 1 at the top
	uv.append_array([Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 0), Vector2(u1, 1), Vector2(u0, 1)])
	var c0 := Color(1, 1, 1, i0)
	var c1 := Color(1, 1, 1, i1)
	c.append_array([c0, c1, c1, c0, c1, c0])

static func _quad_smoke(v: PackedVector2Array, uv: PackedVector2Array, c: PackedColorArray, x0: float, x1: float, y0: float, y1: float, h0: float, h1: float, d0: float, d1: float, lean: float) -> void:
	var b0 := Vector2(x0, y0 - 0.3)
	var b1 := Vector2(x1, y1 - 0.3)
	var t0 := Vector2(x0 + lean * h0, y0 + h0)
	var t1 := Vector2(x1 + lean * h1, y1 + h1)
	v.append_array([b0, b1, t1, b0, t1, t0])
	uv.append_array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, 1), Vector2(x0, 0), Vector2(x1, 1), Vector2(x0, 1)])
	var c0 := Color(1, 1, 1, d0)
	var c1 := Color(1, 1, 1, d1)
	c.append_array([c0, c1, c1, c0, c1, c0])

## a cell's flame intensity, blurred with its neighbours (drawing only)
func _soft_i(i: int) -> float:
	if i < 0 or i >= N:
		return 0.0
	return intensity[maxi(i - 1, 0)] * 0.25 + intensity[i] * 0.5 + intensity[mini(i + 1, N - 1)] * 0.25

static func _mesh(v: PackedVector2Array, uv: PackedVector2Array, c: PackedColorArray) -> ArrayMesh:
	if v.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _make_particles(col: Color, size: float, life: float, speed: float, amount: int, glow: bool) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(2, 0.4, 0)
	pm.direction = Vector3(0, 1, 0)          # up (the world layer is y up)
	pm.spread = 25.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, 0.6 if glow else 0.3, 0)   # hot air carries them up
	pm.scale_min = size * 0.6 / 32.0   # the dot texture is 32 px: px -> metres
	pm.scale_max = size * 1.4 / 32.0
	pm.damping_min = 0.3
	pm.damping_max = 0.8
	var ramp := Gradient.new()
	ramp.set_color(0, col)
	ramp.set_color(1, Color(col, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.local_coords = true   # simulate in this node's space: metres, y up (global would be screen pixels, y down)
	# a soft round dot, 1 m across, scaled by `scale`
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	p.texture = ImageTexture.create_from_image(img)
	if glow:
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = cm
	add_child(p)
	return p
