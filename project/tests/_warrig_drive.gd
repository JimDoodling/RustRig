extends SceneTree
## Drives the painted war rig (art/rig/warrig.json) east over the terrain, for a screenshot or a recorded video.
## godot --path project --script res://tests/_warrig_drive.gd -- [--shot=path --at=frame] [--frames=N] [--x=metres]
##   video: add --write-movie out.avi --fixed-fps 30 before --script
var main: Node
var f := 0
var shot := ""
var at := 200
var frames := 900
var start_x := 60.0
var zoom := 2.3

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--at="):
			at = int(a.substr(5))
		elif a.begins_with("--frames="):
			frames = int(a.substr(9))
		elif a.begins_with("--x="):
			start_x = float(a.substr(4))
		elif a.begins_with("--zoom="):
			zoom = float(a.substr(7))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _key(k: Key, on: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = on
	Input.parse_input_event(ev)

func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/rig/warrig.json"))
		var rows: Array = j.parts.duplicate()
		rows.sort_custom(func(a, b): return float(a.z) < float(b.z))   # draw order: a module added later sits behind
		var rig := []
		for a in rows:
			rig.append({"t": a.id, "x": int(a.x), "y": int(a.y), "rot": 0, "hp_left": Parts.def(a.id).hp})
		print("WARRIG parts %d · connected %s" % [rig.size(), Parts.connected_ok(rig)])
		main.parts = rig
		main._rebuild()
		main.dev_teleport(start_x)
		main.zoom = zoom
		GameTune.god = "--god" in OS.get_cmdline_user_args()   # dev no-damage, so a hard landing doesn't end the clip
		for n in ["hud", "toolbar"]:
			if main.get(n) != null:
				main.get(n).visible = false
	if f == 70 and not "--park" in OS.get_cmdline_user_args():
		_key(KEY_D, true)
	if f == 30 and "--park" in OS.get_cmdline_user_args():
		_key(KEY_SPACE, true)
	if f == 200 and "--park" in OS.get_cmdline_user_args():
		var ps: Dictionary = main.sim.vehicle_state()
		var lens := []
		for w in ps.wheels:
			lens.append("%.2f" % (w.mount - w.pos).length())
		var gl: float = main.sim.surface_height(ps.pos.x - 5.0)
		var gr: float = main.sim.surface_height(ps.pos.x + 5.0)
		print("WARRIG parked · pitch %.2f deg · ground slope %.2f deg · mount-to-hub per wheel %s" % [rad_to_deg(ps.angle), rad_to_deg(atan2(gr - gl, 10.0)), ", ".join(lens)])
	if f % 150 == 0:
		var st: Dictionary = main.sim.vehicle_state()
		print("WARRIG frame %d · x %.1f m · speed %.1f km/h · wheels %d" % [f, st.pos.x, st.vel.length() * 3.6, st.wheels.size()])
	if shot != "" and f == at:
		root.get_viewport().get_texture().get_image().save_png(shot)
		quit()
	if f >= frames:
		_key(KEY_D, false)
		quit()
	return false
