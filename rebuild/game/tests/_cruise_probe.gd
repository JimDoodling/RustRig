extends SceneTree
## Probe: the game's own driving for a helper, watched. Run with:  -s tests/_cruise_probe.gd -- --helper [--km=2.0] [--for=40] [--kmh=20] [--frames=1500]
var _main: Node
var _frames := 0
var _km := 2.0
var _for := 40.0
var _kmh := 20.0
var _most := 1500
var _noslip := false
var _route := [[139.369520783424, -25.908332116066], [139.416798338941, -25.8154774451725]]
var _scale := 100.0
var _water := 0.2
var _rig := ""
var _careful := 8.0
var _every := 40

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--km="): _km = float(arg.get_slice("=", 1))
		if arg.begins_with("--for="): _for = float(arg.get_slice("=", 1))
		if arg.begins_with("--kmh="): _kmh = float(arg.get_slice("=", 1))
		if arg.begins_with("--frames="): _most = int(arg.get_slice("=", 1))
		if arg == "--noslip": _noslip = true
		if arg.begins_with("--scale="): _scale = float(arg.get_slice("=", 1))
		if arg.begins_with("--water="): _water = float(arg.get_slice("=", 1))
		if arg.begins_with("--careful="): _careful = float(arg.get_slice("=", 1))
		if arg.begins_with("--every="): _every = int(arg.get_slice("=", 1))
		if arg.begins_with("--rig="): _rig = arg.get_slice("=", 1)
		if arg.begins_with("--route="):
			var n := arg.get_slice("=", 1).split_floats(",")
			_route = []
			for i in range(0, n.size() - 1, 2):
				_route.append([n[i], n[i + 1]])
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		if _rig != "":
			print(_main.commands._run({ "do": "rig", "data": JSON.parse_string(FileAccess.get_file_as_string(_rig)) })["said"])
		print(_main.commands._run({ "do": "route", "pack": "australia", "scale": _scale, "heights": 1.0, "water": _water, "points": _route })["said"])
		print(_main.commands._run({ "do": "drive" })["said"])
	if _frames == 10:
		print(_main.commands._run({ "do": "place", "km": _km })["said"])
		print(_main.commands._run({ "do": "cruise", "kmh": _kmh, "careful_kmh": _careful, "for_m": _for, "reports": false })["said"])
	if _noslip and _main.driving != null:
		_main.driving.remote.cruise._grip = 1.0
	if _frames > 10 and _frames % _every == 0 and _main.driving != null:
		var d: Driving = _main.driving
		var r: Dictionary = d.sim.rig_readings()
		var b := d.sim.rig_bodies()
		print("f%d t%.1f x %.2f y %.2f pitch %.0f v %.2f  go %.2f brake %.2f thr %.2f rev %s gear %s rpm %d low %s 4wd %s hb %s  cruise %s tries %d  %s" % [_frames, d._drive_s, b[0], b[1], rad_to_deg(b[2]), r["speed"],
				d.remote.go, d.remote.brake, d.driver.throttle, d.driver.reversing, r["gear"], r["engine_speed"] * 60.0 / TAU, d.driver.low_range, d.driver.four_wheel_drive, d.driver.handbrake, d.remote.cruise.on, d.remote.cruise._tries, d.remote.cruise.ended], " grip %.2f slip %s  %s  %s" % [d.remote.cruise._grip, r["stations"].map(func(st: Dictionary) -> float: return snappedf(st["slip_speed"], 0.01)), d.obstacle_words(), d.remote.cruise.last[-1] if d.remote.cruise.last.size() > 0 else ""])
	if _frames == _most or (_frames > 60 and _main.driving != null and not _main.driving.remote.cruise.on):
		print(_main.commands._run({ "do": "map" })["said"], "  at_km ", _main.trip.at_km)
		quit(0)
		return true
	return false
