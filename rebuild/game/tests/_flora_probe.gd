extends SceneTree
## Probe: what the flora says stands at some places, and how long a cell takes. Not a test.


func _init() -> void:
	var soils := SoilTable.load_file("res://data/soils.json")
	soils.load_tuning("res://data/soil_tuning.json")
	var map := MapData.load_file("res://data/maps/australia.json")
	var rules := RouteRules.load_file("res://data/route_ground.json", soils)
	var t := Time.get_ticks_msec()
	var flora := Flora.shared(map, "res://data/maps/australia.json")
	print("flora read in %d ms: %s" % [Time.get_ticks_msec() - t, flora])
	if flora == null:
		quit(1)
		return
	var into := PackedFloat32Array()
	into.resize(Flora.LOOK_ROOM)
	for place: Array in [["Alice", 133.6, -23.95], ["Kakadu", 132.9, -12.5], ["Snowy", 148.3, -36.4], ["Nullarbor", 129.0, -31.0], ["Simpson", 137.5, -25.5],
			["Perth hills", 116.2, -32.0], ["Wheatbelt", 117.5, -31.5], ["SW Tas", 146.0, -42.9], ["Daintree", 145.4, -16.2], ["Broome", 122.3, -17.9], ["sea", 120.0, -40.0]]:
		var stand := flora.look(place[1], place[2], into)
		print("%s: %s  per ha tree %.0f shrub %.0f ground %.0f thing %.0f" % [place[0], flora.stand_names[stand] if stand >= 0 else "nothing", into[0] * 1e4, into[1] * 1e4, into[2] * 1e4, into[3] * 1e4])
	var route := Route.new()
	var args := OS.get_cmdline_user_args()
	var numbers := args[0].split(",") if args.size() > 0 else PackedStringArray(["132.6", "-23.95", "134.6", "-23.95"])
	for n in range(0, numbers.size(), 2):
		route.add(float(numbers[n]), float(numbers[n + 1]))
	var ground := RouteGround.new(RouteSurvey.new(route, map), map, rules)
	var land := ground.beside()
	var outs := PackedFloat64Array([0.0])
	var farthest := land.out_at(120.0)
	for n in 48:
		outs.append(4.0 * pow(farthest / 4.0, n / 47.0))
	var field := ScatterField.new(land, flora, outs, 1080.0 * 1.207, 12.07)
	var x := ground.x_at(float(args[1]) if args.size() > 1 else 100.0)
	var total := 0
	t = Time.get_ticks_usec()
	for band in range(1, outs.size()):
		if not field.band_shows(band):
			print("band %d shows nothing" % band)
			continue
		var index := floori(x / field.widths[band])
		var rows := field.cell(band, index)
		total += rows.size() / ScatterField.ROW
		if band % 3 == 1:
			var site := land.place(x, outs[band])
			var stand := flora.look(site[0], site[1], into)
			print("  %s, per ha: tree %.0f shrub %.0f ground %.0f thing %.0f" % [flora.stand_names[stand] if stand >= 0 else "nothing", into[0] * 1e4, into[1] * 1e4, into[2] * 1e4, into[3] * 1e4])
			print("band %d: out %.0f to %.0f m, cells %.0f m wide: %d standing" % [band, outs[band - 1], outs[band], field.widths[band], rows.size() / ScatterField.ROW])
	var view := 14.0
	var eye := view * 1.207
	var half := 0.5 * view * 16.0 / 9.0
	var all := 0
	for band in range(1, outs.size()):
		if not field.band_shows(band):
			continue
		var reach := half * (eye + outs[band]) / eye * 1.3 + 30.0
		var here := 0
		var worst := 0
		var worst_at := 0
		for index in range(floori((x - reach) / field.widths[band]), floori((x + reach) / field.widths[band]) + 1):
			var count := field.cell(band, index).size() / ScatterField.ROW
			here += count
			if count > worst:
				worst = count
				worst_at = index
		all += here
		if here > 3000:
			print("band %d (out %.0f m): %d in view, the fullest cell (%d) has %d" % [band, outs[band], here, worst_at, worst])
	print("%d in view in all" % all)
	var jobs: Array = []
	for band in range(1, outs.size()):
		var reach := half * (eye + outs[band]) / eye * 1.3 + 30.0
		for index in range(floori((x - reach) / field.widths[band]), floori((x + reach) / field.widths[band]) + 1):
			jobs.append([band, index])
	t = Time.get_ticks_usec()
	for job: Array in jobs:
		field.cell(job[0], job[1])
	var alone := (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	var group := WorkerThreadPool.add_group_task(func(n: int) -> void: field.cell(jobs[n][0], jobs[n][1]), jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	print("%d cells: %.0f ms on one thread, %.0f ms shared out" % [jobs.size(), alone, (Time.get_ticks_usec() - t) / 1000.0])
	print("%d standing in one cell of every band, %.1f ms" % [total, (Time.get_ticks_usec() - t) / 1000.0])
	quit(0)
