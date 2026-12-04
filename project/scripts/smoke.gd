extends Node
## release smoke test (IRONROAD.exe -- --smoke [--shot=path]): the title screen must come up, Start must drop into the
## game, the rig must drive, and a save must land in user data (its own file, so a player's save is never touched).
## Prints SMOKE lines and quits with exit code 0 on success, 1 on any failure.

var main
var f := 0
var x0 := 0.0
var fails := []
var _fps := []
var drive_t := 0.0   # seconds of smooth driving so far: a first-launch shader-compile stall doesn't count against the rig
var f_done := -1     # the frame the drive check finished on

func _ready() -> void:
	main = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ok(cond: bool, what: String) -> void:
	print(("SMOKE ok    " if cond else "SMOKE FAIL  ") + what)
	if not cond:
		fails.append(what)

func _key(k: Key, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)

func _process(d: float) -> void:
	f += 1
	if f == 1 and "--lowend" in OS.get_cmdline_user_args():
		# low-end check: small window, flat detail, a 30 fps cap (applied, not saved)
		main.settings.values["detail"] = false
		main.settings.values["max_fps"] = 30
		main.settings.apply(main)
		DisplayServer.window_set_size(Vector2i(1280, 720))
	if f > 40 and f < 220:
		_fps.append(Engine.get_frames_per_second())
	if f == 1:
		print("SMOKE renderer %s · %s · window %s · version %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(), DisplayServer.window_get_size(), ProjectSettings.get_setting("application/config/version")])
	if f == 30:
		_ok(main.esc_menu.visible and main.esc_menu.screen == "title", "the title screen is up")
		main.esc_menu._act("start", 1)
	if f == 40:
		_ok(not get_tree().paused and main.mode == "drive", "Start drops into the game")
		x0 = main.sim.vehicle_state().pos.x
		_key(KEY_D, true)
	if f > 40 and f_done < 0:
		if d < 0.1:
			drive_t += d
		if drive_t >= 3.0 or f > 1800:   # 3 s of steady frames (or give up after ~30 s of stalls)
			f_done = f
	if f == f_done:
		_key(KEY_D, false)
		var dx: float = main.sim.vehicle_state().pos.x - x0
		_ok(dx > 2.0, "the rig drives (%.1f m in 3 s)" % dx)
		_ok(main.chunk_nodes.size() > 0, "terrain is drawn (%d chunks)" % main.chunk_nodes.size())
		print("SMOKE fps %d (cap %d) · window %s · view %s" % [_fps[-1], Engine.max_fps, DisplayServer.window_get_size(), get_viewport().get_visible_rect().size])
		main.save_game()
	if f_done > 0 and f == f_done + 10:
		_ok(FileAccess.file_exists(main.save_path), "the game saved to %s" % ProjectSettings.globalize_path(main.save_path))
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shot="):
				get_viewport().get_texture().get_image().save_png(a.substr(7))
		print("SMOKE %s" % ("PASSED" if fails.is_empty() else "FAILED: " + ", ".join(fails)))
		get_tree().quit(0 if fails.is_empty() else 1)
