extends SceneTree
## the road map: memory of what you've seen, survey charts, pins, the fuel range, km milestones, and saving it all.
## Prints MAPCHECK lines and "MAPCHECK PASS" / "MAPCHECK FAIL"
var main: Node
var f := 0
var fails := []
func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _check(ok: bool, what: String) -> void:
	print("MAPCHECK %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails.append(what)
func _process(_d: float) -> bool:
	f += 1
	var rm: RoadMap = main.road_map
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		main.dev_teleport(2500.0)
	if f == 80:
		_check(rm.prof.size() > 10, "the ground near the rig is remembered (%d samples)" % rm.prof.size())
		_check(rm.known(2500.0) and not rm.known(9000.0), "known here, not 6.5 km on")
		_check(rm.land_at(2500.0) == String(main.sim.biome_at(2500.0)), "the land here is noted (%s)" % rm.land_at(2500.0))
		# traders and camps within sight get noted; a chart shows the next 3 km, traders included
		var posts_before := rm.seen.values().filter(func(e): return e.k == "post").size()
		main.econ.cargo["scrap_metal"] = 100
		var ok: bool = rm.buy_chart(2500.0)
		_check(ok and int(main.econ.cargo.scrap_metal) == 100 - RoadMap.CHART_PRICE, "a chart costs %d scrap" % RoadMap.CHART_PRICE)
		_check(rm.known(rm.hi_x + 2000.0), "the chart shows 2 km past the explored edge")
		_check(rm.known_end() >= rm.hi_x + 2900.0, "and on to 3 km (to %.0f m)" % rm.known_end())
		var want := 0
		var k := 0
		while main.trade.post_x(k) < rm.known_end():
			if main.trade.post_x(k) > rm.charted[0][0]:
				want += 1
			k += 1
		var posts_after := rm.seen.values().filter(func(e): return e.k == "post").size()
		_check(posts_after - posts_before >= want, "the chart marks the %d trading post(s) in it" % want)
		main.econ.cargo["scrap_metal"] = 0
		_check(not rm.buy_chart(2500.0), "no chart without the scrap")
		# pins
		rm.add_pin(3100.0)
		rm.add_pin(4200.0)
		_check(rm.pins.size() == 2, "two pins")
		_check(rm.remove_pin_near(3104.0, 10.0) and rm.pins.size() == 1, "a pin lifts")
		# fuel range: diesel over the burn
		main.econ.cargo["diesel"] = 40
		var r40: float = rm.fuel_range()
		main.econ.cargo["diesel"] = 20
		_check(r40 > 0.0 and absf(rm.fuel_range() * 2.0 - r40) < 1.0, "fuel range halves with half the diesel (%.0f m on 40)" % r40)
		rm.per_km = 4.0
		_check(absf(rm.fuel_range() - 5000.0) < 1.0, "20 diesel at 4 per km is 5 km")
		# milestones: km 3, 4 and 5 (the 5th a cache with diesel)
		rm.km_paid = 2
		main.econ.cargo["scrap_metal"] = 0
		main.econ.cargo["diesel"] = 0
		rm.pay_milestones(5300.0)
		_check(rm.km_paid == 5, "milestones paid to km 5")
		_check(int(main.econ.cargo.scrap_metal) == 5 + 6 + 6 * 3, "scrap for km 3, 4 and 5 (got %d)" % int(main.econ.cargo.scrap_metal))
		_check(int(main.econ.cargo.diesel) == 10, "the 5 km cache has diesel")
		rm.pay_milestones(5900.0)
		_check(rm.km_paid == 5, "no double pay")
		var fresh := RoadMap.new()
		fresh.km_paid = 0
		fresh.main = main
		# a save from before the map: no back pay for the km already driven
		main.econ.cargo["scrap_metal"] = 0
		fresh.pay_milestones(7400.0)
		_check(fresh.km_paid == 7 and int(main.econ.cargo.scrap_metal) == 0, "an old save gets no back pay")
		# the next land
		var nl: Array = rm.next_land(2500.0)
		print("MAPCHECK next land from 2.5 km: %s" % [nl])
		# save and load: through the save file's own encoding
		var d: Dictionary = bytes_to_var(var_to_bytes(rm.to_save()))
		var back := RoadMap.new()
		back.from_save(d)
		_check(back.prof.size() == rm.prof.size() and back.lands.size() == rm.lands.size() and back.seen.size() == rm.seen.size(), "the memory saves and loads (%d samples, %d lands, %d places)" % [back.prof.size(), back.lands.size(), back.seen.size()])
		_check(back.pins.size() == 1 and back.charted.size() == 1 and back.km_paid == 5 and absf(back.per_km - 4.0) < 0.01, "pins, charts, milestones and the burn save")
		_check(back.known(rm.known_end() - 10.0), "charted ground is still known after loading")
		fresh.free()
		back.free()
		# junctions: the old highway grades its stretch and brings a band; the trail leaves a cache
		var fx: float = RoadMap.fork_x(0)
		var fl: float = RoadMap.fork_len(0)
		var mid: float = fx + fl * 0.5
		var best := -1.0
		var lakes: Array = main.sim.lakes_between(fx, fx + fl)
		for i in 60:   # the point on the stretch furthest from any lake (the road stops grading at the water)
			var cx: float = fx + 150.0 + i * (fl - 300.0) / 60.0
			var dl := 1e9
			for L in lakes:
				dl = minf(dl, minf(absf(float(L.x0) - cx), absf(float(L.x1) - cx)))
			if dl > best:
				best = dl
				mid = cx
		var rough := 0.0
		var h_before := []
		for i in 20:
			h_before.append(main.sim.surface_height(mid - 100.0 + i * 10.0))
		var bands0: int = main.combat.bands.size()
		rm.take_fork(0, "highway")
		_check(main.sim.grade_at(mid) > 0.8 and main.sim.grade_at(fx - 50.0) == 0.0, "the highway is graded inside its stretch only (%.2f)" % main.sim.grade_at(mid))
		var rough_a := 0.0
		var rough_b := 0.0
		for i in 19:
			rough_a += absf(float(h_before[i + 1]) - float(h_before[i]))
			rough_b += absf(main.sim.surface_height(mid - 90.0 + i * 10.0) - main.sim.surface_height(mid - 100.0 + i * 10.0))
		_check(rough_b < rough_a, "the graded road is smoother (%.1f m of up and down, was %.1f)" % [rough_b, rough_a])
		_check(main.combat.bands.size() == bands0 + 1, "a band works the highway")
		rm.take_fork(0, "trail")
		_check(rm.forks[0] == "highway", "a choice made stays made")
		var w0: int = main.wrecks.list.size()
		rm.take_fork(1, "trail")
		_check(main.wrecks.list.size() == w0 + 1 and main.wrecks.list[-1].kind == "cache", "the trail leaves a cache at its end")
		main.sim.clear_grades()
		_check(main.sim.grade_at(mid) == 0.0, "grades clear")
		var fd: Dictionary = bytes_to_var(var_to_bytes(rm.to_save()))
		var rb := RoadMap.new()
		rb.main = main
		rb.from_save(fd)
		rb.apply_grades()
		_check(rb.forks.size() == 2 and main.sim.grade_at(mid) > 0.8, "the turns taken save, and the highway is laid again on load")
		rb.free()
		# the log opens on Tab in drive, pauses the world, and closes again
		main._key_event(KEY_TAB)
		_check(rm.visible and main.is_frozen(), "Tab opens the road log and holds the world still")
		main._key_event(KEY_TAB)
	if f == 84:
		# (the second Tab went to the log itself: close it the way its key handler does)
		rm.close()
		_check(not main.is_frozen(), "closed again")
		print("MAPCHECK %s" % ("PASS" if fails.is_empty() else "FAIL: " + ", ".join(fails)))
		quit()
	return false
