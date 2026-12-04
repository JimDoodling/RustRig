extends SceneTree
## brush fires (BrushFireSystem under events): a fire lit ahead spreads both ways (further downwind), flames at the
## fronts with ash behind; ground it hasn't reached is unburned; a trench stops it; the rig parked in the flames is
## scorched, but not down in a pit under them; smoke hides what is behind it; raiders hold at fire they won't cross
## and ram a thin line; rain puts it out.
## The grid is stepped directly (brush._tick) so the checks don't hang on the frame rate.
## Run: godot --headless --path project --script res://tests/firecheck.gd
var main: Node
var f := 0
var fails := []
var x0 := 0.0
var hp0 := 0.0
var pit_hp := 0.0
var B: BrushFireSystem
var tx := 0.0
func _check(ok: bool, what: String) -> void:
	print(("FIRECHECK PASS  " if ok else "FIRECHECK FAIL  ") + what)
	if not ok:
		fails.append(what)
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _hp() -> float:
	var s := 0.0
	for p in main.parts:
		s += float(p.get("hp_left", 0.0))
	return s
func _run(seconds: float) -> void:
	for k in int(seconds / BrushFireSystem.TICK):
		B._tick(BrushFireSystem.TICK)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(400.0)
	if f == 30:
		# a trench dug ahead of where the fire will be lit, across the downwind front's path (the terrain takes the
		# dig on the next steps, so it goes in first)
		x0 = main.sim.vehicle_state().pos.x + 40.0
		tx = x0 + 22.0
		for k in 7:
			main.sim.dig(Vector2(tx - 1.5 + k * 0.5, main.sim.surface_height(tx - 1.5 + k * 0.5) - 0.3), 0.9, 99.0, 9.0)
	if f == 40:
		B = main.events.brush
		B.patchiness = 0.0                    # even brush: the spread is measured, not the luck of the patches
		B.get_fuel_at_x = func(_x): return 100.0
		B.reset()
		main.events.wind_fixed = true
		main.events.wind = 0.7                # blowing east
		B.focus(main.sim.vehicle_state().pos.x)
		main.events.start_fire(x0)
	if f == 42:
		_run(20.0)
		var r: Vector2 = B.reach_from(x0)
		_check(r.x > 1.5 and r.y > 3.0 and r.y > r.x * 1.3, "the fire spreads both ways, further downwind (west %.1f / east %.1f m)" % [r.x, r.y])
		var front: float = x0 + r.y
		_check(main.events.flame_at(front - 0.6) > 0.2, "flames at the downwind front (%.2f)" % main.events.flame_at(front - 0.6))
		_check(main.events.flame_at(x0) == 0.0 and main.events.burned(x0), "behind the fronts only ash")
		_check(not main.events.burned(front + 20.0), "ground the fire hasn't reached is unburned")
		var spans: Array = B.find_fire_spans_in_range(x0 - 50.0, x0 + 50.0)
		_check(spans.size() >= 2 and spans.all(func(s): return s.has("center_x") and s.has("avg_fuel") and float(s.max_intensity) > 0.0), "find_fire_spans_in_range sees both fronts (%d spans)" % spans.size())
		# the trench across the east front's path: the fire stops at it
		_run(40.0)
		print("FIRECHECK trench at %.1f: burned -3 %s, +4 %s, reach %s" % [tx, B.burned_at(tx - 3.0), B.burned_at(tx + 4.0), B.reach_from(x0)])
		_check(not B.burned_at(tx + 4.0) and B.burned_at(tx - 3.0), "a trench stops the fire (burned short of it, not past it)")
		# smoke: the bank over the fire hides a target behind it
		var gy: float = main.sim.surface_height(x0)
		_check(B.get_smoke_density_at_point(Vector2(front, gy + 4.0)) > 0.2, "the fire makes smoke (%.2f)" % B.get_smoke_density_at_point(Vector2(front, gy + 4.0)))
		var occl: bool = B.is_line_occluded_by_smoke(Vector2(x0 - 30.0, gy + 2.0), Vector2(x0 + 30.0, gy + 2.0))
		var cover: Dictionary = B.find_nearest_smoke_cover(x0 - 25.0, 40.0)
		print("FIRECHECK smoke: occluded %s, cover %s" % [occl, cover])
		_check(main.combat.smoked(Vector2(x0 + 30.0, gy + 2.0), Vector2(x0 - 30.0, gy + 2.0)) == occl, "enemy aim uses the smoke bank")
		_check(occl, "the smoke bank blocks a line of sight through it")
		# raiders: one that won't cross holds at the edge, a rammer punches through a thin band
		var fl: Array = B.find_fire_spans_in_range(x0 - 60.0, x0 + 60.0)
		var gunner: FireReactionAI = main.combat._fire_ai("gunner")
		var rammer: FireReactionAI = main.combat._fire_ai("rammer")
		var drone: FireReactionAI = main.combat._fire_ai("drone")
		if not fl.is_empty():
			var sp: Dictionary = fl[0]
			var at := Vector2(float(sp.start_x) - 4.0, main.sim.surface_height(float(sp.start_x) - 4.0))
			var g: Dictionary = gunner.update_reaction(0.016, at, Vector2(1, 0), at + Vector2(40, 0))
			var rm: Dictionary = rammer.update_reaction(0.016, at, Vector2(1, 0), at + Vector2(40, 0))
			var dr: Dictionary = drone.update_reaction(0.016, at + Vector2(0, 4), Vector2(1, 0), at + Vector2(40, 0))
			var inside := Vector2(float(sp.center_x), main.sim.surface_height(float(sp.center_x)) + 0.5)
			var ev: Dictionary = gunner.update_reaction(0.016, inside, Vector2(1, 0), inside + Vector2(40, 0))
			print("FIRECHECK react: span %.1f m wide, gunner %s, rammer %s, drone %s, in flames %s" % [float(sp.end_x) - float(sp.start_x), g.tactical_state, rm.tactical_state, dr.tactical_state, ev.tactical_state])
			_check(g.tactical_state == "HOLD_AT_FIRE_EDGE" and g.wants_suppress_fire, "a gunner holds at the fire's edge and shoots across")
			_check(rm.tactical_state == "RAM_FIRE" and float(rm.throttle_multiplier) > 1.0, "a rammer floors it through a thin band of fire")
			_check(dr.tactical_state == "CLIMB_OVER_FIRE" and Vector2(dr.move_dir).y > 0.0, "a drone climbs over the fire")
			_check(ev.tactical_state == "EVADE_HEAT" and float(ev.throttle_multiplier) > 1.0, "caught in the flames, it bolts")
		else:
			_check(false, "a fire span for the reaction checks")
		# park the rig in fresh flames (relit each frame so they don't burn out under it)
		hp0 = _hp()
		x0 = main.sim.vehicle_state().pos.x - 60.0
		main.dev_teleport(x0)
	if f > 44 and f < 230:
		B.ignite_at(main.sim.vehicle_state().pos.x, 3.0, 1.0)
		B.get_fuel_at_x = func(_x): return 100.0
	if f == 230:
		_check(_hp() < hp0, "the rig parked in the flames is scorched (%.0f -> %.0f hp)" % [hp0, _hp()])
		B.clear_all()
		# a fire burning over a rig down in a pit: dig one, drop the rig in, light the ground around the rim
		var px: float = main.sim.vehicle_state().pos.x - 40.0
		var g0: float = main.sim.surface_height(px)
		for k in 14:
			main.sim.dig(Vector2(px, g0 - 1.0 - float(k) * 0.5), 2.6, 99.0, 9.0)
		main.sim.dig(Vector2(px, g0 + 0.2), 1.0, 0.0, 0.0)
		main.dev_teleport(px)
	if f == 300:
		pit_hp = main.events.scorched   # fire damage so far (the drop into the pit can dent it too: that isn't fire)
	if f > 300 and f < 460:
		var rx: float = main.sim.vehicle_state().pos.x
		B.ignite_at(rx - 4.5, 1.0, 1.0)
		B.ignite_at(rx + 4.5, 1.0, 1.0)
	if f == 460:
		var st: Dictionary = main.sim.vehicle_state()
		print("FIRECHECK pit: rig at y %.1f, surface %.1f, heat %.2f" % [st.pos.y, main.sim.surface_height(st.pos.x), B.get_heat_at_point(st.pos)])
		_check(main.events.scorched == pit_hp and st.pos.y < main.sim.surface_height(st.pos.x + 4.5) - 3.0, "a rig deep in a pit under the fire isn't burned (fire damage %.0f -> %.0f)" % [pit_hp, main.events.scorched])
		# rain: light a fresh fire, let the rain in, and it dies
		main.events.start_fire(st.pos.x + 30.0)
		_run(3.0)
		_check(B.any_burning(), "a fresh fire is burning before the rain")
		main.events.rain = 1.0
		main.events._rain_left = 60.0
	if f == 470:
		_run(20.0)
		_check(not B.any_burning(), "rain puts the fire out")
		var hp_water := B.flame_at(st_x())
		B.ignite_at(st_x() + 60.0, 2.0)
		B.set_rain_intensity(0.0)
		B.apply_water_at(st_x() + 60.0, 3.0, 1.0)
		_check(B.flame_at(st_x() + 60.0) == 0.0 and hp_water == 0.0, "water puts flames out where it lands")
		print("FIRECHECK OK" if fails.is_empty() else "FIRECHECK FAILED (%d failures)" % fails.size())
		quit()
	return false
func st_x() -> float:
	return float(main.sim.vehicle_state().pos.x)
