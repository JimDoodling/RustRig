extends SceneTree
## Dev probe: open the garage, optionally build a small rig with the tools the way a player would, and save
## pictures. xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_garage_shot.gd -- --out=/tmp/garage
##   [--build]   clear the floor and build a rig click by click (pictures after each tool)
##   [--tool=N]  the tool in hand for the first picture (0 frame, 1 wheels, 2 parts, 3 driveline)
##   [--engine=id] [--upgrades=id,id] [--paint=hex [--all]] [--wear=0..1] [--rim-paint=hex] [--rim-wear=0..1] [--rust=0..1] [--tyre=id] [--rim=id] [--rear-tyre=id] [--coilover=id]   the starting rig with these swapped in
##   [--carry=N] [--click]   pick the Nth part of the list with the real mouse and drag it onto the rig (or click, move, click)
##   [--drive] [--seconds=4] [--go=0.7]   then take it for a test drive and take a picture of that too

var _args := {}
var _main: Node
var _frames := 0
var _carry_from := Vector2.ZERO


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	var garage: Garage = _main.garage
	if _frames == 2:
		_main.save_path = "user://probe_trip.json"
		garage.save_path = "user://probe_rig.json"   # a probe leaves the player's rig alone
		var built: Dictionary = JsonFile.read(_main.STARTING_RIG)
		for part: Dictionary in built["parts"]:
			if _args.has("engine") and _main.catalog.part(part["part"]).has("engine"):
				part["part"] = _args["engine"]
			if _args.has("upgrades") and _main.catalog.part(part["part"]).has("engine"):
				part["upgrades"] = Array(_args["upgrades"].split(","))
			if _args.has("paint") and (_main.catalog.part(part["part"]).has("engine") or _args.has("all")):
				part["paint"] = _args["paint"]
			if _args.has("wear"):
				part["wear"] = float(_args["wear"])
		if _args.has("rust"):
			built["rust"] = float(_args["rust"])
		for station: Dictionary in built["stations"]:
			station["tyre"] = _args.get("tyre", station["tyre"])
			if _args.has("rim-paint"):
				station["rim_paint"] = _args["rim-paint"]
			if _args.has("rim-wear"):
				station["rim_wear"] = float(_args["rim-wear"])
			if _args.has("rim"):
				station["rim"] = _args["rim"]
			station["coilover"] = _args.get("coilover", station["coilover"])
		if _args.has("rear-tyre"):
			built["stations"][0]["tyre"] = _args["rear-tyre"]
		_main.rig.read(built)
		_main.open_garage()
		garage.take_up(int(_args.get("tool", "0")))
		if _args.has("select"):  # the first wheels, or with the parts tool the engine
			var at: Vector2 = _main.rig.stations[0]["hub"]
			for part in _main.rig.parts:
				if int(_args.get("tool", "0")) == 2 and _main.catalog.part(part["part"]).has("engine"):
					at = part["at"]
			_click(garage, at)
	if _frames == 6:
		_shoot("start")
	if _args.has("carry"):  # with the real mouse: press a part in the list, carry it over the rig, let go
		if _frames == 8:
			garage.take_up(2)
		if _frames == 10:
			var pick: Button = garage._tool_panel.get_child(int(_args["carry"]))
			_carry_from = pick.get_global_rect().get_center()
			_mouse(_carry_from, MOUSE_BUTTON_LEFT, true)
			if _args.has("click"):
				_mouse(_carry_from, MOUSE_BUTTON_LEFT, false)
		if _frames == 13:
			_move(_carry_from, Vector2(330.0, 420.0), _args.has("click"))
		if _frames == 16:
			_shoot("carry_over_panel")
			_move(Vector2(330.0, 420.0), Vector2(1150.0, 300.0), _args.has("click"))
		if _frames == 19:
			_shoot("carry_over_rig")
			print("carrying: '%s', parts on the rig: %d" % [garage.in_hand._carrying, _main.rig.parts.size()])
			if _args.has("click"):
				_mouse(Vector2(1150.0, 300.0), MOUSE_BUTTON_LEFT, true)
			_mouse(Vector2(1150.0, 300.0), MOUSE_BUTTON_LEFT, false)
		if _frames == 22:
			_shoot("put_down")
			print("after letting go: carrying '%s', parts on the rig: %d, last at %s" % [garage.in_hand._carrying, _main.rig.parts.size(), _main.rig.parts[-1]["at"]])
	if _args.has("build"):
		if _frames == 8:
			garage._clear()
			garage.take_up(0)
			for point: Vector2 in [Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.5, 0.8), Vector2(0.3, 1.4), Vector2(-1.5, 0.85), Vector2(-1.3, 0.0)]:
				_click(garage, point)
			garage.in_hand.cancel()
			_click(garage, Vector2(1.3, 0.0))
			_click(garage, Vector2(2.0, 0.35))
			_click(garage, Vector2(1.5, 0.8))
			garage.in_hand.cancel()
			garage.view.look_at_rig(_main.rig, 470.0)
			garage.in_hand.hover(Vector2(0.0, 0.7))
		if _frames == 12:
			_shoot("frame")
			garage.take_up(1)
			for point: Vector2 in [Vector2(-1.75, -0.1), Vector2(-0.7, 0.0), Vector2(-1.5, 0.85)]:
				_click(garage, point)
			_click(garage, Vector2(1.9, -0.1))
			_click(garage, Vector2(0.9, 0.0))
			garage.in_hand.hover(Vector2(1.52, 0.7))
		if _frames == 16:
			_shoot("wheels")
			_click(garage, Vector2(1.5, 0.8))
			garage.take_up(2)
			garage.in_hand.pick_up("bbv8_74")
			garage.in_hand.turn_round()
			_click(garage, Vector2(-0.55, 0.42))
			garage.in_hand.pick_up("cockpit")
			_click(garage, Vector2(0.75, 0.42))
			garage.in_hand.pick_up("fuel_cell_60")
			garage.in_hand.hover(Vector2(0.2, 1.9))
		if _frames == 20:
			_shoot("parts")
			_click(garage, Vector2(0.2, 1.9))
			garage.take_up(3)
			_click(garage, Vector2(-1.75, -0.1))
			_click(garage, Vector2(-0.5, 0.4))
			_click(garage, Vector2(0.6, 0.0))
			garage.in_hand.hover(Vector2(1.6, 0.1))
		if _frames == 24:
			_shoot("driveline")
			_click(garage, Vector2(1.9, -0.1))
			garage.in_hand.cancel()
			garage.take_up(1)
			_click(garage, Vector2(-1.75, -0.1))
			garage.view.look_at_rig(_main.rig, 470.0)
		if _frames == 28:
			_shoot("built")
			print("\n".join(garage.check.problems()))
			print(garage._numbers.text)
	if _frames == 30 and _args.has("drive"):
		garage._leave(garage.test_drive_requested)
		_main.driving.help.visible = false
		Input.action_press("go", float(_args.get("go", "0.7")))
	if _frames == 30 + _drive_frames() and _args.has("drive"):
		_shoot("drive")
		var bodies: PackedFloat64Array = _main.driving.sim.rig_bodies()
		print("rig at %.2f m, pitch %.1f deg, speed %.1f km/h" % [bodies[0], rad_to_deg(bodies[2]), _main.driving.sim.rig_readings()["speed"] * 3.6])
	return _frames > (30 + _drive_frames() + 2 if _args.has("drive") else 32)


func _drive_frames() -> int:
	return int(float(_args.get("seconds", "4")) * 60.0)


func _click(garage: Garage, at: Vector2) -> void:
	garage.in_hand.press(at)
	garage.in_hand.release(at)


func _mouse(at: Vector2, button: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.global_position = at
	event.pressed = down
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)


func _move(from: Vector2, to: Vector2, button_up: bool) -> void:
	for step in 4:
		var event := InputEventMouseMotion.new()
		event.position = from.lerp(to, (step + 1) / 4.0)
		event.global_position = event.position
		event.relative = (to - from) / 4.0
		event.button_mask = 0 if button_up else MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(event)
		Input.warp_mouse(event.position)


func _shoot(name: String) -> void:
	root.get_texture().get_image().save_png("%s_%s.png" % [_args.get("out", "/tmp/garage"), name])
