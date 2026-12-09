extends SceneTree
## Dev probe: open the garage, optionally build a small rig with the tools the way a player would, and save
## pictures. xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_garage_shot.gd -- --out=/tmp/garage
##   [--build]   clear the floor and build a rig click by click (pictures after each tool)
##   [--tool=N]  the tool in hand for the first picture (0 frame, 1 wheels, 2 parts, 3 driveline, 4 panels)
##   [--panels [--panel-paint=hex] [--panel-wear=0..1] [--panel-stock=id] [--half]] [--baked=0] [--zoom=2]   panels cut onto the rig; the baked shading off; closer in
##   [--engine=id] [--upgrades=id,id] [--paint=hex [--all]] [--wear=0..1] [--rim-paint=hex] [--rim-wear=0..1] [--rust=0..1] [--tyre=id] [--rim=id] [--rear-tyre=id] [--coilover=id]   the starting rig with these swapped in
##   [--load]   bolt-on parts put about the rig
##   [--share=folder]   share the rig as a mod in that folder (the mod's own picture is taken there too)
##   [--carry=N] [--click]   pick the Nth part of the list with the real mouse and drag it onto the rig (or click, move, click)
##   [--tow=rig.json [--tow-list] [--build-trailer[=new]]]   that rig (one towing a trailer) on the floor; the list of trailers open in the parts tool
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
		if _args.has("load"):  # bolt-on parts about the rig
			for put: Array in [["roof_rack", 0.42, 1.7], ["light_bar", 0.95, 1.9], ["spotlight", 1.08, 1.57], ["winch", 2.28, 0.47], ["spare_wheel", -2.05, 1.03], ["jerry_can", -2.42, 0.52],
					["rear_bar", -2.3, 0.2], ["aerial", -0.02, 2.05], ["toolbox", -1.0, 1.15], ["mud_flap", -2.3, -0.1]]:
				built["parts"].append({ "part": put[0], "at": [put[1], put[2]] })
			built["transfer_case"] = "tcase_40"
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
		if _args.has("tow"):   # a rig file that tows a trailer, in place of all that
			built = JsonFile.read(_args["tow"])
		_main.rig.read(built)
		_main.open_garage()
		if _args.has("zoom"):  # closer in on the cab
			garage.view._zoom(float(_args["zoom"]), garage.view.to_screen(Vector2(1.1, 0.7)))
		garage.take_up(int(_args.get("tool", "0")))
		if _args.has("tow-list"):
			garage.take_up(2)
			garage.in_hand.open_list(PartTool.TOW, true)
		if _args.has("build-trailer"):   # the trailer on the floor to build (new: a bare one)
			garage.build_trailer(_args["build-trailer"] == "new")
			garage.take_up(int(_args.get("tool", "0")))
		if _args.has("baked"):  # 0 takes the baked shading off everything that has it as a layer
			RenderingServer.global_shader_parameter_set("baked_light", float(_args["baked"]))
		if _args.has("panels"):  # cut a door, a bonnet side and a roof the way a player would, and dress them
			_panels(garage)
			if not _args.has("half"):
				garage.take_up(int(_args.get("tool", "0")))
			if int(_args.get("tool", "0")) == 4 and _args.has("select"):
				_click(garage, Vector2(0.75, 0.3))
				_click(garage, Vector2(0.72, 0.36))
		if _args.has("select") and int(_args.get("tool", "0")) != 4:  # the first wheels, or with the parts tool the engine
			var at: Vector2 = _main.rig.stations[0]["hub"]
			for part in _main.rig.parts:
				if int(_args.get("tool", "0")) == 2 and _main.catalog.part(part["part"]).has("engine"):
					at = part["at"]
			_click(garage, at)
	if _frames == 6:
		if _args.has("share"):   # share the rig as a mod in the folder given, as "Share rig" does
			garage.mods_folder = _args["share"]
			garage.mod_folders = PackedStringArray([_args["share"]])
			garage.maker_file = ""
			garage._maker.text = "Garage shot"
			garage.share_rig()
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
			if _args.has("lists"):   # the bolt-on parts' lists, all opened
				for group: String in ["Bars, racks and lights", "Fuel and water", "Recovery and tools"]:
					garage.in_hand.open_list(group, true)
		if _frames == 16:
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
	if _args.has("rig-on"):   # a saved rig stood on this one and strapped down (=x,y where its middle goes)
		if _frames == 29:
			var small := garage.model.copy()
			small.name = "Probe: little one"
			small.paint = Color("3f6fb0")
			garage.shelf.keep(small)
			garage.take_up(2)
			garage.in_hand.cancel()
			garage.in_hand.open_list(PartTool.CARRY, true)
		if _frames == 32:
			garage._tool_scroll.scroll_vertical = 100000
		if _frames == 34:
			garage.in_hand.carry_rig("Probe: little one")
			var at: PackedStringArray = _args["rig-on"].split(",")
			_click(garage, Vector2(float(at[0]), float(at[1])) if at.size() == 2 else Vector2(0.0, 2.6))
			garage.shelf.drop("Probe: little one")
		if _frames == 40:
			_shoot("rig_on")
		return _frames > 41
	if _args.has("bent"):   # the rig comes in bent and broken: the workshop's counter, then with the frame straightened
		if _frames == 29:
			var rig: RigModel = _main.rig
			var roof := Vector2.ZERO
			for tube in rig.tubes:
				var middle: Vector2 = (rig.nodes[tube[0]] + rig.nodes[tube[1]]) / 2.0
				if middle.y > roof.y:
					roof = middle
			RigBend.apply(rig, RigBend.blow(rig, roof, Vector2(0.0, -1.0), 2e6, 9000.0))
			RigHarm.take_stock(rig, rig.as_built())
			rig.stations[0]["flats"] = 2
			rig.stations[1]["blown"] = 1
			rig.stations[1]["snapped"] = true
			_main.open_garage()
		if _frames == 34:
			_shoot("bent")
			garage.take_up(2)
			garage.in_hand.pick_up("light_bar")
			_click(garage, _main.rig.nearest_on_tubes(Vector2(0.4, 3.0))["at"])
			garage.take_up(Garage.REPAIRS)
			garage.repair("tyre", 0)
		if _frames == 40:
			_shoot("bent_after")
		return _frames > 41
	if _args.has("lists"):   # the lists scrolled to, then a part taken from one and put down: they stay where they are
		if _frames == 29:
			garage.take_up(2)
			garage.in_hand.cancel()
		if _frames == 32:
			garage._tool_scroll.scroll_vertical = int(garage._stays().position.y)
		if _frames == 34:
			_shoot("lists")
			garage.in_hand.pick_up("jerry_can")
		if _frames == 36:
			_click(garage, Vector2(0.3, 0.42))
		if _frames == 40:
			_shoot("lists_after")
		return _frames > 41
	if _frames == 30 and _args.has("drive"):
		garage._leave(garage.test_drive_requested)
		_main.driving.help.visible = false
		Input.action_press("go", float(_args.get("go", "0.7")))
	if _frames == 30 + _drive_frames() and _args.has("drive"):
		_shoot("drive")
		var bodies: PackedFloat64Array = _main.driving.sim.rig_bodies()
		print("rig at %.2f m, pitch %.1f deg, speed %.1f km/h" % [bodies[0], rad_to_deg(bodies[2]), _main.driving.sim.rig_readings()["speed"] * 3.6])
	return _frames > (30 + _drive_frames() + 2 if _args.has("drive") else 32)


# [--panels] [--panel-paint=hex] [--panel-wear=0..1] [--panel-stock=id] [--half]: with --half the outline is left open
func _panels(garage: Garage) -> void:
	garage.take_up(4)
	var tool: PanelTool = garage.in_hand
	var door: Array[Vector2] = [Vector2(1.15, 0.93), Vector2(0.22, 0.74), Vector2(0.26, 0.02), Vector2(1.28, 0.02)]
	var bonnet: Array[Vector2] = [Vector2(2.13, 0.34), Vector2(2.09, 0.61), Vector2(1.42, 0.79), Vector2(1.17, 0.93), Vector2(1.29, 0.5), Vector2(1.75, 0.46)]
	var roof: Array[Vector2] = [Vector2(0.99, 1.42), Vector2(0.94, 1.5), Vector2(0.07, 1.55), Vector2(0.04, 1.47)]
	var side: Array[Vector2] = [Vector2(0.18, 0.74), Vector2(-1.43, 0.79), Vector2(-1.06, 0.02), Vector2(0.22, 0.02)]
	for outline: Array[Vector2] in [side, door, bonnet, roof]:
		for point in outline:
			_click(garage, point)
		if _args.has("half") and outline == roof:
			tool.hover(Vector2(0.5, 1.7))
			return
		_click(garage, outline[0])
		var panel: Dictionary = garage.model.panels[tool.selected]
		if _args.has("panel-paint"):
			panel["paint"] = _args["panel-paint"]
		panel["wear"] = float(_args.get("panel-wear", "0"))
		panel["stock"] = _args.get("panel-stock", panel["stock"])
		if outline == side:
			panel["behind"] = true
		_click(garage, Vector2(5.0, 5.0))  # let go of it
	_click(garage, Vector2(0.75, 0.3))
	for stuck: Array in [["n7", Vector2(0.56, 0.42), 0.42, 0.0, "f2efe6"], ["n3", Vector2(0.88, 0.42), 0.42, 0.0, "f2efe6"], ["star", Vector2(0.45, 0.68), 0.14, 0.0, "f2c230"]]:
		tool.pick_stencil(stuck[0])
		_click(garage, stuck[1])
		var on: Dictionary = garage.model.panels[tool.selected]["stickers"][-1]
		on["size"] = stuck[2]
		on["turn"] = stuck[3]
		on["colour"] = stuck[4]
	_click(garage, Vector2(5.0, 5.0))
	_click(garage, Vector2(1.7, 0.6))
	tool.pick_stencil("flames")
	_click(garage, Vector2(1.75, 0.6))
	garage.model.panels[tool.selected]["stickers"][-1].merge({ "size": 0.5, "turn": 12.0, "colour": "f2c230" }, true)
	_click(garage, Vector2(5.0, 5.0))
	_click(garage, Vector2(0.5, 1.5))
	tool.pick_stencil("chequer")
	_click(garage, Vector2(0.5, 1.5))
	garage.model.panels[tool.selected]["stickers"][-1].merge({ "size": 0.3, "turn": 3.0, "colour": "f2efe6" }, true)
	tool.cancel()
	tool.cancel()
	garage.changed()
	garage.refresh_panel()
	print("panels: %s" % ", ".join(garage.check.panels))
	print(garage._numbers.text)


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
