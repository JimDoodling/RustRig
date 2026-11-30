extends Node
## IRONROAD vertical slice. Physics and terrain live in the C++ sim core (IronSim); this script handles
## input, the rig economy, salvage, the mining drone, rendering and UI. World units are metres with y up;
## the world root is scaled by PPM with a flipped y so everything below it works in metres.

const PPM := 34.0
const CHUNK_W := 8.0  # metres per terrain chunk (32 cells x 0.25 m)
const PG := 0.5

const BODY_HIT_MIN := 4.5   # m/s approach speed before a body part takes damage
const BODY_HIT_K := 1.6
const WHEEL_HIT_MIN := 6.5
const WHEEL_HIT_K := 0.7
const HIT_COOLDOWN := 0.45
const WINCH_RANGE := 16.0
# drone (prototype tuning)
const DRONE_SPEED := 7.0
const DRONE_RANGE := 40.0
const DRONE_CAP := 20
const ALLY_DRONE_COST := {"iron_plate": 18, "copper_ingot": 10}
const ALLY_TURRET_COST := {"iron_plate": 20, "copper_ingot": 8}
const DRONE_REACH := 3.4
const REPAIR_RATE := 9.0      # HP per second
const REPAIR_HP_PER_IRON := 2.0

var sim: IronSim
var econ := Economy.new()
var wrecks: Wrecks
var combat: Combat
var player_hp := 100.0
var ref_pos := Vector2.ZERO
var craft_open := false
var tool := 1               # on foot: 1 pickaxe, 2 rifle
var tool_tier := 2.0       # catalog: hand tools dig hardness <= 2
var tool_power := 6.0
var tool_name := "Pickaxe"
var rifle_cool := 0.0
var drone_tier := 3.0
var drone_power := 8.0
var cmd_on := false
var cmd_drag = null         # screen-space drag start
const SAVE_PATH := "user://ironroad_save.dat"
const SAVE_VERSION := 1
const SEED := 1337
var paused := false
var help_open := false
var zoom := 1.0
const ARM_REACH := 2.4
const SHAFT_MAX := 30.0
var gates: Array = []
var gate_next_x := 420.0
var gpr_t := 0.0
var world_root: Node2D
var terrain_root: Node2D
var vehicle_view: VehicleView
var camera: Camera2D
var hud: Hud
var sky: SkyView
var chunk_nodes := {}  # chunk index -> [MeshInstance2D fill, MeshInstance2D lines]

var parts: Array = []
var mode := "drive"     # drive | build | foot | drone
var build_sel := 0
var build_rot := 0
var winch_sel := 0
var rotor_on := false
var piston_out := [false, false, false, false]
var dump_open := false
var salvage_t := 0.0
var autotest := false
var frame_count := 0
var test_log := {}
var sim_time := 0.0

# drone
var drone := {"state": "docked", "batt": 100.0, "hold": {}, "prev": "drive", "beam": null, "rbeam": null, "repair_acc": 0.0}

func _ready() -> void:
	autotest = "--autotest" in OS.get_cmdline_user_args()
	sim = IronSim.new()
	add_child(sim)
	sim.init_world(SEED)
	sim.set_ore_table(Catalog.earth_ore_table())

	sky = SkyView.new()
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -10
	sky_layer.add_child(sky)
	add_child(sky_layer)

	world_root = Node2D.new()
	world_root.scale = Vector2(PPM, -PPM)
	add_child(world_root)
	terrain_root = Node2D.new()
	world_root.add_child(terrain_root)
	wrecks = Wrecks.new()
	wrecks.sim = sim
	world_root.add_child(wrecks)
	combat = Combat.new()
	combat.main = self
	combat.sim = sim
	world_root.add_child(combat)
	vehicle_view = VehicleView.new()
	world_root.add_child(vehicle_view)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	add_child(camera)
	camera.make_current()

	hud = Hud.new()
	var hud_layer := CanvasLayer.new()
	hud_layer.add_child(hud)
	add_child(hud_layer)

	parts = Parts.starter()
	for p in parts:
		p["hp_left"] = Parts.DEFS[p.t].hp
	econ.update_stats(parts)
	sim.build_vehicle(Parts.to_sim(parts), Vector2(0, sim.surface_height(0) + 1.05), 0.0)

func _process(delta: float) -> void:
	if paused:
		delta = 0.0
	frame_count += 1
	sim_time += delta
	var throttle := 0.0
	var tilt := 0.0
	var brake := false
	var thrust := false
	if cmd_on:
		brake = true
	elif mode == "drive":
		throttle = _key(KEY_D) - _key(KEY_A)
		tilt = _key(KEY_W) - _key(KEY_S)
		brake = Input.is_key_pressed(KEY_SPACE)
		thrust = Input.is_key_pressed(KEY_SHIFT)
	elif mode == "foot" and not cmd_on:
		var space := Input.is_key_pressed(KEY_SPACE)
		sim.set_player_input(_key(KEY_D) - _key(KEY_A), space or Input.is_key_pressed(KEY_W), space)
	elif mode == "drone":
		brake = true
		if drone.prev == "foot":
			sim.set_player_input(0, false, false)
	if autotest:
		throttle = _autotest_controls()
	if throttle != 0.0 and econ.fuel <= 0.0:
		throttle = 0.0
		if frame_count % 120 == 0:
			hud.toast("Out of fuel: dig or salvage coal")
	sim.set_controls(throttle, brake, tilt)
	sim.set_actuators(thrust and econ.fuel > 0.0, rotor_on and mode == "drive")
	_drone_update(delta)
	sim.set_cargo_mass(econ.cargo_mass())
	sim.step(delta)
	_apply_impacts()
	for m in econ.tick(delta, throttle != 0.0 or thrust):
		hud.toast(m)

	var st: Dictionary = sim.vehicle_state()
	var ps: Dictionary = sim.player_state()
	var ref: Vector2 = ps.pos if mode == "foot" or (mode == "drone" and drone.prev == "foot") else st.com
	var ref_vel: Vector2 = ps.vel if not ps.is_empty() and ref == ps.pos else st.vel
	ref_pos = ref
	_update_director(ref, st)
	if not (autotest and test_log.get("no_combat", false)):
		combat.update(delta, ref, ref_vel, st)
	_update_drills(delta, st)
	if mode == "foot" and not cmd_on:
		var on_ladder: bool = _ladder_at(ps.pos) or _ladder_at(ps.pos + Vector2(0, -0.6))
		sim.set_player_climb(on_ladder, test_log.get("climb", 0.0) if autotest else _key(KEY_W) - _key(KEY_S))
	st = sim.vehicle_state()
	if not ps.is_empty():
		player_hp = minf(100.0, player_hp + delta * 2.0)
	if mode == "foot" and ps.pos.distance_to(st.com) < 3.0 and Economy.ore_count(econ.pack) > 0:
		var n: int = econ.unload_pack()
		if n > 0:
			hud.toast("Unloaded %d ore into the rig" % n)
	_salvage_tick(delta, mode == "foot" and (Input.is_key_pressed(KEY_F) or test_log.get("hold_f", false)))
	wrecks.ensure(st.pos.x)
	wrecks.queue_redraw()

	vehicle_view.state = st
	vehicle_view.player = ps
	vehicle_view.drone = sim.drone_state()
	vehicle_view.drone_beam = drone.beam
	vehicle_view.drone_rbeam = drone.rbeam
	vehicle_view.parts = parts
	vehicle_view.thrusting = thrust
	vehicle_view.rotor_on = rotor_on
	vehicle_view.winch_sel = winch_sel
	vehicle_view.drone_docked = drone.state == "docked"
	vehicle_view.build_mode = mode == "build"
	vehicle_view.ghost = _ghost_info(st) if mode == "build" else {}
	vehicle_view.queue_redraw()

	var target: Vector2 = st.get("com", Vector2.ZERO)
	var lead: float = st.get("vel", Vector2.ZERO).x * 8.0
	if mode == "foot":
		target = ps.pos
		lead = 0.0
	elif mode == "drone":
		target = sim.drone_state().pos
		lead = 0.0
	camera.position = Vector2(target.x * PPM + lead, -(target.y + 1.5) * PPM)
	if not cmd_on:
		camera.zoom = camera.zoom.lerp(Vector2(zoom, zoom), 0.15)
	_update_terrain_view()
	rifle_cool -= delta
	if mode == "foot" and not cmd_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if tool == 2:
			_fire_rifle()
		else:
			_dig_on_foot(delta)
	if mode == "foot" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and econ.pack.dirt > 0:
		_place_dirt_at_cursor()
	sky.cam_x = camera.position.x
	sky.queue_redraw()
	hud.refresh(self, st)

func _key(k: Key) -> float:
	return 1.0 if Input.is_key_pressed(k) else 0.0

func world_to_screen(w: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * (w * Vector2(PPM, -PPM))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F5:
				save_game()
				return
			KEY_F9:
				load_game()
				return
			KEY_P:
				paused = not paused
				hud.toast("Paused (P to resume)" if paused else "Resumed")
				return
			KEY_H, KEY_F1:
				help_open = not help_open
				return
	if paused:
		return
	if cmd_on:
		_command_input(event)
		return
	if event is InputEventMouseButton and event.pressed and mode != "build":
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = minf(1.6, zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = maxf(0.5, zoom / 1.1)
	if event is InputEventKey and event.pressed and not event.echo:
		if craft_open:
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				craft(event.keycode - KEY_1)
				return
			if event.keycode == KEY_C or event.keycode == KEY_ESCAPE:
				craft_open = false
				return
		if dump_open:
			if event.keycode >= KEY_1 and event.keycode <= KEY_7:
				_dump(econ.dump_items()[event.keycode - KEY_1], event.shift_pressed)
				return
			if event.keycode == KEY_J or event.keycode == KEY_ESCAPE:
				dump_open = false
				return
		match event.keycode:
			KEY_B:
				if mode == "foot" or mode == "drone":
					return
				mode = "drive" if mode == "build" else "build"
				sim.set_jacked(mode == "build")
			KEY_E:
				_toggle_foot()
			KEY_Q:
				_toggle_drone()
			KEY_V:
				if mode == "drive":
					rotor_on = not rotor_on
					hud.toast("Rotors " + ("on" if rotor_on else "off"))
			KEY_J:
				if mode != "build":
					dump_open = true
					craft_open = false
			KEY_C:
				if mode != "build":
					craft_open = true
					dump_open = false
			KEY_F:
				if mode == "drive":
					_toggle_drill()
			KEY_Z:
				if mode == "drive" or mode == "foot":
					_toggle_command()
			KEY_T:
				if mode == "drive":
					_fire_winch()
			KEY_G:
				if mode == "foot":
					if econ.pack.charges <= 0:
						hud.toast("No charges. Craft some (C)")
					else:
						econ.pack.charges -= 1
						combat.throw_charge(sim.player_state().pos, mouse_world())
					return
				var n: int = sim.vehicle_state().get("winches", []).size()
				if n > 0:
					winch_sel = (winch_sel + 1) % n
					hud.toast("Winch %d selected" % (winch_sel + 1))
			KEY_BACKSPACE:
				if mode == "drive":
					sim.recover_upright()
					hud.toast("Rig righted")
			KEY_R:
				if mode == "build":
					build_rot = (build_rot + 1) % 4
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					var n: int = event.keycode - KEY_1
					if mode == "build":
						build_sel = clampi(n, 0, Parts.BUILD_LIST.size() - 1)
					elif mode == "foot" and n < 2:
						tool = n + 1
						hud.toast("Rifle" if tool == 2 else tool_name)
					elif mode == "drive" and n < 4:
						piston_out[n] = not piston_out[n]
						sim.set_piston(n + 1, piston_out[n])
				elif event.keycode == KEY_0 and mode == "build":
					build_sel = mini(9, Parts.BUILD_LIST.size() - 1)
	if event is InputEventMouseButton and event.pressed:
		if mode == "build":
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_place_part()
				MOUSE_BUTTON_RIGHT:
					_remove_part()
				MOUSE_BUTTON_WHEEL_UP:
					build_sel = (build_sel + Parts.BUILD_LIST.size() - 1) % Parts.BUILD_LIST.size()
				MOUSE_BUTTON_WHEEL_DOWN:
					build_sel = (build_sel + 1) % Parts.BUILD_LIST.size()
		elif mode == "drive" and event.button_index == MOUSE_BUTTON_MIDDLE:
			_fire_winch()

# ---------------- driver on foot ----------------
func _toggle_foot() -> void:
	var st: Dictionary = sim.vehicle_state()
	if mode == "drive":
		var cp: Vector2 = st.pos
		for p in parts:
			if p.t == "cockpit":
				cp = st.pos + Vector2(p.x * PG, p.y * PG + 1.2).rotated(st.angle)
		sim.spawn_player(cp)
		mode = "foot"
		hud.toast("On foot: E to board when close, hold F to salvage")
	elif mode == "foot":
		var ps: Dictionary = sim.player_state()
		if ps.pos.distance_to(st.com) > 3.5:
			hud.toast("Too far from the rig")
			return
		var n: int = econ.unload_pack()
		if n > 0:
			hud.toast("Unloaded %d ore into the rig" % n)
		sim.remove_player()
		mode = "drive"

func _dig_on_foot(delta: float) -> void:
	var w: Vector2 = mouse_world()
	if w.distance_to(sim.player_state().pos) > 3.6:
		return
	var got: Dictionary = sim.dig(w, 0.4, delta * tool_power, tool_tier)
	var left: Dictionary = econ.add_pack(got)
	for k in got:
		if k != "dirt":
			hud.toast("+%d %s" % [got[k] - left.get(k, 0), Catalog.item_name(k)])
	for k in left:
		if k != "dirt":
			hud.toast("Pack full: carry ore back to the rig")

func _place_dirt_at_cursor() -> void:
	var w: Vector2 = mouse_world()
	var pp: Vector2 = sim.player_state().pos
	if w.distance_to(pp) > 3.6 or w.distance_to(pp) < 1.0 or sim.is_solid(w):
		return
	sim.place_dirt(w, 0.4)
	econ.pack.dirt -= 1

# ---------------- sensors and the terrain director ----------------
func radar_range() -> float:
	var r := 0.0
	for p in parts:
		r = maxf(r, Parts.DEFS[p.t].get("radar", 0.0))
	return r

func gpr_range() -> float:
	for p in parts:
		if Parts.DEFS[p.t].has("gpr"):
			return Parts.DEFS[p.t].gpr
	return 0.0

## how tall a wall this rig can get over: base climb, plus winch, thrust-to-weight and big wheels (prototype)
func rig_capability() -> float:
	var step := 1.1
	var st: Dictionary = sim.vehicle_state()
	var mass: float = st.get("mass", 2000.0)
	var thrusters := 0
	var big := 0
	var winch := false
	for p in parts:
		match p.t:
			"winch": winch = true
			"thruster": thrusters += 1
			"bigwheel", "treadwheel": big += 1
	if winch:
		step += 3.2
	step += thrusters * 16000.0 / (mass * 9.8) * 2.5 + big * 0.4
	return step

func _near_outpost_x(x: float) -> bool:
	for k in range(maxi(0, int(floor((x - 270.0) / 300.0)) - 1), int(floor((x - 150.0) / 300.0)) + 2):
		if absf(150.0 + k * 300.0 + Wrecks.h1(k, 501) * 120.0 - x) < 110.0:
			return true
	return false

## ridge gates are decided ~500 m ahead and sized from what the rig can climb now, with a salvage cache behind
func _update_director(ref: Vector2, st: Dictionary) -> void:
	while gate_next_x < ref.x + 520.0:
		if _near_outpost_x(gate_next_x):
			gate_next_x += 115.0
			continue
		var cap := rig_capability()
		var h: float = clampf(cap * (1.05 + Wrecks.h1(gate_next_x, 701) * 0.2), 2.6, 11.0)
		gates.append({"x": gate_next_x, "h": h, "warned": false, "passed": false})
		sim.add_gate(gate_next_x, h)
		wrecks.list.append(wrecks.make_wreck(gate_next_x + 44.0, "cache", 3))
		gate_next_x += 480.0 + Wrecks.h1(gate_next_x, 702) * 360.0
	for g in gates:
		if not g.warned and g.x > ref.x and g.x - ref.x < 140.0:
			g.warned = true
			hud.toast("Ridge ahead: %.1f m wall. Winch up, use thrusters, or dig a ramp" % g.h)
		if not g.passed and ref.x > g.x + 8.0 and ref.y > sim.base_surface_height(ref.x) + g.h * 0.6:
			g.passed = true
			hud.toast("Ridge cleared! Salvage cache ahead")
	# ground-penetrating radar pulses twice a second
	var gr := gpr_range()
	gpr_t -= get_process_delta_time()
	if gr > 0.0 and gpr_t <= 0.0 and not st.is_empty():
		gpr_t = 0.5
		sim.reveal(st.com, gr)

# ---------------- combat hooks ----------------
## index of the rig part covering a world point, or -1
func rig_part_at(w: Vector2) -> int:
	var st: Dictionary = sim.vehicle_state()
	if st.is_empty():
		return -1
	for wh in st.wheels:
		if wh.pos.distance_to(w) < wh.r:
			return wh.part
	var local: Vector2 = (w - st.pos).rotated(-st.angle)
	var gx := int(round(local.x / PG))
	var gy := int(round(local.y / PG))
	if absf(local.x - gx * PG) > 0.26 or absf(local.y - gy * PG) > 0.26:
		return -1
	var i := _part_at(gx, gy)
	if i >= 0 and Parts.DEFS[parts[i].t].has("wheel_r"):
		return -1
	return i

func damage_part(i: int, dmg: float) -> void:
	if i < 0 or i >= parts.size() or parts[i].t == "cockpit":
		return
	parts[i].hp_left = parts[i].get("hp_left", Parts.DEFS[parts[i].t].hp) - dmg
	if parts[i].hp_left <= 0.0:
		_break_parts()

func damage_radius(at: Vector2, r: float, dmg: float) -> void:
	if dmg <= 0.0:
		return
	var st: Dictionary = sim.vehicle_state()
	var hits := []
	for i in parts.size():
		var d: float = _part_world(st, i).distance_to(at)
		if d < r:
			hits.append([i, ceilf(dmg * (1.0 - d / r))])
	var broke := false
	for h in hits:
		if parts[h[0]].t == "cockpit":
			continue
		parts[h[0]].hp_left -= h[1]
		broke = broke or parts[h[0]].hp_left <= 0.0
	if broke:
		_break_parts()

func player_hit_test(w: Vector2) -> bool:
	var ps: Dictionary = sim.player_state()
	return not ps.is_empty() and absf(ps.pos.x - w.x) < 0.35 and absf(ps.pos.y - w.y) < 0.85

func hit_player(dmg: float) -> void:
	player_hp -= dmg
	if player_hp <= 0.0:
		player_hp = 60.0
		econ.pack = {"dirt": 0, "coal": 0, "iron_ore": 0, "copper_ore": 0, "gold_ore": 0, "crystal": 0, "charges": econ.pack.charges}
		sim.remove_player()
		if drone.state != "docked":
			drone.prev = "drive"
		mode = "drive" if mode == "foot" else mode
		hud.toast("You were knocked out and dragged back to the rig (pack lost)")

# ---------------- workshop, rifle ----------------
func craft(i: int) -> void:
	if i < 0 or i >= Economy.RECIPES.size():
		return
	var r: Dictionary = Economy.RECIPES[i]
	if mode == "foot" and sim.player_state().pos.distance_to(sim.vehicle_state().com) > 6.0:
		hud.toast("Crafting uses the rig workshop, so get closer")
		return
	for k in r.cost:
		if econ.cargo.get(k, 0) < r.cost[k]:
			hud.toast("Need %d %s in cargo" % [r.cost[k], Catalog.item_name(k)])
			return
	for k in r.cost:
		econ.cargo[k] -= r.cost[k]
	match r.do:
		"forge_iron": econ.cargo.iron_plate += 1
		"forge_copper": econ.cargo.copper_ingot += 1
		"pick2":
			tool_tier = 3.0
			tool_power = 10.0
			tool_name = "Pickaxe Mk II"
		"laser":
			tool_tier = 5.0
			tool_power = 18.0
			tool_name = "Mining laser"
		"charges": econ.pack.charges += 3
		"repair_all":
			for p in parts:
				p.hp_left = Parts.DEFS[p.t].hp
		"drone_laser":
			drone_tier = 5.0
			drone_power = 16.0
	hud.toast("Crafted: " + r.n)

func _fire_rifle() -> void:
	if rifle_cool > 0.0:
		return
	rifle_cool = 0.16
	var pp: Vector2 = sim.player_state().pos + Vector2(0, 0.35)
	var d: Vector2 = (mouse_world() - pp).normalized()
	combat._shoot(pp + d * 0.6, d * 40.0, 1.2, true, 1.0)

# ---------------- save games ----------------
const RUNTIME_PART_KEYS := ["cool", "flash", "aim", "hit_t", "active", "ext", "len", "spin"]

func save_game() -> void:
	if mode != "drive":
		hud.toast("Board the rig and leave build mode to save")
		return
	var st: Dictionary = sim.vehicle_state()
	var ps := []
	for p in parts:
		var q: Dictionary = p.duplicate()
		for k in RUNTIME_PART_KEYS:
			q.erase(k)
		ps.append(q)
	var outs := []
	for o in combat.outposts:
		outs.append({"k": o.k, "hp": o.hp, "dead": o.dead})
	var bands := []
	for b in combat.bands:
		var q: Dictionary = b.duplicate()
		q.erase("members")
		if q.state == "engaged":
			q.state = "roam"
		bands.append(q)
	var allies := []
	for a in combat.allies:
		allies.append({"kind": a.kind, "pos": a.pos, "hp": a.hp})
	var data := {
		"version": SAVE_VERSION, "seed": SEED, "parts": ps, "pos": st.pos, "angle": st.angle,
		"cargo": econ.cargo, "pack": econ.pack, "fuel": econ.fuel, "stock": econ.stock,
		"tool": [tool_tier, tool_power, tool_name], "drone": [drone_tier, drone_power, drone.batt],
		"wrecks": wrecks.list, "wreck_next_x": wrecks.next_x, "gates": gates, "gate_next_x": gate_next_x,
		"outposts": outs, "bands": bands, "band_next_x": combat.band_next_x, "allies": allies,
		"terrain": sim.export_terrain(), "player_hp": player_hp,
	}
	var f := FileAccess.open_compressed(SAVE_PATH, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		hud.toast("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(data)
	f.close()
	hud.toast("Game saved")

func load_game() -> bool:
	var f := FileAccess.open_compressed(SAVE_PATH, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		hud.toast("No save game yet (F5 saves)")
		return false
	var data = f.get_var()
	f.close()
	if typeof(data) != TYPE_DICTIONARY or data.get("version", 0) != SAVE_VERSION:
		hud.toast("Save game is from another version")
		return false
	if cmd_on:
		_toggle_command()
	# fresh world from the same seed, then replay the director's changes and the player's digging
	sim.remove_player()
	sim.remove_drone()
	sim.init_world(data.seed)
	sim.set_ore_table(Catalog.earth_ore_table())
	for cx in chunk_nodes.keys():
		for n in chunk_nodes[cx]:
			n.queue_free()
	chunk_nodes.clear()
	gates = data.gates
	gate_next_x = data.gate_next_x
	for g in gates:
		sim.add_gate(g.x, g.h)
	combat.drones.clear()
	combat.raiders.clear()
	combat.bullets.clear()
	combat.charges.clear()
	combat.allies.clear()
	combat.outposts.clear()
	for o in data.outposts:
		var op: Dictionary = combat.outpost_for(o.k)
		op.hp = o.hp
		op.dead = o.dead
		op.warned = true
		combat.outposts.append(op)
	combat.bands = data.bands
	for b in combat.bands:
		b["members"] = []
	combat.band_next_x = data.band_next_x
	for a in data.allies:
		var al: Dictionary = combat.make_ally(a.kind, a.pos)
		al.hp = a.hp
	sim.import_terrain(data.terrain)
	wrecks.list = data.wrecks
	wrecks.next_x = data.wreck_next_x
	econ.cargo = data.cargo
	econ.pack = data.pack
	econ.fuel = data.fuel
	econ.stock = data.stock
	tool_tier = data.tool[0]
	tool_power = data.tool[1]
	tool_name = data.tool[2]
	drone_tier = data.drone[0]
	drone_power = data.drone[1]
	drone.batt = data.drone[2]
	drone.state = "docked"
	drone.hold = {}
	player_hp = data.player_hp
	parts = data.parts
	mode = "drive"
	econ.update_stats(parts)
	sim.build_vehicle(Parts.to_sim(parts), data.pos, data.angle)
	hud.toast("Game loaded")
	return true

# ---------------- drill arm and ladders ----------------
func _ladder_at(w: Vector2) -> bool:
	var st: Dictionary = sim.vehicle_state()
	if st.is_empty():
		return false
	var local: Vector2 = (w - st.pos).rotated(-st.angle)
	var i := _part_at(int(round(local.x / PG)), int(round(local.y / PG)))
	return i >= 0 and parts[i].t == "ladder"

func _toggle_drill() -> void:
	var arms: Array = parts.filter(func(p): return p.t == "drillarm")
	if arms.is_empty():
		hud.toast("No drill arm fitted: build one at the very back of the rig (B)")
		return
	var on: bool = not arms.any(func(p): return p.get("active", false))
	for p in arms:
		p["active"] = on
	hud.toast("Drill arm deploys behind the rig" if on else "Drill arm retracting")

func arm_tip(st: Dictionary, p: Dictionary) -> Vector2:
	var e: float = p.get("ext", 0.0)
	return st.pos + Vector2(p.x * PG - 0.1 - ARM_REACH * e, p.y * PG + 0.15 + 0.35 * e).rotated(st.angle)

## the arm swings out behind the rig and sinks a shaft straight down (up to 30 m), feeding what it cuts into cargo
func _update_drills(dt: float, st: Dictionary) -> void:
	if st.is_empty():
		return
	for p in parts:
		if p.t != "drillarm":
			continue
		p["ext"] = p.get("ext", 0.0)
		p["len"] = p.get("len", 0.0)
		if p.get("active", false):
			if econ.fuel <= 0.0:
				p.active = false
				hud.toast("Out of fuel: drill stopped")
				continue
			if p.ext < 1.0:
				if absf(st.vel.x) < 0.6 or p.ext > 0.0:
					p.ext = minf(1.0, p.ext + dt * 1.1)
				continue
			var t: Vector2 = arm_tip(st, p)
			var bit := Vector2(t.x, t.y - p.len - 0.4)
			sim.reveal(bit, 1.7)
			var got: Dictionary = sim.dig(bit, 0.6, dt * 14.0, p.get("tier", 4.0))
			got.erase("dirt")
			if not got.is_empty():
				var left: Dictionary = econ.add_cargo(got)
				for k in got:
					if got[k] - left.get(k, 0) > 0:
						hud.toast("+%d %s (drill)" % [got[k] - left.get(k, 0), Catalog.item_name(k)])
			econ.fuel = maxf(0.0, econ.fuel - dt * 0.25)
			p["spin"] = p.get("spin", 0.0) + dt * 14.0
			if not sim.is_solid(bit + Vector2(0, -0.2)) and p.len < SHAFT_MAX:
				p.len = minf(SHAFT_MAX, p.len + dt * 2.2)
		else:
			if p.len > 0.0:
				p.len = maxf(0.0, p.len - dt * 9.0)
			else:
				p.ext = maxf(0.0, p.ext - dt * 1.4)

# ---------------- command mode ----------------
## time slows to 0.3x and the camera pulls back; drag to select combat drones, right-click to order
func _toggle_command() -> void:
	cmd_on = not cmd_on
	Engine.time_scale = 0.3 if cmd_on else 1.0
	camera.zoom = Vector2(0.42, 0.42) if cmd_on else Vector2.ONE
	cmd_drag = null
	craft_open = false
	dump_open = false
	if cmd_on:
		hud.toast("Command mode: drag to select, right-click to order. N drone, X turret, C select all")

func _command_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_Z, KEY_ESCAPE: _toggle_command()
			KEY_N: cmd_build_drone()
			KEY_X: cmd_deploy_turret(mouse_world())
			KEY_C:
				for a in combat.allies:
					a.sel = a.kind == "drone"
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				cmd_drag = event.position
			elif cmd_drag != null:
				cmd_select(cmd_drag, event.position, event.shift_pressed)
				cmd_drag = null
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			cmd_order(mouse_world())

func cmd_select(a0: Vector2, a1: Vector2, add: bool) -> void:
	var ds: Array = combat.allies.filter(func(a): return a.kind == "drone")
	var picked := []
	if absf(a1.x - a0.x) < 6.0 and absf(a1.y - a0.y) < 6.0:
		var best = null
		var bd := 24.0
		for a in ds:
			var d: float = world_to_screen(a.pos).distance_to(a0)
			if d < bd:
				bd = d
				best = a
		if best != null:
			picked = [best]
	else:
		var r := Rect2(a0, a1 - a0).abs()
		picked = ds.filter(func(a): return r.has_point(world_to_screen(a.pos)))
	if not add:
		for a in combat.allies:
			a.sel = false
	for a in picked:
		a.sel = true

func cmd_order(w: Vector2) -> void:
	var sel: Array = combat.allies.filter(func(a): return a.sel and a.kind == "drone")
	if sel.is_empty():
		hud.toast("Select combat drones first: drag a box, or C for all")
		return
	var target = null
	for q in combat._targets():
		var e: Dictionary = q.ref
		var rr: float = 1.4 if e.has("type") else (1.8 if e.has("wheels") else 3.4)
		if q.pos.distance_to(w) < rr:
			target = e
			break
	var n: int = sel.size()
	var lbl := "%d drone%s" % [n, "s" if n > 1 else ""]
	if target != null:
		for a in sel:
			a.order = {"type": "attack", "target": target}
		hud.toast(lbl + ": attack")
	elif w.distance_to(sim.vehicle_state().com) < 3.0:
		for a in sel:
			a.order = {"type": "escort"}
		hud.toast(lbl + ": escort the rig")
	else:
		var gy: float = sim.ground_below(w.x, w.y, 60.0)
		for i in n:
			sel[i].order = {"type": "move", "at": Vector2(w.x + (i - (n - 1) / 2.0) * 1.6, maxf(w.y, gy + 2.0))}
		hud.toast(lbl + ": move")

func cmd_build_drone() -> void:
	if combat.allies.filter(func(a): return a.kind == "drone").size() >= 8:
		hud.toast("Combat drone limit reached (8)")
		return
	if not econ.affordable(ALLY_DRONE_COST):
		hud.toast("Combat drone needs 18 iron + 10 copper plate")
		return
	for k in ALLY_DRONE_COST:
		econ.cargo[k] -= ALLY_DRONE_COST[k]
	combat.make_ally("drone", sim.vehicle_state().com + Vector2(0, 2))
	hud.toast("Combat drone built")

func cmd_deploy_turret(w: Vector2) -> void:
	if combat.allies.filter(func(a): return a.kind == "turret").size() >= 6:
		hud.toast("Turret limit reached (6)")
		return
	if w.distance_to(sim.vehicle_state().com) > 28.0:
		hud.toast("Turrets deploy within 28 m of the rig")
		return
	var gy: float = sim.ground_below(w.x, w.y + 1.0, 60.0)
	if gy <= w.y + 1.0 - 60.0:
		hud.toast("No ground there")
		return
	if not econ.affordable(ALLY_TURRET_COST):
		hud.toast("Turret needs 20 iron + 8 copper plate")
		return
	for k in ALLY_TURRET_COST:
		econ.cargo[k] -= ALLY_TURRET_COST[k]
	combat.make_ally("turret", Vector2(w.x, gy + 0.15))
	hud.toast("Turret deployed")

# ---------------- salvage and dumping ----------------
func _salvage_tick(dt: float, holding: bool) -> void:
	if not holding or mode != "foot":
		salvage_t = 0.0
		return
	var w: Dictionary = wrecks.nearest(sim.player_state().pos)
	if w.is_empty():
		salvage_t = 0.0
		return
	salvage_t += dt
	if salvage_t < Wrecks.SALVAGE_TIME:
		return
	salvage_t = 0.0
	if Wrecks.mats_total(w) > 0:
		var left: Dictionary = econ.add_cargo(w.mats)
		var got := []
		for k in w.mats:
			var n: int = w.mats[k] - left.get(k, 0)
			if n > 0:
				got.append("+%d %s" % [n, Catalog.item_name(k)])
		w.mats = left
		if got.is_empty():
			hud.toast("Cargo full, could not take the ore")
		else:
			hud.toast(("Picked up: " if w.kind == "pile" else "Salvaged: ") + ", ".join(got))
	else:
		var it: Dictionary = w.parts.pop_back()
		econ.stock.append(it)
		hud.toast("Found an intact part: %s %s" % [Parts.DEFS[it.t].name, "★".repeat(it.stars) + "☆".repeat(3 - it.stars)])
	if not Wrecks.has_loot(w):
		hud.toast("Wreck stripped")

func _dump(k: String, all: bool) -> void:
	var n: int = econ.dump(k, all)
	if n <= 0:
		hud.toast("No %s to dump" % Catalog.item_name(k))
		return
	var st: Dictionary = sim.vehicle_state()
	var x: float = st.com.x - 2.0 * signf(st.vel.x if absf(st.vel.x) > 0.3 else 1.0)
	wrecks.add(x, "pile", [], {k: n})
	hud.toast("Dumped %d %s (pile left behind)" % [n, Catalog.item_name(k)])

# ---------------- mining drone ----------------
func _bay_world(st: Dictionary) -> Vector2:
	for p in parts:
		if p.t == "dronebay":
			return st.pos + Vector2(p.x * PG, p.y * PG + 0.45).rotated(st.angle)
	return Vector2.INF

func _drone_bmax() -> float:
	return 100.0 + 60.0 * econ.stats.get("batteries", 0)

func _toggle_drone() -> void:
	if mode == "build":
		return
	var st: Dictionary = sim.vehicle_state()
	if drone.state == "docked":
		var bp: Vector2 = _bay_world(st)
		if bp == Vector2.INF:
			hud.toast("Build a drone bay first (B)")
			return
		if drone.batt < 15.0:
			hud.toast("Drone battery charging: %d%%" % int(drone.batt / _drone_bmax() * 100))
			return
		sim.spawn_drone(bp + Vector2(0, 0.4))
		drone.state = "out"
		drone.prev = mode
		mode = "drone"
		hud.toast("Drone out: WASD fly, LMB mine, RMB repair, Q recall")
	elif drone.state == "out":
		drone.state = "returning"
		mode = drone.prev

func _drone_update(dt: float) -> void:
	drone.beam = null
	drone.rbeam = null
	var st: Dictionary = sim.vehicle_state()
	if drone.state == "docked":
		drone.batt = minf(_drone_bmax(), drone.batt + dt * 4.0)
		return
	var ds: Dictionary = sim.drone_state()
	if ds.is_empty():
		drone.state = "docked"
		return
	var bp: Vector2 = _bay_world(st)
	if bp == Vector2.INF:
		bp = st.com
	var dp: Vector2 = ds.pos
	if drone.state == "returning":
		var to: Vector2 = bp - dp
		sim.set_drone_velocity(to.normalized() * minf(8.0, to.length() * 3.0 + 1.0))
		drone.batt = maxf(0.0, drone.batt - dt * 0.3)
		if to.length() < 0.9:
			_dock_drone()
		return
	# flying under player control
	var dir := Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_W) - _key(KEY_S))
	if autotest:
		dir = test_log.get("drone_dir", Vector2.ZERO)
	var want: Vector2 = dir.normalized() * DRONE_SPEED
	if dp.distance_to(bp) > DRONE_RANGE:
		want = (bp - dp).normalized() * DRONE_SPEED
	sim.set_drone_velocity(want)
	drone.batt = maxf(0.0, drone.batt - dt * 0.5)
	if not autotest:
		var w: Vector2 = mouse_world()
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			drone_mine(w, dt)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			drone_repair(w, dt)
	if drone.batt <= 8.0:
		drone.state = "returning"
		mode = drone.prev
		hud.toast("Drone battery low, returning")

func drone_mine(w: Vector2, dt: float) -> void:
	var dp: Vector2 = sim.drone_state().pos
	if dp.distance_to(w) > DRONE_REACH or drone.batt <= 0.0:
		return
	drone.beam = w
	drone.batt -= dt * 2.0
	var got: Dictionary = sim.dig(w, 0.4, dt * drone_power, drone_tier)
	for k in got:
		if k == "dirt":
			continue
		var room: int = DRONE_CAP - Economy.ore_count(drone.hold)
		var n: int = mini(got[k], room)
		if n > 0:
			drone.hold[k] = drone.hold.get(k, 0) + n
			hud.toast("+%d %s (drone)" % [n, Catalog.item_name(k)])
		if n < got[k]:
			hud.toast("Drone hold full, recall it (Q)")

## repair beam: aims at the damaged part nearest the cursor, so other parts in the way do not block it
func drone_repair(w: Vector2, dt: float) -> void:
	var dp: Vector2 = sim.drone_state().pos
	if dp.distance_to(w) > DRONE_REACH + 0.2 or drone.batt <= 0.0:
		return
	var st: Dictionary = sim.vehicle_state()
	var best := -1
	var bd := 0.85
	for i in parts.size():
		var q: Dictionary = parts[i]
		if q.t == "cockpit" or q.get("hp_left", 0.0) >= Parts.DEFS[q.t].hp:
			continue
		var d: float = _part_world(st, i).distance_to(w)
		if d < bd:
			bd = d
			best = i
	drone.rbeam = w if best < 0 else _part_world(st, best)
	if best < 0:
		return
	if econ.cargo.iron_plate <= 0:
		if frame_count % 90 == 0:
			hud.toast("Repairs need iron plate in cargo")
		return
	var q: Dictionary = parts[best]
	var heal: float = minf(dt * REPAIR_RATE, Parts.DEFS[q.t].hp - q.hp_left)
	q.hp_left += heal
	drone.repair_acc += heal
	while drone.repair_acc >= REPAIR_HP_PER_IRON and econ.cargo.iron_plate > 0:
		drone.repair_acc -= REPAIR_HP_PER_IRON
		econ.cargo.iron_plate -= 1
	drone.batt -= dt * 1.5
	if q.hp_left >= Parts.DEFS[q.t].hp:
		hud.toast(Parts.DEFS[q.t].name + " repaired")

func _part_world(st: Dictionary, i: int) -> Vector2:
	var q: Dictionary = parts[i]
	if Parts.DEFS[q.t].has("wheel_r"):
		for wh in st.wheels:
			if wh.part == i:
				return wh.pos
	return st.pos + Vector2(q.x * PG, q.y * PG).rotated(st.angle)

func _dock_drone() -> void:
	sim.remove_drone()
	drone.state = "docked"
	var left: Dictionary = econ.add_cargo(drone.hold)
	var moved: int = Economy.ore_count(drone.hold) - Economy.ore_count(left)
	drone.hold = left
	if moved > 0:
		hud.toast("Drone unloaded %d ore into cargo" % moved)
	if mode == "drone":
		mode = drone.prev

# ---------------- actuators ----------------
func _fire_winch() -> void:
	var st: Dictionary = sim.vehicle_state()
	var ws: Array = st.get("winches", [])
	if ws.is_empty():
		hud.toast("No winch fitted")
		return
	winch_sel = mini(winch_sel, ws.size() - 1)
	var w: Dictionary = ws[winch_sel]
	if w.attached:
		sim.winch_release(w.part)
		hud.toast("Winch released")
		return
	# trace the cable from the winch toward the cursor; hook the first solid ground it meets
	var o: Vector2 = w.origin
	var dir: Vector2 = (mouse_world() - o).normalized()
	var d := 0.6
	while d < WINCH_RANGE:
		var p: Vector2 = o + dir * d
		if sim.is_solid(p):
			sim.winch_attach(w.part, p)
			hud.toast("Winch hooked %.1f m" % d)
			return
		d += 0.1
	hud.toast("Nothing to hook within %d m" % int(WINCH_RANGE))

# ---------------- damage ----------------
func _apply_impacts() -> void:
	var events: Array = sim.take_impacts()
	if events.is_empty():
		return
	var broken := false
	for ev in events:
		if ev.kind == "winch_lost":
			hud.toast("Winch anchor gave way")
			continue
		var i: int = ev.part
		if i < 0 or i >= parts.size():
			continue
		var p: Dictionary = parts[i]
		var is_wheel: bool = Parts.DEFS[p.t].has("wheel_r")
		var dmg := 0.0
		if ev.kind == "suspension":
			dmg = (ev.speed - 2.6) * 2.0 + ev.over * 14.0
		else:
			if sim_time - p.get("hit_t", -9.0) < HIT_COOLDOWN:
				continue
			var lim: float = WHEEL_HIT_MIN if is_wheel else BODY_HIT_MIN
			dmg = (ev.speed - lim) * (WHEEL_HIT_K if is_wheel else BODY_HIT_K)
		if dmg <= 0.0 or p.t == "cockpit":
			continue
		p["hit_t"] = sim_time
		p["hp_left"] = p.get("hp_left", Parts.DEFS[p.t].hp) - dmg
		if p.hp_left <= 0.0:
			broken = true
	if broken:
		_break_parts()

## remove destroyed parts; whatever no longer connects to the cockpit falls off as salvage you can come back for
func _break_parts() -> void:
	var st: Dictionary = sim.vehicle_state()
	var keep := []
	var scrap := 0
	var where: Vector2 = st.com
	for i in parts.size():
		var p: Dictionary = parts[i]
		if p.get("hp_left", 1.0) > 0.0:
			keep.append(p)
		else:
			hud.toast(Parts.DEFS[p.t].name + " destroyed")
			scrap += 1
			where = _part_world(st, i)
	var attached: Array = Parts.prune(keep)
	var loose := []
	for p in keep:
		if not attached.has(p):
			var def: Dictionary = Parts.DEFS[p.t]
			loose.append({"t": p.t, "stars": clampi(int(ceil(p.hp_left / def.hp * 3.0)), 1, 3)})
	if loose.size() > 0:
		hud.toast("%d part(s) torn loose: salvage them on foot (F)" % loose.size())
	if loose.size() > 0 or scrap > 0:
		wrecks.add(where.x, "lost", loose, {"iron_plate": scrap} if scrap > 0 else {})
	parts = attached
	test_log["parts_lost"] = test_log.get("parts_lost", 0) + 1
	_rebuild()

# ---------------- terrain ----------------
func _update_terrain_view() -> void:
	var half_w: float = get_viewport().get_visible_rect().size.x / PPM / camera.zoom.x * 0.5 + 10.0
	var cam_m: float = camera.position.x / PPM
	var c0 := int(floor((cam_m - half_w) / CHUNK_W))
	var c1 := int(floor((cam_m + half_w) / CHUNK_W))
	var dirty := {}
	for c in sim.take_dirty_chunks():
		dirty[c] = true
	for cx in range(c0, c1 + 1):
		if not chunk_nodes.has(cx) or dirty.has(cx):
			_build_chunk(cx)
	for cx in chunk_nodes.keys():
		if cx < c0 - 2 or cx > c1 + 2:
			for n in chunk_nodes[cx]:
				n.queue_free()
			chunk_nodes.erase(cx)

func _build_chunk(cx: int) -> void:
	var d: Dictionary = sim.chunk_mesh(cx)
	var fill: MeshInstance2D
	var lines: MeshInstance2D
	if chunk_nodes.has(cx):
		fill = chunk_nodes[cx][0]
		lines = chunk_nodes[cx][1]
	else:
		fill = MeshInstance2D.new()
		lines = MeshInstance2D.new()
		terrain_root.add_child(fill)
		terrain_root.add_child(lines)
		chunk_nodes[cx] = [fill, lines]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = d.verts
	arr[Mesh.ARRAY_COLOR] = d.colors
	var m := ArrayMesh.new()
	if d.verts.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	fill.mesh = m
	var la := []
	la.resize(Mesh.ARRAY_MAX)
	la[Mesh.ARRAY_VERTEX] = d.lines
	var lm := ArrayMesh.new()
	if d.lines.size() > 0:
		lm.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, la)
	lines.mesh = lm
	lines.modulate = Color("1a110b")

func mouse_world() -> Vector2:
	var p: Vector2 = world_root.get_global_mouse_position()
	return world_root.to_local(p)

# ---------------- build mode ----------------
func _ghost_info(st: Dictionary) -> Dictionary:
	var w: Vector2 = mouse_world()
	var pos: Vector2 = st.get("pos", Vector2.ZERO)
	var ang: float = st.get("angle", 0.0)
	var local: Vector2 = (w - pos).rotated(-ang)
	var gx: int = int(round(local.x / PG))
	var gy: int = int(round(local.y / PG))
	var t: String = Parts.BUILD_LIST[build_sel]
	var test: Array = parts.duplicate()
	test.append({"t": t, "x": gx, "y": gy, "rot": build_rot})
	var have: bool = econ.stock_index(t) >= 0 or econ.affordable(Parts.DEFS[t].cost)
	var ok: bool = _part_at(gx, gy) == -1 and Parts.connected_ok(test) and have
	if t == "drillarm" and parts.any(func(p): return not Parts.DEFS[p.t].has("wheel_r") and p.x < gx):
		ok = false  # the arm swings out behind the rig, so it must be the rearmost part
	return {"t": t, "x": gx, "y": gy, "rot": build_rot, "ok": ok}

func _part_at(gx: int, gy: int) -> int:
	for i in parts.size():
		if parts[i].x == gx and parts[i].y == gy:
			return i
	return -1

func _rebuild() -> void:
	var st: Dictionary = sim.vehicle_state()
	econ.update_stats(parts)
	sim.build_vehicle(Parts.to_sim(parts), st.pos, st.angle)

func _place_part() -> void:
	var g: Dictionary = _ghost_info(sim.vehicle_state())
	if not g.ok:
		hud.toast("Can't place here (needs connection, free cell and materials)")
		return
	var def: Dictionary = Parts.DEFS[g.t]
	var hp: float = def.hp
	var si: int = econ.stock_index(g.t)
	if si >= 0:
		# salvaged parts go on first; their condition sets the starting HP
		hp = def.hp * econ.stock[si].stars / 3.0
		econ.stock.remove_at(si)
	else:
		for k in def.cost:
			econ.cargo[k] -= def.cost[k]
	parts.append({"t": g.t, "x": g.x, "y": g.y, "rot": g.rot, "hp_left": hp})
	_rebuild()
	hud.toast("Placed " + def.name + (" (salvaged)" if si >= 0 else ""))

## removing a part puts it back in the parts stock as it is (no material refund)
func _remove_part() -> void:
	var g: Dictionary = _ghost_info(sim.vehicle_state())
	var i: int = _part_at(g.x, g.y)
	if i < 0 or parts[i].t == "cockpit":
		return
	var rest: Array = parts.duplicate()
	rest.remove_at(i)
	if not Parts.connected_ok(rest):
		hud.toast("That would split the vehicle")
		return
	var def: Dictionary = Parts.DEFS[parts[i].t]
	econ.stock.append({"t": parts[i].t, "stars": clampi(int(ceil(parts[i].hp_left / def.hp * 3.0)), 1, 3)})
	parts = rest
	_rebuild()

# ---------------- automated smoke test (godot --headless -- --autotest) ----------------
func _autotest_controls() -> float:
	var st: Dictionary = sim.vehicle_state()
	var f := frame_count
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-at=") and f == int(a.substr(10)):
			if "--gpr" in OS.get_cmdline_user_args():
				sim.reveal(st.com + Vector2(0, -8), 14.0)
			_finish_autotest.call_deferred()
	if f == 1:
		test_log["start_x"] = st.pos.x
		test_log["fuel0"] = econ.fuel
	if f == 600:
		test_log["x_after_10s"] = snappedf(st.pos.x, 0.01)
		test_log["fuel_used"] = snappedf(test_log.fuel0 - econ.fuel + (6 - econ.cargo.coal) * Economy.FUEL_PER_COAL, 0.01)
		test_log["mass"] = st.mass
		test_log["dig_at"] = st.pos + Vector2(2, -2)
		test_log["dig"] = sim.dig(test_log["dig_at"], 1.2, 99.0, 9.0)
		test_log["chunks_rendered"] = chunk_nodes.size()
	if f == 620:
		test_log["solid_after_dig"] = sim.is_solid(test_log["dig_at"])
		test_log["dig_at"] = str(test_log["dig_at"])
		_toggle_foot()
		test_log["foot_y0"] = sim.player_state().pos.y
	if f > 620 and f < 760 and mode == "foot":
		sim.set_player_input(1.0, f > 660, f > 660)
		test_log["foot_peak"] = snappedf(maxf(test_log.get("foot_peak", -99.0), sim.player_state().pos.y - test_log.foot_y0), 0.01)
	if f == 640:
		test_log["foot_x0"] = sim.player_state().pos.x
	if f == 760:
		test_log["foot_walked"] = snappedf(sim.player_state().pos.x - test_log.foot_x0, 0.01)
		sim.remove_player()
		mode = "drive"
		# drop the rig from 9 m to exercise crash damage
		sim.build_vehicle(Parts.to_sim(parts), st.pos + Vector2(0, 9), 0.0)
		test_log["parts_before_drop"] = parts.size()
	if f == 1000:
		var hp_lost := 0.0
		for p in parts:
			hp_lost += Parts.DEFS[p.t].hp - p.get("hp_left", Parts.DEFS[p.t].hp)
		test_log["parts_after_drop"] = parts.size()
		test_log["hp_lost"] = snappedf(hp_lost, 0.1)
		sim.recover_upright()
		# fit a winch, a piston, a drone bay and a smelter
		parts.append({"t": "winch", "x": 3, "y": 2, "rot": 0, "hp_left": 10.0})
		parts.append({"t": "piston", "x": 0, "y": -1, "rot": 1, "hp_left": 10.0})
		parts.append({"t": "dronebay", "x": 0, "y": 1, "rot": 0, "hp_left": 10.0})
		parts.append({"t": "smelter", "x": 1, "y": 1, "rot": 0, "hp_left": 12.0})
		_rebuild()
	if f == 1060:
		sim.set_piston(1, true)
		test_log["lift_y0"] = st.pos.y
	if f == 1170:
		var pz: Dictionary = st.pistons[0]
		test_log["piston_ext"] = snappedf(pz.base.distance_to(pz.pad), 0.01)
		test_log["piston_lift"] = snappedf(st.pos.y - test_log.lift_y0, 0.01)
		sim.set_piston(1, false)
	if f == 1200 and st.winches.size() > 0:
		var target := Vector2(st.pos.x + 10, sim.surface_height(st.pos.x + 10) - 0.3)
		sim.winch_attach(st.winches[0].part, target)
		test_log["winch_x0"] = st.pos.x
	if f == 1360 and test_log.has("winch_x0") and st.winches.size() > 0:
		test_log["winch_dx"] = snappedf(st.pos.x - test_log.winch_x0, 0.01)
		sim.winch_release(st.winches[0].part)
	# drone: launch, fly down into the ground (must be stopped by it), mine, repair, return
	if f == 1380:
		drone.batt = 100.0
		_toggle_drone()
		test_log["drone_mode"] = mode
		test_log["drone_dir"] = Vector2(0.3, -1)
	if f == 1470:
		var dp: Vector2 = sim.drone_state().pos
		test_log["drone_clear"] = snappedf(dp.y - sim.surface_height(dp.x), 0.01)
		test_log["drone_dir"] = Vector2.ZERO
	if f > 1470 and f < 1560:
		var dp: Vector2 = sim.drone_state().pos
		drone_mine(Vector2(dp.x, dp.y - 1.0), 1.0 / 30.0)
	if f == 1560:
		test_log["drone_hold"] = Economy.ore_count(drone.hold) + drone.hold.size()
		drone.hold["coal"] = drone.hold.get("coal", 0) + 3
		parts[0].hp_left = Parts.DEFS[parts[0].t].hp - 4.0
		test_log["iron_before_repair"] = econ.cargo.iron_plate
		_toggle_drone()  # recall
	if f > 1560 and f < 1700 and drone.state == "returning":
		test_log["drone_return_frames"] = f - 1560
	if f == 1700:
		test_log["drone_docked"] = drone.state
		test_log["cargo_coal_after_dock"] = econ.cargo.coal
		# repair: relaunch and beam the damaged frame for a second of sim time
		_toggle_drone()
	if f > 1700 and f < 1730:
		drone_repair(_part_world(sim.vehicle_state(), 0), 1.0 / 30.0)
	if f == 1730:
		test_log["frame_hp_after_repair"] = snappedf(parts[0].hp_left, 0.1)
		test_log["iron_spent_on_repair"] = test_log.iron_before_repair - econ.cargo.iron_plate
		_toggle_drone()
		# smelting: 2 ore -> 2 plates over 8 s
		econ.cargo.iron_ore = 2
		var iron0: int = econ.cargo.iron_plate
		for k in 90:
			econ.tick(0.1, false)
		test_log["smelted"] = econ.cargo.iron_plate - iron0
		# dump 3 coal, then walk to the pile and salvage it back
		econ.cargo.coal = 3
		_dump("coal", true)
		test_log["coal_after_dump"] = econ.cargo.coal
		var pile: Dictionary = wrecks.list[wrecks.list.size() - 1]
		_toggle_foot()
		sim.remove_player()
		sim.spawn_player(Vector2(pile.x, wrecks.wreck_y(pile) + 0.9))
	if f == 1736:
		test_log["hold_f"] = true
	if f == 2150:
		test_log["coal_after_salvage"] = econ.cargo.coal
		test_log["field_wrecks"] = wrecks.list.filter(func(w): return w.kind == "field").size()
		test_log["hold_f"] = false
		sim.remove_player()
		mode = "drive"
		# combat: fit a turret, then an enemy scout drone appears overhead
		parts.append({"t": "turret", "x": -3, "y": 1, "rot": 0, "hp_left": 10.0})
		for p in parts:
			p.hp_left = Parts.DEFS[p.t].hp
		_rebuild()
		test_log["player_level"] = combat.player_level()
		combat.rng.seed = 7
		combat.drones.append(combat.make_drone("scout", st.com + Vector2(5, 6)))
	if f == 2700:
		# headless frames are short (~1/140 s), so this window is ~4 s: the turret should be landing hits
		test_log["scout_hp_lost"] = 8.0 if combat.drones.is_empty() else 8.0 - combat.drones[0].hp
		test_log["hull_after_scout"] = hud._hull(parts)
		combat.drones.clear()
		var r: Dictionary = combat.spawn_raider(st.com.x + 16.0, null)
		test_log["raider_d0"] = snappedf(r.pos.x - st.com.x, 0.1)
	if f == 2760 and "--combat-shot" in OS.get_cmdline_user_args():
		combat.drones.append(combat.make_drone("gunship", st.com + Vector2(-6, 7)))
		combat.drones.append(combat.make_drone("scout", st.com + Vector2(4, 6)))
	if f == 2830 and "--combat-shot" in OS.get_cmdline_user_args():
		print("AUTOTEST ", JSON.stringify(test_log))
		_finish_autotest.call_deferred()
	if f == 2850 and combat.raiders.size() > 0:
		test_log["raider_d_mid"] = snappedf(combat.raiders[0].pos.x - st.com.x, 0.1)
	if f == 3400:
		test_log["raider_killed"] = combat.raiders.is_empty()
		test_log["raider_wreck"] = wrecks.list.any(func(w): return w.kind == "raider")
		test_log["hull_after_raider"] = hud._hull(parts)
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		# a bomb lands beside the rig
		var h0: int = hud._hull(parts)
		var v0: Vector2 = st.vel
		combat.explode(st.com + Vector2(1.5, -0.8), 1.1, {"pdmg": 4.0, "enemy": true})
		test_log["bomb_hull_loss"] = h0 - hud._hull(parts)
		test_log["bomb_v0"] = snappedf(v0.length(), 0.01)
	if f == 3410:
		test_log["gates"] = gates.size()
		test_log["bomb_kick"] = snappedf(st.vel.length(), 0.01)
		test_log["outposts_known"] = combat.outposts.size()
		# terrain director: the first ridge raises the ground by its height
		var g: Dictionary = gates[0]
		test_log["gate_h"] = snappedf(g.h, 0.01)
		test_log["gate_rise"] = snappedf(sim.surface_height(g.x + 18.0) - sim.base_surface_height(g.x + 18.0), 0.01)
		test_log["cache_behind_gate"] = wrecks.list.any(func(w): return w.kind == "cache" and absf(w.x - g.x - 44.0) < 0.1)
		# hidden outpost: the first hidden site gets a cavern carved into the rock
		for k in range(1, 20):
			var hs: Dictionary = combat.hidden_site(k)
			if not hs.is_empty():
				var o: Dictionary = combat.outpost_for(k)
				test_log["hidden_k"] = k
				test_log["hidden_depth"] = snappedf(sim.base_surface_height(hs.x) - hs.cy, 0.1)
				test_log["cavern_open"] = not sim.is_solid(Vector2(hs.x, hs.cy))
				test_log["rock_above_cavern"] = sim.is_solid(Vector2(hs.x, hs.cy + 6.0))
				test_log["hidden_known_without_gpr"] = combat.outpost_known(o)
				break
		# a roaming band wanders into range and engages
		combat.bands[0].x = st.com.x + 50.0
		test_log["band_size"] = combat.bands[0].n + combat.bands[0].nd
	if f == 3420:
		test_log["band_state"] = combat.bands[0].state
		test_log["band_spawned"] = combat.bands[0].members.size()
		# ground radar reveals what is under the rig
		var deep0: float = sim.debug_deepest_reveal(int(floor(st.com.x / CHUNK_W)))
		parts.append({"t": "gpr", "x": 1, "y": 2, "rot": 0, "hp_left": 8.0})
		_rebuild()
		gpr_t = 0.0
		test_log["deep_before_gpr"] = snappedf(deep0, 0.1)
	if f == 3430:
		test_log["deep_after_gpr"] = snappedf(sim.debug_deepest_reveal(int(floor(st.com.x / CHUNK_W))), 0.1)
		test_log["radar_range"] = radar_range()
		# workshop: craft the Mk II pickaxe
		econ.cargo.iron_plate += 60
		econ.cargo.copper_ingot += 40
		craft(2)
		test_log["tool_after_craft"] = tool_name
		# allies: build a combat drone, deploy a turret, and put an enemy scout between them
		combat.drones.clear()
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		for b in combat.bands:
			b.state = "dead"
		cmd_build_drone()
		cmd_deploy_turret(st.com + Vector2(-6, 0))
		test_log["allies"] = combat.allies.size()
		combat.drones.append(combat.make_drone("scout", st.com + Vector2(-3, 7)))
	if f == 3700:
		test_log["ally_scout_hp_lost"] = 8.0 if combat.drones.is_empty() else 8.0 - combat.drones[0].hp
		combat.drones.clear()
		# command mode: select all drones and order a move 10 m ahead
		_toggle_command()
		for a in combat.allies:
			a.sel = a.kind == "drone"
		var at: Vector2 = st.com + Vector2(10, 4)
		cmd_order(at)
		test_log["cmd_target"] = at
		test_log["ally_dist0"] = snappedf(combat.allies.filter(func(a): return a.kind == "drone")[0].pos.distance_to(at), 0.1)
	if f == 3900 and "--cmd-shot" in OS.get_cmdline_user_args():
		combat.drones.append(combat.make_drone("gunship", st.com + Vector2(8, 8)))
	if f == 4000 and "--cmd-shot" in OS.get_cmdline_user_args():
		print("AUTOTEST ", JSON.stringify(test_log))
		_finish_autotest.call_deferred()
	if f == 4300:
		var d: Dictionary = combat.allies.filter(func(a): return a.kind == "drone")[0]
		test_log["ally_dist_to_order"] = snappedf(d.pos.distance_to(test_log.cmd_target), 0.1)
		test_log["cmd_target"] = str(test_log.cmd_target)
		_toggle_command()
		test_log["time_scale_after"] = Engine.time_scale
		# a thrown charge blows a crater
		var at: Vector2 = Vector2(st.com.x + 6.0, sim.surface_height(st.com.x + 6.0))
		combat.charges.append({"pos": at + Vector2(0, 0.2), "vel": Vector2.ZERO, "t": 0.01})
		test_log["charge_at"] = at
	if f == 4310:
		test_log["crater"] = not sim.is_solid(test_log.charge_at + Vector2(0, -0.8))
		test_log["charge_at"] = str(test_log.charge_at)
		# drill arm at the very back, a ladder over the cockpit, a crusher and a solar panel
		combat.allies.clear()
		combat.drones.clear()
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		var minx := 0
		for p in parts:
			if not Parts.DEFS[p.t].has("wheel_r"):
				minx = mini(minx, p.x)
		build_sel = Parts.BUILD_LIST.find("drillarm")
		parts.append({"t": "drillarm", "x": minx - 1, "y": 0, "rot": 0, "hp_left": 14.0})
		parts.append({"t": "ladder", "x": 2, "y": 2, "rot": 0, "hp_left": 4.0})
		parts.append({"t": "crusher", "x": 2, "y": 3, "rot": 0, "hp_left": 12.0})
		parts.append({"t": "solar", "x": 3, "y": 2, "rot": 0, "hp_left": 4.0})
		test_log["rig_valid"] = Parts.connected_ok(parts)
		_rebuild()
		econ.fuel = 50.0
		_toggle_drill()
	if f == 4800:
		var arm: Dictionary = parts.filter(func(p): return p.t == "drillarm")[0]
		test_log["drill_ext"] = snappedf(arm.ext, 0.01)
		test_log["drill_len"] = snappedf(arm.len, 0.01)
		_toggle_drill()
		# crusher doubles smelter yield; solar trickles fuel
		econ.update_stats(parts)
		econ.cargo.iron_ore = 1
		var i0: int = econ.cargo.iron_plate
		var f0: float = econ.fuel
		econ.cargo.coal = 0
		for k in 45:
			econ.tick(0.1, false)
		test_log["crusher_yield"] = econ.cargo.iron_plate - i0
		test_log["solar_fuel"] = snappedf(econ.fuel - f0, 0.01)
		# ladder: step off, stand at the ladder and climb
		_toggle_foot()
		sim.remove_player()
		var lp: Vector2 = st.pos + Vector2(2 * PG, 2 * PG).rotated(st.angle)
		sim.spawn_player(lp)
		test_log["ladder_y0"] = lp.y
		test_log["climb"] = 1.0
	if f == 4900:
		test_log["ladder_climb"] = snappedf(sim.player_state().pos.y - test_log.ladder_y0, 0.01)
		test_log["climb"] = 0.0
		sim.remove_player()
		mode = "drive"
		# save game round trip: dig a hole, save, fill it in, load, and the hole and the rig come back
		var hole: Vector2 = Vector2(st.com.x + 5.0, sim.surface_height(st.com.x + 5.0) - 1.0)
		sim.dig(hole, 0.8, 99.0, 9.0)
		econ.cargo.gold_ore = 7
		test_log["parts_saved"] = parts.size()
		save_game()
		sim.place_dirt(hole, 1.0)
		econ.cargo.gold_ore = 0
		parts = parts.slice(0, 5)
		test_log["hole_filled"] = sim.is_solid(hole)
		test_log["loaded"] = load_game()
		test_log["hole_after_load"] = not sim.is_solid(hole)
		test_log["gold_after_load"] = econ.cargo.gold_ore
		test_log["parts_after_load"] = parts.size()
		test_log["gates_after_load"] = gates.size()
	if f == 4960:
		test_log["rig_ok_after_load"] = st.pos.y > sim.surface_height(st.pos.x) - 1.0
		print("AUTOTEST ", JSON.stringify(test_log))
		_finish_autotest.call_deferred()
	return 1.0 if f < 600 else 0.0

func _finish_autotest() -> void:
	if "--shot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var path := "user://autotest.png"
		get_viewport().get_texture().get_image().save_png(path)
		print("AUTOTEST screenshot ", ProjectSettings.globalize_path(path))
	get_tree().quit()
