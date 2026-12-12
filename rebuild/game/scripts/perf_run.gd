class_name PerfRun
extends Node
## A measuring run, started with `--perf` (or `--perf=<seconds a stage>`) after `--` on the command line:
## the game drives the trip it was left on by itself, in stages, each from the same place, and writes what
## each frame cost to perf_log.txt beside the game, then quits: the frame times, what the engine says of
## itself, what each part of the game's own work took (Prof), and where the time went in the slowest frames.
## Each stage after the first leaves one thing out or hides it, to show what that thing costs. It is for finding what makes a drive slow on the player's own computer. The trip,
## the rig and the settings the player left are not touched: the run saves to files of its own, and
## nothing on it can break the rig.

const FILE := "perf_log.txt"
const STAGES: Array[String] = ["as played", "not waiting for the screen (vsync off)", "new plants not taken in", "ruts not redrawn",
		"the land's pictures not sent again", "new ground not drawn", "fine ground detail off", "plants hidden",
		"plants and the land behind hidden", "clear weather (no rain, snow, fog or cloud), all shown", "standing still, all shown"]
const WITHOUT := { 2: "new plants", 3: "ruts", 4: "land pictures", 5: "new ground" }   # what Prof has the game leave out, by stage
const SLOWEST := 6    # frames of a stage whose time is set out part by part
const SETTLE := 3.0   # seconds at the start of a stage that are not counted: the drive is begun again and gets up to speed
const SPEED := 12.0   # m/s the run holds, about 43 km/h

var _main: Node
var _seconds := 8.0
var _stage := -1
var _in_stage := 0.0
var _frames := PackedFloat32Array()   # seconds each counted frame of the stage took
var _sums := {}                       # what the engine says of itself, summed over the stage's counted frames
var _lines := PackedStringArray()
var _sheets_at_start := 0
var _begun := false
var _last_tick := 0   # microseconds on the clock at the last frame: the engine's own delta is capped when frames are slow
var _frame_began := 0 # and when this frame's own work began, after its physics
var _parts := {}      # Prof's parts, summed over the stage's counted frames, in microseconds
var _told: Array[Array] = []   # of each counted frame: [ms in all, ms of the game's own work, ms of physics, its biggest part, ms of that, ms on the graphics card]
var _at_km := 0.0     # where on the trip every stage sets off from
var _vsync := DisplayServer.VSYNC_ENABLED
var _weather := -1    # the weather the first stage met, held for every stage after it but the clear-weather one
const CLEAR_STAGE := 9


func _init(main: Node, seconds: float) -> void:
	_main = main
	_seconds = maxf(seconds, 3.0)
	process_priority = 1000   # after everything else has had its frame


func _process(delta: float) -> void:
	if not _begun:
		_begin()
		return
	var driving: Driving = _main.driving
	if driving == null:
		return
	var now := Time.get_ticks_usec()
	delta = (now - _last_tick) / 1e6   # the true time since the last frame
	_last_tick = now
	_in_stage += delta
	var physics := 0
	var biggest := ""
	for part: String in Prof.parts:
		if part.begins_with("physics"):
			physics += Prof.parts[part]
		if biggest == "" or Prof.parts[part] > Prof.parts[biggest]:
			biggest = part
	var speed: float = driving.sim.rig_readings()["speed"]
	if _stage == STAGES.size() - 1:
		Input.action_release("go")
		Input.action_press("back", 1.0 if speed > 0.3 else 0.0)
	else:
		Input.action_press("go", clampf((SPEED - speed) * 0.4, 0.0, 1.0))
	if _in_stage - delta >= SETTLE:   # (a frame that began before the settling was over is not counted: the drive's own first
		# frame, which lays out the land and every plant in view at once, once took seconds and was counted as a hitch)
		_frames.append(delta)
		_told.append([delta * 1000.0, (now - _frame_began) / 1000.0, physics / 1000.0, biggest, Prof.parts.get(biggest, 0) / 1000.0,
				RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		for part: String in Prof.parts:
			_parts[part] = _parts.get(part, 0) + Prof.parts[part]
		var rid := get_viewport().get_viewport_rid()
		for reading: Array in [["the second's slowest frame without its physics, ms", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0],
				["the second's slowest physics step, ms", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0],
				["drawing on the processor, ms", RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()],
				["drawing on the graphics card, ms", RenderingServer.viewport_get_measured_render_time_gpu(rid)],
				["draw calls", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)],
				["things drawn", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)],
				["triangles", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)],
				["speed, km/h", speed * 3.6]]:
			_sums[reading[0]] = _sums.get(reading[0], 0.0) + reading[1]
	Prof.parts.clear()
	if _in_stage >= SETTLE + _seconds:
		_end_stage(driving)


func _begin() -> void:
	_begun = true
	_last_tick = Time.get_ticks_usec()
	Prof.on = true
	get_tree().process_frame.connect(func() -> void: _frame_began = Time.get_ticks_usec())
	# the run keeps its own trip and rig, so the player's are as they left them
	_main.save_path = "user://perf_trip.json"
	_main.rig_path = "user://perf_rig.json"
	_main.garage.save_path = "user://perf_rig.json"
	_main.rig.read(JsonFile.read(_main.STARTING_RIG))   # the buggy as shipped: the player's own rig may be broken down
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_at_km = _main.trip.at_km
	_vsync = DisplayServer.window_get_vsync_mode()
	_set_off()
	var driving: Driving = _main.driving
	var screen := DisplayServer.window_get_current_screen()
	_lines.append("RustRig measuring run, %s" % Time.get_datetime_string_from_system())
	_lines.append("graphics card: %s (%s), drawn with %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), RenderingServer.get_current_rendering_method()])
	_lines.append("window %s on a screen of %s at %.0f Hz; vsync mode %d (0 is off), frame cap %d (0 is none); the game draws at %s" % [
			DisplayServer.window_get_size(), DisplayServer.screen_get_size(screen), DisplayServer.screen_get_refresh_rate(screen),
			DisplayServer.window_get_vsync_mode(), Engine.max_fps, get_viewport().get_visible_rect().size])
	_lines.append("processor: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	_lines.append("continent %s; trip of %.0f km, at km %.1f; %s; %.1f s a stage" % [_main.map.pack, _main.trip.route.length_km() if _main.trip.route.waypoints() >= 2 else 0.0,
			_main.trip.at_km, _main.driving.clock.words(), _seconds])
	_next_stage(driving)


# Begin the drive, or begin it again from where the trip was left.
func _set_off() -> void:
	if _main.driving != null:
		_main.driving.queue_free()
	_main.trip.at_km = _at_km
	if _main.trip.route.waypoints() >= 2:
		_main.drive_route()
	else:
		_main.drive_track()
	var driving: Driving = _main.driving
	driving.damage = DamageTuning.new()   # the player's own settings stay in their file
	driving.damage.on = false
	driving.blows.retune(driving.damage)
	driving.help.visible = false


func _next_stage(driving: Driving) -> void:
	_stage += 1
	_in_stage = 0.0
	_frames.clear()
	_sums.clear()
	_parts.clear()
	_told.clear()
	_sheets_at_start = _sheets_read()
	if _stage >= STAGES.size():
		_finish()
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if _stage == 1 else _vsync)
	Prof.without = ""
	if _stage > 0:
		_set_off()
		driving = _main.driving
	Prof.without = WITHOUT.get(_stage, "")   # once the drive has begun: what was there at the start is drawn
	if _weather < 0:
		_weather = driving.weather.kind
	driving.set_weather(Weather.CLEAR if _stage == CLEAR_STAGE else _weather, true)
	var plants := _stage < 7 or _stage >= CLEAR_STAGE
	RenderingServer.global_shader_parameter_set("floor_detail", 0.0 if _stage == 6 else 1.0)
	for child in driving.backdrop.get_children():
		if child is BackdropSlice:
			child.visible = _stage != 8
		else:
			child.visible = plants   # the bands of plants, rocks and mounds
	driving.backdrop.visible = true


func _end_stage(driving: Driving) -> void:
	var count := _frames.size()
	if count == 0:
		_next_stage(driving)
		return
	var sorted := Array(_frames)
	sorted.sort()
	var total := 0.0
	for frame: float in sorted:
		total += frame
	var middle: float = sorted[count / 2]
	var slow := 0
	for frame: float in sorted:
		slow += 1 if frame > 1.7 * middle else 0
	var line := "STAGE %d, %s: %d frames, %.1f a second; a frame took %.1f ms in the middle, %.1f ms at the 99th in 100, %.1f ms at worst; %d frames took over 1.7 times the middle one" % [
			_stage + 1, STAGES[_stage], count, count / total, middle * 1000.0, sorted[mini(count - 1, count * 99 / 100)] * 1000.0, sorted[count - 1] * 1000.0, slow]
	_lines.append(line)
	var parts := PackedStringArray()
	for key: String in _sums:
		parts.append("%s %.2f" % [key, _sums[key] / count])
	_lines.append("    each frame, on average: " + "; ".join(parts))
	var names := _parts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _parts[a] > _parts[b])
	var own := PackedStringArray()
	for part: String in names:
		own.append("%s %.2f" % [part, _parts[part] / 1000.0 / count])
	_lines.append("    the game's own work each frame, on average, ms: " + "; ".join(own))
	_told.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var slowest := PackedStringArray()
	for frame: Array in _told.slice(0, SLOWEST):
		slowest.append("%.1f = %.1f + %.1f + %.1f (%s %.1f; card %.1f)" % [frame[0], frame[1], frame[2], frame[0] - frame[1] - frame[2], frame[3], frame[4], frame[5]])
	_lines.append("    the slowest frames, ms (the whole frame = the game's own work + physics + drawing, showing and waiting; its biggest part; what the graphics card said it took): " + "; ".join(slowest))
	var held := PackedStringArray()
	for layer: MapSheets in (_main.map.layers() if _main.map != null else []):
		held.append("%.0f MB" % layer.held_mb())
	_lines.append("    plants and things standing in view: %d; map sheets read during the stage: %d; map held (heights, surfaces, land): %s; memory %.0f MB, on the graphics card %.0f MB" % [
			driving.backdrop.standing(), _sheets_read() - _sheets_at_start, ", ".join(held),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	print(line)
	_next_stage(driving)


func _sheets_read() -> int:
	var read := 0
	if _main.map != null:
		for layer: MapSheets in _main.map.layers():
			read += layer.loads
	return read


func _finish() -> void:
	Input.action_release("go")
	Input.action_release("back")
	var path: String = _main._beside_game(FILE)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_lines) + "\n")
	print("\n".join(_lines))
	print("written to %s" % path)
	set_process(false)
	get_tree().quit()
