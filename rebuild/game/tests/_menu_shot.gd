extends SceneTree
## Dev probe: pictures of the game's menu pages and of a widget being made.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_menu_shot.gd -- --out=/tmp/menu
##   pictures: <out>_title.png, _settings_<tab>.png, _saves.png, _multiplayer.png, _widget.png (a widget on the drive, being filled), _pause.png

var _args := {}
var _main: Node
var _frames := 0
var _out := "/tmp/menu"
var _steps: Array = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else "1"
	_out = _args.get("out", _out)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	var menu: GameMenu = _main.menu
	_steps = [
		func() -> void:
			_main.save_path = "user://probe_trip.json"
			_main.garage.save_path = "user://probe_rig.json"
			menu.open("title", false),
		func() -> void: _shot("title"),
		func() -> void:
			menu._tab = "Graphics"
			menu.show_page("settings"),
		func() -> void: _shot("settings_graphics"),
		func() -> void:
			menu._tab = "Detail"
			menu.show_page("settings"),
		func() -> void: _shot("settings_detail"),
		func() -> void:
			menu._tab = "Sound"
			menu.show_page("settings"),
		func() -> void: _shot("settings_sound"),
		func() -> void:
			menu._tab = "Interface"
			menu.show_page("settings"),
		func() -> void: _shot("settings_interface"),
		func() -> void:
			menu._tab = "Keys"
			menu.show_page("settings"),
		func() -> void: _shot("settings_controls"),
		func() -> void:
			menu.main = null   # saved straight to the probe's own slots, not the game's
			menu.slots = SaveSlots.new("user://probe_home", "user://probe_home/saves")
			DirAccess.make_dir_recursive_absolute("user://probe_home")
			var trip := FileAccess.open("user://probe_home/trip.json", FileAccess.WRITE)
			trip.store_string("{}")
			trip.close()
			for named: String in ["Alice Springs run", "Before the Tanami"]:
				menu.slots.save(named, "Australia at km 120, Long-travel buggy, $215")
			menu.show_page("save"),
		func() -> void: _shot("save"),
		func() -> void:
			menu.main = _main
			menu.show_page("load"),
		func() -> void: _shot("saves"),
		func() -> void: menu.show_page("multiplayer"),
		func() -> void: _shot("multiplayer"),
		func() -> void:
			menu.put_away()
			_main.drive_track(),
		func() -> void:
			var bar: ScreenBar = _main.driving.bar
			var made := bar.new_widget()
			made.spec["title"] = "My dash"
			for id: String in ["speed", "gear", "range", "four", "lamps", "volume", "tuning"]:
				made.spec["elements"].append(id)
			made.fill()
			for child in made.get_parent().get_children():
				if child is WidgetMaker:
					child._fill(),
		func() -> void: _shot("widget"),
		func() -> void:
			for child in _main.driving.get_node("Hud").get_children():
				if child is WidgetMaker:
					child.queue_free(),
		func() -> void: _shot("widget_on_drive"),
		func() -> void:
			menu.put_away()
			_main.back_to_map()
			_main.planner.credits.bring_up(),
		func() -> void: _shot("credits"),
		func() -> void: _main.planner.credits.show_licences(true),
		func() -> void: _shot("credits_open"),
		func() -> void:
			_main.planner.credits.put_away()
			menu.open("title", true),
		func() -> void: _shot("pause"),
	]


var _wait := 0
var _at := 0


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 4:
		return false
	_wait -= 1
	if _wait > 0:
		return false
	if _at >= _steps.size():
		return true
	_steps[_at].call()
	_at += 1
	_wait = 12
	return false


func _shot(name: String) -> void:
	var image := root.get_texture().get_image()
	image.save_png("%s_%s.png" % [_out, name])
	print("saved %s_%s.png" % [_out, name])
