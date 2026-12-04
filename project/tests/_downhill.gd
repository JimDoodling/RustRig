extends SceneTree
## dev: the starter on a long downhill, full throttle in high range: top speed reached vs the gear's limit
func _initialize() -> void:
	var s = IronSim.new()
	root.add_child(s)
	s.init_world(1)
	# find the steepest 60 m descent in the first 6 km
	var best := 0.0
	var bx := 0.0
	var x := 100.0
	while x < 6000.0:
		var drop: float = s.surface_height(x) - s.surface_height(x + 60.0)
		if drop > best:
			best = drop
			bx = x
		x += 10.0
	s.set_tuning({"drv_vmax": 15.0 / 3.6})
	s.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(bx, s.surface_height(bx) + 1.5), 0.0)
	for i in 60:
		s.step(1.0 / 60.0)
	s.set_controls(1.0, false, 0.0)
	var top := 0.0
	for i in 600:
		s.step(1.0 / 60.0)
		var st: Dictionary = s.vehicle_state()
		top = maxf(top, absf(float(st.vel.x)))
		if float(st.pos.x) > bx + 60.0:
			break
	var t: Dictionary = s.get_tuning()
	print("DOWNHILL drop %.1f m over 60 m at %.0f: top %.1f km/h, the rig's power top %.1f km/h" % [best, bx, top * 3.6, float(t.live_vmax) * 3.6])
	quit()
