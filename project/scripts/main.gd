extends Node
## IRONROAD vertical slice: drive, dig, build. Physics and terrain live in the C++ sim core (IronSim);
## this script handles input, rendering and UI. World units are metres with y up; the world root
## node is scaled by PPM with a flipped y so everything below it can work in metres.

const PPM := 34.0
const CHUNK_W := 8.0  # metres per terrain chunk (32 cells x 0.25 m)
const PG := 0.5

var sim: IronSim
var world_root: Node2D
var terrain_root: Node2D
var vehicle_view: VehicleView
var camera: Camera2D
var hud: Hud
var sky: SkyView
var chunk_nodes := {}  # chunk index -> [MeshInstance2D fill, MeshInstance2D lines]

var parts: Array = []
var cargo := {"iron": 6, "copper": 2, "coal": 6, "iron_ore": 0, "copper_ore": 0, "gold": 0, "crystal": 0, "dirt": 0}
var mode := "drive"     # drive | build | foot
var build_sel := 0
var build_rot := 0
var winch_sel := 0
var rotor_on := false
var piston_out := [false, false, false, false]
var autotest := false
var frame_count := 0
var test_log := {}
var sim_time := 0.0

const BODY_HIT_MIN := 4.5   # m/s approach speed before a body part takes damage
const BODY_HIT_K := 1.6
const WHEEL_HIT_MIN := 6.5
const WHEEL_HIT_K := 0.7
const HIT_COOLDOWN := 0.45
const WINCH_RANGE := 16.0

func _ready() -> void:
	autotest = "--autotest" in OS.get_cmdline_user_args()
	sim = IronSim.new()
	add_child(sim)
	sim.init_world(1337)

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
	sim.build_vehicle(Parts.to_sim(parts), Vector2(0, sim.surface_height(0) + 1.05), 0.0)

func _process(delta: float) -> void:
	frame_count += 1
	sim_time += delta
	var throttle := 0.0
	var tilt := 0.0
	var brake := false
	var thrust := false
	if mode == "drive":
		throttle = _key(KEY_D) - _key(KEY_A)
		tilt = _key(KEY_W) - _key(KEY_S)
		brake = Input.is_key_pressed(KEY_SPACE)
		thrust = Input.is_key_pressed(KEY_SHIFT)
	elif mode == "foot":
		var space := Input.is_key_pressed(KEY_SPACE)
		sim.set_player_input(_key(KEY_D) - _key(KEY_A), space or Input.is_key_pressed(KEY_W), space)
	if autotest:
		throttle = _autotest_controls()
	sim.set_controls(throttle, brake, tilt)
	sim.set_actuators(thrust, rotor_on and mode == "drive")
	sim.step(delta)
	_apply_impacts()

	var st: Dictionary = sim.vehicle_state()
	var ps: Dictionary = sim.player_state()
	vehicle_view.state = st
	vehicle_view.player = ps
	vehicle_view.parts = parts
	vehicle_view.thrusting = thrust
	vehicle_view.rotor_on = rotor_on
	vehicle_view.winch_sel = winch_sel
	vehicle_view.build_mode = mode == "build"
	vehicle_view.ghost = _ghost_info(st) if mode == "build" else {}
	vehicle_view.queue_redraw()

	var target: Vector2 = st.get("com", Vector2.ZERO)
	var lead: float = st.get("vel", Vector2.ZERO).x * 8.0
	if mode == "foot":
		target = ps.pos
		lead = 0.0
	camera.position = Vector2(target.x * PPM + lead, -(target.y + 1.5) * PPM)
	_update_terrain_view()
	if mode != "build" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dig_at_cursor(delta)
	if mode == "foot" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and cargo.dirt > 0:
		_place_dirt_at_cursor()
	sky.cam_x = camera.position.x
	sky.queue_redraw()
	hud.refresh(self, st)

func _key(k: Key) -> float:
	return 1.0 if Input.is_key_pressed(k) else 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_B:
				if mode == "foot":
					return
				mode = "drive" if mode == "build" else "build"
				sim.set_jacked(mode == "build")
			KEY_E:
				_toggle_foot()
			KEY_Q:
				if mode == "drive":
					rotor_on = not rotor_on
					hud.toast("Rotors " + ("on" if rotor_on else "off"))
			KEY_T:
				if mode == "drive":
					_fire_winch()
			KEY_G:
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
		hud.toast("On foot - E to board when close")
	elif mode == "foot":
		var ps: Dictionary = sim.player_state()
		if ps.pos.distance_to(st.com) > 3.5:
			hud.toast("Too far from the rig")
			return
		sim.remove_player()
		mode = "drive"

func _place_dirt_at_cursor() -> void:
	var w: Vector2 = mouse_world()
	if w.distance_to(sim.player_state().pos) > 4.0 or w.distance_to(sim.player_state().pos) < 1.0 or sim.is_solid(w):
		return
	sim.place_dirt(w, 0.4)
	cargo.dirt -= 1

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
	if not broken:
		return
	var keep := []
	for p in parts:
		if p.get("hp_left", 1.0) > 0.0:
			keep.append(p)
		else:
			hud.toast(Parts.DEFS[p.t].name + " destroyed")
	var attached: Array = Parts.prune(keep)
	if attached.size() < keep.size():
		hud.toast("%d part(s) torn loose" % (keep.size() - attached.size()))
	parts = attached
	test_log["parts_lost"] = test_log.get("parts_lost", 0) + 1
	_rebuild()

# ---------------- terrain ----------------
func _update_terrain_view() -> void:
	var half_w: float = get_viewport().get_visible_rect().size.x / PPM * 0.5 + 10.0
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

func _dig_at_cursor(delta: float) -> void:
	var w: Vector2 = mouse_world()
	var from: Vector2 = sim.player_state().pos if mode == "foot" else sim.vehicle_state().get("com", Vector2.ZERO)
	if w.distance_to(from) > (4.0 if mode == "foot" else 6.0):
		return
	var got: Dictionary = sim.dig(w, 0.45, delta * 8.0, 3.0)
	for k in got:
		cargo[k] = cargo.get(k, 0) + got[k]
		if k != "dirt":
			hud.toast("+%d %s" % [got[k], k.replace("_", " ")])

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
	var ok: bool = _part_at(gx, gy) == -1 and Parts.connected_ok(test) and _affordable(t)
	return {"t": t, "x": gx, "y": gy, "rot": build_rot, "ok": ok}

func _part_at(gx: int, gy: int) -> int:
	for i in parts.size():
		if parts[i].x == gx and parts[i].y == gy:
			return i
	return -1

func _affordable(t: String) -> bool:
	for k in Parts.DEFS[t].cost:
		if cargo.get(k, 0) < Parts.DEFS[t].cost[k]:
			return false
	return true

func _rebuild() -> void:
	var st: Dictionary = sim.vehicle_state()
	sim.build_vehicle(Parts.to_sim(parts), st.pos, st.angle)

func _place_part() -> void:
	var g: Dictionary = _ghost_info(sim.vehicle_state())
	if not g.ok:
		hud.toast("Can't place here (needs connection, free cell and materials)")
		return
	for k in Parts.DEFS[g.t].cost:
		cargo[k] -= Parts.DEFS[g.t].cost[k]
	parts.append({"t": g.t, "x": g.x, "y": g.y, "rot": g.rot, "hp_left": Parts.DEFS[g.t].hp})
	_rebuild()
	hud.toast("Placed " + Parts.DEFS[g.t].name)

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
	for k in Parts.DEFS[parts[i].t].cost:
		cargo[k] = cargo.get(k, 0) + Parts.DEFS[parts[i].t].cost[k]
	parts = rest
	_rebuild()

# ---------------- automated smoke test (godot --headless -- --autotest) ----------------
func _autotest_controls() -> float:
	var st: Dictionary = sim.vehicle_state()
	if frame_count == 1:
		test_log["start_x"] = st.pos.x
	if frame_count > 1:
		var clear: float = st.pos.y - sim.surface_height(st.pos.x)
		if clear < test_log.get("rig_min_clear", 99.0):
			test_log["rig_min_clear"] = snappedf(clear, 0.01)
			test_log["rig_min_clear_f"] = frame_count
	if frame_count == 600:
		test_log["x_after_10s"] = snappedf(st.pos.x, 0.01)
		test_log["mass"] = st.mass
		test_log["dig_at"] = st.pos + Vector2(2, -2)
		test_log["dig"] = sim.dig(test_log["dig_at"], 1.2, 99.0, 9.0)
		test_log["chunks_rendered"] = chunk_nodes.size()
	if frame_count == 620:
		test_log["solid_after_dig"] = sim.is_solid(test_log["dig_at"])
		test_log["dig_at"] = str(test_log["dig_at"])
		_toggle_foot()
		test_log["foot_y0"] = sim.player_state().pos.y
	if frame_count > 620 and frame_count < 760 and mode == "foot":
		sim.set_player_input(1.0, frame_count > 660, frame_count > 660)
		var pp: Vector2 = sim.player_state().pos
		test_log["foot_min_clear"] = snappedf(minf(test_log.get("foot_min_clear", 99.0), pp.y - sim.surface_height(pp.x)), 0.01)
		test_log["foot_peak"] = snappedf(maxf(test_log.get("foot_peak", -99.0), sim.player_state().pos.y - test_log.foot_y0), 0.01)
	if frame_count == 640:
		test_log["foot_x0"] = sim.player_state().pos.x
	if frame_count == 760:
		test_log["foot_walked"] = snappedf(sim.player_state().pos.x - test_log.foot_x0, 0.01)
		sim.remove_player()
		mode = "drive"
		# drop the rig from 9 m to exercise crash damage
		sim.build_vehicle(Parts.to_sim(parts), st.pos + Vector2(0, 9), 0.0)
		test_log["parts_before_drop"] = parts.size()
	if frame_count == 1000:
		var hp_lost := 0.0
		for p in parts:
			hp_lost += Parts.DEFS[p.t].hp - p.get("hp_left", Parts.DEFS[p.t].hp)
		test_log["parts_after_drop"] = parts.size()
		test_log["hp_lost"] = snappedf(hp_lost, 0.1)
		sim.recover_upright()
		# fit a winch and a piston, then haul the rig toward ground 10 m ahead
		parts.append({"t": "winch", "x": 3, "y": 2, "rot": 0, "hp_left": 10.0})
		parts.append({"t": "piston", "x": 0, "y": -1, "rot": 1, "hp_left": 10.0})
		_rebuild()
	if frame_count == 1060:
		sim.set_piston(1, true)
		test_log["lift_y0"] = st.pos.y
	if frame_count % 60 == 0 and "--trace" in OS.get_cmdline_user_args():
		var ore := 0
		for k in range(-3, 4):
			for c in sim.chunk_mesh(int(floor(st.pos.x / CHUNK_W)) + k).colors:
				if c.g > c.r + 0.15 or (c.r > 0.7 and c.g < 0.5): ore += 1
		var deep := 0.0
		for k in range(-3, 4):
			deep = maxf(deep, sim.debug_deepest_reveal(int(floor(st.pos.x / CHUNK_W)) + k))
		print("TRACE2 f=%d x=%.1f y=%.2f surf=%.2f mode=%s ore=%d deep=%.1f" % [frame_count, st.pos.x, st.pos.y, sim.surface_height(st.pos.x), mode, ore, deep])
	if frame_count >= 1060 and frame_count % 15 == 0 and "--trace" in OS.get_cmdline_user_args():
		var tw = st.winches[0] if st.winches.size() > 0 else {}
		print("TRACE f=%d x=%.2f y=%.2f ext=%.2f pull=%.2f len=%.2f att=%s air=%s" % [frame_count, st.pos.x, st.pos.y, st.pistons[0].base.distance_to(st.pistons[0].pad), tw.get("pull", 0), tw.get("len", 0), tw.get("attached", false), st.airborne])
	if frame_count == 1170:
		var pz: Dictionary = st.pistons[0]
		test_log["piston_ext"] = snappedf(pz.base.distance_to(pz.pad), 0.01)
		test_log["piston_lift"] = snappedf(st.pos.y - test_log.lift_y0, 0.01)
		sim.set_piston(1, false)
	if frame_count == 1200:
		var w: Dictionary = st.winches[0]
		var target := Vector2(st.pos.x + 10, sim.surface_height(st.pos.x + 10) - 0.3)
		sim.winch_attach(w.part, target)
		test_log["winch_x0"] = st.pos.x
	if frame_count == 1260:
		test_log["winch_pull_mid"] = snappedf(st.winches[0].pull, 0.01)
	if frame_count == 1360:
		test_log["winch_dx"] = snappedf(st.pos.x - test_log.winch_x0, 0.01)
		print("AUTOTEST ", JSON.stringify(test_log))
		_finish_autotest.call_deferred()
	return 1.0 if frame_count < 600 else 0.0

func _finish_autotest() -> void:
	if "--shot" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var path := "user://autotest.png"
		get_viewport().get_texture().get_image().save_png(path)
		print("AUTOTEST screenshot ", ProjectSettings.globalize_path(path))
	get_tree().quit()
