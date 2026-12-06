extends SceneTree
## Dev probe: run the game and save a picture. With no route it drives the test track; with one it lays the
## route on the map (and drives it, with --drive).
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_shot.gd -- --out=/tmp/shot.png
##   [--route=lon,lat,lon,lat,...] [--drive] [--km=120] [--look=lon,lat,zoom]      the map, or a drive along a route from km
##   [--at=120] [--go=0.6] [--seconds=3] [--view=10] [--low] [--numbers] [--tuning] [--nohelp] [--shape=bumps,spacing,humps] [--mouse=x,y]      the drive
##   [--foot=3] [--walk]      the driver gets out and stands this many metres along from the seat; --walk: still walking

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
	if _frames == 2:
		_main.save_path = "user://probe_trip.json"  # a probe leaves the player's trip alone
		_main.trip.route.clear()
		_main.trip.at_km = 0.0
		if _args.has("route"):
			var numbers: PackedStringArray = _args["route"].split(",")
			for n in range(0, numbers.size(), 2):
				_main.trip.route.add(float(numbers[n]), float(numbers[n + 1]))
			_main.trip.at_km = float(_args.get("km", "0"))
			_main.planner.show_trip()
			if _args.has("look"):
				var look: PackedStringArray = _args["look"].split(",")
				_main.planner._view.look_at_place(float(look[0]), float(look[1]), float(look[2]))
			if _args.has("drive"):
				_main.drive_route()
		else:
			_main.drive_track()
		var driving: Driving = _main.driving
		if driving != null:
			if _args.has("at"):
				driving.place_rig_at(float(_args["at"]))
			if _args.has("view"):
				driving.camera.view_height = float(_args["view"])
			if _args.has("low"):
				driving.driver.low_range = true
			if _args.has("numbers"):
				driving.telemetry.visible = true
			if _args.has("tuning"):
				driving.tuning.visible = true
			if _args.has("nohelp"):
				driving.help.visible = false
			if _args.has("shape"):  # retune the lie of every soil, as the tuning panel's last three sliders do
				var shape: PackedStringArray = _args["shape"].split(",")
				for soil in _main.soils.ids.size():
					for k in SoilTable.SHAPE.size():
						_main.soils.set_value(soil, SoilTable.SHAPE[k], float(shape[k]))
				driving.relay_ground()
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
		if _args.has("walk"):
			Input.action_press("foot_right")
	if _frames > 30 and _args.has("go") and not _args.has("foot"):
		Input.action_press("go", float(_args["go"]))
	if _frames > 30 and _args.has("back"):
		Input.action_press("back", float(_args["back"]))
	if _frames == _target + 30:
		if _main.driving != null:
			var bodies: PackedFloat64Array = _main.driving.sim.rig_bodies()
			print("rig at %.2f m, height %.2f, pitch %.1f deg, speed %.1f km/h" % [bodies[0], bodies[1], rad_to_deg(bodies[2]), _main.driving.sim.rig_readings()["speed"] * 3.6])
		root.get_texture().get_image().save_png(_args.get("out", "/tmp/shot.png"))
		return true
	return false
