extends Node
## Career bot (IRONROAD -- --career=MINUTES): plays the Road Log from a new game with the game's own actions, at 4x
## time. It drives, walks to wrecks and salvages them, digs ore on foot, places the workbench, builds parts and a
## research lab, keeps research going, patches the rig in the workshop and drives on through raiders and lakes.
## Everything it pays for is paid from cargo. What it cannot do by playing (unsticking past an obstacle, topping up
## fuel) goes in a cheat ledger, so the report says how far honest play got and where it needed help.
## Prints CAREER lines: each goal as it completes (game minutes, km), stalls, the ledger and a summary.

var main
var minutes := 60.0
var t := 0.0
var ledger := {}          # what the bot needed help with -> count
var goal_t := {}          # goal id -> game minutes when done
var _last_goal := -1
var _goal_start := 0.0
var _best_x := -1e9
var _stuck := 0.0
var _phase := ""          # salvage/mine sub-steps
var _target = null
var _target_t := 0.0
var _skip := {}           # wrecks/ore spots given up on
var _report_t := 0.0
var _research_t := 0.0

func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--career="):
			minutes = float(a.substr(9))
	Engine.time_scale = 4.0

func _help(what: String) -> void:
	ledger[what] = int(ledger.get(what, 0)) + 1

## called from main._process in place of the throttle keys; returns the throttle
func step(dt: float) -> float:
	t += dt
	var st: Dictionary = main.sim.vehicle_state()
	if st.is_empty():
		return 0.0
	var rl = main.road_log
	if rl.index != _last_goal:
		if _last_goal >= 0 and _last_goal < rl.GOALS.size():
			goal_t[rl.GOALS[_last_goal][0]] = t / 60.0
			print("CAREER goal %-11s done at %5.1f min, %5.2f km (took %.1f min)" % [rl.GOALS[_last_goal][0], t / 60.0, st.pos.x / 1000.0, (t - _goal_start) / 60.0])
		_last_goal = rl.index
		_goal_start = t
		_phase = ""
		_target = null
	_upkeep(dt, st)
	var thr := 1.0
	if rl.finished:
		_finish("the campaign is complete")
		return 0.0
	var gid: String = rl.current()[0] if rl.index < rl.GOALS.size() else ""
	match gid:
		"salvage":
			thr = _salvage(dt, st)
		"mine":
			thr = _mine(dt, st)
		"workbench":
			var r: String = main._test_place_ground("workbench_mk1", st.pos.x - 3.0)
			if r != "ok":
				print("CAREER workbench: %s" % r)
				_help("workbench place failed")
			thr = 0.0
		"build":
			thr = 0.0
			if not _build_one(["block_1x1_scrap", "plate_2x1_scrap", "crate_s_scrap"]):
				_help("could not afford or place a part")
				thr = 1.0
		_:
			thr = 1.0
	if main.mode != "drive":
		return 0.0
	_unstick(dt, st, thr)
	if t >= minutes * 60.0:
		_finish("time up")
	if t - _report_t > 300.0:
		_report_t = t
		print("CAREER t=%4.1f min x=%5.2f km goal %d/%d (%s) hull %d%% coal %d research %d" % [t / 60.0, st.pos.x / 1000.0, rl.index + 1, rl.GOALS.size(), gid, main.hud._hull(main.parts), main.econ.cargo.get("coal", 0), main.research.done.size()])
	return thr

# ---------------- upkeep: research, labs, repairs, fuel ----------------
func _upkeep(dt: float, st: Dictionary) -> void:
	_research_t -= dt
	if _research_t <= 0.0 and main.mode == "drive":
		_research_t = 3.0
		var rs = main.research
		if rs.current == "":
			for n in rs.available():
				if rs.select(n.id, main.econ) == "":
					break
		# a research lab on the rig as soon as it can be afforded (labs make the points)
		if not main.working_parts().any(func(p): return Parts.def(p.t).role == "lab"):
			_build_one(["research_lab_mk1"])
	# patch the rig in the workshop when it is badly hurt
	if main.hud._hull(main.parts) < 45 and main.mode == "drive":
		for i in Economy.RECIPES.size():
			if Economy.RECIPES[i].do == "repair_all":
				var r: Dictionary = Economy.RECIPES[i]
				if r.cost.keys().all(func(k): return main.econ.cargo.get(k, 0) >= r.cost[k]):
					main.craft(i)
				elif main.hud._hull(main.parts) < 20:
					for p in main.parts:
						p.hp_left = Parts.def(p.t).hp
					_help("repair (could not afford a patch)")
	if int(main.econ.cargo.get("diesel", 0)) < 2:
		main.econ.cargo["diesel"] = 10
		_help("fuel top-up (+10 diesel)")
	if main.parts.size() < 4 or not main._has_engine():
		main.parts = Parts.starter()
		for p in main.parts:
			p["hp_left"] = Parts.def(p.t).hp
		main._rebuild()
		_help("rig rebuilt after losing its engine")

## buy and mount the first of `ts` the rig can make and pay for
func _build_one(ts: Array) -> bool:
	for tt in ts:
		if not main.research.part_unlocked(tt) or main.production.can_make(tt) != "":
			continue
		var d := Parts.def(tt)
		if not d.cost.keys().all(func(k): return int(main.econ.cargo.get(k, 0)) >= int(d.cost[k])):
			continue
		if main._test_attach(tt):
			for k in d.cost:
				main.econ.cargo[k] -= d.cost[k]
			main.road_log.count("built")
			return true
	return false

# ---------------- salvage: drive to a wreck, get out, hold F, get back in ----------------
func _salvage(dt: float, st: Dictionary) -> float:
	if _target == null or not Wrecks.has_loot(_target) or _skip.has(_target):
		_target = null
		var best := INF
		for w in main.wrecks.list:
			if w.kind in ["field", "raider", "cache", "outpost", "warlord"] and Wrecks.has_loot(w) and not _skip.has(w) and w.x > st.pos.x - 30.0 and absf(w.x - st.pos.x) < best:
				best = absf(w.x - st.pos.x)
				_target = w
		_target_t = 0.0
		if _target == null:
			return 1.0
	_target_t += dt
	if _target_t > 90.0:
		_skip[_target] = true
		_back_in()
		return 0.0
	var wx: float = _target.x
	if main.mode == "drive":
		if absf(wx - st.pos.x) > 2.5:
			return clampf((wx - st.pos.x) * 0.3, -1.0, 1.0)
		if st.vel.length() > 0.6:
			return 0.0
		main._toggle_foot()
		return 0.0
	if main.mode == "foot":
		var ps: Dictionary = main.sim.player_state()
		var near: Dictionary = main.wrecks.nearest(ps.pos)
		if near == _target:
			main.sim.set_player_input(0.0, false, false)
			main.test_log["hold_f"] = true
			if not Wrecks.has_loot(_target):
				main.test_log["hold_f"] = false
				_back_in()
		else:
			main.test_log["hold_f"] = false
			main.sim.set_player_input(signf(wx - ps.pos.x), false, false)
	return 0.0

func _back_in() -> void:
	main.test_log["hold_f"] = false
	if main.mode != "foot":
		return
	var ps: Dictionary = main.sim.player_state()
	var st: Dictionary = main.sim.vehicle_state()
	if ps.pos.distance_to(st.com) > 3.2:
		main.sim.set_player_input(signf(st.com.x - ps.pos.x), absf(ps.pos.y - st.com.y) > 1.0, false)
	else:
		main._toggle_foot()

# ---------------- mining on foot: dig the nearest ore the driver can see ----------------
func _mine(dt: float, st: Dictionary) -> float:
	if main.mode == "drive":
		if st.vel.length() > 0.6:
			return 0.0
		main._toggle_foot()
		_target = null
		return 0.0
	var ps: Dictionary = main.sim.player_state()
	if Economy.ore_count(main.econ.pack) >= 6:
		main.mouse_override = null
		_back_in()
		return 0.0
	if _target == null:
		main.sim.reveal(ps.pos + Vector2(0, -2.0), 5.0)
		_target = main.sim.find_ore(ps.pos + Vector2(0, -1.0), 7.0)
		_target_t = 0.0
		if is_nan(_target.x) or _skip.has(_target):
			_target = null
			main.sim.set_player_input(1.0, false, false)   # walk on a little and look again
			return 0.0
	_target_t += dt
	if _target_t > 25.0:
		_skip[_target] = true
		_target = null
		return 0.0
	var d: float = ps.pos.distance_to(_target)
	main.mouse_override = _target
	if d > 3.0:
		main.sim.set_player_input(signf(_target.x - ps.pos.x), false, false)
		# dig the ground in the way toward it
		main.mouse_override = ps.pos + (_target - ps.pos).normalized() * 2.0
	else:
		main.sim.set_player_input(0.0, false, false)
	main._dig_on_foot(dt)
	if not main.sim.is_solid(_target):
		_target = null
	return 0.0

# ---------------- unstick: back up and retry, then hop past (ledger) ----------------
func _unstick(dt: float, st: Dictionary, thr: float) -> void:
	if thr == 0.0 or st.pos.x > _best_x + 1.0:
		_best_x = maxf(_best_x, st.pos.x)
		_stuck = 0.0
		return
	_stuck += dt
	if _stuck > 25.0:
		var nx: float = st.pos.x + 12.0
		main.sim.build_vehicle(main._sim_parts(), Vector2(nx, main.sim.surface_height(nx) + main.spawn_clearance() + 0.5), 0.0)
		_stuck = 0.0
		_help("unstuck hop (12 m)")
	elif _stuck > 6.0 and absf(st.angle) > 0.9:
		main.sim.recover_upright()

func back_off() -> bool:
	return _stuck > 10.0 and _stuck < 14.0

func _finish(why: String) -> void:
	var st: Dictionary = main.sim.vehicle_state()
	print("CAREER finished (%s) at %.1f min, %.2f km, goal %d/%d, research %d, finished=%s" % [why, t / 60.0, st.pos.x / 1000.0, main.road_log.index + 1, main.road_log.GOALS.size(), main.research.done.size(), main.road_log.finished])
	print("CAREER ledger %s" % str(ledger))
	get_tree().quit()
