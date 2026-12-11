extends SceneTree
## Test: what moves of itself on a rig, and rigs carried on a trailer. A trailer may carry a rig strapped
## down (but a carried rig carries none, and a trailer tows others only so far in a row). On the proving ground the buggy, with a
## tall whip antenna on its roll cage, tows the tandem flat-deck with another buggy strapped on it: the
## carried buggy rides with the trailer and its weight is the trailer's; the whip stands up straight when
## the rig stands still, bends back as it pulls away and swings forward as it brakes; the carried buggy's
## body bobs on its springs while its wheels stay strapped down.
## godot --headless --path rebuild/game -s tests/sway_check.gd      (exit code 0 = all passed)

var _failed := 0
var _main: Node
var _frames := 0
var _t := 0.0
var _still_tip := INF          # m the whip's tip stood off upright, standing still
var _pulling := 0.0            # the whip's bend, summed while pulling away
var _pulls := 0
var _braking := -INF           # its most forward bend while braking
var _rises := Vector2(INF, -INF)
var _pitches := Vector2(INF, -INF)
var _wheels_kept := true       # the carried rig's wheels stayed where they are strapped


func _initialize() -> void:
	Seasons.left_out = true  # this check is not about the seasons: the same on any real day
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = "user://sway_check_trip.json"
		_main.garage.save_path = "user://sway_check_rig.json"
		var catalog: PartsCatalog = _main.rig.catalog
		var buggy: Dictionary = JsonFile.read(_main.STARTING_RIG)
		var trailer: Dictionary = JsonFile.read(RigHitch.READY_MADE_AT % "tandem_flatdeck")
		trailer["parts"] = trailer["parts"].filter(func(placed: Dictionary) -> bool: return not ["drum_200", "crate"].has(placed["part"]))
		trailer["parts"].append({ "part": "carried", "at": [-2.0, 1.55], "flip": false, "rig": buggy.duplicate(true) })
		var rig: Dictionary = buggy.duplicate(true)
		var rear := Vector2(INF, 0.0)
		var top := Vector2(0.0, -INF)
		for key: String in rig["nodes"]:
			var at := JsonFile.vec(rig["nodes"][key])
			rear = at if at.x < rear.x else rear
			top = at if at.y > top.y else top
		rig["parts"].append({ "part": "hitch_swivel", "at": [rear.x - 0.1, rear.y], "flip": false })
		rig["parts"].append({ "part": "whip_long", "at": [top.x - 0.05, top.y + 0.06], "flip": false })
		rig["trailer"] = trailer
		_check(RigFile.faults(rig, catalog).is_empty() and not RigHitch.readable(trailer, catalog).is_empty(), "a trailer may carry a rig strapped down on it")
		var nested: Dictionary = trailer.duplicate(true)
		nested["parts"][-1]["rig"]["parts"].append({ "part": "carried", "at": [0.0, 1.0], "flip": false, "rig": buggy.duplicate(true) })
		var towing: Dictionary = trailer.duplicate(true)
		towing["trailer"] = buggy.duplicate(true)
		_check(not RigFile.faults(nested, catalog, false, 1).is_empty() and RigFile.faults(towing, catalog, false, 1).is_empty() and not RigFile.faults(towing, catalog, false, RigHitch.MOST_TOWED).is_empty(),
				"but the rig on it carries none, and a trailer tows another only so far in a row (%s; %s)" % [", ".join(RigFile.faults(nested, catalog, false, 1)), ", ".join(RigFile.faults(towing, catalog, false, RigHitch.MOST_TOWED))])
		_main.rig.read(rig)
		var towed := RigHitch.towed(_main.rig)
		var carried_kg := 0.0
		for piece in towed.fitted():
			if CarriedRig.is_one(piece["def"]):
				carried_kg = piece["def"]["mass"]
		_check(carried_kg > 400.0 and RigHitch.weight(towed) > carried_kg + 700.0 and RigCheck.new(_main.rig).parts[-1] == "",
				"the strapped-down buggy is the trailer's: %d kg of it, the trailer %d kg in all; the whip is held on the cage" % [roundi(carried_kg), roundi(RigHitch.weight(towed))])
		_main.drive_track()
		return false
	var driving: Driving = _main.driving
	if driving == null or _frames < 5:
		return false
	_t += delta
	var whip: WhipAntenna = null
	var bounce: CarriedBounce = null
	for node in driving.rig_view.find_children("*", "WhipAntenna", true, false):
		whip = node
	for node in driving.trailer_view.find_children("*", "CarriedBounce", true, false):
		bounce = node
	if whip == null or bounce == null:
		_check(false, "on the drive the whip is drawn on the rig (%s) and the carried buggy on the trailer (%s)" % [whip != null, bounce != null])
		return _done()
	if _t < 2.5:   # standing
		_still_tip = whip.tip_off().length() if _t > 2.0 and _still_tip == INF else minf(_still_tip, whip.tip_off().length()) if _t > 2.0 else INF
	elif _t < 5.0:
		Input.action_press("go", 1.0)
		if _t > 2.8:
			_pulling += whip.bend
			_pulls += 1
	elif _t < 6.5:
		Input.action_release("go")
		Input.action_press("brake", 1.0)
		_braking = maxf(_braking, whip.bend)
	else:
		Input.action_release("brake")
	_rises = Vector2(minf(_rises.x, bounce.rise), maxf(_rises.y, bounce.rise))
	_pitches = Vector2(minf(_pitches.x, bounce.pitch), maxf(_pitches.y, bounce.pitch))
	var pose := bounce.pose(bounce.rise, bounce.pitch)
	var standing := RigPhysics.design_pose(bounce.rig)
	for i in bounce.rig.stations.size():
		_wheels_kept = _wheels_kept and is_equal_approx(pose[6 + i * 10], standing[6 + i * 10]) and is_equal_approx(pose[7 + i * 10], standing[7 + i * 10])
	if _t < 7.0:
		return false
	_check(driving.sim.has_trailer() and driving.sim.trailer_readings()["mass"] > 1000.0, "the trailer is pulled with the buggy's weight on it (%d kg)" % roundi(driving.sim.trailer_readings()["mass"]))
	_check(_still_tip < 0.05, "standing still the whip stands up straight (its tip %.3f m off)" % _still_tip)
	var pulled := _pulling / maxi(_pulls, 1)
	_check(pulled < -0.03, "pulling away it bends back (%.2f rad at the tip, on average)" % pulled)
	_check(_braking > 0.05, "braking it swings forward (%.2f rad at most)" % _braking)
	_check(_rises.y - _rises.x > 0.005 and _pitches.y - _pitches.x > 0.005 and _rises.y <= CarriedBounce.MOST_RISE and _pitches.y <= CarriedBounce.MOST_PITCH,
			"the carried buggy's body bobs and pitches on its springs (rise %.3f to %.3f m, pitch %.3f to %.3f rad)" % [_rises.x, _rises.y, _pitches.x, _pitches.y])
	_check(_wheels_kept, "while its wheels stay strapped down where they stand")
	return _done()


func _done() -> bool:
	Input.action_release("go")
	Input.action_release("brake")
	print("sway_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failed += 1
