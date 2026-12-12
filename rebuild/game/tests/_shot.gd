extends SceneTree
## Dev probe: run the game and save a picture. With no route it drives the test track; with one it lays the
## route on the map (and drives it, with --drive).
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_shot.gd -- --out=/tmp/shot.png
##   [--route=lon,lat,lon,lat,...] [--drive] [--km=120] [--look=lon,lat,zoom] [--grid]      the map, or a drive along a route from km
##   [--pack=north_america] [--map]      the continent (Australia if not said); --map: the map screen with no route laid
##   [--lists=country.json,sprites.json]      a plant list and a picture list to try out in place of the map's own
##   [--at=120] [--go=0.6] [--seconds=3] [--view=10] [--strip=3000] [--low] [--nohud] [--numbers] [--tuning] [--nohelp] [--shape=bumps,spacing,humps] [--varies=strength,bumps,over] [--mouse=x,y] [--hour=17.5] [--hold]      the drive
##   [--weather=4] the weather (Weather: 1 clear .. 4 rain, 5 storm, 6 snow, 7 fog)
##   [--date=12-20] [--water=0.5]   the trip's date (month-day): the seasons and the sun go by it; how wet the times are, in place of the season's
##   [--rig=file.json]        the rig to drive (as built or as bent), in place of the starting buggy
##   [--lamps] [--lights]     a light bar on the roof and a spotlight on the nose of the rig; the lamps switched on
##   [--winch=12] [--winchin] a winch on the nose, its rope made fast this many metres ahead; --winchin: winding in
##   [--carry=6,1]            a winch on the nose, its hook in the hand this far ahead of it and above it
##   [--foot=3] [--walk]      the driver gets out and stands this many metres along from the seat; --walk: still walking
##   [--work=1.5]             with --foot: the person breaks the ground a step ahead for this many seconds
##   [--dig] [--down=3]       with --foot: diggings round the person (a pit, a shaft with a tunnel, a heap); --down: stand them this deep in the shaft
##   [--obstacle=Washout]     the obstacle panel up on that one of the starter obstacles, and one of it put down ahead of the rig
##   [--nopanel]              with --obstacle: the panel put away again
##   [--draws]                with --obstacle: the mouse draws a zigzag across the panel's drawing, as a player's hand would
##   [--obstacles=60]         every shipped obstacle in use, one to about every so many metres
##   [--job=1] [--take] [--known=8] [--money=500]    with --route=lon,lat of a town: that job on its board is picked (counted from 0), and taken; the standing every town holds the driver in
##   [--knobs=1,-2,1,2,-1]    with --route: that waypoint (counted from 0) has knobs, km east and north for the leg coming in, then for the leg going out
##   [--bend=3,2]             on a drive: the route ahead is changed as the mouse would on the mini map, a waypoint made halfway on and moved so many km east and north
##   [--thrown=0.3,1,3]       on a drive: pictures that many seconds after the driver is thrown out (out_0.png, out_1.png ...); --belt=8: the belt holds to so many g
##   [--count=6] [--every=6]  as many pictures again before the last one, so many frames apart (out_before_N.png)
##   [--minimap=30,700]       the mini map shows so many km across, in a panel so many pixels square

var _args := {}
var _main: Node
var _frames := 0
var _target := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_target = int(float(_args.get("seconds", "2")) * 60.0)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 6 and _args.has("credits"):   # --credits: the Credits and licences screen over the map screen
		_main.planner.credits.bring_up()
	if _frames == 2:
		_main.save_path = "user://probe_trip.json"  # a probe leaves the player's trip alone
		_main.garage.save_path = "user://probe_rig.json"   # and their rig
		var built: Dictionary = JsonFile.read(_args.get("rig", _main.STARTING_RIG))   # --rig=file: drive that rig; else the buggy
		if _args.has("lamps"):   # where they sit on the buggy's roof tube and the top of its nose
			built["parts"].append_array([{ "part": "light_bar", "at": [0.9, 1.61] }, { "part": "spotlight", "at": [2.05, 0.77] }])
		if _args.has("winch") or _args.has("carry"):   # on the front of the buggy's nose
			built["parts"].append({ "part": "winch", "at": [2.15, 0.3] })
		_main.rig.read(built)
		Obstacles.shared().load_file("")   # the shipped obstacles, and nothing a probe does to them is kept
		Obstacles.shared().path = ""
		if _args.has("obstacles"):
			for kind in Obstacles.shared().kinds:
				kind["on"] = true
				kind["not_on"] = []
				kind["every_m"] = float(_args["obstacles"])
			Obstacles.shared().touch()
		_main.change_pack(_args.get("pack", _main.packs[0]))
		_main.book.job = {}   # a probe starts with an empty haulage book, and keeps its own
		_main.book.rig_at = {}   # and with a rig that has not been anywhere; --rig_at=lon,lat: it stands there, on the first continent
		if _args.has("rig_at"):
			_main.book.rig_at = { "pack": _main.packs[0], "lon": float(_args["rig_at"].split(",")[0]), "lat": float(_args["rig_at"].split(",")[1]) }
		_main.book.last = PackedStringArray()
		_main.book.money = int(_args.get("money", "0"))
		_main.book._points = {}
		if _args.has("water"):   # how wet the times are, drought (-1) to flood (1), for this picture only (not as the season)
			_main.rules.water = float(_args["water"])
			_main.rules.by_season = false
		if _args.has("date"):   # --date=12-20: the trip's date, month and day, for this picture only (the seasons and the sun go by it)
			var date: PackedStringArray = _args["date"].split("-")
			_main.trip.clock.day = DayClock.day_of(int(date[0]), int(date[1]))
		if _args.has("scale"):   # how many game metres a real km is driven as, for this picture only
			_main.rules.game_m_per_real_km = float(_args["scale"])
		if _args.has("heights"):   # how many times the map's heights the driven ground's are, for this picture only
			_main.rules.height_scale = float(_args["heights"])
			_main.planner._water.set_value_no_signal(_main.rules.water)
		if _args.has("lists"):
			Flora.trial = PackedStringArray(_args["lists"].split(","))
			Flora.forget()
		_main.trip.route.clear()
		_main.trip.at_km = 0.0
		if _args.has("route"):
			var numbers: PackedStringArray = _args["route"].split(",")
			for n in range(0, numbers.size(), 2):
				_main.trip.route.add(float(numbers[n]), float(numbers[n + 1]))
			if _args.has("knobs"):
				var knobs: PackedStringArray = _args["knobs"].split(",")
				_main.trip.route.set_knobs(int(knobs[0]), float(knobs[1]), float(knobs[2]), float(knobs[3]), float(knobs[4]))
			_main.trip.at_km = float(_args.get("km", "0"))
			_main.planner.show_trip()
			if _args.has("look"):
				var look: PackedStringArray = _args["look"].split(",")
				_main.planner._view.look_at_place(float(look[0]), float(look[1]), float(look[2]))
			if _args.has("grid"):   # the lines of latitude and longitude, for this picture only
				MapLayers.shared().grid = true
			if _args.has("known"):   # --known=8: every settlement holds the driver in the standing that many points give
				for town in _main.planner._towns.names:
					_main.book._points["%s|%s" % [_main.map.pack, town]] = float(_args["known"])
				_main.planner.show_trip()
			if _args.has("job"):   # --job=1: that job on the board where the rig is is picked (counted from 0); --take: and taken
				_main.planner._pick(int(_args["job"]))
				if _args.has("take"):
					_main.planner._take_job()
			if _args.has("garage"):   # --garage: the garage as it opens from there (with the load on the rig, if a job was taken)
				_main.open_garage()
			elif _args.has("drive"):
				_main.drive_route()
		elif _args.has("map"):
			_main.planner.show_trip()
			if _args.has("look"):
				var look: PackedStringArray = _args["look"].split(",")
				_main.planner._view.look_at_place(float(look[0]), float(look[1]), float(look[2]))
			if _args.has("nofine"):   # --nofine: the map without its finer picture, to compare
				_main.map._fine = null
			if _args.has("search"):   # --search=alice: typed in the map search, its list up
				_main.planner._search.text = _args["search"]
				_main.planner._search_typed(_args["search"])
		else:
			_main.drive_track()
		var driving: Driving = _main.driving
		if driving != null:
			if _args.has("dug"):   # --dug=5338,8: the rig has spun its wheels there for so many seconds, digging itself a hole
				var dug: PackedStringArray = _args["dug"].split(",")
				driving.place_rig_at(float(dug[0]))
				driving.sim.step_fixed(240)
				driving.sim.set_selector(RigSim.SELECT_DRIVE)
				driving.sim.set_drive(1.0, 0.0, false)
				driving.sim.step_fixed(120 * int(dug[1]))
				driving.sim.take_throws()
				driving.sim.take_breaks()   # what broke while digging is not what the picture is of
			if _args.has("at"):
				driving.place_rig_at(float(_args["at"]))
			if _args.has("view"):
				driving.camera.view_height = float(_args["view"])
			if _args.has("strip"):   # how many metres of ground the strip at the top shows, for this picture only
				driving.top_map._span = float(_args["strip"])
				driving.top_map._start_again()
			if _args.has("weather"):   # --weather=4: that weather (Weather.CLEAR 1 .. FOG 7), shown at once
				driving.set_weather(int(_args["weather"]), true)
			if _args.has("hour"):   # the time of day, held there
				driving.clock.hour = float(_args["hour"])
				driving.clock.day_minutes = 0.0
			if _args.has("low"):
				driving.driver.low_range = true
			if _args.has("crawl"):   # the range under low, for a rig whose transfer case has one
				driving.driver.low_range = true
				driving.driver.crawl_range = driving.driver.has_crawl_range
			if _args.has("lights"):
				driving.driver.lamps_on = true
			if _args.has("numbers"):
				driving.telemetry.visible = true
			if _args.has("tuning"):
				driving.show_tuning(true)
			if _args.has("nohelp"):
				driving.help.visible = false
			if _args.has("obstacle"):
				for kind in Obstacles.shared().kinds:
					if kind["name"] == _args["obstacle"]:
						driving.obstacle_panel.show_kind(kind)
				driving.obstacle_panel.put_ahead()
				driving.obstacle_box.visible = not _args.has("nopanel")
			if _args.has("shape"):  # retune the lie of every soil, as the tuning panel's last three sliders do
				var shape: PackedStringArray = _args["shape"].split(",")
				for soil in _main.soils.ids.size():
					for k in SoilTable.SHAPE.size():
						_main.soils.set_value(soil, SoilTable.SHAPE[k], float(shape[k]))
				driving.relay_ground()
			if _args.has("varies"):  # how far every soil's strength and its bumps vary (per cent), and over how many metres
				var varies: PackedStringArray = _args["varies"].split(",")
				for soil in _main.soils.ids.size():
					for k in 3:
						_main.soils.set_value(soil, [SoilTable.STRENGTH_VARIES, SoilTable.BUMPS_VARY, SoilTable.PATCH_LENGTH][k], float(varies[k]))
				driving.relay_ground()
	if _frames == 30 and _main.driving != null and _args.has("minimap"):
		var wanted: PackedStringArray = _args["minimap"].split(",")
		_main.driving.mini_map_panel.move_to(root.get_visible_rect().size - Vector2(float(wanted[1]), float(wanted[1])) - Vector2(12.0, 12.0))
		_main.driving.mini_map_panel.resize_to(Vector2(float(wanted[1]), float(wanted[1])))
		_main.driving.mini_map._show_km(float(wanted[0]))
	if _frames == 40 and _main.driving != null and _args.has("bend"):
		var by: PackedStringArray = _args["bend"].split(",")
		var change: Dictionary = _main.driving.route_to_change()
		var changed: Route = change["route"]
		var fixed: int = change["fixed"]
		var made := changed.split(fixed, minf(0.5 * changed.leg_length_km(fixed), float(_args.get("bendat", "1e9"))))   # (--bendat=40: that many km on, not halfway)
		var to := Route.off_from(changed.lons[made], changed.lats[made], float(by[0]), float(by[1]))
		changed.move(made, to[0], to[1])
		var smooth := changed.smooth_knobs(made)
		changed.set_knobs(made, smooth[0], smooth[1], smooth[2], smooth[3])
		var before := changed.place_on_leg(fixed - 1, changed.leg_length_km(fixed - 1) - 0.02)
		var heading := Route.off_km(before[0], before[1], changed.lons[fixed], changed.lats[fixed])
		var lead := Vector2(heading[0], heading[1]).normalized() * MapData.distance_km(changed.lons[fixed], changed.lats[fixed], to[0], to[1]) / 3.0
		changed.set_knobs(fixed, 0.0, 0.0, lead.x, lead.y)
		var took := Time.get_ticks_msec()
		print("route changed: %s in %d ms, %d waypoints, %.2f km" % [_main.driving.change_route(change), Time.get_ticks_msec() - took, changed.waypoints(), changed.length_km()])
		_main.driving.mini_map.editing.chosen = made
	if _frames == _target + 20 and _args.has("mouse"):  # rest the mouse somewhere, to show what it brings up
		var at: PackedStringArray = _args["mouse"].split(",")
		var event := InputEventMouseMotion.new()
		event.position = root.get_final_transform().basis_xform(Vector2(float(at[0]), float(at[1])))
		event.global_position = event.position
		Input.parse_input_event(event)
	if _frames == _target + 30 and _args.has("foot") and _main.driving != null and _main.driving.step_out():
		var person: Walker = _main.driving.on_foot.walker
		person.stand_at(_main.driving.front, person.x + float(_args["foot"]))
		_target += 150  # time for the view to move in
		if _args.has("dig"):
			_dig_round(_main.driving.front, person)
		if _args.has("work"):   # at work with the pick on the ground a step ahead
			var on_foot: OnFoot = _main.driving.on_foot
			on_foot.aim_with_mouse = false
			on_foot.aim_x = person.x + 0.9
			on_foot.aim_y = person.y - 0.1
			on_foot.digging = true
			_target -= 150 - int(float(_args["work"]) * 60.0)
		if _args.has("walk"):
			Input.action_press("foot_right")
	if _frames == 40 and _main.driving != null and (_args.has("winch") or _args.has("carry")):
		var winching: Winching = _main.driving.winching
		winching.use_mouse = false
		print("took the hook: '%s'" % winching.take())
		if _args.has("winch"):
			print("made fast: %s" % winching.let_go(winching.hook_place().x + float(_args["winch"])))
			if _args.has("winchin"):
				Input.action_press("winch_in")
		else:
			var by: PackedStringArray = _args["carry"].split(",")
			winching.carried = winching.hook_place() + Vector2(float(by[0]), float(by[1]))
	if _args.has("draws") and _main.driving != null and _frames >= _target and _frames <= _target + 24:
		# real mouse events, through the window: down at the left of the drawing, across it in a zigzag, up at the right
		var paper: Rect2 = _main.driving.obstacle_panel.canvas.get_global_rect()
		var across := float(_frames - _target) / 24.0
		var at := paper.position + Vector2(paper.size.x * lerpf(0.15, 0.85, across), paper.size.y * (0.3 if (_frames - _target) % 8 < 4 else 0.7))
		var event: InputEventMouse = InputEventMouseMotion.new()
		if _frames == _target or _frames == _target + 24:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = _frames == _target
		else:
			event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = root.get_final_transform().basis_xform(at)
		event.global_position = event.position
		Input.parse_input_event(event)
	if _args.has("thrown") and _main.driving != null:
		var driving: Driving = _main.driving
		if _frames == 3 and _args.has("belt"):
			driving.damage.set_belt(float(_args["belt"]))
		if driving.on_foot.limp and not _args.has("_thrown_frame"):
			_args["_thrown_frame"] = _frames
			print("thrown at %.1f g, x %.1f" % [driving.thrown_at, driving.position_x()])
		if _args.has("_thrown_frame") and _args.has("debug_rest") and _frames % 15 == 0 and driving.on_foot.limp:
			var b: Ragdoll = driving.on_foot.body
			print("t %.2f still %.2f touched %s hips %s v %s fast %.3f rig %s" % [b.limp_for, b.still_for, b.touched, b.hips(), b.speed(1.0/60.0), b.last_fastest, driving.sim.rig_bodies().slice(0,3)])
		if _args.has("_thrown_frame"):
			var snaps: PackedStringArray = _args["thrown"].split(",")
			for n in snaps.size():
				var lying: bool = snaps[n] == "rest" and driving.on_foot.limp and driving.on_foot.body.still_for > 0.8 and not _args.has("_rest_%d" % n)
				if lying:
					_args["_rest_%d" % n] = true
				if lying or (snaps[n] != "rest" and _frames == _args["_thrown_frame"] + int(float(snaps[n]) * 60.0)):
					root.get_texture().get_image().save_png(_args.get("out", "/tmp/shot.png").get_basename() + "_%d.png" % n)
					print("picture %d: limp %s, hips at %s" % [n, driving.on_foot.limp, driving.on_foot.body.hips() if driving.on_foot.limp else Vector2(driving.on_foot.walker.x, driving.on_foot.walker.y)])
					if n == snaps.size() - 1:
						return true
		if _frames > 60 * 60:
			print("never thrown")
			return true
	if _frames > 30 and _args.has("go") and not _args.has("foot"):
		if _args.has("stop") and _frames > int(float(_args["stop"]) * 60.0):   # --stop=3: pull up after that many seconds
			Input.action_release("go")
			Input.action_press("handbrake")
		else:
			Input.action_press("go", float(_args["go"]))
	if _frames > 2 and _args.has("hold"):   # the handbrake, so the rig stands where it was put
		Input.action_press("handbrake")
	if _frames > 30 and _args.has("back"):
		Input.action_press("back", float(_args["back"]))
	if _args.has("count") and _frames >= _target + 30 - int(_args["count"]) * int(_args.get("every", "6")) and _frames < _target + 30 \
			and (_target + 30 - _frames) % int(_args.get("every", "6")) == 0:   # --count=6 [--every=6]: as many pictures before the last, so many frames apart
		root.get_texture().get_image().save_png(_args.get("out", "/tmp/shot.png").get_basename() + "_before_%d.png" % ((_target + 30 - _frames) / int(_args.get("every", "6"))))
	if _frames == _target + 28 and _args.has("nohud"):   # --nohud: the screen's panels hidden, so the rig shows whole
		for n: Node in _main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	if _frames == _target + 30:
		if _main.driving != null:
			var bodies: PackedFloat64Array = _main.driving.sim.rig_bodies()
			print("rig at %.2f m, height %.2f, pitch %.1f deg, speed %.1f km/h" % [bodies[0], bodies[1], rad_to_deg(bodies[2]), _main.driving.sim.rig_readings()["speed"] * 3.6])
			print("%d plants, rocks and mounds standing" % _main.driving.backdrop.standing())
			var held := 0.0
			for layer: MapSheets in _main.map.layers():
				held += layer.held_mb()
			print("%s: %.0f MB of map sheets held (heights, surfaces, land); %.0f MB of memory in use in all" % [_main.map.name, held, OS.get_static_memory_usage() / 1048576.0])
			if _args.has("columns"):   # --columns: the ground's columns behind the rig, top and soils
				var per := RigSim.chunk_columns()
				var cw := RigSim.column_width()
				var first := int((bodies[0] - 6.0) / cw)
				for i in range(first, first + 60):
					var chunk := floori(float(i) / per)
					var px: Dictionary = _main.driving.sim.chunk_pixels(chunk)
					if px.is_empty():
						continue
					var f: PackedFloat32Array = (px["data"] as PackedByteArray).to_float32_array()
					var k := i - chunk * per
					var w: int = px["width"]
					var line := "col %d x %.2f top %.3f :" % [i, i * cw, f[k * 4] + px["base"]]
					for l in px["height"]:
						var at: int = (l * w + k) * 4
						if f[at] < -1e5:
							break
						line += " [%d %.3f s%.3f]" % [int(f[at + 1]), f[at] + px["base"], f[at + 2]]
					print(line)
			if _args.has("plants") and _main.driving.backdrop._scatter != null:
				print(_main.driving.backdrop._scatter.standing_by_band())
				print("view %.1f m, x %.1f" % [_main.driving.camera.view_metres(), _main.driving.camera.centre_x()])
		root.get_texture().get_image().save_png(_args.get("out", "/tmp/shot.png"))
		if _args.has("count"):   # --count: how many plant pictures and batches the land behind draws (for measuring)
			var batches := 0
			var shown := 0
			for one in root.find_children("*", "MultiMeshInstance2D", true, false):
				var mm := (one as MultiMeshInstance2D).multimesh
				if (one as CanvasItem).is_visible_in_tree() and mm != null:
					batches += 1
					shown += mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			print("COUNT batches=%d pictures=%d" % [batches, shown])
		return true
	return false


# Diggings to look at: a wide pit ahead of the person, a shaft behind them with a tunnel off its foot, and
# the dirt from a few cells heaped beside the pit.
func _dig_round(front: FrontGround, person: Walker) -> void:
	var diggings := front.diggings
	var at := Diggings.cell_at(person.x, front.surface(person.x))
	_dig_out(diggings, Vector2i(at.x + 8, at.y - 6), Vector2i(at.x + 23, at.y + 1))
	_dig_out(diggings, Vector2i(at.x - 14, at.y - 22), Vector2i(at.x - 10, at.y + 1))
	_dig_out(diggings, Vector2i(at.x - 40, at.y - 22), Vector2i(at.x - 15, at.y - 13))
	var soil := diggings.soil(Vector2i(at.x, at.y - 3))
	for k in 40:
		diggings.put(Vector2i(at.x + 30, at.y + 20), soil)
		while diggings.settle() > 0 or diggings.restless():
			pass
	if _args.has("down"):
		person.stand_at(front, Diggings.middle(at.x - 12))
	else:
		person.stand_at(front, person.x)


func _dig_out(diggings: Diggings, first: Vector2i, last: Vector2i) -> void:
	for row in range(last.y, first.y - 1, -1):
		for column in range(first.x, last.x + 1):
			diggings.dig(Vector2i(column, row))
			diggings.take(Vector2i(column, row))
		while diggings.settle() > 0 or diggings.restless():
			pass
