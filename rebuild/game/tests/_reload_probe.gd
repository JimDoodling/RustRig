extends SceneTree
## Dev probe: how long a long route takes to set off on, and to come back to after the map and the garage
## (Jim's 2026-12-11 8:33 PM report on Europe).
## xvfb-run -a godot --rendering-driver opengl3 --path rebuild/game -s tests/_reload_probe.gd

var _main: Node
var _frames := 0
var _t := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _mark(what: String) -> void:
	print("%6d ms  %s" % [Time.get_ticks_msec() - _t, what])
	_t = Time.get_ticks_msec()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = "user://probe_trip.json"
		_main.garage.save_path = "user://probe_rig.json"
		_main.rig.read(JsonFile.read(_main.STARTING_RIG))
	if _frames == 4:
		_t = Time.get_ticks_msec()
		_main.change_pack("europe")
		_mark("europe map")
		_main.book.rig_at = {}
		_main.book.job = {}
		print(_main.planner.lay_route([[-9.14, 38.72], [2.35, 48.85], [13.4, 52.5], [21.0, 52.2], [37.6, 55.75]]))
		_mark("route laid (%.0f km)" % _main.trip.route.length_km())
		var g := RouteGround.new(_main.planner.survey, _main.map, _main.rules)
		_mark("its ground laid out (%d fords left for later)" % g._unfilled.size())
		_main.drive_route()
		_mark("first drive set off")
	if _frames == 30:
		_t = Time.get_ticks_msec()
		_main.back_to_map()
		_mark("back to the map")
	if _frames == 34:
		_t = Time.get_ticks_msec()
		_main.open_garage()
		_mark("garage open")
	if _frames == 38:
		_t = Time.get_ticks_msec()
		_main.close_garage()
		_mark("garage closed")
	if _frames == 40:
		_t = Time.get_ticks_msec()
		_main.drive_route()
		_mark("second drive set off")
	if _frames == 60:
		return true
	return false
