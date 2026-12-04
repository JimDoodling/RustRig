extends SceneTree
## dev: how long biomes run along the road (over 60 km, a few seeds)
func _initialize() -> void:
	var sim = IronSim.new()
	root.add_child(sim)
	var all := []
	for seed in [1, 2, 3]:
		sim.init_world(seed)
		var cur: String = sim.biome_at(0.0)
		var start := 0.0
		var x := 0.0
		while x < 60000.0:
			var b: String = sim.biome_at(x)
			if b != cur:
				all.append(x - start)
				start = x
				cur = b
			x += 20.0
	all.sort()
	var tot := 0.0
	for l in all:
		tot += l
	print("BIOME runs %d · mean %.0f m · median %.0f m · 10%% %.0f m · 90%% %.0f m" % [all.size(), tot / all.size(), all[all.size() / 2], all[all.size() / 10], all[all.size() * 9 / 10]])
	quit()
