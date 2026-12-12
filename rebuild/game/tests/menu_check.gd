extends SceneTree
## Test: the game's menu and the panel system. Settings (presets, kept in a file, cleaned when read), save slots
## (save, list, load back, delete), player-made widgets (kept, filled, grown to fit), panels (fold to a bar no
## wider than 260, open again as they were), the Esc menu on the map and its pages, the LAN lobby's host.
## godot --headless --path rebuild/game -s tests/menu_check.gd      (exit code 0 = all passed)

const HOME := "user://menu_check"
const SETTINGS := "user://menu_check/settings.json"
const WIDGETS := "user://menu_check/widgets.json"
const PANELS := "user://menu_check/panels.json"

var _failed := 0
var _main: Node
var _frames := 0


func _initialize() -> void:
	Seasons.left_out = true  # this check is not about the seasons: the same on any real day
	_empty(HOME)
	DirAccess.make_dir_recursive_absolute(HOME)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = HOME.path_join("trip.json")
		_main.garage.save_path = HOME.path_join("rig.json")
		_main.panels = PanelPlaces.load_saved(PANELS)
		_main.dug = DigSites.load_saved(HOME.path_join("diggings.json"))
		_main.slots = SaveSlots.new(HOME, HOME.path_join("saves"))   # the game's files are kept here in this run
		_main.menu.slots = _main.slots
		for panel in get_nodes_in_group(FloatingPanel.GROUP):   # the player's own panels.json is left alone
			(panel as FloatingPanel).setup(_main.panels)
		for bar: ScreenBar in [_main.planner.bar, _main.garage.bar]:
			bar.places = _main.panels
		var menu: GameMenu = _main.menu
		_check(not menu.visible, "a test run opens on no title page")
		_settings()
		_save_slots()
		_widgets()
	if _frames == 6:
		_panels_fold()
		_menu_pages()
	if _frames == 8:
		_work_squeezed()
	if _frames == 10:
		_nothing_runs_off()
		_lobby()
	if _frames == 12:
		_save_from_the_menu("map")
	if _frames == 14:
		_main.menu.put_away()
		_main.drive_track()
	if _frames == 36:
		_camera_height()
	if _frames == 38:
		var driving: Driving = _main.driving
		_check(absf(driving.camera.centre_y() - _centre_was - 3.0) < 0.05, "and the view rises with it (%.2f m)" % (driving.camera.centre_y() - _centre_was))
		_main.settings.set_value("camera_height", ChaseCamera.RISE)
	if _frames == 40:
		_save_from_the_menu("drive")
	if _frames == 42:
		_load_from_the_menu()
	if _frames == 44:
		var menu: GameMenu = _main.menu
		menu.put_away()
		_check(not menu.visible and not paused, "put away, the menu is gone and nothing waits")
		_empty(HOME)
		print("menu_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
	return false


func _settings() -> void:
	print("settings")
	var settings := GameSettings.load_saved(SETTINGS)
	_check(settings.get_value("preset") == "high" and settings.get_value("render_scale") == 1.0, "a first start is on High, drawn at full size")
	settings.use_preset("low")
	_check(settings.get_value("render_scale") == 0.6 and settings.get_value("fps_cap") == 30 and settings.get_value("plants") == "none" and not settings.get_value("land_behind") and Engine.max_fps == 30,
			"Low draws at 60%, caps at 30 frames a second, leaves out plants and the land behind")
	settings.set_value("master", 0.4)
	settings.set_value("msaa", 4)
	_check(settings.get_value("preset") == "custom", "a setting changed by hand makes the preset Custom")
	var again := GameSettings.load_saved(SETTINGS)
	_check(again.get_value("master") == 0.4 and again.get_value("msaa") == 4 and again.get_value("render_scale") == 0.6, "the settings are kept in their file and read back")
	var bad := FileAccess.open(SETTINGS, FileAccess.WRITE)
	bad.store_string(JSON.stringify({ "format": 1, "settings": { "render_scale": 7.0, "plants": 3, "nonsense": true, "fps_cap": 33 } }))
	bad.close()
	var cleaned := GameSettings.load_saved(SETTINGS)
	_check(cleaned.get_value("render_scale") <= 1.0 and cleaned.get_value("plants") == "all" and not cleaned.values.has("nonsense") and int(cleaned.get_value("fps_cap")) in GameSettings.FPS_CAPS,
			"a file edited by hand is cleaned: sizes clamped, wrong kinds and unknown keys left out")
	settings.reset()
	_check(settings.get_value("preset") == "high" and Engine.max_fps == 0, "Reset to defaults puts High back")


func _save_slots() -> void:
	print("save slots")
	var game := HOME.path_join("game")
	DirAccess.make_dir_recursive_absolute(game)
	_write(game.path_join("trip.json"), "{\"at_km\": 12}")
	_write(game.path_join("rig.json"), "{\"rig\": 1}")
	var slots := SaveSlots.new(game, HOME.path_join("saves"))
	_check(slots.save("  ") != "", "a save needs a name")
	_check(slots.save("Alice Springs run", "km 12") == "", "the game is saved under a name")
	_write(game.path_join("trip.json"), "{\"at_km\": 99}")
	var kept := slots.list()
	_check(kept.size() == 1 and kept[0]["name"] == "Alice Springs run" and kept[0]["about"] == "km 12", "the save is listed with its line")
	_check(slots.take(kept[0]["folder"]) == "" and FileAccess.get_file_as_string(game.path_join("trip.json")).contains("12"), "loading it puts its files back")
	var names := slots.list().map(func(one: Dictionary) -> String: return one["name"])
	_check(names.has("Before loading") and FileAccess.get_file_as_string(HOME.path_join("saves").path_join(SaveSlots.folder_name("Before loading")).path_join("trip.json")).contains("99"),
			"and the game as it stood is kept first, as Before loading")
	slots.drop(kept[0]["folder"])
	_check(slots.list().size() == 1, "a save can be deleted")


func _widgets() -> void:
	print("widgets")
	var store := CustomWidgets.load_saved(WIDGETS)
	var spec := store.add("map", "Mine")
	spec["elements"].append("nonsense")
	store.save()
	var again := CustomWidgets.load_saved(WIDGETS)
	_check(again.on_screen("map").size() == 1 and again.on_screen("map")[0]["title"] == "Mine" and again.on_screen("drive").is_empty(), "a widget is kept with its screen and title")
	_main.widgets = again
	var bar: ScreenBar = _main.planner.bar
	bar.widgets = again
	var made := bar.new_widget()
	_check(made != null and made.is_inside_tree(), "Panels, New widget puts one up on the screen")
	var offered: Array = made.offered.call()
	_check(offered.size() >= 4, "the map offers its pieces to put in a widget (%d)" % offered.size())
	for n in mini(4, offered.size()):
		made.spec["elements"].append(offered[n]["id"])
	made.size.y = 90.0
	made.fill()


func _panels_fold() -> void:
	print("panels")
	var made: CustomWidget = null
	for one in get_nodes_in_group("widgets"):
		if one is CustomWidget:
			made = one
	_check(made != null and made.size.y >= made._held.get_combined_minimum_size().y, "filled, the widget grows to show all it holds (%.0f high)" % (made.size.y if made != null else 0.0))
	var box: FloatingPanel = null
	for one in get_nodes_in_group("widgets"):
		if one is FloatingPanel and one.id == "map_route":
			box = one
	if box == null:
		_check(false, "the map's Route panel is found")
		return
	var wide := box.size.x
	var high := box.size.y
	box.fold_to(true)
	_check(box.folded and box.size.x <= FloatingPanel.FOLDED_WIDE + 0.5 and box.size.y <= FloatingPanel.BAR_HEIGHT + 0.5, "folded, a panel is only its bar, no wider than %d" % FloatingPanel.FOLDED_WIDE)
	box.fold_to(false)
	_check(absf(box.size.x - wide) < 1.0 and absf(box.size.y - high) < 1.0, "opened again it is as big as it was (%.0f x %.0f)" % [box.size.x, box.size.y])


var _work: FloatingPanel


# Jim's report of 2026-12-09: "the fields run off the panel" (the Work panel, made narrow, with long job lines).
func _work_squeezed() -> void:
	for one in get_nodes_in_group(FloatingPanel.GROUP):
		if one is FloatingPanel and one.id == "map_work":
			_work = one
	if _work == null:
		return
	_work.visible = true
	_work.fold_to(false)
	_main.planner._board.show_offers("Birdsville", "In the book: -$4.  Tank 60 of 60 litres, about 239 km on what is in it, and a long way still to say", PackedStringArray([
		"Fragile: 2 crates of station glassware to the stock yards 50 km E of Birdsville  $215",
		"Stock feed, 1.2 t, to the bore at the old homestead 51 km W of Birdsville  $180"]), 0, "A card", PackedStringArray())
	_work.resize_to(Vector2(120.0, 300.0))


func _nothing_runs_off() -> void:
	if _work == null:
		_check(false, "the map's Work panel is found")
		return
	var edge := _work.get_global_rect()
	var worst := 0.0
	for control in _work.find_children("*", "Control", true, false):
		if control is Control and (control as Control).is_visible_in_tree() and not control is ScrollBar:
			worst = maxf(worst, (control as Control).get_global_rect().end.x - edge.end.x)
	_check(worst <= 0.5, "the Work panel made as narrow as it goes still holds every line and job inside it (%.0f px over, %.0f wide)" % [worst, _work.size.x])


# Jim's F2 report of 2026-12-09: "save and load should be seperate. Save doesn't work, from anywhere in the game."
# Pressed as he would: Esc's menu, Save game, Save; twice over, and on a drive as well as on the map.
func _save_from_the_menu(where: String) -> void:
	print("saving on the %s" % where)
	var menu: GameMenu = _main.menu
	menu.open("title", true)
	_check(_main.screen_name() == where and _press(menu, "Save game") and menu.page == "save", "on the %s, Esc's menu has Save game, which opens its own page" % where)
	var before: int = _main.slots.list().size()
	for time in 2:   # the second time the page is made again
		menu._save_name.text = "On the %s %d" % [where, time]
		_check(_press(menu, "Save") and String(menu._notice.text).begins_with("Saved"), "Save saves (%s)" % menu._notice.text)
	var saves: Array = _main.slots.list()
	var folder := HOME.path_join("saves").path_join(SaveSlots.folder_name("On the %s 1" % where))
	_check(saves.size() == before + 2 and _trip_in(folder) != "" and saves[0]["name"] == "On the %s 1" % where,
			"two saves are written, with the trip in them (%d saves now)" % saves.size())
	if where == "drive":
		_check(paused and menu.visible, "the drive waits while the menu is up")
	if where == "map":   # Jim, 8:32 PM: "allow click on a saved game to load the name to the field and save saves over"
		var picks := menu._column.find_children("Pick", "Button", true, false)
		var at: int = _main.slots.list().map(func(one: Dictionary) -> String: return one["name"]).find("On the map 0")
		var oldest: Button = picks[at] if at >= 0 and at < picks.size() else null
		if oldest != null:
			oldest.pressed.emit()
		var count: int = _main.slots.list().size()
		_check(oldest != null and menu._save_name.text == "On the map 0" and _press(menu, "Save over it") and _main.slots.list().size() == count,
				"a click on a save puts its name in the box, and Save over it saves over it (%d saves)" % _main.slots.list().size())
		menu._save_name.text = "On the map 0, again"
		menu._save_name.text_changed.emit(menu._save_name.text)
		_check(_press(menu, "Save") and _main.slots.list().size() == count + 1, "with the name changed it is kept as a new save")


func _load_from_the_menu() -> void:
	print("loading")
	var menu: GameMenu = _main.menu
	menu.show_page("title")
	_check(_press(menu, "Load game") and menu.page == "load", "Load game has its own page")
	var saved_in := HOME.path_join("saves").path_join(SaveSlots.folder_name("On the drive 1"))
	var trip := _trip_in(saved_in)   # trip.json, or trip_<pack>.json when the map was left on another continent
	_write(HOME.path_join(trip), "{\"changed\": true}")
	var saved: String = FileAccess.get_file_as_string(saved_in.path_join(trip))
	_check(_press(menu, "Load") and trip != "" and FileAccess.get_file_as_string(HOME.path_join(trip)) == saved,
			"Load on the newest puts its trip back as the game's own (in the game it then starts again from them)")


# The trip file kept in a folder: trip.json, or trip_<pack>.json. "" if none.
func _trip_in(folder: String) -> String:
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("trip") and file.ends_with(".json") and not file.ends_with("_haulage.json") and not file.ends_with("_pack.json"):
			return file
	return ""


var _centre_was := 0.0


# Jim, F2 on 2026-12-09: "I want to try a tuning slider for camera height".
func _camera_height() -> void:
	print("camera height")
	var driving: Driving = _main.driving
	var settings: GameSettings = _main.settings
	_check(is_equal_approx(driving.camera.rise, float(settings.get_value("camera_height"))), "the drive's view is centred as high above the rig as Settings says (%.1f m)" % driving.camera.rise)
	var slider: HSlider = null
	for one in driving.day_panel.find_children("*", "HSlider", true, false):
		var row := (one as Control).get_parent()
		if row != null and row.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == "Camera height"):
			slider = one
	_check(slider != null, "the drive's Land and day panel has a Camera height slider")
	driving.camera.view_height = 24.0   # far enough out that the ground under the rig stays on screen however high (ChaseCamera.KEEP_UNDER)
	_centre_was = driving.camera.centre_y()
	settings.set_value("camera_height", driving.camera.rise + 3.0)
	_check(is_equal_approx(driving.camera.rise, ChaseCamera.RISE + 3.0), "set in Settings, the drive takes it at once")
	settings.set_value("camera_height", 99.0)
	_check(float(settings.get_value("camera_height")) == GameSettings.CAMERA_HIGHEST, "and no higher than %.0f m" % GameSettings.CAMERA_HIGHEST)
	settings.set_value("camera_height", ChaseCamera.RISE + 3.0)


# Press the first button on the menu's card that says this. Gives whether there was one.
func _press(menu: GameMenu, words: String) -> bool:
	for button in menu._column.find_children("*", "Button", true, false):
		if (button as Button).text == words and not (button as Button).disabled:
			(button as Button).pressed.emit()
			return true
	return false


func _menu_pages() -> void:
	print("the menu")
	var menu: GameMenu = _main.menu
	menu.open("title", true)
	_check(menu.visible and menu.page == "title", "Esc's menu opens on its first page")
	for page: String in ["settings", "save", "load", "multiplayer"]:
		menu.show_page(page)
		_check(menu.page == page and menu._column.get_child_count() > 3, "the %s page comes up" % page)
	for tab: String in ["Graphics", "Detail", "Sound", "Interface", "Keys"]:
		menu._tab = tab
		menu.show_page("settings")
		_check(menu._column.get_child_count() > 3, "the %s tab of Settings comes up" % tab)


func _lobby() -> void:
	print("LAN lobby")
	var menu: GameMenu = _main.menu
	var lobby := menu._ready_lobby()
	var said := lobby.host(false)
	_check(lobby.in_a_game() and lobby.players.size() == 1, "a game can be hosted on the network, with its host in it (%s)" % said)
	lobby.say("hello")
	_check(lobby.said.size() > 0 and String(lobby.said[-1]).contains("hello"), "and the host's lines are heard")
	lobby.leave()
	_check(not lobby.in_a_game(), "and left again")


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _empty(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_empty(path.path_join(sub))
	for file in dir.get_files():
		dir.remove(file)
	DirAccess.remove_absolute(path)


func _check(ok: bool, words: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + words)
	if not ok:
		_failed += 1
