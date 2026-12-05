extends SceneTree
## Dev probe: run the game, hold the pedals for a while and save a picture.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_shot.gd -- --out=/tmp/shot.png [--at=120] [--go=0.6] [--seconds=3] [--view=10] [--low] [--numbers]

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
		if _args.has("at"):
			_main.place_rig_at(float(_args["at"]))
		if _args.has("view"):
			_main.camera.view_height = float(_args["view"])
		if _args.has("low"):
			_main.driver.low_range = true
		if _args.has("numbers"):
			_main.telemetry.visible = true
		if _args.has("tuning"):
			_main.tuning.visible = true
		if _args.has("nohelp"):
			_main.help.visible = false
	if _frames > 30 and _args.has("go"):
		Input.action_press("go", float(_args["go"]))
	if _frames > 30 and _args.has("back"):
		Input.action_press("back", float(_args["back"]))
	if _frames == _target + 30:
		var bodies: PackedFloat64Array = _main.sim.rig_bodies()
		print("rig at %.2f m, height %.2f, pitch %.1f deg, speed %.1f km/h" % [bodies[0], bodies[1], rad_to_deg(bodies[2]), _main.sim.rig_readings()["speed"] * 3.6])
		root.get_texture().get_image().save_png(_args.get("out", "/tmp/shot.png"))
		return true
	return false
