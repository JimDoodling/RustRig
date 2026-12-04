extends SceneTree
## dev: terrain generation costs. Cold surface heights (as the map strip samples them), chunk generation with its
## mesh, and a teleport-like jump (physics chunks around a new spot).
## Run: godot --headless --path project --script res://tests/_bench_terrain.gd

func _ms(t0: int) -> float:
	return (Time.get_ticks_usec() - t0) / 1000.0

func _initialize() -> void:
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(1)
	var t0 := Time.get_ticks_usec()
	for i in 600:
		sim.surface_height(5000.0 + i * 3.6)
	print("BENCH 600 cold surface heights (2.2 km strip): %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	for i in 600:
		sim.surface_height(5000.0 + i * 3.6 + 0.4)
	print("BENCH the same strip again, warm: %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	for k in 40:
		sim.chunk_mesh(1500 + k)
	print("BENCH 40 chunks generated and meshed: %.1f ms (%.2f each)" % [_ms(t0), _ms(t0) / 40.0])
	sim.build_vehicle(Parts.to_sim(Parts.starter()), Vector2(20000.0, sim.surface_height(20000.0) + 2.0), 0.0)
	t0 = Time.get_ticks_usec()
	sim.step(1.0 / 60.0)
	print("BENCH first step at a fresh spot (physics chunks built): %.1f ms" % _ms(t0))
	quit()
