extends SceneTree
## Dev probe: a drive on the proving ground towing a trailer. The trailer is let off the hitch with C, the rig
## drives off and backs up again, and C hitches it once the ball is back at the coupling.
## godot --headless --path rebuild/game -s tests/_tow_probe.gd -- --rig=rig_that_tows.json

var _main: Node
var _frames := 0
var _args := {}
var _stage := 0
var _t := 0.0
var _left_at := 0.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = "user://probe_trip.json"
		_main.garage.save_path = "user://probe_rig.json"
		_main.rig.read(JsonFile.read(_args["rig"]))
		_main.drive_track()
		return false
	var driving: Driving = _main.driving
	if driving == null or _frames < 5:
		return false
	var sim := driving.sim
	_t += delta
	if sim.has_trailer() and _frames % 60 == 0:
		var tb := sim.trailer_bodies()
		print("  stage %d t %.1f rig x %.1f trailer x %.2f y %.2f angle %.1f gap %.2f speed %.1f" % [_stage, _t, sim.rig_bodies()[0], tb[0], tb[1], rad_to_deg(tb[2]), sim.coupling_gap(), sim.rig_readings()["speed"]])
	match _stage:
		0:   # stand, then let it off the hitch
			if _t > 3.0:
				var moving := driving.hitch_or_unhitch()
				print("C at rest: off the hitch %s; %s" % [moving and not sim.hitched(), driving.trailer_words()])
				_left_at = sim.trailer_bodies()[0]
				_stage = 1
				_t = 0.0
		1:   # drive off
			_hold("go", _t < 2.0)
			_hold("back", _t >= 2.0 and _t < 3.0)
			if _t > 5.0:
				print("driven off: %s; C now: %s; %s" % [driving.trailer_words(), driving.hitch_or_unhitch(), driving.dash._flash_text if "_flash_text" in driving.dash else ""])
				_stage = 2
				_t = 0.0
		2:   # back up slowly until the ball is at the coupling
			var gap := sim.coupling_gap()
			var speed: float = sim.rig_readings()["speed"]
			var slowest := -clampf(gap * 0.5, 0.2, 3.0)   # slower the nearer it gets: the brake (go, while reversing) when too quick
			_hold("back", gap > 0.25 and speed > slowest)
			_hold("go", speed < slowest * 1.3 or (gap <= 0.25 and speed < -0.02))
			if sim.trailer_bodies()[0] > sim.rig_bodies()[0]:
				print("backed past it")
				quit()
			if (gap < 0.3 and absf(sim.rig_readings()["speed"]) < 0.05) or _t > 40.0:
				_hold("back", false)
				_hold("go", false)
				var on := driving.hitch_or_unhitch()
				print("backed up to %.2f m in %.1f s; C hitches: %s; the trailer moved %.3f m while it stood; %s" % [gap, _t, on and sim.hitched(), sim.trailer_bodies()[0] - _left_at, driving.trailer_words()])
				_stage = 3
				_t = 0.0
		3:   # tow it away
			_hold("go", _t > 1.0)
			if _t > 4.0:
				print("towed off again: %s, %.1f km/h" % [driving.trailer_words(), sim.rig_readings()["speed"] * 3.6])
				quit()
	return false


func _hold(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)
