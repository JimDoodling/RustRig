extends SceneTree
## dev: stitch the sim's chunk images into long PNG strips of the generated land (one per row of the output), plus
## timing and a biome / material census. Run: godot --headless --path project --script res://tests/_terrain_strip.gd -- --seed=1 --x0=0 --km=6 --out=PATH

func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var seed := int(args.get("seed", "1"))
	var x0 := float(args.get("x0", "0"))
	var km := float(args.get("km", "4"))
	var out: String = args.get("out", "user://strip.png")
	var sim = IronSim.new()
	root.add_child(sim)
	sim.init_world(seed)
	var c0 := int(floor(x0 / 8.0))
	var n := int(km * 1000.0 / 8.0)
	var t0 := Time.get_ticks_usec()
	var imgs := []
	var hmin := 1e9
	var hmax := -1e9
	for k in n:
		var d: Dictionary = sim.chunk_mesh(c0 + k)
		imgs.append(Image.create_from_data(d.image_w, d.image_h, false, Image.FORMAT_RGBA8, d.image))
	var gen_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var biomes := {}
	var mats := {}
	var x := x0
	while x < x0 + km * 1000.0:
		var h: float = sim.surface_height(x)
		hmin = minf(hmin, h)
		hmax = maxf(hmax, h)
		var b: String = sim.biome_at(x)
		biomes[b] = biomes.get(b, 0) + 1
		var m: String = sim.ground_material(Vector2(x, h - 0.2))
		mats[m] = mats.get(m, 0) + 1
		x += 10.0
	# overhangs (solid at the top, open air 1.3-2.1 m under it) and walls (rise of > 2.5 m within 2 m going east)
	var over := 0
	var over_x := []
	var walls := 0
	var last_o := -100.0
	var last_w := -100.0
	var xx := x0
	while xx < x0 + km * 1000.0:
		var t: float = sim.surface_height(xx)
		if xx - last_o > 6.0 and sim.is_solid(Vector2(xx, t - 0.3)) and not sim.is_solid(Vector2(xx, t - 1.6)) and not sim.is_solid(Vector2(xx, t - 2.1)):
			over += 1
			last_o = xx
			over_x.append(int(xx))
		if xx - last_w > 6.0 and absf(sim.surface_height(xx + 2.0) - t) > 2.5:
			walls += 1
			last_w = xx
		xx += 0.5
	print("STRIP overhang_x ", over_x)
	print("STRIP overhangs %d (%.2f/km) walls %d (%.2f/km)" % [over, over / km, walls, walls / km])
	print("STRIP seed=%d x0=%.0f km=%.1f chunks=%d gen=%.0fms (%.2f ms/chunk) h=[%.1f, %.1f]" % [seed, x0, km, n, gen_ms, gen_ms / n, hmin, hmax])
	print("STRIP biomes ", biomes)
	print("STRIP surface ", mats)
	# rows of 1000 m each, cropped to the band the ground occupies
	var w := 32
	var H: int = imgs[0].get_height()
	var top_row := clampi(int((24.0 - (hmax + 4.0)) / 0.25), 0, H - 1)
	var bot_row := clampi(int((24.0 - (hmin - 22.0)) / 0.25), top_row + 1, H)
	var rows := int(ceil(km))
	var per := 125
	var band := bot_row - top_row
	var big := Image.create(per * w, band * rows, false, Image.FORMAT_RGBA8)
	big.fill(Color(0.55, 0.68, 0.82))
	for k in n:
		var r := k / per
		var col := k % per
		var im: Image = imgs[k]
		var src := Rect2i(0, top_row, w, band)
		big.blend_rect(im, src, Vector2i(col * w, r * band))
	big.save_png(out)
	print("STRIP saved ", out, " ", big.get_size())
	quit()
