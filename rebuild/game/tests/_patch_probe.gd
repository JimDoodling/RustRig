extends SceneTree
## Dev probe: what a soil's soft and hard patches do to the buggy. For each soil, on dead level ground of
## that soil alone, the buggy is stood on the softest patch and on the hardest within 3 km, let settle, and
## then driven off flat out in four wheel drive for a second. Prints how deep it stands and how hard it pulls.
## godot --headless --path rebuild/game -s tests/_patch_probe.gd [-- --varies=50] [--over=200]     (to try other settings than the shipped)


## Level ground of one soil, as deep as it goes.
class Level extends GroundSource:
	var soil := 0

	func stack(_x: float, _top: float) -> Array:
		return [[soil, 0.0]]


func _init() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var rig := RigModel.load_file("res://data/rigs/long_travel_buggy.json", PartsCatalog.load_file("res://data/parts.json"))
	var level := Level.new()
	level.place_seed = 20261207
	print("soil        varies  over   patch      firm   grip   stands in   pulls (best)   pulls (mean of 1 s)   goes in 1 s")
	for soil in soils.ids.size():
		if args.has("varies"):
			soils.set_value(soil, SoilTable.STRENGTH_VARIES, float(args["varies"]))
		if args.has("over"):
			soils.set_value(soil, SoilTable.PATCH_LENGTH, float(args["over"]))
		level.soil = soil
		var finder := RigSim.new()
		finder.set_soils(soils.physics_rows())
		finder.set_place_seed(level.place_seed)
		var soft_x := 50.0
		var hard_x := 50.0
		for step in 5900:
			var x := 50.0 + step * 0.5
			var packing: float = finder.soil_patch(soil, x)["packing"]
			if packing < finder.soil_patch(soil, soft_x)["packing"]:
				soft_x = x
			if packing > finder.soil_patch(soil, hard_x)["packing"]:
				hard_x = x
		for x: float in [soft_x, hard_x]:
			var sim := RigSim.new()
			sim.set_soils(soils.physics_rows())
			GroundStream.new(sim, level).load_all_around(x)
			sim.place_rig(RigPhysics.spec(rig), x)
			sim.set_selector(RigSim.SELECT_FIRST)
			sim.set_four_wheel_drive(true)
			sim.set_drive(0.0, 1.0, false)
			sim.step_fixed(120 * 4)
			var stands: float = -sim.ground_height(sim.rig_bodies()[6])   # under the rear hub
			var patch := sim.soil_patch(soil, x)
			var weight: float = sim.rig_readings()["mass"] * 9.81
			var from: float = sim.rig_bodies()[0]
			sim.set_drive(1.0, 0.0, false)
			var best := 0.0
			var sum := 0.0
			for k in 120:
				sim.step_fixed(1)
				var pull := 0.0
				for station: Dictionary in sim.rig_readings()["stations"]:
					pull += station["thrust"]
				best = maxf(best, pull / weight)
				sum += pull / weight
			print("%-11s %4d %%  %3d m  %s at %4.0f m  %.2fx  %.2fx  %5.1f cm     %.2f g         %.2f g                %.2f m" % [soils.names[soil], roundi(soils.value(soil, SoilTable.STRENGTH_VARIES)),
					roundi(soils.value(soil, SoilTable.PATCH_LENGTH)), "soft" if x == soft_x else "hard", x, patch["firm"], patch["grip"], stands * 100.0, best, sum / 120.0, sim.rig_bodies()[0] - from])
	quit()
