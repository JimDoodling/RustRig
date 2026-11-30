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
var mode := "drive"     # drive | build
var build_sel := 0
var build_rot := 0
var autotest := false
var frame_count := 0
var test_log := {}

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
	sim.build_vehicle(Parts.to_sim(parts), Vector2(0, sim.surface_height(0) + 1.05), 0.0)

func _process(delta: float) -> void:
	frame_count += 1
	var throttle := 0.0
	var tilt := 0.0
	var brake := false
	if mode == "drive":
		throttle = (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0)
		tilt = (1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0)
		brake = Input.is_key_pressed(KEY_SPACE)
	if autotest:
		throttle = _autotest_controls()
	sim.set_controls(throttle, brake, tilt)
	sim.step(delta)

	var st: Dictionary = sim.vehicle_state()
	vehicle_view.state = st
	vehicle_view.parts = parts
	vehicle_view.build_mode = mode == "build"
	vehicle_view.ghost = _ghost_info(st) if mode == "build" else {}
	vehicle_view.queue_redraw()

	var target: Vector2 = st.get("com", Vector2.ZERO)
	camera.position = Vector2(target.x * PPM + st.get("vel", Vector2.ZERO).x * 8.0, -(target.y + 1.5) * PPM)
	_update_terrain_view()
	if mode == "drive" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dig_at_cursor(delta)
	sky.cam_x = camera.position.x
	sky.queue_redraw()
	hud.refresh(self, st)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_B:
				mode = "drive" if mode == "build" else "build"
				sim.set_jacked(mode == "build")
			KEY_R:
				if mode == "build":
					build_rot = (build_rot + 1) % 4
			_:
				if mode == "build" and event.keycode >= KEY_1 and event.keycode <= KEY_9:
					build_sel = clampi(event.keycode - KEY_1, 0, Parts.BUILD_LIST.size() - 1)
	if mode == "build" and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_place_part()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_remove_part()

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
	var st: Dictionary = sim.vehicle_state()
	var w: Vector2 = mouse_world()
	if w.distance_to(st.get("com", Vector2.ZERO)) > 6.0:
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
	parts.append({"t": g.t, "x": g.x, "y": g.y, "rot": g.rot})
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
	if frame_count == 600:
		test_log["x_after_10s"] = st.pos.x
		test_log["mass"] = st.mass
		test_log["dig_at"] = st.pos + Vector2(2, -2)
		var got: Dictionary = sim.dig(test_log["dig_at"], 1.2, 99.0, 9.0)
		test_log["dig"] = got
		test_log["chunks_rendered"] = chunk_nodes.size()
	if frame_count == 620:
		test_log["solid_after_dig"] = sim.is_solid(test_log["dig_at"])
		test_log["dig_at"] = str(test_log["dig_at"])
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
