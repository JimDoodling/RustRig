extends SceneTree
## Test: the world globe and creative drive. The globe finds the map a place is on (the smallest box, so
## Hawaii over North America), turns a place to its middle and back from the screen, opens a map when one
## is clicked, and comes up when the wheel rolls out past a whole map. Creative drive makes routes of the
## wished length, the same again from the same seed, a round trip that ends where it starts, routes in the
## wished country, and lays one as the trip with the rig at its start.
## godot --headless --path rebuild/game -s tests/globe_check.gd      (exit code 0 = all passed)

const LAYERS := "user://globe_check_map_layers.json"

var _failed := 0
var _frames := 0
var _planner: RoutePlanner
var _map: MapData
var _rules: RouteRules
var _trip := Trip.new()
var _book := HaulageBook.new()
var _soils: SoilTable


func _initialize() -> void:
	MapLayers.save_path = LAYERS
	_soils = SoilTable.load_file("res://data/soils.json")
	_soils.load_tuning("res://data/soil_tuning.json")
	_map = MapData.load_pack("australia")
	_rules = RouteRules.load_file("res://data/route_ground.json", _soils)
	_planner = RoutePlanner.new()
	_planner.size = Vector2(1920.0, 1080.0)
	var haulage := Haulage.load_file("res://data/haulage.json")
	_planner.setup(_map, _rules, _soils, _trip, "user://globe_check_scale.json", MapData.packs(), haulage, _book)
	_planner.pack_requested.connect(_change_pack)
	root.add_child(_planner)


func _change_pack(to: String) -> void:
	_map = MapData.load_pack(to)
	_rules = RouteRules.load_file("res://data/route_ground.json", _soils, _map.beside("ground.json"))
	_soils.use_looks(_rules.looks)
	_trip = Trip.new()
	_planner.change_map(_map, _rules, _trip, "user://globe_check_scale_%s.json" % to)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		_globe_finds_maps()
		_globe_turns()
		_wheel_out_brings_the_globe()
	if _frames == 5:
		_a_click_opens_a_map()
	if _frames == 7:
		_expeditions()
		print("globe_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
	return false


func _globe_finds_maps() -> void:
	var globe := _planner._globe
	_check(globe.pack_at(133.9, -23.7) == "australia", "Alice Springs is on the Australia map")
	_check(globe.pack_at(-155.5, 19.6) == "hawaii", "Hawaii's own map wins over North America's bigger box")
	_check(globe.pack_at(-105.0, 40.0) == "north_america", "Colorado is on the North America map")
	_check(globe.pack_at(-30.0, 72.0) == "", "Greenland's ice cap is on no map yet")
	_check(globe._world != null, "the world picture is there to wrap round the globe")


func _globe_turns() -> void:
	var globe := _planner._globe
	globe.size = Vector2(1920.0, 1080.0)
	globe.look_at_place(10.0, 45.0)
	var middle := globe.on_screen(10.0, 45.0)
	_check(Vector2(middle.x, middle.y).distance_to(globe.size * 0.5) < 0.5 and middle.z > 0.99, "the place looked at is in the middle of the globe")
	var back := globe.on_screen(-170.0, -45.0)
	_check(back.z < 0.0, "the far side of the world is out of sight")
	var point := globe.on_screen(30.0, 50.0)
	var found := globe.place_at(Vector2(point.x, point.y))
	_check(absf(found[0] - 30.0) < 0.01 and absf(found[1] - 50.0) < 0.01, "a point on screen is read back as the place drawn there (%s)" % found)
	_check(globe.place_at(Vector2(5.0, 5.0)).is_empty(), "the corner of the screen is off the globe")


func _wheel_out_brings_the_globe() -> void:
	var view := _planner._view
	view.look_at_place(133.9, -23.7, 1.0)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = Vector2(960.0, 540.0)
	view._gui_input(wheel)
	_check(_planner.globe_shown(), "rolling out past the whole map brings up the globe")
	_planner.show_globe(false)
	_check(not _planner.globe_shown() and view.visible, "and the flat map comes back")
	_planner.show_globe(true)


func _a_click_opens_a_map() -> void:
	var globe := _planner._globe
	globe.look_at_place(172.5, -43.5)   # the South Island of New Zealand
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = globe.size * 0.5
	click.pressed = true
	globe._gui_input(click)
	click = click.duplicate()
	click.pressed = false
	globe._gui_input(click)
	_check(_map.pack == "new_zealand", "a click on New Zealand on the globe opens the New Zealand map")
	_check(not _planner.globe_shown(), "and the globe makes way for it")
	var at := _planner._view.centre_place()
	_check(absf(at[0] - 172.5) < 0.05 and absf(at[1] + 43.5) < 0.05, "looking at the place clicked")


func _expeditions() -> void:
	_change_pack("australia")
	var maker := ExpeditionMaker.new()
	maker.length_km = 60.0
	maker.area = "map"
	maker.seed = 4242
	var made := maker.make(_map, _rules, PackedFloat64Array())
	_check(made["ok"], "an expedition is made on Australia: %s" % made["said"])
	var real_km := maker.length_km * 1000.0 / _rules.game_m_per_real_km
	var length := _length(made["points"])
	_check(absf(length - real_km) < real_km * 0.02, "it is as long as wished (%.1f real km, %.1f wished)" % [length, real_km])
	var again := maker.make(_map, _rules, PackedFloat64Array())
	_check(again["points"] == made["points"], "the same seed makes the same expedition")
	maker.seed = 4243
	var other := maker.make(_map, _rules, PackedFloat64Array())
	_check(other["points"] != made["points"], "another seed makes another")
	maker.round_trip = true
	var loop := maker.make(_map, _rules, PackedFloat64Array())
	_check(loop["ok"] and loop["points"][0] == loop["points"][loop["points"].size() - 1], "a round trip ends where it starts")
	maker.round_trip = false
	maker.biome = "dunes"
	var sand := maker.make(_map, _rules, PackedFloat64Array())
	maker.biome = "forest"
	var trees := maker.make(_map, _rules, PackedFloat64Array())
	print("   dunes: %s\n   forest: %s" % [sand["said"], trees["said"]])
	_check(sand["ok"] and _share(sand["points"], "dunes") > 0.25, "wished for dunes, the route is in the dunes (%d%%)" % roundi(_share(sand["points"], "dunes") * 100.0))
	_check(trees["ok"] and _tree(trees["points"]) > 0.3, "wished for forest, the route is in forest (%d%% trees)" % roundi(_tree(trees["points"]) * 100.0))
	maker.biome = "any"
	maker.area = "view"
	maker.area_km = 150.0
	maker.length_km = 15.0
	var near := maker.make(_map, _rules, PackedFloat64Array([133.9, -23.7]))
	var furthest := 0.0
	for point: Array in near["points"]:
		furthest = maxf(furthest, MapData.distance_km(point[0], point[1], 133.9, -23.7))
	_check(near["ok"] and furthest <= 150.0, "a route wished near Alice Springs keeps within 150 km of it (%d km)" % roundi(furthest))
	# laid by the map screen as the trip, the rig put at its start
	_planner.creative.maker.take({ "length_km": 30.0, "area": "map", "biome": "any", "seed": 777 })
	_planner.make_expedition(_planner.creative.maker)
	_check(_trip.route.waypoints() >= 2 and _planner.why_no_drive() == "", "the expedition is laid as the trip, ready to drive (%s)" % _planner.why_no_drive())
	var start := _trip.route.place_at(0.0)
	_check(not _book.rig_at.is_empty() and absf(float(_book.rig_at["lon"]) - start[0]) < 1e-6, "the rig is put at its start")
	_planner.creative.maker.take({ "area": "world", "biome": "snow", "seed": 31 })
	_planner.make_expedition(_planner.creative.maker)
	print("   world, snow: %s" % _planner.creative._said.text)
	_check(_map.pack in ["antarctic_peninsula", "ross_sea", "siberia", "north_america", "europe"], "a snow expedition anywhere in the world goes to a snowy map (%s)" % _map.pack)


func _length(points: Array) -> float:
	var km := 0.0
	for n in range(1, points.size()):
		km += MapData.distance_km(points[n - 1][0], points[n - 1][1], points[n][0], points[n][1])
	return km


func _along(points: Array, looks: int) -> Array:
	var out := []
	for n in range(0, points.size() - 1):
		for s in looks:
			var t := float(s) / looks
			out.append([lerpf(points[n][0], points[n + 1][0], t), lerpf(points[n][1], points[n + 1][1], t)])
	return out


func _share(points: Array, surface: String) -> float:
	var on := 0
	var places := _along(points, 20)
	for place: Array in places:
		if _map.surface_names[_map.surface_at(place[0], place[1])] == surface:
			on += 1
	return float(on) / places.size()


func _tree(points: Array) -> float:
	var cover := PackedFloat32Array()
	cover.resize(FloraMap.READINGS)
	var sum := 0.0
	var places := _along(points, 20)
	for place: Array in places:
		_map.country().read(place[0], place[1], cover)
		sum += cover[FloraMap.TREE]
	return sum / places.size()


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
