extends SceneTree
## Dev probe: what a choice of engine, tyres or coilovers does to the buggy. Swaps them in and drives the
## same five trials on the test track.
## godot --headless --path rebuild/game -s tests/_parts_probe.gd -- [--engine=id] [--upgrades=id,id] [--tyre=id] [--rim=id] [--coilover=id] [--rig=path] [--throttle=1]

var _soils: SoilTable
var _track: Track


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_least_throttle = float(args.get("throttle", "0"))
	_soils = SoilTable.load_file("res://data/soils.json")
	_soils.load_tuning("res://data/soil_tuning.json")
	_soils.stop_varying()   # what is measured here is the rig: the soils are held the same everywhere
	_track = Track.load_file("res://data/tracks/proving_ground.json", _soils)
	var rig := RigModel.load_file(args.get("rig", "res://data/rigs/long_travel_buggy.json"), PartsCatalog.load_file("res://data/parts.json"))
	for part in rig.parts:
		if args.has("engine") and rig.catalog.part(part["part"]).has("engine"):
			part["part"] = args["engine"]
		if args.has("upgrades") and rig.catalog.part(part["part"]).has("engine"):
			part["upgrades"] = Array(args["upgrades"].split(","))
	for station in rig.stations:
		station["tyre"] = args.get("tyre", station["tyre"])
		if args.has("rim"):
			station["rim"] = args["rim"]
		station["coilover"] = args.get("coilover", station["coilover"])
	var check := RigCheck.new(rig)
	var held := check.held_copy()
	var weights := RigWeights.new(held, RigDriveline.new(held))
	print("%s / %s / %s: %d kg, %s" % [args.get("engine", "as built") + (" + " + args["upgrades"] if args.has("upgrades") else ""), args.get("tyre", "as built"), args.get("coilover", "as built"),
			roundi(weights.mass), "all held" if check.problems().is_empty() else "NOT HELD: " + "; ".join(check.problems())])
	var spec := RigPhysics.spec(held)

	# 1. flat out on the flat
	var sim := _stand(spec, -70.0)
	var to_60 := -1.0
	var fastest := 0.0
	var began := sim.time()
	while sim.time() - began < 9.0 and sim.rig_bodies()[0] < 95.0:
		sim.set_drive(1.0, 0.0, false)
		sim.step_fixed(6)
		fastest = maxf(fastest, sim.rig_readings()["speed"] * 3.6)
		if to_60 < 0.0 and sim.rig_readings()["speed"] * 3.6 >= 60.0:
			to_60 = sim.time() - began
	var readings := sim.rig_readings()
	print("   flat out: 60 km/h in %s, fastest %.0f km/h, %.0f km/h and gear %d after %.1f s (%.0f rpm)" % ["%.1f s" % to_60 if to_60 > 0.0 else "never", fastest, readings["speed"] * 3.6, readings["gear"], sim.time() - began, readings["engine_speed"] * 60.0 / TAU])

	# 2. sand at a steady third throttle, two wheel drive
	sim = _stand(spec, 106.0)
	sim.set_four_wheel_drive(false)
	print("   sand, 2WD, 0.35 throttle, to the far side of the dune (156 m): %s" % _run(sim, 0.35, 156.0, 20.0, 200.0))
	# 3. the bog, two wheel drive, never over 15 km/h
	sim = _stand(spec, 372.0)
	sim.set_four_wheel_drive(false)
	print("   bog (380 to 440 m), 2WD, 0.6 throttle, under 15 km/h: %s" % _run(sim, 0.6, 441.0, 60.0, 15.0))
	# 4. the hill from a standstill at its foot
	sim = _stand(spec, 444.0)
	print("   hill (20 deg, top at 486 m), 4WD, 0.5 throttle: %s" % _run(sim, 0.5, 486.0, 20.0, 200.0))
	# 5. the rock garden's ledges in low range at a crawl
	sim = _stand(spec, 198.0)
	sim.set_low_range(true)
	print("   rock garden (to 262 m), low range, 0.5 throttle, under 10 km/h: %s" % _run(sim, 0.5, 262.0, 90.0, 10.0))
	quit()


var _stream: GroundStream
var _least_throttle := 0.0   # --throttle=1 drives every trial with at least this much


func _stand(spec: Dictionary, x: float) -> RigSim:
	var sim := RigSim.new()
	sim.set_soils(_soils.physics_rows())
	_stream = GroundStream.new(sim, _track)
	_stream.load_all_around(x)
	sim.place_rig(spec, x)
	sim.set_selector(RigSim.SELECT_DRIVE)
	sim.set_drive(0.0, 1.0, false)
	sim.step_fixed(240)
	return sim


# Hold the throttle (lifting above `kmh`) until the rig is past `to`, has sat still for 6 s, or time is up.
func _run(sim: RigSim, throttle: float, to: float, seconds: float, kmh: float) -> String:
	throttle = maxf(throttle, _least_throttle)
	var began := sim.time()
	var deepest := 0.0
	var top := 0.0
	var worst_pitch := 0.0
	var still := 0.0
	while sim.time() - began < seconds and sim.rig_bodies()[0] < to and still < 6.0:
		var speed: float = sim.rig_readings()["speed"]
		sim.set_drive(throttle if speed * 3.6 < kmh else 0.0, 0.0, false)
		sim.step_fixed(12)
		_stream.update(sim.rig_bodies()[0], 4)
		for station: Dictionary in sim.rig_readings()["stations"]:
			deepest = maxf(deepest, station["sinkage"])
		top = maxf(top, speed)
		still = still + 0.1 if absf(speed) < 0.15 else 0.0
		worst_pitch = maxf(worst_pitch, absf(rad_to_deg(sim.rig_bodies()[2])))
	var x: float = sim.rig_bodies()[0]
	var how := "through in %.1f s" % (sim.time() - began) if x >= to else ("STUCK at %.0f m" % x if still >= 6.0 else "only to %.0f m in %.0f s" % [x, seconds])
	return "%s, top %.0f km/h, deepest rut %.0f cm, worst pitch %.0f deg" % [how, top * 3.6, deepest * 100.0, worst_pitch]
