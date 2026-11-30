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
const ALLY_DRONE_COST := {"iron_plate": 18, "copper_wire": 10}
const ALLY_TURRET_COST := {"iron_plate": 20, "copper_wire": 8}
const DRONE_REACH := 3.4
const REPAIR_RATE := 9.0      # HP per second
const REPAIR_HP_PER_IRON := 2.0   # HP restored per scrap plate

var sim: IronSim
var econ := Economy.new()
var research := Research.new()
var production := Production.new()
var logic := Logic.new()
var logic_open := false
var logic_sel := 0
## the ground camp: catalog parts placed on the terrain, {"t", "x", "y" (world cells, bottom-left), "rot", "hp_left", "sid"}
var camp := {"parts": [], "origin": Vector2.INF}
var build_cat := 0
var build_target := "rig"     # rig | ground
var prod_open := false
var prod_sel := 0
var research_open := false
var sim_src: Array = []       # sim part index -> index into parts (tracks expand into several road wheels)
var part_body: Array = []     # parts index -> rig body (multi-body rigs with joints)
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
const SAVE_VERSION := 2  # 2: catalog parts, camp, research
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
	_soak_init()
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

	production.main = self
	logic.main = self
	parts = Parts.starter()
	for p in parts:
		p["hp_left"] = Parts.def(p.t).hp
	econ.update_stats(parts)
	research.note_items(econ.cargo)
	sim.build_vehicle(_sim_parts(), Vector2(0, sim.surface_height(0) + spawn_clearance()), 0.0)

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
	# logic network: sensors -> logic parts -> controls and actuator channels
	var _t_logic := Time.get_ticks_usec()
	logic.tick(sim.vehicle_state(), delta)
	prof_add("logic", Time.get_ticks_usec() - _t_logic)
	if logic.drives("throttle"):
		throttle = clampf(logic.out("throttle"), -1.0, 1.0)
	if logic.drives("brake"):
		brake = logic.out("brake") > 0.5
	if logic.drives("thrust"):
		thrust = logic.out("thrust") > 0.5
	for k in 4:
		if logic.drives("ch%d" % (k + 1)):
			sim.set_piston(k + 1, logic.out("ch%d" % (k + 1)) > 0.5)
	var flap: float = clampf(logic.out("flap"), -1.0, 1.0) if logic.drives("flap") else (tilt if mode == "drive" else 0.0)
	var gyro_on: bool = logic.out("gyro") > 0.5 if logic.drives("gyro") else true
	sim.set_flight(flap, gyro_on, 0.0)
	if "--playtest" in OS.get_cmdline_user_args():
		_playtest_step()
	if soak_minutes > 0.0:
		throttle = _soak_step(delta)
	if throttle != 0.0 and not rig_can_drive():
		throttle = 0.0
		if frame_count % 120 == 0:
			hud.toast("No drive: the engine needs fuel (coal, coke or wood in cargo)" if _has_engine() else "No engine fitted")
	sim.set_controls(throttle, brake, tilt)
	sim.set_actuators(thrust, (logic.out("rotors") > 0.5) if logic.drives("rotors") else (rotor_on and mode == "drive"))
	var _t_drone := Time.get_ticks_usec()
	_drone_update(delta)
	prof_add("drone", Time.get_ticks_usec() - _t_drone)
	sim.set_cargo_mass(econ.cargo_mass())
	var t_sim0 := Time.get_ticks_usec()
	sim.step(delta)
	prof_add("sim.step", Time.get_ticks_usec() - t_sim0)
	_apply_impacts()
	var _t_production := Time.get_ticks_usec()
	for m in production.tick(delta, throttle != 0.0 or thrust):
		hud.toast(m)
	prof_add("production", Time.get_ticks_usec() - _t_production)

	var st: Dictionary = sim.vehicle_state()
	var ps: Dictionary = sim.player_state()
	var ref: Vector2 = ps.pos if mode == "foot" or (mode == "drone" and drone.prev == "foot") else st.com
	var ref_vel: Vector2 = ps.vel if not ps.is_empty() and ref == ps.pos else st.vel
	ref_pos = ref
	var _t_director := Time.get_ticks_usec()
	_update_director(ref, st)
	prof_add("director", Time.get_ticks_usec() - _t_director)
	var t_cb0 := Time.get_ticks_usec()
	if not (autotest and test_log.get("no_combat", false)):
		combat.update(delta, ref, ref_vel, st)
	prof_add("combat", Time.get_ticks_usec() - t_cb0)
	_update_drills(delta, st)
	_update_diggers(delta, st)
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
	var _t_wrecks := Time.get_ticks_usec()
	wrecks.sync(st.com)
	prof_add("wrecks", Time.get_ticks_usec() - _t_wrecks)
	wrecks.queue_redraw()

	vehicle_view.state = st
	vehicle_view.player = ps
	vehicle_view.drone = sim.drone_state()
	vehicle_view.drone_beam = drone.beam
	vehicle_view.drone_rbeam = drone.rbeam
	vehicle_view.parts = parts
	vehicle_view.camp = camp.parts
	vehicle_view.sim_src = sim_src
	vehicle_view.part_body = part_body
	vehicle_view.build_target = build_target
	vehicle_view.thrusting = thrust
	vehicle_view.rotor_on = rotor_on
	vehicle_view.winch_sel = winch_sel
	vehicle_view.drone_docked = drone.state == "docked"
	vehicle_view.build_mode = mode == "build"
	vehicle_view.ghost = _ghost_info(st) if mode == "build" else {}
	var _t_view := Time.get_ticks_usec()
	vehicle_view.queue_redraw()
	prof_add("view", Time.get_ticks_usec() - _t_view)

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
	var t_ter0 := Time.get_ticks_usec()
	# generate one chunk of terrain ahead (and behind) per frame, so new chunks never arrive all at once
	var vx: float = st.get("vel", Vector2.ZERO).x
	sim.prewarm(st.get("pos", Vector2.ZERO).x, st.get("pos", Vector2.ZERO).x - 48.0 + minf(vx, 0.0) * 3.0, st.get("pos", Vector2.ZERO).x + 64.0 + maxf(vx, 0.0) * 3.0)
	_update_terrain_view()
	prof_add("terrain_view", Time.get_ticks_usec() - t_ter0)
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
	var _t_hud := Time.get_ticks_usec()
	hud.refresh(self, st)
	prof_add("hud", Time.get_ticks_usec() - _t_hud)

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
		if prod_open:
			var ms := all_machines()
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				prod_sel = mini(event.keycode - KEY_1, maxi(0, ms.size() - 1))
				return
			if (event.keycode == KEY_BRACKETRIGHT or event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_0) and prod_sel < ms.size():
				cycle_recipe(ms[prod_sel][1], 0 if event.keycode == KEY_0 else (1 if event.keycode == KEY_BRACKETRIGHT else -1))
				return
			if event.keycode == KEY_K or event.keycode == KEY_ESCAPE:
				prod_open = false
				return
		if logic_open:
			var lp: Array = logic_parts()
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				logic_sel = mini(event.keycode - KEY_1, maxi(0, lp.size() - 1))
				return
			if logic_sel < lp.size():
				var c: Dictionary = logic.cfg(lp[logic_sel])
				var srcs: Array = logic.sources()
				match event.keycode:
					KEY_TAB:
						c.slot = (int(c.get("slot", 0)) + 1) % (4 if lp[logic_sel].t.begins_with("controller") else 2)
						return
					KEY_ENTER, KEY_KP_ENTER:
						if lp[logic_sel].t.begins_with("controller"):
							_edit_script(c)
						return
					KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
						var f: String = "b" if event.shift_pressed else Logic.SLOTS[int(c.get("slot", 0))]
						var step: int = 1 if event.keycode == KEY_BRACKETRIGHT else -1
						c[f] = srcs[(srcs.find(c[f]) + step + srcs.size()) % srcs.size()]
						return
					KEY_MINUS, KEY_EQUAL:
						var step2: int = 1 if event.keycode == KEY_EQUAL else -1
						c.out = Logic.TARGETS[(Logic.TARGETS.find(c.out) + step2 + Logic.TARGETS.size()) % Logic.TARGETS.size()]
						return
					KEY_COMMA, KEY_PERIOD:
						c.k = float(c.k) + (0.5 if event.keycode == KEY_PERIOD else -0.5) * (10.0 if event.shift_pressed else 1.0)
						return
					KEY_SEMICOLON:
						c.op = int(c.op) + 1
						return
			if event.keycode == KEY_O or event.keycode == KEY_ESCAPE:
				logic_open = false
				return
		if research_open:
			if event.keycode >= KEY_1 and event.keycode <= KEY_9:
				var av: Array = research.available()
				var i: int = event.keycode - KEY_1
				if i < av.size():
					var err: String = research.select(av[i].id, econ)
					hud.toast(err if err != "" else "Researching: " + av[i].name)
				return
			if event.keycode == KEY_U or event.keycode == KEY_ESCAPE:
				research_open = false
				return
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
					prod_open = false
					research_open = false
			KEY_K:
				if mode != "build":
					prod_open = true
					craft_open = false
					dump_open = false
					research_open = false
			KEY_O:
				if mode != "build":
					logic_open = true
					research_open = false
					prod_open = false
					craft_open = false
					dump_open = false
			KEY_U:
				if mode != "build":
					research_open = true
					craft_open = false
					dump_open = false
					prod_open = false
			KEY_F:
				if mode == "drive":
					_toggle_drill()
			KEY_Z:
				if mode == "drive" or mode == "foot":
					_toggle_command()
			KEY_T:
				if mode == "drive":
					_fire_winch()
			KEY_L:
				if mode == "drive":
					toggle_latch()
			KEY_M:
				if mode == "drive":
					lay_mine()
			KEY_Y:
				if mode == "drive":
					pop_smoke()
			KEY_TAB:
				if mode == "build":
					build_cat = (build_cat + (Parts.CATEGORIES.size() - 1 if event.shift_pressed else 1)) % Parts.CATEGORIES.size()
					build_sel = 0
					return
			KEY_G:
				if mode == "build":
					build_target = "ground" if build_target == "rig" else "rig"
					build_sel = 0
					hud.toast("Building " + ("on the ground (camp)" if build_target == "ground" else "on the rig"))
					return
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
						build_sel = n
					elif mode == "foot" and n < 2:
						tool = n + 1
						hud.toast("Rifle" if tool == 2 else tool_name)
					elif mode == "drive" and n < 4:
						piston_out[n] = not piston_out[n]
						sim.set_piston(n + 1, piston_out[n])
				elif event.keycode == KEY_0 and mode == "build":
					build_sel = 9
	if event is InputEventMouseButton and event.pressed:
		if mode == "build":
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_place_part()
				MOUSE_BUTTON_RIGHT:
					_remove_part()
				MOUSE_BUTTON_WHEEL_UP:
					build_sel = maxi(0, build_sel - 1)
				MOUSE_BUTTON_WHEEL_DOWN:
					build_sel = mini(build_list().size() - 1, build_sel + 1)
		elif mode == "drive" and event.button_index == MOUSE_BUTTON_MIDDLE:
			_fire_winch()

# ---------------- driver on foot ----------------
func _toggle_foot() -> void:
	var st: Dictionary = sim.vehicle_state()
	if mode == "drive":
		var cp: Vector2 = st.pos
		for p in parts:
			if Parts.def(p.t).role == "cockpit":
				cp = st.pos + (Parts.center(p) + Vector2(0, 1.2)).rotated(st.angle)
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
	note_items(got)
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

# ---------------- engines and discoveries ----------------
## how high above the ground the chassis origin must start so no wheel or part is buried
func spawn_clearance() -> float:
	var low := 0.0
	for p in parts:
		var c: Vector2 = Parts.center(p)
		var r: float = Parts.def(p.t).get("wheel_r", Parts.dims(p).y * PG * 0.5)
		low = minf(low, c.y - r)
	return -low + 0.15

func _has_engine() -> bool:
	return parts.any(func(p): return Parts.def(p.t).role in ["engine", "emotor"] or Parts.def(p.t).has("torque"))

## the rig can drive when some engine has fuel (or an electric motor has power)
func rig_can_drive() -> bool:
	for p in parts:
		var d := Parts.def(p.t)
		if d.role == "engine" and production.has_fuel(d.get("fuel", [])):
			return true
		if (d.role == "emotor" or (d.role == "wheel" and d.has("torque"))) and production.site_power.rig.supply > 0.0:
			return true
	return false

func note_items(items: Dictionary) -> void:
	var n: int = research.note_items(items)
	if n > 0:
		research.add(n * Research.DISCOVERY_RP)
		hud.toast("Discovery: +%d research point%s" % [n, "s" if n > 1 else ""])

# ---------------- sensors and the terrain director ----------------
func radar_range() -> float:
	var r := 0.0
	for p in parts:
		r = maxf(r, Parts.def(p.t).get("radar", 0.0))
	return r

func gpr_range() -> float:
	for p in parts:
		if Parts.def(p.t).has("gpr"):
			return Parts.def(p.t).gpr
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
			return src_of(wh.part)
	# child bodies (arms, hanging loads) stick out from the rig, so they are checked first
	for b in range(maxi(1, st.get("bodies", []).size()) - 1, -1, -1):
		var xf: Array = body_xf(st, b)
		var local: Vector2 = (w - xf[0]).rotated(-xf[1])
		var i := _part_at(int(round(local.x / PG)), int(round(local.y / PG)))
		if i >= 0 and not Parts.is_wheel(parts[i].t) and (i >= part_body.size() or part_body[i] == b):
			return i
	return -1

func damage_part(i: int, dmg: float) -> void:
	if i < 0 or i >= parts.size() or Parts.def(parts[i].t).role == "cockpit":
		return
	parts[i].hp_left = parts[i].get("hp_left", Parts.def(parts[i].t).hp) - dmg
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
		if Parts.def(parts[h[0]].t).role == "cockpit":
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
	if not research.unlocked(r.get("unlock", [])):
		hud.toast("Research %s first" % research.node(r.unlock[0]).get("name", r.unlock[0]))
		return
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
				p.hp_left = Parts.def(p.t).hp
		"drone_laser":
			drone_tier = 5.0
			drone_power = 16.0
	hud.toast("Crafted: " + r.n)

# ---------------- logic panel ----------------
var script_edit: LineEdit = null

## type a controller's IronScript expression in place; Enter keeps it, Escape cancels
func _edit_script(c: Dictionary) -> void:
	if script_edit == null:
		script_edit = LineEdit.new()
		script_edit.custom_minimum_size = Vector2(760, 34)
		script_edit.placeholder_text = "IronScript: an expression over in0..in3, e.g. 1 if in0 > 3 and in1 < 0.5 else 0"
		hud.add_child(script_edit)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	script_edit.position = Vector2(vs.x / 2 - 380, vs.y / 2 - 220)
	script_edit.text = c.get("expr", "in0")
	script_edit.visible = true
	script_edit.grab_focus()
	for conn in script_edit.text_submitted.get_connections():
		script_edit.text_submitted.disconnect(conn.callable)
	script_edit.text_submitted.connect(func(txt: String):
		c["expr"] = txt
		script_edit.visible = false
		script_edit.release_focus())
## the rig's logic parts (sensors are read-only sources and are listed separately)
func logic_parts() -> Array:
	return parts.filter(func(p): return Logic.is_logic(p.t))

# ---------------- production panel ----------------
## every machine at the rig and the camp: [site, part]
func all_machines() -> Array:
	var out := []
	for p in parts:
		if Parts.def(p.t).role == "machine":
			out.append(["rig", p])
	for p in camp.parts:
		if Parts.def(p.t).role == "machine":
			out.append(["camp", p])
	return out

func cycle_recipe(p: Dictionary, step: int) -> void:
	var rs: Array = production.recipes_for(Parts.def(p.t).stats.get("machine_class", ""))
	if step == 0 or rs.is_empty():
		p["recipe"] = ""
		p["prog"] = 0.0
		if rs.is_empty() and step != 0:
			hud.toast("No recipes researched for this machine yet")
		return
	var ids: Array = rs.map(func(r): return r.id)
	var i: int = ids.find(p.get("recipe", ""))
	i = (i + step + ids.size()) % ids.size() if i >= 0 else (0 if step > 0 else ids.size() - 1)
	p["recipe"] = ids[i]
	p["prog"] = 0.0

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
		"wrecks": wrecks.to_save(), "wreck_next_x": wrecks.next_x, "gates": gates, "gate_next_x": gate_next_x,
		"outposts": outs, "bands": bands, "band_next_x": combat.band_next_x, "allies": allies,
		"terrain": sim.export_terrain(), "player_hp": player_hp,
		"research": research.to_save(), "camp": _camp_for_save(),
	}
	var f := FileAccess.open_compressed(SAVE_PATH, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		hud.toast("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_var(data)
	f.close()
	hud.toast("Game saved")

func _camp_for_save() -> Array:
	var out := []
	for p in camp.parts:
		var q: Dictionary = p.duplicate()
		q.erase("sid")
		out.append(q)
	return out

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
	research.from_save(data.research)
	camp.parts = []
	for cp in data.camp:
		_add_camp_part(cp)
	parts = data.parts
	mode = "drive"
	econ.update_stats(parts)
	sim.build_vehicle(_sim_parts(), data.pos, data.angle)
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
	var arms: Array = parts.filter(func(p): return Parts.def(p.t).role == "drill")
	if arms.is_empty():
		hud.toast("No drill fitted: build one at the very back of the rig (B)")
		return
	var on: bool = not arms.any(func(p): return p.get("active", false))
	for p in arms:
		p["active"] = on
	hud.toast("Drill arm deploys behind the rig" if on else "Drill arm retracting")

func arm_tip(st: Dictionary, p: Dictionary) -> Vector2:
	var e: float = p.get("ext", 0.0)
	var c: Vector2 = Parts.center(p)
	return st.pos + Vector2(c.x - 0.1 - Parts.def(p.t).get("drill_reach", ARM_REACH) * e, c.y + 0.15 + 0.35 * e).rotated(st.angle)

func _update_drills(dt: float, st: Dictionary) -> void:
	if st.is_empty():
		return
	for p in parts:
		if Parts.def(p.t).role != "drill":
			continue
		var dd: Dictionary = Parts.def(p.t)
		p["ext"] = p.get("ext", 0.0)
		p["len"] = p.get("len", 0.0)
		if p.get("active", false):
			if dd.power_kw < 0.0 and production.site_power.rig.ratio <= 0.0 and production.site_power.rig.demand > 0.0:
				if frame_count % 120 == 0:
					hud.toast("Drill needs power: an engine with fuel")
				continue
			if p.ext < 1.0:
				if absf(st.vel.x) < 0.6 or p.ext > 0.0:
					p.ext = minf(1.0, p.ext + dt * 1.1)
				continue
			var t: Vector2 = arm_tip(st, p)
			var bit := Vector2(t.x, t.y - p.len - 0.4)
			sim.reveal(bit, 1.7)
			var got: Dictionary = sim.dig(bit, 0.6, dt * 14.0 * clampf(dd.drill_rate / 0.4, 0.3, 3.0) * maxf(0.2, production.site_power.rig.ratio), dd.drill_tier)
			got.erase("dirt")
			if not got.is_empty():
				note_items(got)
				var left: Dictionary = econ.add_cargo(got)
				for k in got:
					if got[k] - left.get(k, 0) > 0:
						hud.toast("+%d %s (drill)" % [got[k] - left.get(k, 0), Catalog.item_name(k)])
			p["spin"] = p.get("spin", 0.0) + dt * 14.0
			if not sim.is_solid(bit + Vector2(0, -0.2)) and p.len < SHAFT_MAX:
				p.len = minf(SHAFT_MAX, p.len + dt * 2.2)
		else:
			if p.len > 0.0:
				p.len = maxf(0.0, p.len - dt * 9.0)
			else:
				p.ext = maxf(0.0, p.ext - dt * 1.4)

# ---------------- excavator buckets and dozer blades ----------------
## a bucket or blade digs where its working edge moves through the ground: buckets keep what they cut
## (into cargo), dozer blades shove soil aside
func _update_diggers(dt: float, st: Dictionary) -> void:
	if st.is_empty() or dt <= 0.0:
		return
	for i in parts.size():
		var p: Dictionary = parts[i]
		var d := Parts.def(p.t)
		if d.role != "digger":
			continue
		var xf: Array = body_xf(st, part_body[i] if i < part_body.size() else 0)
		var sz: Vector2i = Parts.dims(p)
		var edge_local: Vector2 = Parts.center(p) + (Vector2(sz.x * PG * 0.5 + 0.1, -sz.y * PG * 0.3) if d.dozer else Vector2(0, -sz.y * PG * 0.5))
		var edge: Vector2 = xf[0] + edge_local.rotated(xf[1])
		var prev: Vector2 = p.get("edge_prev", edge)
		p["edge_prev"] = edge
		dig_edge(i, edge, edge.distance_to(prev) / dt, dt)

## one digging step for bucket/blade i at its working edge moving at `speed`; returns what went into cargo
func dig_edge(i: int, edge: Vector2, speed: float, dt: float) -> Dictionary:
	var d := Parts.def(parts[i].t)
	if speed < 0.3 or not sim.is_solid(edge):
		return {}
	var got: Dictionary = sim.dig(edge, d.dig_r, dt * 10.0 * minf(speed, 3.0), d.dig_tier)
	if d.dozer:
		return {}
	got.erase("dirt")
	if not got.is_empty():
		note_items(got)
		var left: Dictionary = econ.add_cargo(got)
		if not left.is_empty() and frame_count % 120 == 0:
			hud.toast("Cargo full: the bucket is spilling")
	return got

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
		note_items(w.mats)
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
		hud.toast("Found an intact part: %s %s" % [Parts.def(it.t).name, "★".repeat(it.stars) + "☆".repeat(3 - it.stars)])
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
		if Parts.def(p.t).role == "dronebay":
			return st.pos + (Parts.center(p) + Vector2(0, 0.45)).rotated(st.angle)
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
			note_items({k: n})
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
		if Parts.def(q.t).role == "cockpit" or q.get("hp_left", 0.0) >= Parts.def(q.t).hp:
			continue
		var d: float = _part_world(st, i).distance_to(w)
		if d < bd:
			bd = d
			best = i
	drone.rbeam = w if best < 0 else _part_world(st, best)
	if best < 0:
		return
	if econ.cargo.get("scrap_plate", 0) <= 0:
		if frame_count % 90 == 0:
			hud.toast("Repairs need scrap plate in cargo")
		return
	var q: Dictionary = parts[best]
	var heal: float = minf(dt * REPAIR_RATE, Parts.def(q.t).hp - q.hp_left)
	q.hp_left += heal
	drone.repair_acc += heal
	while drone.repair_acc >= REPAIR_HP_PER_IRON and econ.cargo.get("scrap_plate", 0) > 0:
		drone.repair_acc -= REPAIR_HP_PER_IRON
		econ.cargo.scrap_plate -= 1
	drone.batt -= dt * 1.5
	if q.hp_left >= Parts.def(q.t).hp:
		hud.toast(Parts.def(q.t).name + " repaired")

func _part_world(st: Dictionary, i: int) -> Vector2:
	var q: Dictionary = parts[i]
	if Parts.is_wheel(q.t):
		for wh in st.wheels:
			if src_of(wh.part) == i:
				return wh.pos
	var xf: Array = body_xf(st, part_body[i] if i < part_body.size() else 0)
	return xf[0] + Parts.center(q).rotated(xf[1])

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
		var ld: Dictionary = wrecks.load_at(p)
		if not ld.is_empty():
			sim.winch_attach_loose(w.part, ld.lid, p)
			hud.toast("Winch hooked a %d kg load at %.1f m" % [int(Wrecks.mass_of(ld)), d])
			return
		if sim.is_solid(p):
			sim.winch_attach(w.part, p)
			hud.toast("Winch hooked %.1f m" % d)
			return
		d += 0.1
	hud.toast("Nothing to hook within %d m" % int(WINCH_RANGE))

# ---------------- mines and smoke ----------------
## a mine layer drops a land mine behind the rig; it arms after its delay and goes off under a raider
func lay_mine() -> String:
	var st: Dictionary = sim.vehicle_state()
	for i in parts.size():
		var d := Parts.def(parts[i].t)
		if d.role != "mine_layer":
			continue
		if econ.cargo.get(d.ammo, 0) <= 0:
			hud.toast("Mine layer is empty: needs %s" % Catalog.item_name(d.ammo))
			return "empty"
		econ.cargo[d.ammo] -= 1
		var at: Vector2 = _part_world(st, i)
		var gy: float = sim.ground_below(at.x - 1.0, at.y, 10.0)
		combat.mines.append({"pos": Vector2(at.x - 1.0, gy + 0.1), "arm": d.arm_s, "dmg": d.mine_dmg})
		hud.toast("Mine laid (arms in %d s)" % int(d.arm_s))
		return "laid"
	hud.toast("No mine layer fitted")
	return "none"

## a smoke launcher wraps the rig in a cloud that enemies cannot aim through
func pop_smoke() -> String:
	var st: Dictionary = sim.vehicle_state()
	for i in parts.size():
		var d := Parts.def(parts[i].t)
		if d.role != "smoke":
			continue
		if econ.cargo.get(d.ammo, 0) <= 0:
			hud.toast("Smoke launcher is empty: needs %s" % Catalog.item_name(d.ammo))
			return "empty"
		econ.cargo[d.ammo] -= 1
		combat.smokes.append([st.com + Vector2(0, 1.0), 4.5, d.cloud_s])
		hud.toast("Smoke!")
		return "smoke"
	hud.toast("No smoke launcher fitted")
	return "none"

# ---------------- latching loads ----------------
## hooks, claws and magnets latch onto the nearest load in reach (within their rated load), or let go
func toggle_latch() -> String:
	var st: Dictionary = sim.vehicle_state()
	var grabs := []
	for i in parts.size():
		if Parts.def(parts[i].t).role == "grab":
			grabs.append(i)
	if grabs.is_empty():
		hud.toast("No hook, claw or magnet fitted")
		return "none"
	var any_held: bool = grabs.any(func(i): return parts[i].get("latched", false))
	if any_held:
		for i in grabs:
			sim.unlatch(sim_src.find(i))
			parts[i]["latched"] = false
		hud.toast("Load released")
		return "released"
	for i in grabs:
		var d: Dictionary = Parts.def(parts[i].t)
		var at: Vector2 = _part_world(st, i)
		var w: Dictionary = wrecks.load_at(at, d.grab_range + 0.3)
		if w.is_empty():
			continue
		if d.ferrous and not Wrecks.ferrous(w):
			hud.toast("The magnet only holds metal")
			return "not metal"
		if Wrecks.mass_of(w) > d.grab_kg:
			hud.toast("Too heavy: %d kg load, %s holds %d kg" % [int(Wrecks.mass_of(w)), d.name, int(d.grab_kg)])
			return "too heavy"
		if sim.latch(sim_src.find(i), w.lid):
			parts[i]["latched"] = true
			hud.toast("Latched a %d kg load" % int(Wrecks.mass_of(w)))
			return "latched"
	hud.toast("Nothing in reach to latch")
	return "nothing"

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
		var i: int = src_of(ev.part)
		if i < 0 or i >= parts.size():
			continue
		var p: Dictionary = parts[i]
		var is_wheel: bool = Parts.def(p.t).has("wheel_r")
		var dmg := 0.0
		if ev.kind == "suspension":
			dmg = (ev.speed - 2.6) * 2.0 + ev.over * 14.0
		else:
			if sim_time - p.get("hit_t", -9.0) < HIT_COOLDOWN:
				continue
			var lim: float = WHEEL_HIT_MIN if is_wheel else BODY_HIT_MIN
			dmg = (ev.speed - lim) * (WHEEL_HIT_K if is_wheel else BODY_HIT_K)
		if dmg <= 0.0 or Parts.def(p.t).role == "cockpit":
			continue
		p["hit_t"] = sim_time
		p["hp_left"] = p.get("hp_left", Parts.def(p.t).hp) - dmg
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
			hud.toast(Parts.def(p.t).name + " destroyed")
			scrap += 1
			where = _part_world(st, i)
	var attached: Array = Parts.prune(keep)
	var loose := []
	for p in keep:
		if not attached.has(p):
			var def: Dictionary = Parts.def(p.t)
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
	var new_builds := 0
	var limit: int = 99 if chunk_nodes.is_empty() else 2
	for cx in range(c0, c1 + 1):
		if dirty.has(cx) and chunk_nodes.has(cx):
			_build_chunk(cx)
		elif not chunk_nodes.has(cx) and new_builds < limit:
			_build_chunk(cx)
			new_builds += 1
	for cx in chunk_nodes.keys():
		if cx < c0 - 2 or cx > c1 + 2:
			for n in chunk_nodes[cx]:
				n.queue_free()
			chunk_nodes.erase(cx)

func _build_chunk(cx: int) -> void:
	var d: Dictionary = sim.chunk_mesh(cx)
	var img_node: Sprite2D
	var fill: MeshInstance2D
	var lines: MeshInstance2D
	if chunk_nodes.has(cx):
		img_node = chunk_nodes[cx][0]
		fill = chunk_nodes[cx][1]
		lines = chunk_nodes[cx][2]
	else:
		# whole cells come as one small image per chunk; only the smooth boundary cells are triangles
		img_node = Sprite2D.new()
		img_node.centered = false
		img_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fill = MeshInstance2D.new()
		lines = MeshInstance2D.new()
		terrain_root.add_child(img_node)
		terrain_root.add_child(fill)
		terrain_root.add_child(lines)
		chunk_nodes[cx] = [img_node, fill, lines]
	var im := Image.create_from_data(d.image_w, d.image_h, false, Image.FORMAT_RGBA8, d.image)
	img_node.texture = ImageTexture.create_from_image(im)
	img_node.position = Vector2(d.image_x, d.image_top)
	img_node.scale = Vector2(0.25, -0.25)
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

var mouse_override = null   # set by the input playthrough test

func mouse_world() -> Vector2:
	if mouse_override != null:
		return mouse_override
	var p: Vector2 = world_root.get_global_mouse_position()
	return world_root.to_local(p)

# ---------------- build mode ----------------
## parts on offer in the current build category: researched ones, plus any salvaged part in stock
func build_list() -> Array:
	Catalog.ensure()
	var cat: String = Parts.CATEGORIES[build_cat]
	var out := []
	for t in Catalog.parts:
		var d := Parts.def(t)
		if d.family != cat or d.role == "":
			continue
		if build_target == "ground" and d.role in ["wheel", "cockpit"]:
			continue
		if build_target == "rig" and d.role == "pump":
			continue
		if research.part_unlocked(t) or econ.stock_index(t) >= 0:
			out.append(t)
	out.sort_custom(func(a, b): return [Parts.def(a).tier, Parts.def(a).sub, Parts.def(a).w * Parts.def(a).h] < [Parts.def(b).tier, Parts.def(b).sub, Parts.def(b).w * Parts.def(b).h])
	return out

func build_part() -> String:
	var l := build_list()
	if l.is_empty():
		return ""
	build_sel = clampi(build_sel, 0, l.size() - 1)
	return l[build_sel]

func _ghost_info(st: Dictionary) -> Dictionary:
	var t: String = build_part()
	if t == "":
		return {}
	var d := Parts.def(t)
	var probe := {"t": t, "x": 0, "y": 0, "rot": build_rot}
	var sz: Vector2i = Parts.dims(probe)
	var w: Vector2 = mouse_world()
	var why := ""
	if build_target == "ground":
		var gx: int = int(floor(w.x / PG - (sz.x - 1) * 0.5))
		var gy: int = int(floor(w.y / PG - (sz.y - 1) * 0.5))
		probe.x = gx
		probe.y = gy
		why = _ground_fit(probe)
	else:
		var local: Vector2 = (w - st.get("pos", Vector2.ZERO)).rotated(-st.get("angle", 0.0))
		probe.x = int(round(local.x / PG - (sz.x - 1) * 0.5))
		probe.y = int(round(local.y / PG - (sz.y - 1) * 0.5))
		var test: Array = parts.duplicate()
		test.append(probe)
		if not Parts.connected_ok(test):
			var bf: String = Parts.blocked_face(test)
			if bf != "":
				why = bf + " needs the cell in front of its exhaust or tool tip clear"
			else:
				why = "must join the rig on a side that takes a joint (R rotates; wheels hang under a part), no overlaps"
		elif d.role == "drill" and parts.any(func(p): return not Parts.is_wheel(p.t) and p.x < probe.x):
			why = "drills swing out behind the rig, so they must be the rearmost part"
	if why == "" and econ.stock_index(t) < 0:
		why = production.can_make(t)
	return {"t": t, "x": probe.x, "y": probe.y, "rot": build_rot, "ok": why == "", "why": why, "w": sz.x, "h": sz.y, "target": build_target}

func _part_at(gx: int, gy: int) -> int:
	return Parts.part_at(parts, Vector2i(gx, gy))

func _sim_parts() -> Array:
	var l: Array = Parts.to_sim(parts)
	sim_src = l.map(func(e): return e.src)
	part_body = Parts.assign_bodies(parts).body
	return l

## world transform of a rig body (body 0 is the chassis)
func body_xf(st: Dictionary, b: int) -> Array:
	var bs: Array = st.get("bodies", [])
	if b > 0 and b < bs.size():
		return [bs[b].pos, bs[b].angle]
	return [st.pos, st.angle]

func src_of(sim_index: int) -> int:
	return sim_src[sim_index] if sim_index >= 0 and sim_index < sim_src.size() else -1

func _rebuild() -> void:
	var st: Dictionary = sim.vehicle_state()
	econ.update_stats(parts)
	for p in parts:
		p.erase("latched")
	sim.build_vehicle(_sim_parts(), st.pos, st.angle)

func _place_part() -> void:
	var g: Dictionary = _ghost_info(sim.vehicle_state())
	if g.is_empty():
		return
	if not g.ok:
		hud.toast("Can't build: " + g.why)
		return
	var d: Dictionary = Parts.def(g.t)
	var hp: float = d.hp
	var si: int = econ.stock_index(g.t)
	if si >= 0:
		# salvaged parts go on first; their condition sets the starting HP
		hp = d.hp * econ.stock[si].stars / 3.0
		econ.stock.remove_at(si)
	else:
		for k in d.cost:
			econ.cargo[k] -= d.cost[k]
	var np := {"t": g.t, "x": g.x, "y": g.y, "rot": g.rot, "hp_left": hp}
	if g.target == "ground":
		_add_camp_part(np)
	else:
		parts.append(np)
		_rebuild()
	hud.toast("Built " + d.name + (" (salvaged)" if si >= 0 else "") + (" at camp" if g.target == "ground" else ""))

## removing a part puts it back in the parts stock as it is (no material refund)
func _remove_part() -> void:
	var g: Dictionary = _ghost_info(sim.vehicle_state())
	if g.is_empty():
		return
	if build_target == "ground":
		var w: Vector2 = mouse_world()
		var c := Vector2i(int(floor(w.x / PG)), int(floor(w.y / PG)))
		var i: int = Parts.part_at(camp.parts, c)
		if i < 0:
			return
		var cp: Dictionary = camp.parts[i]
		sim.remove_static(cp.get("sid", -1))
		camp.parts.remove_at(i)
		econ.stock.append({"t": cp.t, "stars": clampi(int(ceil(cp.hp_left / Parts.def(cp.t).hp * 3.0)), 1, 3)})
		_update_camp_origin()
		return
	var st: Dictionary = sim.vehicle_state()
	var local: Vector2 = (mouse_world() - st.pos).rotated(-st.angle)
	var i: int = _part_at(int(round(local.x / PG)), int(round(local.y / PG)))
	if i < 0 or Parts.def(parts[i].t).role == "cockpit":
		return
	var rest: Array = parts.duplicate()
	rest.remove_at(i)
	if not Parts.connected_ok(rest):
		hud.toast("That would split the vehicle")
		return
	var d: Dictionary = Parts.def(parts[i].t)
	econ.stock.append({"t": parts[i].t, "stars": clampi(int(ceil(parts[i].hp_left / d.hp * 3.0)), 1, 3)})
	parts = rest
	_rebuild()

# ---------------- ground camp ----------------
func camp_center(p: Dictionary) -> Vector2:
	var sz: Vector2i = Parts.dims(p)
	return Vector2((p.x + sz.x * 0.5) * PG, (p.y + sz.y * 0.5) * PG)

## a ground part needs its footprint clear of rock and other camp parts, and rock or a camp part under it
func _ground_fit(p: Dictionary) -> String:
	var supported := false
	for c in Parts.cells(p):
		var w := Vector2((c.x + 0.5) * PG, (c.y + 0.5) * PG)
		if sim.is_solid(w) or Parts.part_at(camp.parts, c) >= 0:
			return "the ground there is not clear"
		if c.y == p.y and (sim.is_solid(w + Vector2(0, -PG)) or Parts.part_at(camp.parts, c + Vector2i(0, -1)) >= 0):
			supported = true
	if not supported:
		return "needs ground or a camp part under it"
	var st: Dictionary = sim.vehicle_state()
	if camp_center(p).distance_to(st.get("com", Vector2.ZERO)) > 12.0:
		return "build within 12 m of the rig"
	return ""

func _add_camp_part(p: Dictionary) -> void:
	var sz: Vector2i = Parts.dims(p)
	var d := Parts.def(p.t)
	var belt: float = d.get("belt", 0.0) * (-1.0 if int(p.get("rot", 0)) == 2 else 1.0)
	p["sid"] = sim.add_static_box(camp_center(p), Vector2(sz.x, sz.y) * PG * 0.5, not d.get("sensor", false), belt)
	camp.parts.append(p)
	_update_camp_origin()

func _update_camp_origin() -> void:
	if camp.parts.is_empty():
		camp.origin = Vector2.INF
		return
	var c := Vector2.ZERO
	for p in camp.parts:
		c += camp_center(p)
	camp.origin = c / camp.parts.size()

# ---------------- automated smoke test (godot --headless -- --autotest) ----------------
func _autotest_controls() -> float:
	var st: Dictionary = sim.vehicle_state()
	var f := frame_count
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot-at=") and f == int(a.substr(10)):
			if "--gpr" in OS.get_cmdline_user_args():
				sim.reveal(st.com + Vector2(0, -8), 14.0)
			if "--build-ui" in OS.get_cmdline_user_args():
				mode = "build"
				sim.set_jacked(true)
				build_cat = 1
			if "--research-ui" in OS.get_cmdline_user_args():
				research_open = true
			if "--logic-ui" in OS.get_cmdline_user_args():
				logic_open = true
			_finish_autotest.call_deferred()
	if f == 1:
		test_log["start_x"] = st.pos.x
		test_log["start_mass"] = int(st.mass)
		test_log["coal0"] = econ.cargo.coal
		test_log["can_drive"] = rig_can_drive()
		test_log["wheel_load"] = int(econ.stats.wheel_load)
	if f == 600:
		test_log["x_after_drive"] = snappedf(st.pos.x, 0.01)
		test_log["coal_burned"] = test_log.coal0 - econ.cargo.coal
		test_log["dig_at"] = st.pos + Vector2(2, -2)
		test_log["dig"] = sim.dig(test_log["dig_at"], 1.2, 99.0, 9.0)
	if f == 620:
		test_log["solid_after_dig"] = sim.is_solid(test_log["dig_at"])
		test_log["dig_at"] = str(test_log["dig_at"])
		_toggle_foot()
		test_log["foot_y0"] = sim.player_state().pos.y
	if f > 620 and f < 760 and mode == "foot":
		sim.set_player_input(1.0, f > 660, f > 660)
		test_log["foot_peak"] = snappedf(maxf(test_log.get("foot_peak", -99.0), sim.player_state().pos.y - test_log.foot_y0), 0.01)
	if f == 760:
		sim.remove_player()
		mode = "drive"
		sim.build_vehicle(_sim_parts(), st.pos + Vector2(0, 9), 0.0)
		test_log["parts_before_drop"] = parts.size()
	if f == 1000:
		var hp_lost := 0.0
		for p in parts:
			hp_lost += Parts.def(p.t).hp - p.get("hp_left", Parts.def(p.t).hp)
		test_log["parts_after_drop"] = parts.size()
		test_log["hp_lost"] = snappedf(hp_lost, 0.1)
		parts = Parts.starter()
		for p in parts:
			p["hp_left"] = Parts.def(p.t).hp
		sim.recover_upright()
		_rebuild()
		test_log["no_combat"] = true
		# ground camp: a workbench by hand, then scrap plate from scrap metal
		econ.cargo.scrap_metal = 60
		econ.cargo.scrap_plate = 30
		build_target = "ground"
		test_log["workbench"] = _test_place_ground("workbench_mk1", st.com.x - 5.0)
		var ms := all_machines()
		if ms.size() > 0:
			ms[0][1]["recipe"] = "salvage_scrap_plate"
		test_log["plate0"] = econ.cargo.scrap_plate
	if f == 1500:
		test_log["plates_made"] = econ.cargo.scrap_plate - test_log.plate0
		# a lab and a steam engine to power it
		econ.cargo.iron_gear = 10
		econ.cargo.iron_rod = 10
		econ.cargo.bolts = 20
		test_log["lab"] = _test_place_ground("research_lab_mk1", st.com.x - 9.0)
		test_log["camp_engine"] = _test_place_ground("steam_engine_s", st.com.x - 12.0)
		test_log["research_pick"] = research.select("basic_crushing", econ)
		test_log["rp0"] = research.rp
	if f == 1900:
		test_log["camp_power"] = "%d/%d" % [production.site_power.camp.supply, production.site_power.camp.demand]
		test_log["rp_gained"] = snappedf(research.rp - test_log.rp0, 0.001)
		research.add(100.0)
		test_log["crushing_done"] = research.done.has("basic_crushing")
		test_log["crush_recipes"] = production.recipes_for("crusher").size()
		# research unlocks rig parts: a winch and a drill
		for n in ["ropes_chains", "hand_drills", "mech_pistons"]:
			research.done[n] = true
		build_target = "rig"
		build_cat = Parts.CATEGORIES.find("tool")
		test_log["tool_parts"] = build_list().size()
		econ.cargo.fiber_rope = 4
		test_log["rig_valid_winch"] = _test_attach("winch_s_scrap")
		_rebuild()
	if f == 1960:
		var target := Vector2(st.pos.x + 10, sim.surface_height(st.pos.x + 10) - 0.3)
		if st.winches.size() > 0:
			sim.winch_attach(st.winches[0].part, target)
		test_log["winch_x0"] = st.pos.x
	if f == 2200:
		test_log["winch_dx"] = snappedf(st.pos.x - test_log.winch_x0, 0.01)
		if st.winches.size() > 0:
			sim.winch_release(st.winches[0].part)
		# drill at the very back
		test_log["rig_valid_drill"] = _test_attach("drill_s_scrap", true)
		_rebuild()
		_toggle_drill()
	if f == 2600:
		var arm: Array = parts.filter(func(p): return Parts.def(p.t).role == "drill")
		test_log["drill_len"] = snappedf(arm[0].get("len", 0.0), 0.01) if arm.size() > 0 else -1.0
		test_log["drill_power"] = "%d/%d" % [production.site_power.rig.supply, production.site_power.rig.demand]
		_toggle_drill()
		# combat: the starter machine gun against a scout; it uses ammo
		test_log["no_combat"] = false
		combat.rng.seed = 7
		test_log["ammo0"] = econ.cargo.ammo_mg
		combat.drones.append(combat.make_drone("scout", st.com + Vector2(5, 6)))
		test_log["player_level"] = combat.player_level()
	if f == 3100:
		test_log["scout_hp_lost"] = 8.0 if combat.drones.is_empty() else 8.0 - combat.drones[0].hp
		test_log["ammo_used"] = test_log.ammo0 - econ.cargo.ammo_mg
		combat.drones.clear()
		var r: Dictionary = combat.spawn_raider(st.com.x + 16.0, null)
		test_log["raider_d0"] = snappedf(r.pos.x - st.com.x, 0.1)
		econ.cargo.ammo_mg = 10
	if f == 3700:
		test_log["raider_hp_lost"] = 16.0 if combat.raiders.is_empty() else 16.0 - combat.raiders[0].hp
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		test_log["no_combat"] = true
		# world features
		var g: Dictionary = gates[0]
		test_log["gate_rise"] = snappedf(sim.surface_height(g.x + 18.0) - sim.base_surface_height(g.x + 18.0), 0.01)
		for k in range(1, 20):
			var hs: Dictionary = combat.hidden_site(k)
			if not hs.is_empty():
				combat.outpost_for(k)
				test_log["cavern_open"] = not sim.is_solid(Vector2(hs.x, hs.cy))
				break
		var deep0: float = sim.debug_deepest_reveal(int(floor(st.com.x / CHUNK_W)))
		research.done["ore_scanning"] = true
		test_log["gpr_mounted"] = _test_attach("gpr_s")
		_rebuild()
		gpr_t = 0.0
		test_log["deep_before_gpr"] = snappedf(deep0, 0.1)
	if f == 3710:
		test_log["deep_after_gpr"] = snappedf(sim.debug_deepest_reveal(int(floor(st.com.x / CHUNK_W))), 0.1)
		test_log["radar_range"] = radar_range()
		test_log["no_combat"] = false
		# allies and a charge
		econ.cargo.iron_plate = 60
		econ.cargo.copper_wire = 40
		cmd_build_drone()
		test_log["allies"] = combat.allies.size()
		var at: Vector2 = Vector2(st.com.x + 6.0, sim.surface_height(st.com.x + 6.0))
		combat.charges.append({"pos": at + Vector2(0, 0.2), "vel": Vector2.ZERO, "t": 0.01})
		test_log["charge_at"] = at
	if f == 3720:
		test_log["crater"] = not sim.is_solid(test_log.charge_at + Vector2(0, -0.8))
		test_log["charge_at"] = str(test_log.charge_at)
		combat.allies.clear()
		# save / load round trip with the camp and research
		var hole: Vector2 = Vector2(st.com.x + 5.0, sim.surface_height(st.com.x + 5.0) - 1.0)
		sim.dig(hole, 0.8, 99.0, 9.0)
		econ.cargo.gold_ore = 7
		test_log["parts_saved"] = parts.size()
		test_log["camp_saved"] = camp.parts.size()
		test_log["research_saved"] = research.done.size()
		save_game()
		sim.place_dirt(hole, 1.0)
		econ.cargo.gold_ore = 0
		parts = parts.slice(0, 3)
		research = Research.new()
		test_log["loaded"] = load_game()
		test_log["hole_after_load"] = not sim.is_solid(hole)
		test_log["gold_after_load"] = econ.cargo.gold_ore
		test_log["parts_after_load"] = parts.size()
		test_log["camp_after_load"] = camp.parts.size()
		test_log["research_after_load"] = research.done.size()
	if f == 3780:
		test_log["rig_ok_after_load"] = st.pos.y > sim.surface_height(st.pos.x) - 1.0
		# tracks: swap the salvage wheels for two steel tracks and drive
		for n in ["tracks_1", "pipes_fluids", "assembly_1", "steel_construction", "steelmaking"]:
			research.done[n] = true
		parts = parts.filter(func(p): return not Parts.is_wheel(p.t))
		parts.append({"t": "track_4x2_steel", "x": -4, "y": -2, "rot": 0, "hp_left": Parts.def("track_4x2_steel").hp})
		parts.append({"t": "track_4x2_steel", "x": 0, "y": -2, "rot": 0, "hp_left": Parts.def("track_4x2_steel").hp})
		test_log["track_rig_valid"] = Parts.connected_ok(parts)
		sim.recover_upright()
		_rebuild()
		sim.recover_upright()
		test_log["track_wheels"] = sim.vehicle_state().wheels.size()
		test_log["track_x0"] = st.pos.x
		test_log["drive_tracks"] = true
		# a water pump and a tank at the camp
		econ.cargo.steel_pipe = 20
		econ.cargo.steel_plate = 40
		econ.cargo.electric_motor = 4
		econ.cargo.iron_gear = 20
		econ.cargo.copper_wire = 40
		test_log["assembler"] = _test_place_ground("assembler_mk1", camp.origin.x + 3.0)
		test_log["tank"] = _test_place_ground("fluid_tank_s_steel", camp.origin.x + 4.0)
		test_log["pump"] = _test_place_ground("water_pump", camp.origin.x + 7.0)
		# the repair welder patches a damaged part, using steel plate
		test_log["welder_valid"] = _test_attach("repair_welder_steel")
		_rebuild()
		parts[0].hp_left = Parts.def(parts[0].t).hp * 0.3
		test_log["steel0"] = econ.cargo.steel_plate
	if f == 4200:
		test_log["track_dx"] = snappedf(st.pos.x - test_log.track_x0, 0.01)
		test_log["drive_tracks"] = false
		test_log["water"] = econ.cargo.get("water", 0)
		test_log["fluid_cap"] = econ.fluid_cap
		test_log["patched_frac"] = snappedf(parts[0].hp_left / Parts.def(parts[0].t).hp, 0.01)
		test_log["steel_used"] = test_log.steel0 - econ.cargo.steel_plate
		# joints: a hinge on the deck with a block on top, and a block hung on a rope under the deck
		for n in ["simple_mechanics", "ropes_chains"]:
			research.done[n] = true
		test_log["hinge_mounted"] = _test_attach("hinge_s_scrap")
		var h: Dictionary = parts[parts.size() - 1]
		var arm := {"t": "block_1x1_scrap", "x": h.x, "y": h.y + 1, "rot": 0, "hp_left": 8.0}
		var t2: Array = parts.duplicate()
		t2.append(arm)
		test_log["arm_valid"] = Parts.connected_ok(t2)
		if test_log.arm_valid:
			parts.append(arm)
			test_log["arm_index"] = parts.size() - 1
		test_log["rope_valid"] = false
		for ry in range(-1, 8):
			for rx in range(-8, 9):
				for rr in 4:
					for off in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
						if test_log.rope_valid:
							continue
						var rope := {"t": "rope_fiber_5m", "x": rx, "y": ry, "rot": rr, "hp_left": 2.0}
						var weight := {"t": "block_1x1_scrap", "x": rx + off.x, "y": ry + off.y, "rot": 0, "hp_left": 8.0}
						var t3: Array = parts.duplicate()
						t3.append_array([rope, weight])
						var ab3: Dictionary = Parts.assign_bodies(t3)
						if Parts.connected_ok(t3) and ab3.jchild.size() == 2 and ab3.jchild.has(parts.find(h)) and ab3.body[t3.size() - 1] != ab3.body[test_log.get("arm_index", 0)]:
							parts.append_array([rope, weight])
							test_log["rope_valid"] = true
		sim.recover_upright()
		_rebuild()
		var ab: Dictionary = Parts.assign_bodies(parts)
		test_log["bodies"] = sim.vehicle_state().get("bodies", []).size()
		test_log["joints"] = sim.vehicle_state().get("joints", []).size()
		test_log["hinge_channel"] = ab.channel.get(parts.find(h), 0)
		sim.set_piston(test_log.hinge_channel, true)
	if f == 4500:
		var bs: Array = st.get("bodies", [])
		var ab: Dictionary = Parts.assign_bodies(parts)
		var hi: int = -1
		for i in parts.size():
			if parts[i].t == "hinge_s_scrap":
				hi = i
		var arm_body: int = ab.jchild.get(hi, 0)
		test_log["arm_angle"] = snappedf(wrapf(bs[arm_body].angle - st.angle, -PI, PI), 0.01) if arm_body < bs.size() else 0.0
		for j in st.get("joints", []):
			if j.kind == 3:
				test_log["rope_span"] = snappedf(j.a.distance_to(j.b), 0.01)
		var ai: int = -1
		for i in parts.size():
			if ai < 0 and i < ab.body.size() and ab.body[i] == arm_body and arm_body > 0 and not Parts.is_wheel(parts[i].t):
				ai = i
		test_log["dbg_joints"] = str(st.get("joints", []).map(func(j): return [j.part, j.kind, j.on, j.channel, j.get("angle", 0)]))
		test_log["bullet_on_arm"] = ai >= 0 and rig_part_at(_part_world(st, ai)) == ai
		sim.set_piston(test_log.hinge_channel, false)
		# take the rope and its weight off (the weight has dropped into the drill shaft and anchors the rig)
		var ri: int = -1
		for i in parts.size():
			if parts[i].t == "rope_fiber_5m":
				ri = i
		if ri >= 0:
			parts.remove_at(ri)
			parts = Parts.prune(parts)
		_rebuild()
		# loads: a claw latches a scrap pile and the rig drives off with it
		for n in Parts.def("claw_s_steel").unlock:
			research.done[n] = true
		test_log["claw_mounted"] = _test_attach("claw_s_steel", false, true)
		var ci: int = parts.size() - 1
		var cp: Vector2 = _part_world(sim.vehicle_state(), ci)
		var pile: Dictionary = wrecks.add(cp.x + 0.85, "pile", [], {"scrap_metal": 5})
		pile.y = cp.y - 0.35
		pile["test_tag"] = "claw_pile"
		test_log["claw_index"] = ci
	if f == 4502:
		test_log["latch"] = toggle_latch()
		var ld: Dictionary = wrecks.list.filter(func(w): return w.get("test_tag", "") == "claw_pile")[0]
		test_log["load_x0"] = ld.x
		test_log["claw_gap0"] = Vector2(ld.x, ld.y).distance_to(_part_world(st, test_log.claw_index))
		test_log["rig_x0"] = st.pos.x
		test_log["drive_tracks"] = true
	if f > 4502 and f < 4800:
		test_log["rig_path"] = test_log.get("rig_path", 0.0) + st.vel.length() * get_process_delta_time()
	if f == 4800:
		test_log["drive_tracks"] = false
		var held: Array = wrecks.list.filter(func(w): return w.get("test_tag", "") == "claw_pile")
		test_log["load_held"] = held[0].get("held", false)
		test_log["rig_path_with_load"] = snappedf(test_log.get("rig_path", 0.0), 0.01)
		test_log["load_dx"] = snappedf((held[0].x if held.size() > 0 else test_log.load_x0) - test_log.load_x0, 0.01)
		test_log["claw_gap_drift"] = snappedf(absf(Vector2(held[0].x, held[0].y).distance_to(_part_world(st, test_log.claw_index)) - test_log.claw_gap0), 0.01)
		test_log.erase("claw_gap0")
		test_log["release"] = toggle_latch()
		# winch: hook a second pile 9 m ahead and reel it in
		var far: Dictionary = wrecks.add(st.com.x + 9.0, "pile", [], {"scrap_metal": 3})
		test_log["far_x0"] = far.x
	if f == 4803:
		var far: Array = wrecks.list.filter(func(w): return w.kind == "pile" and w.get("lid") != null and absf(w.x - test_log.far_x0) < 1.0)
		if far.size() > 0 and st.winches.size() > 0:
			mouse_override = Vector2(far[0].x, far[0].y + 0.35)
			_fire_winch()
			mouse_override = null
			test_log["winch_hooked"] = st.winches.size() > 0 and sim.vehicle_state().winches[0].attached
			test_log["far_d0"] = snappedf(absf(far[0].x - st.com.x), 0.01)
	if f == 5150:
		var far: Array = wrecks.list.filter(func(w): return w.kind == "pile" and w.get("lid") != null and absf(w.x - test_log.far_x0) < 9.0)
		test_log["far_d1"] = snappedf(absf(far[0].x - st.com.x), 0.01) if far.size() > 0 else -1.0
		# an excavator bucket: mount it, then drag its edge through rock with the digging rule itself
		for n in Parts.def("bucket_s_steel").unlock:
			research.done[n] = true
		test_log["bucket_mounted"] = _test_attach("bucket_s_steel")
		test_log["bucket_index"] = parts.size() - 1 if test_log.bucket_mounted else -1
		test_log["bulk_cap"] = econ.stats.get("cap", 0)
		for k in ["stone", "dirt", "iron_ore", "copper_ore", "coal", "gold_ore", "rock_salt", "quartz", "nickel_ore", "titanium_ore"]:
			econ.cargo[k] = 0
		test_log["bulk0"] = Economy.ore_count(econ.cargo)
		test_log["dig_x"] = st.com.x - 4.0
	if f > 5150 and f < 5400 and test_log.get("bucket_index", -1) >= 0:
		var x: float = test_log.dig_x + (f - 5151) * 0.03
		var y: float = sim.surface_height(x) - 0.3
		while not sim.is_solid(Vector2(x, y)) and y > sim.surface_height(x) - 6.0:
			y -= 0.1
		var got: Dictionary = dig_edge(test_log.bucket_index, Vector2(x, y - 0.2), 2.0, 0.03)
		test_log["bucket_cells"] = test_log.get("bucket_cells", 0) + got.values().reduce(func(a, b): return a + b, 0)
	if f == 5400:
		test_log["bucket_bulk_gain"] = Economy.ore_count(econ.cargo) - test_log.bulk0
		# logic: a speed sensor and a comparator brake the rig above 2 m/s; a NOT gate on key 1 drives channel 1
		for t in ["speed_sensor", "comparator", "gate_not", "display_s"]:
			for n in Parts.def(t).unlock:
				research.done[n] = true
		test_log["logic_mounted"] = [_test_attach("speed_sensor"), _test_attach("comparator"), _test_attach("gate_not"), _test_attach("display_s")]
		var sp: Dictionary = _first("speed_sensor")
		var cmp: Dictionary = _first("comparator")
		var ng: Dictionary = _first("gate_not")
		var disp: Dictionary = _first("display_s")
		var c1: Dictionary = logic.cfg(cmp)
		c1.a = logic.key_of(parts.find(sp)) + ".speed"
		c1.b = "const"
		c1.k = -1.0     # speed > -1 is always true: the comparator should hold the brake on
		c1.op = 4
		c1.out = "brake"
		var c2: Dictionary = logic.cfg(ng)
		c2.a = "key1"
		c2.out = "ch1"
		logic.cfg(disp).a = c1.a
		test_log["drive_tracks"] = true
		test_log["logic_sources"] = logic.sources().size()
	if f > 5400 and f < 5700:
		test_log["max_speed_logic"] = maxf(test_log.get("max_speed_logic", 0.0), st.vel.length())
		var cmp2: Dictionary = _first("comparator")
		if f == 5550:
			test_log["cmp_q_low_threshold"] = cmp2.get("logic_q", -1.0)
			logic.cfg(cmp2).k = 50.0   # now speed > 50 is false: brake released
		if f == 5690:
			test_log["cmp_q_high_threshold"] = cmp2.get("logic_q", -1.0)
	if f == 5700:
		test_log["drive_tracks"] = false
		test_log["max_speed_logic"] = snappedf(test_log.max_speed_logic, 0.01)
		test_log["not_gate_q"] = _first("gate_not").get("logic_q", -1.0)
		test_log["ch1_driven"] = logic.drives("ch1")
		test_log["display_shows"] = snappedf(_first("display_s").get("logic_q", -1.0), 0.01)
		test_log["speed_now"] = snappedf(st.vel.length(), 0.01)
		# wings: a seat between two 8 m wings, launched level at 30 m/s, 40 m up, should glide, not drop
		for n in Parts.def("wing_straight_8_steel").unlock:
			research.done[n] = true
		parts = [{"t": "crew_open_seat", "x": 0, "y": 0, "rot": 0, "hp_left": 999.0},
			{"t": "wing_straight_8_steel", "x": 1, "y": 0, "rot": 0, "hp_left": 20.0},
			{"t": "wing_straight_8_steel", "x": -8, "y": 0, "rot": 0, "hp_left": 20.0}]
		test_log["glider_valid"] = Parts.connected_ok(parts)
		econ.update_stats(parts)
		sim.build_vehicle(_sim_parts(), Vector2(st.pos.x, sim.surface_height(st.pos.x) + 40.0), 0.0)
		sim.set_vehicle_velocity(Vector2(30, 0))
		test_log["glide_y0"] = sim.surface_height(st.pos.x) + 40.0
		test_log["glide_t"] = 0.0
	if f > 5700 and f < 5840:
		test_log["glide_t"] += get_process_delta_time()
		test_log["glide_lift"] = snappedf(maxf(test_log.get("glide_lift", 0.0), st.get("lift", 0.0)), 1.0)
	if f == 5840:
		var t: float = test_log.glide_t
		test_log["glide_drop"] = snappedf(test_log.glide_y0 - st.pos.y, 0.01)
		test_log["freefall_drop"] = snappedf(0.5 * 9.8 * t * t, 0.01)
		test_log["glide_t"] = snappedf(t, 0.01)
		test_log.erase("glide_y0")
		# back to the starter rig for the last checks
		parts = Parts.starter()
		for p in parts:
			p["hp_left"] = Parts.def(p.t).hp
		econ.update_stats(parts)
		sim.build_vehicle(_sim_parts(), Vector2(st.pos.x, sim.surface_height(st.pos.x) + spawn_clearance()), 0.0)
		sim.set_vehicle_velocity(Vector2.ZERO)
		for pt in ["controller_mk1", "conveyor_straight_scrap", "mine_layer", "smoke_launcher"]:
			for n in Parts.def(pt).unlock:
				research.done[n] = true
		test_log["controller_mounted"] = _test_attach("controller_mk1")
		var ctl: Dictionary = parts.filter(func(p): return p.t == "controller_mk1")[0] if test_log.controller_mounted else {}
		if not ctl.is_empty():
			var cc: Dictionary = logic.cfg(ctl)
			cc.a = "key1"
			cc.expr = "1 if in0 > 0.5 else 0"
		piston_out[0] = false
	if f == 5850 and test_log.get("controller_mounted", false):
		var ctl: Dictionary = _first("controller_mk1")
		test_log["script_q_key_off"] = ctl.get("logic_q", -1.0)
		piston_out[0] = true
	if f == 5860 and test_log.get("controller_mounted", false):
		var ctl: Dictionary = _first("controller_mk1")
		test_log["script_q_key_on"] = ctl.get("logic_q", -1.0)
		piston_out[0] = false
		logic.cfg(ctl).expr = "in0 +"
	if f == 5870 and test_log.get("controller_mounted", false):
		var ctl: Dictionary = _first("controller_mk1")
		test_log["script_error_caught"] = logic.cfg(ctl).has("error")
		# a camp conveyor carries a pile along
		econ.cargo.scrap_plate = 40
		econ.cargo.scrap_metal = 40
		econ.cargo.iron_gear = 20
		test_log["field_bench"] = _test_place_ground("workbench_mk1", st.com.x + 6.0)
		var cv_ok: String = _test_place_ground("conveyor_straight_scrap", st.com.x - 6.0)
		test_log["conveyor"] = cv_ok
		var cv: Dictionary = camp.parts[camp.parts.size() - 1]
		var top: Vector2 = camp_center(cv) + Vector2(0, 0.25 + 0.36)
		var pile: Dictionary = wrecks.add(top.x, "pile", [], {"scrap_metal": 1})
		pile.y = top.y - 0.35
		pile["test_tag"] = "belt_pile"
		test_log["belt_x0"] = top.x
	if f == 6000 and test_log.has("belt_x0"):
		var bp: Array = wrecks.list.filter(func(w): return w.get("test_tag", "") == "belt_pile")
		test_log["belt_moved"] = snappedf(bp[0].x - test_log.belt_x0, 0.01) if bp.size() > 0 else 0.0
		# a mine laid behind the rig goes off under a raider
		test_log["no_combat"] = false
		test_log["mine_layer_mounted"] = _test_attach("mine_layer")
		econ.cargo.land_mine = 2
		test_log["lay"] = lay_mine()
		if combat.mines.size() > 0:
			combat.mines[0].arm = 0.0
			var r: Dictionary = combat.spawn_raider(combat.mines[0].pos.x, null)
			test_log["raider_hp0"] = r.hp
	if f == 6040:
		test_log["mine_left"] = combat.mines.size()
		test_log["raider_after_mine"] = combat.raiders[0].hp if combat.raiders.size() > 0 else -1.0
		for r in combat.raiders.duplicate():
			combat.kill_raider(r, false)
		# smoke: enemy fire from outside the cloud at the rig inside it does not happen
		test_log["smoke_mounted"] = _test_attach("smoke_launcher")
		econ.cargo.smoke_canister = 2
		test_log["smoke"] = pop_smoke()
		var b0: int = combat.bullets.size()
		var from: Vector2 = st.com + Vector2(15, 6)
		combat._shoot(from, (st.com - from).normalized() * 22.0, 2.0, false, 1.0)
		test_log["shot_blocked_by_smoke"] = combat.bullets.size() == b0
		combat.smokes.clear()
		combat._shoot(from, (st.com - from).normalized() * 22.0, 2.0, false, 1.0)
		test_log["shot_without_smoke"] = combat.bullets.size() == b0 + 1
		print("AUTOTEST ", JSON.stringify(test_log))
		_finish_autotest.call_deferred()
	return 1.0 if f < 600 or test_log.get("drive_tracks", false) else 0.0

# ---------------- soak test (godot --headless -- --soak=MINUTES) ----------------
## autopilot east at 4x time through real terrain and combat; keeps the rig repaired and fuelled and logs distance,
## frame cost, memory and object counts every 30 s of game time, to catch leaks, slowdowns and crashes in long runs
var soak_minutes := 0.0
var prof := {}   # section -> [total usec, max usec, calls]

func prof_add(k: String, us: int) -> void:
	var e: Array = prof.get(k, [0, 0, 0])
	e[0] += us
	e[1] = maxi(e[1], us)
	e[2] += 1
	prof[k] = e
var soak := {"t": 0.0, "next_log": 0.0, "stuck": 0.0, "proc": 0.0, "frames": 0, "max_proc": 0.0, "teleports": 0, "log": []}

func _soak_init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--soak="):
			soak_minutes = float(a.substr(7))
	if soak_minutes > 0.0:
		Engine.time_scale = 4.0

func _soak_step(dt: float) -> float:
	var now := Time.get_ticks_usec()
	if soak.has("last_us"):
		prof_add("frame_wall", now - soak.last_us)
	soak["last_us"] = now
	var st: Dictionary = sim.vehicle_state()
	soak.t += dt
	soak.frames += 1
	var pt: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	soak.proc += pt
	soak.max_proc = maxf(soak.max_proc, pt)
	if st.is_empty():
		return 0.0
	# keep going: fuel, ammo, repairs every 60 s
	if int(soak.t) % 60 == 0:
		econ.cargo["coal"] = maxi(econ.cargo.get("coal", 0), 30)
		econ.cargo["ammo_mg"] = maxi(econ.cargo.get("ammo_mg", 0), 6)
		for p in parts:
			p.hp_left = Parts.def(p.t).hp
	if parts.size() < 5 or parts.filter(func(p): return Parts.is_wheel(p.t)).size() < 2:
		parts = Parts.starter()
		for p in parts:
			p["hp_left"] = Parts.def(p.t).hp
		sim.build_vehicle(_sim_parts(), Vector2(st.pos.x, sim.surface_height(st.pos.x) + spawn_clearance()), 0.0)
	# unstick by progress: right the rig after 4 s without 1 m of progress, hop it 12 m on after 12 s
	if st.pos.x > soak.get("best_x", -1e9) + 1.0:
		soak["best_x"] = st.pos.x
		soak.stuck = 0.0
	else:
		soak.stuck += dt
	if soak.stuck > 12.0:
		var ahead: float = sim.surface_height(st.pos.x + 3.0) - sim.surface_height(st.pos.x)
		var near_load := 99.0
		for ls in sim.loose_states():
			near_load = minf(near_load, ls.pos.distance_to(st.com))
		var near_op := 999.0
		for o in combat.outposts:
			near_op = minf(near_op, absf(o.x - st.pos.x))
		print("SOAK   drive=%s wheels=%d torque=%d parts=%d jacked=%s airborne=%s near_load=%.1f near_outpost=%.0f coal=%d hull=%d" % [rig_can_drive(), st.wheels.size(), st.torque, parts.size(), st.jacked, st.airborne, near_load, near_op, econ.cargo.get("coal", 0), hud._hull(parts)])
		print("SOAK stuck at x=%.0f angle=%.2f vel=%s step_ahead=%.2fm zone=%s biome=%s gate=%s" % [st.pos.x, st.angle, st.vel, ahead, ["plains", "rolling", "rock", "badlands"][sim.zone_at(st.pos.x)], sim.biome_at(st.pos.x), gates.any(func(g): return st.pos.x > g.x - 6 and st.pos.x < g.x + 2)])
		var nx: float = st.pos.x + 12.0
		sim.build_vehicle(_sim_parts(), Vector2(nx, sim.surface_height(nx) + spawn_clearance() + 0.5), 0.0)
		sim.set_vehicle_velocity(Vector2.ZERO)
		soak.teleports += 1
		soak.stuck = 0.0
	elif soak.stuck > 4.0 and int(soak.stuck * 10) % 40 == 0 and absf(st.angle) > 0.8:
		sim.recover_upright()
	if soak.t >= soak.next_log:
		soak.next_log += 30.0
		var line := "SOAK t=%4ds x=%6.0fm proc=%.2fms(avg %.2f, max %.1f) mem=%.1fMB obj=%d chunks=%d wrecks=%d loose=%d outposts=%d drones=%d raiders=%d bullets=%d teleports=%d" % [
			int(soak.t), st.pos.x, pt, soak.proc / soak.frames, soak.max_proc, OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.OBJECT_COUNT), chunk_nodes.size(), wrecks.list.size(), sim.loose_states().size(),
			combat.outposts.size(), combat.drones.size(), combat.raiders.size(), combat.bullets.size(), soak.teleports]
		print(line)
		soak.log.append({"t": soak.t, "x": st.pos.x, "mem": OS.get_static_memory_usage() / 1048576.0, "proc": soak.proc / soak.frames})
	if soak.t >= soak_minutes * 60.0:
		var first: Dictionary = soak.log[0]
		var lastl: Dictionary = soak.log[soak.log.size() - 1]
		for k in prof:
			print("SOAK prof %-13s avg %.2f ms  max %.1f ms" % [k, prof[k][0] / 1000.0 / maxi(1, prof[k][2]), prof[k][1] / 1000.0])
		print("SOAK done: %.0f m in %.0f s, memory %.1f -> %.1f MB, avg frame %.2f -> %.2f ms, teleports %d" % [lastl.x - first.x, soak.t, first.mem, lastl.mem, first.proc, lastl.proc, soak.teleports])
		get_tree().quit()
	return 1.0

# ---------------- scripted input playthrough (godot --headless -- --playtest) ----------------
## drives the opening through the real input handlers: keys and mouse clicks, not direct calls
var play_log := {}
var play_step := 0

func _key_event(k: Key, shift: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	e.shift_pressed = shift
	_unhandled_input(e)

func _click(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	_unhandled_input(e)

## aim the mouse so the ghost of part t lands on a valid ground spot near the rig
func _aim_ground(t: String) -> bool:
	var st: Dictionary = sim.vehicle_state()
	for dx in range(4, 40):
		for side in [-1, 1]:
			var wx: float = st.com.x + dx * 0.5 * side
			var gy: int = int(floor(sim.ground_below(wx, sim.surface_height(wx) + 4.0, 20.0) / PG)) + 1
			for up in range(0, 3):
				var p := {"t": t, "x": int(floor(wx / PG)), "y": gy + up, "rot": 0}
				if _ground_fit(p) == "":
					var sz: Vector2i = Parts.dims(p)
					mouse_override = Vector2((p.x + (sz.x - 1) * 0.5 + 0.5) * PG, (p.y + (sz.y - 1) * 0.5 + 0.5) * PG)
					return true
	return false

func _pick_in_build(t: String) -> void:
	build_cat = 0
	var cat: String = Parts.def(t).family
	while Parts.CATEGORIES[build_cat] != cat:
		_key_event(KEY_TAB)
	var i: int = build_list().find(t)
	build_sel = 0
	for k in i:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		_unhandled_input(e)

func _playtest_step() -> void:
	if frame_count < 30:
		return
	match play_step:
		0:
			_key_event(KEY_B)
			play_log["build_mode"] = mode
			_key_event(KEY_G)
			play_log["target"] = build_target
			_pick_in_build("workbench_mk1")
			play_log["picked"] = build_part()
			play_log["aimed"] = _aim_ground("workbench_mk1")
			_click(MOUSE_BUTTON_LEFT)
			play_log["camp_after_bench"] = camp.parts.size()
			_pick_in_build("research_lab_mk1")
			_aim_ground("research_lab_mk1")
			_click(MOUSE_BUTTON_LEFT)
			play_log["camp_after_lab"] = camp.parts.size()
			play_log["cargo_scrap_metal"] = econ.cargo.scrap_metal
			mouse_override = null
			_key_event(KEY_B)
			play_log["back_to"] = mode
		1:
			_key_event(KEY_K)
			play_log["prod_open"] = prod_open
			_key_event(KEY_1)
			_key_event(KEY_BRACKETRIGHT)
			var ms := all_machines()
			play_log["bench_recipe"] = ms[0][1].get("recipe", "") if ms.size() > 0 else "no machine"
			_key_event(KEY_K)
			_key_event(KEY_U)
			play_log["research_open"] = research_open
			_key_event(KEY_1)
			play_log["researching"] = research.current
			_key_event(KEY_U)
		2:
			_key_event(KEY_F5)
			_key_event(KEY_F9)
			play_log["camp_after_load"] = camp.parts.size()
			play_log["recipe_after_load"] = all_machines()[0][1].get("recipe", "") if all_machines().size() > 0 else ""
			play_log["research_after_load"] = research.current
		3:
			_key_event(KEY_E)
			play_log["on_foot"] = mode
			_key_event(KEY_E)
			play_log["boarded"] = mode
			_key_event(KEY_H)
			play_log["help"] = help_open
			_key_event(KEY_H)
			print("PLAYTEST ", JSON.stringify(play_log))
			get_tree().quit()
	play_step += 1

## test helper: the first rig part of a type, or {} (parts can break off mid-test)
func _first(t: String) -> Dictionary:
	for p in parts:
		if p.t == t:
			return p
	return {}

## test helper: mount a part on the rig at the first spot (and rotation) the attach rules accept;
## rearmost=true keeps to the back of the rig (drills)
func _test_attach(t: String, rearmost: bool = false, chassis_only: bool = false) -> bool:
	for rot in [0, 2, 1, 3]:
		for y in [1, 2, 3, 4, 5, 0, -1, -2, -3]:
			for x in range(-8, 9):
				var p := {"t": t, "x": x, "y": y, "rot": rot, "hp_left": Parts.def(t).hp}
				if rearmost and parts.any(func(q): return not Parts.is_wheel(q.t) and q.x < x):
					continue
				var test: Array = parts.duplicate()
				test.append(p)
				if Parts.connected_ok(test):
					if chassis_only and Parts.assign_bodies(test).body[test.size() - 1] != 0:
						continue
					parts.append(p)
					_rebuild()
					return true
	return false

## test helper: build a camp part on the ground near x (searching for a clear, supported spot)
func _test_place_ground(t: String, x: float) -> String:
	for dx in range(0, 30):
		for side in [-1, 1]:
			var wx: float = x + dx * 0.5 * side
			var gy: int = int(floor(sim.ground_below(wx, sim.surface_height(wx) + 4.0, 20.0) / PG)) + 1
			for up in range(0, 4):
				var p := {"t": t, "x": int(floor(wx / PG)), "y": gy + up, "rot": 0, "hp_left": Parts.def(t).hp}
				if _ground_fit(p) == "":
					var why: String = production.can_make(t)
					if why != "":
						return why
					for k in Parts.def(t).cost:
						econ.cargo[k] -= Parts.def(t).cost[k]
					_add_camp_part(p)
					return "ok"
	return "no spot"

func _finish_autotest() -> void:
	if "--shot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var path := "user://autotest.png"
		get_viewport().get_texture().get_image().save_png(path)
		print("AUTOTEST screenshot ", ProjectSettings.globalize_path(path))
	get_tree().quit()
