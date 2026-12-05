extends Node
## performance benchmark: a 70-part rig with 10 raiders and 12 drones around it, 10 s of driving; prints frame and CPU
## times and the per-section profile. Run windowed: RustRig.exe -- --bench [--uncapped]
var main: Node
var f := 0
var t0 := 0
var frames := []
var proc := []
var phys := []
var rcpu := []
var rgpu := []
var cpu := []
var _fs := 0
func _fstart() -> void:
	_fs = Time.get_ticks_usec()
func _fend() -> void:
	if _fs > 0 and f > 40:
		cpu.append((Time.get_ticks_usec() - _fs) / 1000.0)

## where the run starts (m): -- --at=20000 benchmarks far down the road, where the map holds more
func _at() -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			return float(a.substr(5))
	return 300.0

func _ready() -> void:
	main = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().process_frame.connect(_fstart)
	RenderingServer.frame_post_draw.connect(_fend)
func _process(d: float) -> void:
	f += 1
	if f == 10 and "--small" in OS.get_cmdline_user_args():
		main.dev_teleport(_at())
	elif f == 10 and "--crawler" in OS.get_cmdline_user_args():
		# the tube-frame rock crawler (V8, transmission, spinning driveline, arm suspension)
		main.esc_menu.visible = false
		get_tree().paused = false
		main.dev_free_build = true
		main._key_event(KEY_B)
		main.frame_builder.load_crawler()
		main._key_event(KEY_B)
		print("PERF crawler mode ", main.mode, " parts ", main.parts.size())
		main.dev_teleport(_at())
		main.econ.cargo["diesel"] = 200
	elif f == 10:
		var ps: Array = Parts.starter()
		for y in range(2, 9):
			for x in range(2, 10):
				ps.append({"t": "crate_s_scrap" if (x + y) % 3 else "block_1x1_scrap", "x": x, "y": y, "rot": 0})
		for x in [4, 6, 8]:
			ps.append({"t": "plate_2x1_scrap", "x": x, "y": 0, "rot": 0})
		for x in [6]:
			ps.append({"t": "wheel_salvage_r50", "x": x, "y": -2, "rot": 0})
		ps.append({"t": "mg_light", "x": 2, "y": 9, "rot": 0})
		for p in ps:
			p["hp_left"] = Parts.def(p.t).hp
		main.parts = ps
		main.dev_free_build = true
		main._rebuild()
		print("PERF rig parts ", ps.size(), " valid ", Parts.connected_ok(ps))
		main.dev_teleport(_at())
		main.econ.cargo["diesel"] = 200
	if f == 40:
		var c = main.combat
		var p: Vector2 = main.sim.vehicle_state().pos
		var ne: int = 0 if "--noenemies" in OS.get_cmdline_user_args() else 1
		for k in 10 * ne:
			c.spawn_raider(p.x + 20.0 + k * 3.0, null)
		for k in 12 * ne:
			c.drones.append(c.make_drone(["scout", "gunship", "bomber", "hunter"][k % 4], p + Vector2(10 + k * 2, 8)))
		main.prof.clear()
		if "--uncapped" in OS.get_cmdline_user_args():
			Engine.max_fps = 0
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		if "--nosfx" in OS.get_cmdline_user_args():
			main.sfx.enabled = false
		if "--nosky" in OS.get_cmdline_user_args():
			main.sky.visible = false
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--hide="):
				for nm in a.substr(7).split(","):
					var n = main.get(nm) if nm != "self" else null
					if n != null:
						n.visible = false
						n.set_process(false)
		if "--noground" in OS.get_cmdline_user_args():
			main.ground_dressing.visible = false
			main.ground_dressing.set_process(false)
		var ev := InputEventKey.new()
		ev.keycode = KEY_D
		ev.physical_keycode = KEY_D
		ev.pressed = true
		Input.parse_input_event(ev)
	if f > 40:
		frames.append(d * 1000.0)
		rcpu.append(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu())
		rgpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if f == 640:
		frames.sort()
		print("PERF frame ms median %.2f p95 %.2f p99 %.2f  fps %d" % [frames[frames.size() / 2], frames[int(frames.size() * 0.95)], frames[int(frames.size() * 0.99)], Engine.get_frames_per_second()])
		var tot := 0.0
		for v in proc:
			tot += v
		cpu.sort()
		proc.sort()
		phys.sort()
		print("PERF process median %.2f ms  physics median %.2f ms" % [proc[proc.size() / 2], phys[phys.size() / 2]])
		print("PERF cpu per frame median %.2f p90 %.2f" % [cpu[cpu.size() / 2], cpu[int(cpu.size() * 0.9)]])
		var a := 0.0
		var g := 0.0
		for k in rcpu.size():
			a += rcpu[k]
			g += rgpu[k]
		print("PERF render cpu %.2f ms gpu %.2f ms - draw calls %d - items %d - primitives %d" % [a / rcpu.size(), g / rgpu.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		var t0 := Time.get_ticks_usec()
		for k in 100:
			main.sim.vehicle_state()
		print("PERF vehicle_state() %.3f ms each" % ((Time.get_ticks_usec() - t0) / 100000.0))
		var ks: Array = main.prof.keys()
		ks.sort_custom(func(a, b): return main.prof[a][0] > main.prof[b][0])
		for k in ks:
			print("PERF %-14s avg %.2f ms  max %.1f  per frame %.2f ms" % [k, main.prof[k][0] / 1000.0 / maxi(1, main.prof[k][2]), main.prof[k][1] / 1000.0, main.prof[k][0] / 1000.0 / maxf(1.0, frames.size())])
		print("PERF enemies raiders %d drones %d" % [main.combat.raiders.size(), main.combat.drones.size()])
		if "--nodes" in OS.get_cmdline_user_args():
			# which nodes fill the scene tree (each visible CanvasItem costs render time)
			var cnt := {}
			var stack: Array = [get_tree().root]
			while not stack.is_empty():
				var n: Node = stack.pop_back()
				var k: String = n.get_class()
				if n.get_script() != null:
					k += ":" + String(n.get_script().resource_path.get_file())
				if n is CanvasItem and not n.is_visible_in_tree():
					k += " (hidden)"
				cnt[k] = int(cnt.get(k, 0)) + 1
				stack.append_array(n.get_children())
			var nk: Array = cnt.keys()
			nk.sort_custom(func(a, b): return cnt[a] > cnt[b])
			for k in nk.slice(0, 25):
				print("PERF nodes %5d %s" % [cnt[k], k])
		get_tree().quit()
