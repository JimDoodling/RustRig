extends SceneTree
## Dev probe: stand the buggy on the start pad, let it settle and print how it sits.
## godot --headless --path rebuild/game -s tests/_ride_probe.gd


func _init() -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	soils.stop_varying()   # what is measured here is the rig: the soils are held the same everywhere
	var catalog := PartsCatalog.load_file("res://data/parts.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", catalog)
	var track := Track.load_file("res://data/tracks/proving_ground.json", soils)
	var sim := RigSim.new()
	sim.set_soils(soils.physics_rows())
	var stream := GroundStream.new(sim, track)
	stream.load_all_around(track.start_x)
	sim.place_rig(RigPhysics.spec(rig), track.start_x)
	sim.set_selector(RigSim.SELECT_NEUTRAL)
	sim.set_drive(0.0, 1.0, true)
	sim.step_fixed(120 * 5)
	var bodies := sim.rig_bodies()
	var readings := sim.rig_readings()
	print("mass %.0f kg   frame at y %.3f (belly clearance)   pitch %.2f deg" % [readings["mass"], bodies[1] - sim.ground_height(bodies[0]), rad_to_deg(bodies[2])])
	for i in readings["stations"].size():
		var s: Dictionary = readings["stations"][i]
		print("  %s: load %.0f N  shock %.3f m (ride design 0.842)  shock force %.0f N  sinkage %.3f  on %s" % [rig.station_names()[i], s["load"], s["shock_length"], s["shock_force"], s["sinkage"], soils.names[s["soil"]]])
	print("engine %.0f rpm" % (readings["engine_speed"] * 60.0 / TAU))
	quit()
