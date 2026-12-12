extends SceneTree
## Test: the game itself: from the map screen to a drive and back, that the trip is kept, and a rig built
## in the garage with its tools, test driven, saved and taken out on the route.
## godot --headless --path rebuild/game -s tests/game_check.gd      (exit code 0 = all passed)

const SAVE := "user://game_check_trip.json"
const NORTH_SAVE := "user://game_check_trip_north_america.json"   # where the game keeps the trip on its second continent
const PACK_SAVE := "user://game_check_trip_pack.json"             # and which continent the map was left on
const RIG_SAVE := "user://game_check_rig.json"
const RIGS := "user://game_check_rigs"
const MODS := "user://game_check_mods"
const PANELS := "user://game_check_panels.json"
var _helper := {}   # what a helper program at the wheel is writing, each frame
const DUG := "user://game_check_diggings.json"
const LAYERS := "user://game_check_map_layers.json"
const REPORTS := "user://game_check_reports"
const OBSTACLES := "user://game_check_obstacles.json"
## What the tuning panel says after saving, with the game unpacked somewhere with a long name: two lines of it.
const SAVED_FAR_AWAY := "Saved to C:/Users/Somebody With A Long Name/Documents/Games/RustRig as it was unpacked/soil_tuning.json"

var _failed := 0
var _main: Node
var _frames := 0
var _set_off_from := 0.0
var _dug_at := {}          # the place on the map of a hole dug on the first drive
var _panel_was := Rect2()  # where the top map's panel stood before the mouse took hold of it
var _as_built := {}        # the rig built in the garage, before anything bent it
var _bent_from := 0.0      # where the rig was when its frame was bent
var _saw_notice := false   # the dash has said what broke
var _hook_from := Vector2.ZERO   # where the winch's hook hung before it was taken
var _rope_out := 0.0       # metres of rope out when the hook was made fast
var _route_hold := Vector2.ZERO   # where on the screen the mouse took hold of the route on the mini map
var _route_was := []              # the route's places every 5 km before it was changed there,
var _route_km := 0.0              # and its length
var _route_x := 0.0               # where the rig was then,
var _ground_was := PackedFloat64Array()   # and the physics' ground about it
var _route_made := Vector2.ZERO   # where on the screen the waypoint made there is


func _initialize() -> void:
	Seasons.left_out = true  # this check is not about the seasons: the same on any real day
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LAYERS))
	MapLayers.save_path = LAYERS  # before any map asks which names to show
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteCommands.COMMAND_FILE))   # a command an earlier run left
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_main.save_path = SAVE  # the player's own trip and rig are left alone
		_main.garage.save_path = RIG_SAVE
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PANELS))
		_main.panels = PanelPlaces.load_saved(PANELS)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DUG))
		_main.dug = DigSites.load_saved(DUG)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OBSTACLES))
		Obstacles.shared().load_file(OBSTACLES)   # the obstacles the game comes with, kept apart from the player's own
		_main.rig.read(JsonFile.read(_main.STARTING_RIG))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))   # a trip an earlier run left is not this run's
		_main.change_pack("australia")   # whichever continent the player's own game was left on
		DirAccess.remove_absolute(ProjectSettings.globalize_path(NORTH_SAVE))   # leaving another continent saved the trip on it
		_main.trip.route.clear()
		_main.trip.at_km = 0.0
		_main.book.rig_at = {}   # the rig has not been anywhere yet
		var planner: RoutePlanner = _main.planner
		planner.show_trip()
		_check(planner._drive.disabled, "with no route there is nowhere to drive")
		planner._add(120.0, -40.0)
		_check(_main.trip.route.waypoints() == 0, "a click on the sea is not taken")
		planner._add(133.88, -23.70)
		planner._add(134.19, -19.65)
		_check(not planner._drive.disabled and planner._numbers.text.contains("km to drive"), "two clicks on land make a route that can be driven")
		planner._add(147.33, -42.88)
		_check(not planner._drive.disabled and planner._notice.text.contains("a barge takes you over"), "a leg across the sea can be driven: a barge takes the rig over (%s)" % planner._notice.text)
		planner._take_back()
		_main.trip.at_km = 100.0
		_main.drive_route()
		_check(_main.driving != null and not _main.map_layer.visible, "Drive leaves the map for the drive")
		_set_off_from = _main.driving.position_x()
		_check(absf(_set_off_from - 100.0 * _main.rules.game_m_per_real_km) < 0.01, "the drive starts where the trip had got to")
		_check(_main.driving.backdrop.get_child_count() > 20, "the land beside the route is laid out behind the drive (%d strips)" % _main.driving.backdrop.get_child_count())
		Input.action_press("go", 0.6)
	if _frames >= 340 and _frames <= 370:
		_the_two_maps(_main.driving)
	if _frames >= 363 and _frames <= 371:   # (done before the light switch is tried: the dash says one thing at a time)
		_the_route_is_changed_on_the_mini_map(_main.driving)
	if _frames == 372:
		_the_report_key()
	if _frames == 374:
		Input.action_press("lights")
	if _frames == 384:
		Input.action_release("lights")
		var unlit: Driving = _main.driving
		_check(not unlit.driver.has_lamps and not unlit.driver.lamps_on and not unlit.lamps.on and not unlit.dash._shown["lamps"] and unlit.dash._notice.begins_with("No lamps on this rig"),
				"the buggy carries no lamps: the light switch does nothing, the dash has no lamp for them and says why (%s)" % unlit.dash._notice)
	if _frames == 386:   # the three tuning panels, opened as T opens them on a 1920 x 1080 screen; laid out by the next frames
		_screen_was = root.size
		root.size = Vector2i(1920, 1080)
		_main.driving.show_tuning(true)
		_main.driving.tuning._status.text = SAVED_FAR_AWAY
	if _frames == 390:
		_the_panels_fit(_main.driving, "on a route")
		_main.driving.show_tuning(false)
		_main.driving.tuning._status.text = ""
		root.size = _screen_was
	if _frames == 400:
		Input.action_release("go")
		var x: float = _main.driving.position_x()
		_check(x > _set_off_from + 5.0, "the rig drives along the route (%.0f m in %d frames)" % [x - _set_off_from, _frames])
		_check(_land_meets_ground(_main.driving, x) < 0.3, "behind the rig the nearest land stands level with the ground it is driving on (%.3f m off)" % _land_meets_ground(_main.driving, x))
		_check(_land_lies_as_ground(_main.driving, x) < 1e-4, "and has the driven ground's own humps and dips, less its bumps (%.1f mm off)" % (_land_lies_as_ground(_main.driving, x) * 1000.0))
		var driving: Driving = _main.driving
		_the_land_starts_lower(driving)
		_plants_stand_on_the_land(driving)
		_the_land_follows_a_hole(driving, x)
		_the_ground_is_the_lands_colour(driving, x)
		# the ground under the rig is retuned from the tuning panel: it is laid again and the rig set down on it
		var under: int = driving.sim.rig_readings()["stations"][0]["soil"]
		_main.soils.set_value(under, SoilTable.BUMPS, 2.5)
		_main.soils.set_value(under, SoilTable.HUMPS, 1.5)
		var off := _off_its_source(driving, x)
		driving.tuning.ground_shape_changed.emit()
		var laid := _off_its_source(driving, x)
		_check(off > 0.002 and laid < 1e-4 and absf(driving.position_x() - x) < 0.5 and absf(driving.sim.rig_readings()["speed"]) < 0.5,
				"retuning the bumps and humps lays the ground again under the rig (it was up to %.0f mm off the new shape, now %.1f mm)" % [off * 1000.0, laid * 1000.0])
		_check(_land_lies_as_ground(driving, x) < 1e-4, "and the land behind is laid again with it")
		_main.soils.set_value(under, SoilTable.BUMPS, 1.0)
		_main.soils.set_value(under, SoilTable.HUMPS, 1.0)
		_the_surface_varies(driving, x, under)
		_the_day_goes_by(driving)
		_the_damage_settings(driving)
		_the_obstacle_panel(driving)
		_obstacles_shared(driving)
		# a hole is dug beside the route, to be found again later
		var hole := Diggings.cell_at(x + 3.0, driving.front.surface(x + 3.0) - 0.3)
		_dug_at = driving.ground.place_of(Diggings.middle(hole.x))
		driving.front.diggings.dig(hole)
		driving.front.diggings.take(hole)
		var h := InputEventKey.new()
		h.physical_keycode = KEY_H
		h.pressed = true
		var keys_were_up: bool = driving.help.visible
		driving._unhandled_key_input(h)
		_check(keys_were_up and not driving.help.visible, "the list of keys is up on a first drive, and H puts it away")
		_main.back_to_map()
		_check(_main.driving == null and _main.map_layer.visible, "M brings the map back")
		_check(DigSites.load_saved(DUG).sites.size() == 1, "a hole dug by the route is saved with its place on the map")
		var kept := Trip.load_saved(SAVE)   # (its route has a third waypoint: where it was changed on the mini map)
		_check(kept.route.waypoints() == 3 and absf(kept.at_km - x / _main.rules.game_m_per_real_km) < 0.001 and kept.at_km > 100.0,
				"the trip is saved where the rig got to (%.2f km)" % kept.at_km)
		_the_rig_stays_put(_main.planner)
		_check(absf(kept.clock.hour - 13.5) < 0.01, "with the time of day it was there (%s)" % kept.clock.words())
		_check(_main.planner._drive.text == "Carry on", "the map offers to carry on")
		_settings_shared()
		_mods_on_and_off()
		_another_continent()
		_main.drive_track()
		_check(_main.driving.ground is Track, "the proving ground still opens")
		var keys_stayed_away: bool = not _main.driving.help.visible
		_main.driving._unhandled_key_input(h)
		_check(keys_stayed_away and _main.driving.help.visible and PanelPlaces.load_saved(PANELS).of(Driving.KEYS_PANEL)["shown"],
				"put away, the keys stay away on the next drive, until H brings them back")
		var track_chunks: Dictionary = _main.driving.ground_view._chunks
		_check(not track_chunks.is_empty() and track_chunks.values().all(func(entry: Dictionary) -> bool: return entry["node"].material.get_shader_parameter("land_share") == 0.0),
				"a track is on no map: its soils are drawn in their own colours")
		_check(_main.driving.backdrop.get_child_count() == 0 and _main.driving.land_starts == null, "and has no land behind it, being nowhere on the map")
		_check(_main.driving.top_map_panel.visible and not _main.driving.mini_map_panel.visible, "it has the top map, and no mini map")
	if _frames == 404:   # the panels again on the track, where there is no land behind and no mini map
		root.size = Vector2i(1920, 1080)
		_main.driving.show_tuning(true)
		_main.driving.tuning._status.text = SAVED_FAR_AWAY
	if _frames == 410:
		_the_panels_fit(_main.driving, "on the track")
		_every_slider_moved(_main.driving)
		_main.driving.show_tuning(false)
		_main.driving.tuning._status.text = ""
		root.size = _screen_was
	if _frames == 430:
		_main.back_to_map()
		_check(Trip.load_saved(SAVE).at_km > 100.0, "a spin on the test track leaves the trip alone")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		_build_a_rig()
	if _frames == 440:
		Input.action_press("go", 0.8)
	if _frames == 740:
		Input.action_release("go")
		var x: float = _main.driving.position_x()
		_check(x > 12.0 + 8.0, "the rig built in the garage drives on the test track (%.0f m)" % (x - 12.0))
		_check(_main.driving.rig.parts.size() == 2, "the part that touched nothing stayed in the garage")
		# a blow a little harder than a tube holds bows it, on the drive and on the rig the player keeps: the rig drives on
		var bent: Driving = _main.driving
		_as_built = _main.rig.to_data()
		var hit: int = bent.blows.land(Vector2(0.9, 1.1), Vector2(-0.45, -0.9).normalized(), 90000.0, 2000.0)
		var bows := 0
		for key: String in _main.rig.nodes:
			bows += 1 if _main.rig.is_bend(key) and bent.rig.is_bend(key) and bent.rig.nodes[key] == _main.rig.nodes[key] else 0
		_check(hit == 2 and bows == 3 and _main.rig.is_damaged() and bent.rig.nodes == _main.rig.nodes and RigHarm.words(_main.rig).is_empty(),
				"a 90 kN blow on a tube bows it at three new points, on the drive and on the rig the player keeps alike, and breaks nothing")
		_bent_from = bent.position_x()
		Input.action_press("go", 0.8)
	if _frames == 860:
		Input.action_release("go")
		var bent: Driving = _main.driving
		_check(_main._rig_marked and bent.position_x() - _bent_from > 5.0 and bent.dash._notice == "", "the bowed rig drives on (%.0f m further), and is marked to be saved" % (bent.position_x() - _bent_from))
		# the floor driven up under the engine, hard and more than once, tears it off its mounts
		var blows_landed := 0
		while RigHarm.engine_runs(bent.rig) and blows_landed < 6:
			bent.blows.land(Vector2(-0.55, 0.0), Vector2(0.0, 1.0), 400000.0, 8000.0)
			blows_landed += 1
		_check(blows_landed >= 1 and not RigHarm.engine_runs(bent.rig) and not RigHarm.engine_runs(_main.rig) and bent.rig.nodes == _main.rig.nodes,
				"%d blows of 400 kN on the floor under the engine tear it off its mounts, on both copies of the rig" % blows_landed)
		bent.place_rig_at(bent.position_x())   # stood still, as "get me unstuck" would stand it
		_saw_notice = false
	if _frames > 860 and _frames < 900:
		_saw_notice = _saw_notice or _main.driving.dash._notice.begins_with("Engine torn off its mounts")
	if _frames == 900:
		_check(_saw_notice, "and the dash tells the driver so in plain words")
		_main.driving.dash.flash("")
		_saw_notice = false
		_bent_from = _main.driving.position_x()
		Input.action_press("go", 1.0)
	if _frames > 900 and _frames < 1020:
		_saw_notice = _saw_notice or _main.driving.dash._notice.begins_with("Engine torn off its mounts")
	if _frames == 1020:
		Input.action_release("go")
		var bent: Driving = _main.driving
		_check(absf(bent.position_x() - _bent_from) < 0.3 and bent.sim.rig_readings()["engine_speed"] < 1.0 and _saw_notice,
				"foot flat down, the rig goes nowhere (%.2f m, the engine not turning), and the dash says again why" % (bent.position_x() - _bent_from))
		_check(bent.dash._faults.size() == 1 and bent.dash._faults[0].begins_with("Engine torn off its mounts"), "and it stands in red over the dash")
		# by the road: a flat rear tyre. With no spare wheel on the rig the driver is told so; with one, the
		# wheel is changed, and the work takes its time off the day
		for copy: RigModel in [bent.rig, _main.rig]:
			copy.stations[0]["flats"] = 1
		bent.sim.set_fault(0, RigSim.BREAK_TYRE, 1)
		var got_out: bool = bent.step_out()
		bent.on_foot.walker.x = bent.position_x() + bent.rig.stations[0]["hub"].x
		var job: Dictionary = bent.job_in_reach()
		_check(got_out and InputMap.has_action("foot_mend") and job.get("what", "") == "wheel" and job["cannot"].contains("spare") and not bent.mend_in_reach() and bent._said.begins_with("Cannot change a rear wheel")
				and bent.rig.stations[0]["flats"] == 1, "out on foot beside a flat rear tyre with no spare on the rig: '%s'" % bent._said)
		var on_drive: int = bent.rig.add_part("spare_wheel", bent.rig.nodes[bent.rig.nodes.keys()[0]], false)
		var on_own: int = _main.rig.add_part("spare_wheel", _main.rig.nodes[_main.rig.nodes.keys()[0]], false)
		var hour_before: float = bent.clock.hour
		var mended: bool = bent.mend_in_reach()
		var took: float = fposmod(bent.clock.hour - hour_before, 24.0) * 60.0
		_check(mended and bent.rig.stations[0]["flats"] == 0 and _main.rig.stations[0]["flats"] == 0 and bent.sim.rig_readings()["stations"][0]["flats"] == 0
				and bent.rig.parts[on_drive]["used"] == 1 and _main.rig.parts[on_own]["used"] == 1 and absf(took - _main.catalog.breaking()["wheel_minutes"][1]) < 0.01 and bent._said.begins_with("Done: change a rear wheel"),
				"with a spare wheel on it the wheel is changed, on both copies of the rig, and %d minutes of the day are gone: '%s'" % [roundi(took), bent._said])
		bent.rig.remove_part(on_drive)   # the test's own spare comes off again: the rig goes home as it was built
		_main.rig.remove_part(on_own)
		var lash := {}
		for work in RigHarm.jobs(bent.rig):
			if work["what"] == "engine":
				lash = work
		_check(not lash.is_empty() and lash["cannot"].contains("toolbox"), "the engine could be lashed back down by the road, had the rig a toolbox: '%s'" % lash.get("cannot", ""))
		_main.back_to_map()
		_check(_main.driving == null and _main.garage_layer.visible and not _main.map_layer.visible, "a test drive ends back in the garage")
		var saved := RigModel.load_file(RIG_SAVE, _main.catalog)
		_check(saved.is_damaged() and not RigHarm.engine_runs(saved) and saved.to_data()["damage"].has("broken_parts"), "the rig was saved bent and broken on the way in")
		var handles := 0
		for key: String in _main.rig.nodes:
			handles += 1 if _main.rig.is_bend(key) else 0
		_check(not _main.rig.is_damaged() and _main.rig.to_data() == _as_built and handles == 0 and RigHarm.engine_runs(_main.rig)
				and _main.garage._notice.text.begins_with("The workshop") and _main.garage._notice.text.contains("engine"),
				"where the workshop puts it right, exactly as built with no bend left to take hold of, and says so: '%s'" % _main.garage._notice.text)
		_main.garage._leave(_main.garage.done)
		_check(_main.map_layer.visible and not _main.garage_layer.visible, "and the garage leads back to the map")
		var kept := RigModel.load_file(RIG_SAVE, _main.catalog)
		_check(kept != null and kept.to_data() == _main.rig.to_data(), "the rig is saved as built")
		var nose := Vector2(-INF, 0.0)   # a winch on the nose for this drive
		for key: Variant in _main.rig.nodes:
			if _main.rig.nodes[key].x > nose.x:
				nose = _main.rig.nodes[key]
		_main.rig.add_part("winch", nose, false)
		_main.drive_route()
		_check(_main.driving.rig.to_data() == RigCheck.new(_main.rig).held_copy().to_data(), "the built rig is the one that sets off along the route")
		var front: FrontGround = _main.driving.front
		var column := floori(_main.driving.ground.x_of(_dug_at) / Diggings.CELL)
		var ground_row := floori(front.surface(Diggings.middle(column)) / Diggings.CELL)
		_check(front.diggings.touched(column) and front.diggings.kept(Vector2i(column, front.diggings.rows(column).x)) == Diggings.OPEN
				and ground_row - front.diggings.rows(column).x <= 2, "the hole dug on the first drive is there on the next, just under the ground")
		_check(_main.driving.mini_map._marks.size() == 1, "and is marked on the mini map")
		var again: FloatingPanel = _main.driving.top_map_panel
		_check(again.size.is_equal_approx(_panel_was.size + Vector2(90.0, 50.0)) and again.position.distance_to(_panel_was.position + Vector2(-200.0, 300.0)) < 1.0
				and absf(again.solid - 0.55) < 1e-6 and _main.driving.top_map._span < TopMap.STARTS_M and _main.driving.mini_map._km_across < MiniMap.STARTS_KM,
				"on the next drive the maps are where and how they were left")
		# the winch, worked as the player works it: the hook taken with the mouse and let go over the ground ahead
		_main.driving.top_map_panel.visible = false   # out of the mouse's way
		_main.driving.mini_map_panel.visible = false
		_main.driving.help.visible = false
	if _frames == 1080:
		var driving: Driving = _main.driving
		_hook_from = driving.winching.hook_place()
		var at := _on_screen(driving, _hook_from)
		_mouse_moves(at, Vector2.ZERO, false)
		_mouse_button(MOUSE_BUTTON_LEFT, at, true)
	if _frames == 1084:
		var driving: Driving = _main.driving
		_check(not driving.winching.winch.is_empty() and driving.winching.dragging and InputMap.has_action("winch_in"), "the mouse pressed on the winch's hook takes it in hand")
		var surface: float = driving.front.surface(_hook_from.x + 5.0)
		_mouse_moves(_on_screen(driving, Vector2(_hook_from.x + 5.0, surface + 1.0)), Vector2(100.0, 0.0), true)
	if _frames == 1090:
		var driving: Driving = _main.driving
		_check(driving.dash._winch.begins_with("Let go to dig the anchor in") and driving.dash._winch.contains("holds") and absf(driving.winching.carried.x - _hook_from.x - 5.0) < 0.2,
				"carried five metres ahead, the dash says what the ground there would hold: '%s'" % driving.dash._winch)
		_mouse_button(MOUSE_BUTTON_LEFT, _on_screen(driving, Vector2(_hook_from.x + 5.0, driving.front.surface(_hook_from.x + 5.0) + 1.0)), false)
	if _frames == 1096:
		var driving: Driving = _main.driving
		var line: Dictionary = driving.sim.rig_readings()["winch"]
		_rope_out = line["out"]
		_check(line["hooked"] and not driving.winching.dragging and absf(line["x"] - _hook_from.x - 5.0) < 0.2 and absf(line["y"] - driving.front.surface(line["x"])) < 0.01
				and absf(_rope_out - 5.0) < 0.6 and driving.dash._notice.begins_with("Anchor dug into") and not driving.on_foot.digging,
				"let go a metre above the ground, the hook is made fast to the ground under it, %.1f m of rope out: '%s'" % [_rope_out, driving.dash._notice])
		Input.action_press("winch_in")
	if _frames == 1216:
		var driving: Driving = _main.driving
		var line: Dictionary = driving.sim.rig_readings()["winch"]
		_check(line["hooked"] and line["out"] < _rope_out - 0.05 and driving.dash._winch.begins_with("Winch winding in") and driving.driver.winching_in,
				"I held a while winds %.2f m of rope in: '%s'" % [_rope_out - line["out"], driving.dash._winch])
		Input.action_release("winch_in")
		_key(KEY_U)
	if _frames == 1226:
		var driving: Driving = _main.driving
		_check(not driving.sim.rig_readings()["winch"]["hooked"] and driving.dash._winch == "" and not driving.winching.visible and driving.dash._notice.begins_with("Winch rope unhooked"),
				"U unhooks it and winds it home: '%s'" % driving.dash._notice)
		# a helper program takes the wheel: it keeps a file fresh with where the pedals stand (RemoteDrive)
		_helper = { "engage": 7, "throttle": 1.0, "name": "Muse" }
		# and tries to command the player's own game, which only the helper's own game allows (RemoteCommands)
		FileAccess.open(RemoteCommands.COMMAND_FILE, FileAccess.WRITE).store_string(JSON.stringify({ "id": 77, "do": "report", "words": "not the player's" }))
	if not _helper.is_empty():
		_helper["seq"] = _frames
		FileAccess.open(RemoteDrive.DRIVE_FILE, FileAccess.WRITE).store_string(JSON.stringify(_helper))
	if _frames == 1256:
		var driving: Driving = _main.driving
		var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
		_check(driving.remote.live and driving.driver.throttle == 1.0 and driving.dash._shown["helper"] == "MUSE DRIVING" and state is Dictionary and state["control"] == "remote" and state["throttle"] == 1.0,
				"a helper program that keeps its file fresh has the pedals: full throttle, and the dash says '%s'" % driving.dash._shown["helper"])
		_helper = {}   # and it goes quiet
	if _frames == 1470:
		var driving: Driving = _main.driving
		var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteCommands.RESULT_FILE))
		_check(not _main.helper_game and answer is Dictionary and answer.get("id") == 77.0 and answer.get("ok") == false and answer.get("screen") == "drive",
				"a helper's command is refused in the player's own game, in words: '%s'" % (answer.get("said") if answer is Dictionary else answer))
		_check(driving.remote.control() == "lost" and driving.driver.throttle == 0.0 and driving.driver.brake >= RemoteDrive.STOP_BRAKE and driving.dash._shown["helper"] == "MUSE: NO SIGNAL",
				"gone quiet for a second, its foot is off and the rig is braked: '%s'" % driving.dash._shown["helper"])
		_helper = { "engage": 7, "throttle": 0.5, "name": "Muse" }
	if _frames == 1480:
		_check(_main.driving.remote.control() == "remote" and _main.driving.driver.throttle == 0.5, "back again, it drives on")
		Input.action_press("back")
	if _frames == 1486:
		var driving: Driving = _main.driving
		Input.action_release("back")
		_check(driving.remote.control() == "player" and driving.dash._shown["helper"] == "" and driving.dash._notice == "You have the controls",
				"a touch of the player's own pedal takes the controls back, for as long as the helper asks with the same number: '%s'" % driving.dash._notice)
		_helper = {}
		# With the helper's own game open beside this one (it keeps a file fresh to say so), the command file and
		# the pedals' file are that game's: this one runs nothing from them, then or later.
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RemoteCommands.ALIVE_FILE.get_base_dir()))
		FileAccess.open(RemoteCommands.ALIVE_FILE, FileAccess.WRITE).store_string("check")
		var up := RemoteCommands.helpers_game_up(true)
		FileAccess.open(RemoteCommands.COMMAND_FILE, FileAccess.WRITE).store_string(JSON.stringify({ "id": 78, "do": "map" }))
		FileAccess.open(RemoteDrive.DRIVE_FILE, FileAccess.WRITE).store_string(JSON.stringify({ "seq": _frames + 5000, "engage": 9, "throttle": 1.0, "name": "Muse" }))
		_main.commands._process(1.0)
		driving.remote.look(1.0)
		var answered: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteCommands.RESULT_FILE))
		_check(up and _main.driving != null and answered is Dictionary and answered.get("id") == 77.0 and not driving.remote.live and driving.remote.control() == "player",
				"with the helper's own game open beside it, the player's game runs no command and takes no pedals from the files they share")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteCommands.ALIVE_FILE))
		up = RemoteCommands.helpers_game_up(true)
		_main.commands._process(1.0)
		_check(not up and _main.driving != null, "and a command that came meanwhile is not run once that game has closed")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteDrive.DRIVE_FILE))
		driving.remote.look(1.0)
		var may: Dictionary = _main.commands._run({ "do": "cruise", "for_m": 20.0 })
		_check(may["ok"] and driving.remote.cruise.on and driving.remote.cruise.only_drives, "but it may ask the game to drive the player's rig along the route, and that cruise only drives: '%s'" % may["said"])
		_check(_main.commands._run({ "do": "stop" })["ok"] and not _main.commands._run({ "do": "route", "points": [[133.88, -23.7], [134.19, -19.65]] })["ok"] and not _main.commands._run({ "do": "rig", "name": "x" })["ok"],
				"and stop it; the player's route and rig are not a helper's to change")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteDrive.DRIVE_FILE))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteDrive.STATE_FILE))
		_main.back_to_map()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RIG_SAVE))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PANELS))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DUG))
		print("game_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
		quit(1 if _failed > 0 else 0)
		return true
	return false


# The map screen is turned to North America, a route laid and set off on there, and turned back: each
# continent keeps its own trip.
# F2 anywhere saves a report: a page that says where the rig is and how the game is set, and the rig as it stands.
func _the_report_key() -> void:
	var report: Report = _main.report
	report.folder = ProjectSettings.globalize_path(REPORTS)
	var into := report.take("the water is low")
	var page := FileAccess.get_file_as_string(into.path_join(Report.PAGE)) if into != "" else ""
	var rig: Variant = JsonFile.read(into.path_join(Report.RIG)) if into != "" else null
	_check(page.contains("Says: the water is low") and page.contains("Screen: the drive") and page.contains("Map: Australia (australia)")
			and page.contains("Place: 2") and page.contains("longitude 13") and page.contains("Route: [[") and page.contains("Scale: a real km is driven as")
			and page.contains("Time of day:") and page.contains("View: ") and page.contains("wheel: on ") and page.contains("soil_tuning.json"),
			"the report key saves a page that says where the rig is and how the game is set (%d letters)" % page.length())
	_check(rig is Dictionary and rig == JSON.parse_string(JSON.stringify(_main.driving.rig.to_data(), "", false, true)), "and the rig as it stands beside it")
	_check(not paused, "a report made without asking leaves the game running")
	for file in DirAccess.get_files_at(into):
		DirAccess.remove_absolute(into.path_join(file))
	DirAccess.remove_absolute(into)


# The Credits and licences screen: all that CREDITS.md says players are shown and the licences that go with the
# game are on it, with the engine's own list, and it is put away again.
func _the_credits(planner: RoutePlanner) -> void:
	var written := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../CREDITS.md"))
	var shown := CreditsScreen.words()
	var missing := PackedStringArray()
	for part: Array in [["## Part 1", "## Part 2", "credits"], ["## Part 3", "## Part 4", "licences"]]:
		var from := written.find(part[0])
		var to := written.find(part[1], from)
		for line in written.substr(from, (to if to > from else written.length()) - from).split("\n").slice(1):
			if line.strip_edges() != "" and not line.begins_with("#") and not String(shown[part[2]]).contains(line):
				missing.append(line)
	_check(written.contains("## Part 1") and missing.is_empty() and shown["credits"].contains("ESA WorldCover") and shown["credits"].contains("Pixabay") and shown["licences"].contains("Box2D"),
			"the credits the game holds are those CREDITS.md has (run make_credits.py if not): %d lines missing %s" % [missing.size(), missing.slice(0, 2)])
	var notices := CreditsScreen.engine_notices()
	_check(notices.contains("FreeType") and notices == FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../ENGINE_NOTICES.txt")),
			"ENGINE_NOTICES.txt is the engine's own list of what is built into it (run tools/engine_notices.gd if not)")
	_check(not planner.credits.visible and planner._credits.get_line_count() <= 16, "the map's own credit line still fits under the planner: %d lines" % planner._credits.get_line_count())
	planner.credits.bring_up()
	_check(planner.credits.visible and (planner.credits._column.get_child(0) as Label).text.contains("Map data") and not planner.credits.licences.visible,
			"Credits and licences comes up over the map screen with the game's own credits first, the licence texts folded away")
	planner.credits.licences_button.pressed.emit()
	_check(planner.credits.licences.visible and planner.credits.licences.get_child_count() == 3 and (planner.credits.licences.get_child(2) as Label).text.contains("FreeType"),
			"Show under Third-party licences unfolds the licences and the engine's list (Jim: \"do I really need all of this?\" They must ship, so they wait folded)")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	_check(not planner.credits.visible, "and Esc puts it away, without leaving the game")


# The rig is where it is: a new trip goes on from there, the route is not taken back past it, and a trip laid
# somewhere else has the rig delivered to its start, at a price and in its time.
func _the_rig_stays_put(planner: RoutePlanner) -> void:
	var was: Array = _main.trip.route.to_rows()
	var at: float = _main.trip.at_km
	var money: int = _main.book.money
	var rig: PackedFloat64Array = _main.trip.route.place_at(at)
	_check(not _main.book.rig_at.is_empty() and MapData.distance_km(rig[0], rig[1], _main.book.rig_at["lon"], _main.book.rig_at["lat"]) < 0.01 and planner._drive.text == "Carry on" and not planner._find_rig.disabled,
			"back from the drive the book has where the rig stands")
	planner._take_back()
	var start: PackedFloat64Array = _main.trip.route.place_at(0.0)
	_check(_main.trip.at_km == 0.0 and MapData.distance_km(start[0], start[1], rig[0], rig[1]) < 0.01 and _main.trip.route.waypoints() == was.size() - 1 and not planner._rig_is_away(),
			"taking the route back does not take it past the rig: what is behind the rig is let go and the route starts at it (%d places)" % _main.trip.route.waypoints())
	planner._clear()
	start = _main.trip.route.place_at(0.0)
	_check(_main.trip.route.waypoints() == 1 and MapData.distance_km(start[0], start[1], rig[0], rig[1]) < 0.01 and planner._numbers.text.begins_with("The rig stands here") and planner._drive.disabled,
			"Clear leaves the rig where it stands, for the next trip to go on from")
	planner._add(134.6, -19.2)
	_check(_main.trip.route.legs() == 1 and planner._drive.text == "Drive" and not planner._drive.disabled, "a click lays the trip on from the rig")
	planner._take_back()
	planner._take_back()
	_check(_main.trip.route.waypoints() == 0 and planner._notice.text.begins_with("The rig stays where it is"), "taking the rig's own place back too leaves it where it is: '%s'" % planner._notice.text)
	planner._add(133.88, -23.70)
	planner._add(134.19, -19.65)
	var hours: float = _main.trip.clock.elapsed
	var km := MapData.distance_km(rig[0], rig[1], 133.88, -23.70)
	var fee := int(_main.haulage.rig_delivery(km, false)["dollars"])
	_check(planner._rig_is_away() and planner._drive.text == "Deliver the rig: $%d" % fee and fee > 150 and planner._notice.text.contains("delivered by road") and planner.why_no_drive() != "",
			"a trip laid from somewhere else offers to have the rig delivered there: %s (%d km; '%s')" % [planner._drive.text, roundi(km), planner._notice.text])
	planner._drive_pressed()
	_check(_main.driving == null and _main.book.money == money - fee and _main.trip.clock.elapsed > hours + 2.0 and absf(_main.book.rig_at["lon"] - 133.88) < 1e-6 and planner._drive.text == "Drive" and planner.why_no_drive() == "",
			"pressed, the rig is brought there by road: $%d out of the book, %.1f hours gone" % [fee, _main.trip.clock.elapsed - hours])
	_main.trip.route.take(Route.from_rows(was))   # the trip as it was, for what comes after
	_main.trip.at_km = at
	_main.trip.clock.elapsed = hours
	_main.book.money = money
	_main.book.rig_at = { "pack": _main.map.pack, "lon": rig[0], "lat": rig[1] }
	planner.show_trip()
	_check(planner._drive.text == "Carry on", "with the rig back on its trip, it carries on")


func _another_continent() -> void:
	var planner: RoutePlanner = _main.planner
	var left_at: float = _main.trip.at_km
	_check(planner._continent.item_count == MapData.packs().size() and planner._continent.item_count >= 2 and planner._continent.get_item_text(planner._continent.selected) == "Australia",
			"the map screen offers the %d packs whose maps are built, and is on Australia" % planner._continent.item_count)
	var sand: int = _main.soils.index_of("dry_sand")
	var orange := String(_main.soils.looks[sand]["light"])
	planner._continent.select(1)
	planner._continent.item_selected.emit(1)
	_check(_main.map.pack == "north_america" and planner._view._map == _main.map and _main.trip.route.waypoints() == 0 and planner._drive.disabled
			and planner._credits.text.contains("Sand: not measured"), "North America chosen: its map is up, with no route on it yet")
	_the_credits(planner)
	planner._add(-85.0, 60.0)
	_check(_main.trip.route.waypoints() == 0 and planner._notice.text == "That is the sea.", "a click on Hudson Bay is not taken")
	planner._add(-104.6, 39.7)
	planner._add(-102.0, 39.5)
	_check(not planner._drive.disabled and planner._numbers.text.contains("224 km on the map") and planner._numbers.text.contains("Dirt 100%"), "a route east from Denver can be driven: 224 km of dirt")
	# but the rig is in Australia: it is where it is, and has to be shipped here first
	var money: int = _main.book.money
	var hours: float = _main.trip.clock.elapsed
	_check(_main.book.rig_at.get("pack") == "australia" and planner._drive.text.begins_with("Deliver the rig: $") and planner._notice.text.contains("The rig is in Australia") and planner._notice.text.contains("shipped")
			and planner.why_no_drive() != "", "the rig is still in Australia: the Drive button offers to ship it (%s; %s)" % [planner._drive.text, planner._notice.text])
	planner._drive_pressed()
	_check(_main.driving == null and _main.book.rig_at.get("pack") == "north_america" and absf(_main.book.rig_at["lon"] + 104.6) < 1e-6 and _main.book.money <= money - 1200 and _main.trip.clock.elapsed >= hours + 48.0
			and planner._drive.text == "Drive" and planner.why_no_drive() == "", "pressed, the rig is shipped to the start of the route: $%d and %d hours, and then it can be driven (%s)" % [money - _main.book.money, roundi(_main.trip.clock.elapsed - hours), planner._notice.text])
	_main.book.money = money
	_main.drive_route()
	var driving: Driving = _main.driving
	_check(driving != null and driving.ground.place_name(driving.position_x()) == "Dirt" and driving.backdrop.get_child_count() > 20 and driving.mini_map_panel.visible,
			"Drive sets off over North America's dirt, the land beside the route laid out behind it")
	var ground_here: Array = driving.ground.stack(driving.position_x(), 0.0)
	var under: int = ground_here[1][0] if _main.soils.ids[ground_here[0][0]] in ["snow", "mud"] else ground_here[0][0]   # (under the season's snow or mud, if the date has any there)
	_check(_main.soils.ids[under] == "loam", "which is brown loam, not red dirt")
	var tan := String(JsonFile.read(_main.map.beside("ground.json"))["looks"]["dry_sand"]["light"])
	var drawn: Vector3 = driving.ground_view._light[sand]
	_check(tan != orange and String(_main.soils.looks[sand]["light"]) == tan and Color(drawn.x, drawn.y, drawn.z).is_equal_approx(Color(tan)),
			"and its sand is drawn North America's tan (%s), not Australia's orange (%s)" % [tan, orange])
	# driven on past the end of the route, the journey is a true one: the route reaches to where the rig stands
	driving.place_rig_at(driving.ground.end_x + 300.0)
	var stands: PackedFloat64Array = driving.ground.line_place(driving.ground.line_km(driving.position_x()))
	_main.back_to_map()
	var north := Trip.load_saved(NORTH_SAVE)
	var end := north.route.place_at(north.route.length_km())
	_check(north.route.waypoints() == 3, "the trip there is saved in a file of its own")
	_check(absf(north.at_km - north.route.length_km()) < 1e-6 and north.route.length_km() > 223.5 + 290.0 / _main.rules.game_m_per_real_km and MapData.distance_km(end[0], end[1], stands[0], stands[1]) < 0.01
			and MapData.distance_km(end[0], end[1], _main.book.rig_at["lon"], _main.book.rig_at["lat"]) < 0.01 and planner._notice.text.begins_with("You have arrived"),
			"driven 300 m past its end, the route now reaches to where the rig stands (%.2f km) and the rig is there on the map (at km %.2f, %.3f km and %.3f km off, '%s')" % [north.route.length_km(), north.at_km,
					MapData.distance_km(end[0], end[1], stands[0], stands[1]), MapData.distance_km(end[0], end[1], _main.book.rig_at["lon"], _main.book.rig_at["lat"]), planner._notice.text])
	planner._continent.select(0)
	planner._continent.item_selected.emit(0)
	_check(_main.map.pack == "australia" and _main.trip.route.waypoints() == 3 and absf(_main.trip.at_km - left_at) < 1e-6 and planner._drive.text.begins_with("Deliver the rig: $") and planner._notice.text.contains("The rig is in North America"),
			"back on Australia the trip there is as it was left (%.1f km along), and the rig is in North America: %s" % [_main.trip.at_km, planner._drive.text])
	planner._look_at_rig()
	_check(_main.map.pack == "north_america", "Find the rig turns the map to the continent it is on")
	planner._continent.select(0)
	planner._continent.item_selected.emit(0)
	var back: PackedFloat64Array = _main.trip.route.place_at(_main.trip.at_km)   # the rest of this check goes on from where the trip in Australia was left
	_main.book.rig_at = { "pack": "australia", "lon": back[0], "lat": back[1] }
	planner.show_trip()
	_check(planner._drive.text == "Carry on", "with the rig back where that trip was left, it carries on")
	_check(String(_main.soils.looks[sand]["light"]) == orange and _main.rules.looks.is_empty(), "and sand is Australia's orange again (%s)" % orange)
	var kept: Variant = JsonFile.read(PACK_SAVE)
	_check(kept is Dictionary and kept.get("pack", "") == "australia" and Trip.load_saved(NORTH_SAVE).route.waypoints() == 3, "the game remembers which continent the map was left on, and North America keeps its trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NORTH_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PACK_SAVE))


# How far the skyline of the nearest strip of land behind the drive is from the route's own smooth height at x.
func _land_meets_ground(driving: Driving, x: float) -> float:
	var nearest: BackdropSlice = driving.backdrop._slices[0]
	var reading := roundi((x - nearest.start_x()) / nearest.spacing)
	if reading < 0 or reading >= nearest._heights.size():
		return INF
	var route: RouteGround = driving.ground
	return absf(nearest._heights[reading] - route._smooth(reading * nearest.spacing + nearest.start_x()))


# The land behind begins at the road itself, and the tuning panel's slider starts it lower than the road.
func _the_land_starts_lower(driving: Driving) -> void:
	var land := driving.backdrop
	var strips := land._slices
	_check(strips[0].out == 0.0 and strips[1].out > 0.0, "the first strip of land stands at the road itself")
	var far := strips[strips.size() - 1]
	var skyline := strips[0].lowest
	_check(driving.land_starts != null and driving.land_starts.value == 0.0 and strips[0].sunk == 0.0, "as shipped the land starts at the road's edge")
	driving.land_starts.value = 6.0
	_check(land.starts_below == 6.0 and strips[0].sunk == 6.0 and is_equal_approx(strips[0].lowest, skyline - 6.0),
			"the slider starts the land 6 m under the road's edge")
	_check(strips[1].sunk < 6.0 and strips[1].sunk > 5.0 and far.sunk == 0.0, "it comes back up going out, and far land stands where it stands (%.2f m lower at %.0f m out)" % [strips[1].sunk, strips[1].out])
	var row := land._numbers[0]
	_check(is_equal_approx(row, strips[0]._heights[0] - 6.0), "and the picture the land is drawn from has it lower too")
	var kept := "user://game_check_land.json"
	_check(land.save_tuning(kept), "the setting can be saved")
	land.start_below(0.0)
	land.load_tuning(kept)
	_check(land.starts_below == 6.0, "and is read back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(kept))
	driving.land_starts.value = 0.0
	_check(strips[0].sunk == 0.0 and is_equal_approx(strips[0].lowest, skyline), "back at 0 the land is as it was")


# Trees, scrub, grass and rocks stand on the land behind, band by band between its strips.
func _plants_stand_on_the_land(driving: Driving) -> void:
	var land := driving.backdrop
	var scatter := land._scatter
	_check(scatter != null and land.standing() > 2000, "plants, rocks and mounds stand on the land behind (%d of them)" % land.standing())
	if scatter == null:
		return
	var between := true
	var bands := 0
	for n in range(1, land._slices.size()):
		var band := scatter.band(n)
		if band != null:
			bands += 1
			# (a town's buildings, where the band has a place for them, come between the strip and its plants)
			var above := 2 if scatter.town_band(n) != null else 1
			between = between and band.get_index() == land._slices[n].get_index() + above and band.get_index() < land._slices[n - 1].get_index()
			if scatter.town_band(n) != null:
				between = between and scatter.town_band(n).get_index() == land._slices[n].get_index() + 1
	_check(bands > 30 and between, "each band of them is drawn over the strip of land behind it and under the nearer one, so hills hide what is behind them")
	var looked := land._looked
	var before := _standing_abreast(scatter, looked.x)
	land.look_from(looked.x + 3000.0, looked.y, looked.z)
	scatter.finish()
	var further := land.standing()
	var let_go := scatter.band(8).standing_in(floori(looked.x / scatter.band(8).wide)) == 0
	land.look_from(looked.x, looked.y, looked.z)
	scatter.finish()
	_check(further > 500 and further < 400000 and let_go, "3 km on other things stand there (%d), and those left behind are let go" % further)
	_check(before > 500 and _standing_abreast(scatter, looked.x) == before, "coming back finds the same ones standing where they were (%d abreast of the rig)" % before)


# How many things stand in the cells straight out from x along the route, over every band.
func _standing_abreast(scatter: Scatter, x: float) -> int:
	var count := 0
	for n in range(1, scatter.field.outs.size()):
		var band := scatter.band(n)
		if band != null:
			count += band.standing_in(floori(x / band.wide))
	return count


# The mini map and the top map on a route drive, and the panels they sit in, worked with the mouse as a
# player would. Called every frame from 340 to 370: events sent in one frame have landed by the next step.
# The soil under the rig varies along the drive as shipped: the ground that is drawn and the ground the
# physics drives on are one, the panel's three sliders retune it, and setting the rig down again changes nothing.
func _the_surface_varies(driving: Driving, x: float, under: int) -> void:
	var soils: SoilTable = _main.soils
	var sim := driving.sim
	driving.relay_ground()   # as the soil table has it now
	var by := soils.value(under, SoilTable.STRENGTH_VARIES) / 100.0
	var softest := 1.0
	var soft_x := x
	var hardest := 1.0
	for step in 2000:
		var firm: float = sim.soil_patch(under, x + step)["firm"]
		hardest = maxf(hardest, firm)
		if firm < softest:
			softest = firm
			soft_x = x + step
	_check(by >= 0.05 and driving.ground.place_seed != 0 and softest >= 1.0 / (1.0 + by) - 1e-9 and hardest <= 1.0 + by + 1e-9 and softest < 1.0 - 0.4 * by and hardest > 1.0 + 0.5 * by,
			"on the drive the %s ahead varies as shipped: from %.2fx to %.2fx as firm over the next 2 km (set to vary %d%%)" % [soils.names[under].to_lower(), softest, hardest, roundi(by * 100.0)])

	# what is drawn is the physics' own ground, patches and all (the chunk 20 m ahead, where no wheel has been)
	var chunk := driving.stream.chunk_at(x + 20.0)
	var drawn := _drawn_off(driving, chunk)
	_check(not driving.ground_view.look_of(chunk).is_empty() and drawn.x < 1e-4 and drawn.y < 1e-5,
			"the ground drawn ahead is the ground the physics has, which is the route's own: heights within %.2f mm, and each soil tinted by how firm its patch is there (within %.5f)" % [drawn.x * 1000.0, drawn.y])

	# the three sliders
	var sliders := {}
	for row: Dictionary in driving.tuning._rows:
		sliders[row["spec"]["key"]] = row["slider"]
	driving.tuning._pick(under, true)
	var strength: HSlider = sliders[SoilTable.STRENGTH_VARIES]
	var bumps: HSlider = sliders[SoilTable.BUMPS_VARY]
	var over: HSlider = sliders[SoilTable.PATCH_LENGTH]
	var shipped := [soils.value(under, SoilTable.STRENGTH_VARIES), soils.value(under, SoilTable.BUMPS_VARY), soils.value(under, SoilTable.PATCH_LENGTH)]
	_check(strength.value == snappedf(shipped[0], strength.step) and bumps.value == snappedf(shipped[1], bumps.step) and over.value == snappedf(shipped[2], over.step) and bumps.value > 0.0,
			"the tuning panel shows them: grip and firmness vary %d%%, bumps vary %d%%, over %d m" % [roundi(strength.value), roundi(bumps.value), roundi(over.value)])
	strength.value = 0.0
	var steady: float = sim.soil_patch(under, soft_x)["firm"]
	var steady_drawn := _drawn_off(driving, chunk)
	strength.value = 100.0
	var wild: float = sim.soil_patch(under, soft_x)["firm"]
	_check(steady == 1.0 and steady_drawn.y < 1e-5 and wild < softest - 0.1 and absf(driving.position_x() - x) < 0.01,
			"'Grip and firmness vary' works at once under the tyres, with the rig left where it is: at 0%% the softest patch ahead is as firm as the rest, at 100%% %.2fx as firm" % wild)
	soils.set_value(under, SoilTable.STRENGTH_VARIES, shipped[0])

	var before := _heights_ahead(driving, x)
	bumps.value = 100.0
	var off := _off_ahead(driving, x)
	bumps.drag_ended.emit(true)
	var rougher := _heights_ahead(driving, x)
	_check(off > 0.002 and _off_ahead(driving, x) < RELAID and rougher != before and absf(driving.position_x() - x) < 0.5,
			"'Bumps vary' let go at 100%% lays the ground again with rougher and smoother stretches (it was up to %.0f mm off the new shape)" % (off * 1000.0))
	var patch_before: Dictionary = sim.soil_patch(under, soft_x)
	over.value = 5.0
	over.drag_ended.emit(true)
	_check(_off_ahead(driving, x) < RELAID and _heights_ahead(driving, x) != rougher and sim.soil_patch(under, soft_x) != patch_before and _land_lies_as_ground(driving, x) < 1e-4,
			"'Varies over' let go at 5 m lays it again in shorter stretches, moves the soft and hard patches with them, and the land behind follows")
	var rock := soils.index_of("rock")
	var name := soils.names[under]
	_check(driving._patch_words({ "soil": under, "patch_firm": 0.85, "patch_grip": 0.92 }) == "Soft " + name.to_lower() and driving._patch_words({ "soil": under, "patch_firm": 1.15, "patch_grip": 1.07 }) == "Hard " + name.to_lower()
			and driving._patch_words({ "soil": under, "patch_firm": 1.04, "patch_grip": 1.02 }) == name and driving._patch_words({ "soil": rock, "patch_firm": 0.92, "patch_grip": 0.94 }) == "Slick rock"
			and driving._patch_words({ "soil": rock, "patch_firm": 1.1, "patch_grip": 1.06 }) == "Grippy rock" and sim.rig_readings()["stations"][0].has("patch_firm"),
			"the dash names a patch that is soft or hard enough to feel ('%s'; on rock, slick or grippy), and says nothing of one that is not" % driving._patch_words({ "soil": under, "patch_firm": 0.85, "patch_grip": 0.92 }))
	# the rig set down again: the land is the same land
	var laid := _heights_ahead(driving, x)
	var patch_laid: Dictionary = sim.soil_patch(under, soft_x)
	driving.place_rig_at(driving.position_x())
	_check(_heights_ahead(driving, x) == laid and sim.soil_patch(under, soft_x) == patch_laid, "setting the rig down again leaves the ground and its patches as they were")
	soils.set_value(under, SoilTable.BUMPS_VARY, shipped[1])
	soils.set_value(under, SoilTable.PATCH_LENGTH, shipped[2])
	driving.tuning.ground_shape_changed.emit()
	_check(_heights_ahead(driving, x) == before and soils.value(under, SoilTable.STRENGTH_VARIES) == shipped[0] and soils.value(under, SoilTable.BUMPS_VARY) == shipped[1]
			and soils.value(under, SoilTable.PATCH_LENGTH) == shipped[2], "and set back as they were the ground is the ground it was")
	driving.tuning._follow = true
	driving.tuning._follow_box.set_pressed_no_signal(true)


# The physics' ground from 4 m to 104 m ahead of x, every quarter metre.
func _heights_ahead(driving: Driving, x: float) -> PackedFloat64Array:
	var heights := PackedFloat64Array()
	for k in 400:
		heights.append(driving.sim.ground_height(_on_column(x + 4.0 + k * 0.25)))
	return heights


# The nearest place the physics holds a height at: between two it runs straight, and a rock's side is steep.
func _on_column(x: float) -> float:
	return snappedf(x, RigSim.column_width())


# The furthest the physics' ground over those 100 m is from what its source now says it should be.
# The physics holds a height every 0.05 m and runs straight between them, so on the roughest ground it is
# up to 0.12 mm off the source between two of them, by where the rig happens to have come to rest
# (0.04 to 0.12 mm seen); ground not laid again is millimetres off. RELAID tells the two apart.
const RELAID := 5e-4
func _off_ahead(driving: Driving, x: float) -> float:
	var heights := _heights_ahead(driving, x)
	var most := 0.0
	for k in heights.size():
		most = maxf(most, absf(heights[k] - driving.ground.height(_on_column(x + 4.0 + k * 0.25))))
	return most


# How far the picture the ground view draws a chunk from is from the ground's source and the physics'
# patches: x the most any column's top is off the source's height (m), y the most any layer's tint is off
# how firm the physics says that soil lies there.
func _drawn_off(driving: Driving, chunk: int) -> Vector2:
	var pixels := driving.sim.chunk_pixels(chunk)
	var image := Image.create_from_data(pixels["width"], pixels["height"], false, Image.FORMAT_RGBAF, pixels["data"])
	var worst := Vector2.ZERO
	for column in RigSim.chunk_columns():
		var at := (chunk * RigSim.chunk_columns() + column) * RigSim.column_width()
		worst.x = maxf(worst.x, absf(pixels["base"] + image.get_pixel(column, 0).r - driving.ground.height(at)))
		for layer: int in pixels["height"]:
			var pixel := image.get_pixel(column, layer)
			if pixel.a > 0.0:
				worst.y = maxf(worst.y, absf(pixel.a - driving.sim.soil_patch(roundi(pixel.g), at)["firm"]))
	return worst


# The surface tuning panel, the damage panel and the day panel all open together, each whole on a
# 1920 x 1080 screen and clear of one another, of the dash and of where the mini map starts.
func _the_panels_fit(driving: Driving, when: String) -> void:
	var screen := driving.get_viewport().get_visible_rect()
	var tuning := driving.tuning.get_global_rect()
	var damage := driving.damage_panel.get_global_rect()
	var day := driving.day_panel.get_global_rect()
	var dash := driving.dash.get_global_rect()
	var whole := screen.grow(-8.0)
	var map_top := screen.size.y - FloatingPanel.EDGE - driving.mini_map_panel.starts_size.y   # the mini map starts in the bottom right corner
	_check(screen.size == Vector2(1920.0, 1080.0) and driving.tuning.visible and driving.damage_panel.visible and driving.day_panel.visible
			and whole.encloses(tuning) and whole.encloses(damage) and whole.encloses(day)
			and not tuning.intersects(dash) and not tuning.intersects(damage) and not tuning.intersects(day) and not damage.intersects(day) and not day.intersects(dash) and day.end.y < map_top
			and driving.tuning.get_combined_minimum_size().y <= tuning.size.y + 0.5,
			"%s the three tuning panels fit the screen, whole and clear of each other and the dash: surfaces %d to %d down and %d wide, damage %d to %d, land and day %d to %d (the screen is %d x %d, the dash starts %d across, the mini map %d down)" % [
			when, roundi(tuning.position.y), roundi(tuning.end.y), roundi(tuning.size.x), roundi(damage.position.y), roundi(damage.end.y), roundi(day.position.y), roundi(day.end.y), roundi(screen.size.x), roundi(screen.size.y), roundi(dash.position.x), roundi(map_top)])


var _screen_was := Vector2i.ZERO   # the size of the test's own window


# The surface tuning panel is at its biggest with a slider moved, when the row says where it started as
# well: with every slider of a soil moved as far as it goes, soil by soil, the panel must still fit.
func _every_slider_moved(driving: Driving) -> void:
	var tuning := driving.tuning
	var tuned_were: Array[Dictionary] = _main.soils._tuned.duplicate(true)
	var whole := driving.get_viewport().get_visible_rect().grow(-8.0)
	var dash := driving.dash.get_global_rect()
	var fits := true
	var widest := 0.0
	var tallest := 0.0
	for soil in _main.soils.ids.size():
		tuning._pick(soil, true)
		for row: Dictionary in tuning._rows:
			var slider: HSlider = row["slider"]
			slider.value = slider.min_value if slider.value > 0.5 * (slider.min_value + slider.max_value) else slider.max_value - slider.step
		tuning._status.text = SAVED_FAR_AWAY
		var needs := Rect2(tuning.global_position, tuning.get_combined_minimum_size())
		fits = fits and whole.encloses(needs) and not needs.intersects(dash) and not needs.intersects(driving.damage_panel.get_global_rect()) and not needs.intersects(driving.day_panel.get_global_rect())
		widest = maxf(widest, needs.size.x)
		tallest = maxf(tallest, needs.end.y)
	_check(fits, "with every slider of a soil moved, and the line saying where it was saved, the surface panel still fits whichever soil it shows (%d wide at its widest, down to %d at its tallest)" % [roundi(widest), roundi(tallest)])
	_main.soils._tuned.assign(tuned_were)   # not by the sliders: one cannot give back a value that lies between its steps
	_main.soils.changed.emit()
	tuning._follow = true
	tuning._follow_box.set_pressed_no_signal(true)


# The damage panel opens with the tuning panel, and what is set on it is what the drive goes by.
func _the_damage_settings(driving: Driving) -> void:
	var panel := driving.damage_panel
	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.pressed = true
	driving._unhandled_key_input(key)
	var shown := panel.visible and driving.tuning.visible
	driving._unhandled_key_input(key)
	_check(shown and not panel.visible and not driving.tuning.visible, "T opens the damage settings with the tuning panel, and shuts them again")
	var tyres: HSlider = panel.sliders["tyres"]
	tyres.value = 3.0
	var set_to: float = driving.blows.tuning.strength["tyres"]
	tyres.value = tyres.max_value
	var top: float = driving.blows.tuning.holds("tyres")
	tyres.value = 1.0
	_check(driving.blows.tuning == driving.damage and set_to == 3.0 and top == 0.0 and driving.damage.strength["tyres"] == 1.0,
			"a strength slider sets what the drive goes by (tyres to 3x, then all the way up to never, then back to as built)")
	driving.damage.on = false
	var marks := driving.blows.bends
	var spared := driving.blows.land(Vector2(0.0, 0.0), Vector2.UP, 5.0e6, 5.0e4)
	driving.damage.on = true
	_check(spared == 0 and driving.blows.bends == marks, "and with damage off a blow that would fold the frame leaves it as it was")


# The obstacle panel (F3): a shape drawn there and put down ahead of the rig is in the ground the rig drives,
# and kept in the obstacles file.
func _the_obstacle_panel(driving: Driving) -> void:
	var all := Obstacles.shared()
	var panel := driving.obstacle_panel
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F3
	key.pressed = true
	driving._unhandled_key_input(key)
	var shown := driving.obstacle_box.visible
	var came_with := all.kinds.size()
	_check(shown and came_with >= 3 and panel.kind == all.kinds[0] and is_equal_approx(panel.sliders["length"].value, all.kinds[0]["length"])
			and not all.kinds.any(func(kind: Dictionary) -> bool: return kind["on"]),
			"F3 opens the obstacle panel on the first of the %d obstacles the game comes with, none of them in use" % came_with)
	_check(driving.obstacle_box._scroll == null and panel.get_combined_minimum_size().y >= 200.0 and panel.get_parent() == driving.obstacle_box,
			"and what it holds shows: it is not squeezed inside a second scroller (Jim's report: the obstacles panel is empty)")
	panel.new_kind()
	var mine := panel.kind
	var canvas := panel.canvas
	# the mouse draws a peak in the middle of the drawing: down at the top of the paper, across a little, and up
	var top := Vector2(0.5 * canvas.size.x, ObstacleCanvas.INSET)
	for step in 3:
		var event: InputEventMouse = InputEventMouseButton.new() if step != 1 else InputEventMouseMotion.new()
		event.position = top + Vector2(12.0 if step > 0 else 0.0, 0.0)
		if event is InputEventMouseButton:
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = step == 0
		canvas._gui_input(event)
	var drawn: float = mine["shape"][Obstacles.SAMPLES / 2]
	panel.sliders["length"].value = 6.0
	panel.sliders["tall"].value = 0.6
	_check(all.kinds.size() == came_with + 1 and mine["name"] == "Obstacle 1" and not mine["on"] and drawn == 1.0 and mine["length"] == 6.0 and mine["tall"] == 0.6,
			"New starts an obstacle of the player's own, the mouse draws its shape and the sliders set how long and how tall it is")
	var x := driving.position_x()
	var put := panel.put_ahead()
	var lies := driving.ground.obstacles_between(x, x + 60.0)
	var mid: float = 0.5 * (lies[0]["from"] + lies[0]["to"]) if lies.size() == 1 else x
	var quarter: float = lerpf(lies[0]["from"], lies[0]["to"], 0.25) if lies.size() == 1 else x   # (clear of the drawn peak, too sharp for the ground's columns)
	var laid := absf(driving.sim.ground_height(quarter) - driving.ground.height(quarter))
	var file: Variant = JsonFile.read(OBSTACLES)
	_check(put and lies.size() == 1 and lies[0]["placed"] and lies[0]["from"] > x + 5.0 and laid < 0.002 and driving.ground.height(quarter) - driving.ground.height(lies[0]["from"] - 0.5) > 0.1 and absf(driving.position_x() - x) < 0.5,
			"put down ahead of the rig, it lies in the ground the rig drives, %.0f m on (%.2f m high there; laid %.4f m off, %d there, the rig %.2f m from where it stood)" % [mid - x, driving.ground.shape(mid), laid, lies.size(), driving.position_x() - x])
	_check(file is Dictionary and file["kinds"].size() == came_with + 1 and file["placed"].size() == 1 and file["kinds"][came_with]["name"] == "Obstacle 1",
			"and the obstacles file has it, with the one put down")
	_check(canvas.undo() and mine["shape"][Obstacles.SAMPLES / 2] < 1.0, "Undo takes the stroke back")
	panel.show_kind(all.kinds[0])
	driving._unhandled_key_input(key)
	driving._unhandled_key_input(key)
	var here := driving.obstacle_here()
	_check(not here.is_empty() and is_same(here["kind"], mine) and is_same(panel.kind, mine) and driving.obstacle_box.visible and panel.says.text.contains("Obstacle 1")
			and driving.obstacle_words().begins_with("Ahead: Obstacle 1, "),
			"the line at the top names the obstacle the rig is coming to (%s), and F3 opens the panel on it (%s)" % [driving.obstacle_words(), panel.says.text])
	driving.place_rig_at(mid)
	_check(driving.obstacle_words() == "On: Obstacle 1", "on it, the line says so (%s)" % driving.obstacle_words())
	driving.place_rig_at(x)
	# the three sliders for all obstacles as a whole
	var run: Obstacles.Run = driving.ground._obstacles
	var was_long: float = here["to"] - here["from"]
	var was_high := run.height(mid)
	var came_every := run.between(x, x + 4000.0).size()
	panel.sliders["stretch"].value = 2.0
	panel.sliders["severe"].value = 0.5
	all.touch()
	var stretched := run.between(mid - 1.0, mid + 1.0)
	var kept: Variant = JsonFile.read(OBSTACLES)
	_check(stretched.size() == 1 and is_equal_approx(stretched[0]["to"] - stretched[0]["from"], 2.0 * was_long) and absf(run.height(mid) - 0.5 * was_high) < 1e-6 and was_high > 0.1
			and kept["all"]["stretch"] == 2.0 and kept["all"]["severe"] == 0.5,
			"the sliders for all obstacles together: stretched 2x the one ahead is %.1f m long from %.1f, and at half as severe %.2f m high from %.2f; the file keeps them" % [
			stretched[0]["to"] - stretched[0]["from"] if stretched.size() == 1 else 0.0, was_long, run.height(mid), was_high])
	panel.sliders["stretch"].value = 1.0
	panel.sliders["severe"].value = 1.0
	var starter: Dictionary = all.kinds[0]
	starter["on"] = true
	all.touch()
	var once := run.between(x, x + 6000.0).size()
	panel.sliders["often"].value = 3.0
	all.touch()
	var thrice := run.between(x, x + 6000.0).size()
	panel.sliders["often"].value = 1.0
	starter["on"] = false
	all.touch()
	_check(came_every == 1 and once >= 2 and thrice > 2 * once - 2 and all.often == 1.0 and all.severe == 1.0 and all.stretch == 1.0,
			"and 3x as often, %s comes %d times in 6 km where it came %d times" % [starter["name"], thrice - 1, once - 1])
	all.remove(mine)
	all.touch()
	panel.show_kind(all.kinds[0])
	driving.relay_ground()
	driving._unhandled_key_input(key)
	_check(not driving.obstacle_box.visible and driving.ground.obstacles_between(x, x + 60.0).is_empty() and all.placed.is_empty(), "deleted, it is gone from the ground, and F3 puts the panel away")


# The clock runs as the rig drives, and the light on the land, the rig and the sky follows it.
func _the_day_goes_by(driving: Driving) -> void:
	var clock: DayClock = driving.clock
	_check(clock == _main.trip.clock and clock.hour > DayClock.START_HOUR and clock.hour < DayClock.START_HOUR + 0.5 and driving.progress.text.contains(" AM"),
			"the trip's clock has run on from nine as the rig drove (%s), and shows by the distance" % clock.words())
	var place := driving.ground.on_map(driving.position_x())
	var look: ShaderMaterial = driving.sky.material
	clock.hour = 12.0
	driving._show_the_day(place)
	var noon: Color = driving._day_tint.color
	var noon_sky: Color = look.get_shader_parameter("zenith")
	clock.hour = 23.0
	driving._show_the_day(place)
	var night: Color = driving._day_tint.color
	var night_sky: Color = look.get_shader_parameter("zenith")
	_check(noon == Color.WHITE and night.get_luminance() < 0.3 and night.b > night.r and night_sky.get_luminance() < noon_sky.get_luminance() * 0.2
			and float(look.get_shader_parameter("night")) == 1.0,
			"at noon the rig shows in its own colours, at eleven at night it and the land are dim and blue and the stars are out")
	clock.hour = 13.5
	driving._show_the_day(place)


func _the_two_maps(driving: Driving) -> void:
	var panel := driving.top_map_panel
	var strip := driving.top_map
	var x := driving.position_x()
	match _frames:
		340:
			var route: RouteGround = driving.ground
			var place := route.route.place_at(route.km_at(x))
			var on_map: Vector2 = _main.map.pixel_of(place[0], place[1])
			_check(driving.mini_map_panel.visible and driving.mini_map._centre.distance_to(on_map) < 0.05,
					"the mini map keeps the rig in its middle (%.3f of a map pixel off)" % driving.mini_map._centre.distance_to(on_map))
			var mini_map := driving.mini_map
			var apart := true
			for a in mini_map._written.size():
				for b in a:
					apart = apart and not mini_map._written[a].intersects(mini_map._written[b])
			_check(mini_map._shown.size() >= 2 and apart, "it names the country round the rig, no name over another (%d names)" % mini_map._shown.size())
			_check(mini_map._here().begins_with("22°") and mini_map._here().contains("S 13"), "and gives the rig's coordinates (%s)" % mini_map._here())
			MapLayers.shared().show_group(MapNames.GROUPS.find("Towns"), false)
			var heading := driving.mini_map._heading
			_check(heading.y > 0.9 and absf(heading.x) < 0.3, "and its arrow points the way the route runs, north from Alice Springs")
			var reading := roundi(x / strip._step)
			var held := reading - strip._first
			_check(held > 0 and held < strip._heights.size() and absf(strip._heights[held] - route.height(reading * strip._step)) < 1e-4
					and strip._first * strip._step <= x - TopMap.BEHIND * strip._span and (strip._first + strip._heights.size() - 1) * strip._step >= x + (1.0 - TopMap.BEHIND) * strip._span,
					"the top map holds the ground from %.0f m behind the rig to %.0f m ahead" % [TopMap.BEHIND * strip._span, (1.0 - TopMap.BEHIND) * strip._span])
			_check(not panel._bar.visible, "a map's bar and grip are out of sight until the mouse is over it")
			_panel_was = panel.get_rect()
			_mouse_moves(panel.position + Vector2(40.0, 12.0), Vector2.ZERO, false)
		342:
			var towns := 0
			for n in driving.mini_map._shown:
				towns += int(_main.map.names().group[n] == MapNames.GROUPS.find("Towns"))
			_check(towns == 0 and FileAccess.file_exists(LAYERS), "with Towns switched off no town is named, and the switch is kept")
			MapLayers.shared().show_group(MapNames.GROUPS.find("Towns"), true)
			_check(panel._bar.visible and panel._grip.visible, "and show when it is")
			_mouse_button(MOUSE_BUTTON_LEFT, panel.position + Vector2(40.0, 12.0), true)
		344:
			_mouse_moves(_panel_was.position + Vector2(40.0, 12.0) + Vector2(-200.0, 300.0), Vector2(-200.0, 300.0), true)
		346:
			_mouse_button(MOUSE_BUTTON_LEFT, _panel_was.position + Vector2(40.0, 12.0) + Vector2(-200.0, 300.0), false)
		348:
			_check(panel.position.distance_to(_panel_was.position + Vector2(-200.0, 300.0)) < 1.0 and panel.size.is_equal_approx(_panel_was.size),
					"dragging a map's bar moves it (to %.0f, %.0f)" % [panel.position.x, panel.position.y])
			var kept := PanelPlaces.load_saved(PANELS).of("top_map")
			_check(not kept.is_empty() and JsonFile.vec(kept["at"]).is_equal_approx(panel.at), "and where it was put is kept")
			_mouse_moves(panel.position + panel.size - Vector2(6.0, 6.0), Vector2.ZERO, false)
		350:
			_mouse_button(MOUSE_BUTTON_LEFT, panel.position + panel.size - Vector2(6.0, 6.0), true)
		352:
			_mouse_moves(panel.position + panel.size - Vector2(6.0, 6.0) + Vector2(90.0, 50.0), Vector2(90.0, 50.0), true)
		354:
			_mouse_button(MOUSE_BUTTON_LEFT, panel.position + panel.size - Vector2(6.0, 6.0), false)
		356:
			_check(panel.size.is_equal_approx(_panel_was.size + Vector2(90.0, 50.0)) and panel.position.distance_to(_panel_was.position + Vector2(-200.0, 300.0)) < 1.0,
					"dragging its corner resizes it (to %.0f by %.0f)" % [panel.size.x, panel.size.y])
			_check(strip.size.is_equal_approx(panel.size), "and what it holds fills it")
			panel.resize_to(Vector2(10.0, 10.0))
			_check(panel.size.is_equal_approx(panel.smallest), "it cannot be made too small to use")
			panel.resize_to(Vector2(9000.0, 9000.0))
			_check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(panel.get_rect()), "or bigger than the screen")
			panel.resize_to(_panel_was.size + Vector2(90.0, 50.0))
			_mouse_button(MOUSE_BUTTON_WHEEL_UP, panel.position + panel.size * 0.5, true)
			_mouse_button(MOUSE_BUTTON_WHEEL_UP, panel.position + panel.size * 0.5, false)
			var mini := driving.mini_map_panel
			_mouse_button(MOUSE_BUTTON_WHEEL_UP, mini.position + mini.size * 0.5, true)
			_mouse_button(MOUSE_BUTTON_WHEEL_UP, mini.position + mini.size * 0.5, false)
		358:
			_check(is_equal_approx(strip._span, TopMap.STARTS_M / TopMap.ZOOM_STEP), "rolling the wheel over the top map shows less ground, closer (%.0f m)" % strip._span)
			_check(is_equal_approx(driving.mini_map._km_across, MiniMap.STARTS_KM / MapView.ZOOM_STEP), "and over the mini map, less land (%.0f km across)" % driving.mini_map._km_across)
			_check(absf(driving.camera.view_height - 10.0) < 1e-6, "and the drive's own zoom is left alone")
			panel._slider.value = 0.6
			panel._slider.drag_ended.emit(true)
			_check(absf(strip.modulate.a - 0.55) < 1e-6 and absf(float(PanelPlaces.load_saved(PANELS).of("top_map")["solid"]) - 0.55) < 1e-6,
					"the slider in the bar makes the map see-through, and that is kept")
			_key(KEY_B)
			_key(KEY_N)
		360:
			_check(not panel.visible and not driving.mini_map_panel.visible and PanelPlaces.load_saved(PANELS).of("mini_map")["shown"] == false, "B and N put the maps away")
			_key(KEY_B)
			_key(KEY_N)
		362:
			_check(panel.visible and driving.mini_map_panel.visible, "and bring them back")


# The route ahead of the rig is changed with the mouse on the mini map, while the rig drives.
func _the_route_is_changed_on_the_mini_map(driving: Driving) -> void:
	var mini := driving.mini_map
	var route: Route = _main.trip.route
	var x := driving.position_x()
	var let_go_at := _route_hold + Vector2(40.0, -6.0)
	match _frames:
		363:
			var ahead := Vector2(mini._heading.x, -mini._heading.y).normalized()
			_route_hold = mini.global_position + mini.size * 0.5 + ahead * 50.0
			_mouse_moves(_route_hold, Vector2.ZERO, false)
		364:
			_check(mini.editing != null and mini.editing._hint.distance_to(_route_hold - mini.global_position) < 2.0,
					"on the mini map the route ahead of the rig shows where the mouse can take hold of it")
			_route_km = route.length_km()
			_route_was.clear()
			for km in range(0, floori(_route_km), 5):
				_route_was.append(route.place_at(km))
			_route_x = x
			_ground_was.clear()
			for k in 400:
				_ground_was.append(driving.sim.ground_height(x - 20.0 + k * 0.25))
			_mouse_button(MOUSE_BUTTON_LEFT, _route_hold, true)
		365:
			_mouse_moves(_route_hold + Vector2(20.0, 0.0), Vector2(20.0, 0.0), true)
		366:
			_mouse_moves(let_go_at, Vector2(20.0, -6.0), true)
		367:
			var drawn := mini._instead
			_check(drawn != null and drawn.waypoints() == 4 and route.waypoints() == 2 and drawn.is_bent(1) and drawn.is_bent(2)
					and mini.place_on_screen(drawn.lons[2], drawn.lats[2]).distance_to(let_go_at - mini.global_position) < 2.0,
					"dragged, it has a waypoint under the mouse that the route bends through; the map draws that while the route itself waits")
			_mouse_button(MOUSE_BUTTON_LEFT, let_go_at, false)
		369:
			var ground: RouteGround = driving.ground
			_check(route.waypoints() == 4 and mini._instead == null and route.is_bent(1) and route.is_bent(2) and route.length_km() > _route_km + 1.0 and mini.editing.chosen == 2,
					"let go, the route is the changed one (%.0f km, was %.0f)" % [route.length_km(), _route_km])
			var per_km: float = _main.rules.game_m_per_real_km
			var leaves := route.km_at_waypoint(1) * per_km
			var moved := 0.0
			for k in 400:
				moved = maxf(moved, absf(driving.sim.ground_height(_route_x - 20.0 + k * 0.25) - _ground_was[k]))
			_check(x > _route_x and absf(driving.sim.rig_readings()["speed"]) > 0.5 and leaves - _route_x >= Driving.CHANGE_LEAD_M - 0.01,
					"it leaves the old way %.0f m ahead of where the rig was, and the rig drives on (%.1f m since)" % [leaves - _route_x, x - _route_x])
			_check(moved < 0.012 and _off_ahead(driving, x) < RELAID,
					"over the ground it was on, which is still the route's ground there (%.2f mm moved by its own wheels, %.2f mm off the source ahead)" % [moved * 1000.0, _off_ahead(driving, x) * 1000.0])
			var made := ground.place_of(route.km_at_waypoint(2) * per_km)
			_check(absf(made["lon"] - route.lons[2]) < 1e-6 and absf(made["lat"] - route.lats[2]) < 1e-6 and absf(ground.end_x - route.length_km() * per_km) < 1e-6,
					"the drive now goes by the new waypoint, and is as long as the changed route")
			_check(driving.dash._notice.begins_with("The way ahead is changed"), "the dash says so (%s)" % driving.dash._notice)
			var saved: Dictionary = JsonFile.read(SAVE)
			_check(saved["route"].size() == 4 and saved["route"][2].size() == 6, "and the trip is saved with the changed route")
			_route_made = mini.global_position + mini.place_on_screen(route.lons[2], route.lats[2])
			_mouse_button(MOUSE_BUTTON_RIGHT, _route_made, true)
			_mouse_button(MOUSE_BUTTON_RIGHT, _route_made, false)
		371:
			var off := 0.0
			for n in _route_was.size():
				var here := route.place_at(n * 5.0)
				off = maxf(off, MapData.distance_km(here[0], here[1], _route_was[n][0], _route_was[n][1]))
			_check(route.waypoints() == 3 and absf(route.length_km() - _route_km) < 1e-4 and off < 1e-4 and mini.editing.chosen == -1,
					"a right-click on the waypoint takes it out again: the route goes the way it went (%.2f m off at most), with a waypoint left where the change began" % (off * 1000.0))


# Where a place in the drive's world is on the game's screen.
func _on_screen(driving: Driving, place: Vector2) -> Vector2:
	return driving.winching.get_viewport().get_canvas_transform() * driving.space.point(place.x, place.y)


func _mouse_moves(to: Vector2, by: Vector2, held: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = _in_the_window(to)
	event.global_position = event.position
	event.relative = _in_the_window(by)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(event)


func _mouse_button(index: MouseButton, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.position = _in_the_window(at)
	event.global_position = event.position
	event.pressed = down
	Input.parse_input_event(event)


# A place on the game's screen as the window has it: events come in the window's own pixels, and the test's
# window is not the size of the screen the game lays itself out for.
func _in_the_window(on_screen: Vector2) -> Vector2:
	return root.get_final_transform().basis_xform(on_screen)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)


# The top of the driven ground is the colour the map has for the land there, down from where it was laid.
func _the_ground_is_the_lands_colour(driving: Driving, x: float) -> void:
	var chunk := floori(x / driving.stream.chunk_width())
	var material: ShaderMaterial = driving.ground_view._chunks[chunk]["node"].material
	var column := 4 * GroundView.LAND_EVERY
	var at := chunk * driving.stream.chunk_width() + column * RigSim.column_width()
	var want := driving.ground.land_colour(at)
	var behind := driving.ground.beside().place(at, 0.0)
	var land := driving.ground.beside().colour(behind[0], behind[1])
	var tint: Texture2D = material.get_shader_parameter("land_tint")
	var given := tint.get_image().get_pixel(column, 0) if tint != null else Color.BLACK
	var laid := driving.stream.laid_tops(chunk)
	_check(material.get_shader_parameter("land_share") == 1.0 and want.a > 0.0 and absf(want.r - land.r) + absf(want.g - land.g) + absf(want.b - land.b) < 0.01
			and absf(given.r - want.r) + absf(given.g - want.g) + absf(given.b - want.b) < 0.01,
			"the top of the ground driven on is the colour the map has for the land there, as the land behind is (%s)" % want.to_html(false))
	_check(absf(material.get_shader_parameter("land_from") + given.a - laid[column]) < 0.001, "down from where the ground was laid, so its own soil shows in a hole dug into it")


# Where the rig digs the driven ground down, the land's edge behind it goes down with it and shows the soil
# laid bare, and nowhere else. (A hole is made here as wheels make one: in the physics' own ground.)
func _the_land_follows_a_hole(driving: Driving, x: float) -> void:
	var backdrop := driving.backdrop
	var per := RigSim.chunk_columns()
	var width := RigSim.column_width()
	var first := ceili((x + 5.0) / width)   # a hole 1 m long and half a metre deep, 5 m ahead of the rig
	var chunk := floori(float(first + 10) / per)
	first = clampi(first, chunk * per + 2, (chunk + 1) * per - 23)
	var laid: Dictionary = driving.stream._laid[chunk]
	var before := driving.sim.ground_tops(chunk * per, per)
	var tops := before.duplicate()
	for column in range(first, first + 20):
		tops[column - chunk * per] -= 0.5
	driving.sim.set_ground_chunk(chunk, tops, laid["materials"], laid["thicknesses"])
	backdrop.ground_moved_near(x)
	var in_hole := roundi((first + 10) * width / Backdrop.SHAPE_STEP) - backdrop._shapes_first
	var beside := roundi((first + 50) * width / Backdrop.SHAPE_STEP) - backdrop._shapes_first
	var was: float = before[first + 10 - chunk * per] - laid["tops"][first + 10 - chunk * per]   # what the rig's own wheels had done there
	var soil: int = laid["materials"][(first + 10 - chunk * per) * RigSim.max_layers()]
	var colour := driving.soils.bared_colours()[soil]
	_check(absf(backdrop._moved[in_hole] - (was - 0.5)) < 0.01 and absf(backdrop._moved[beside]) < 0.05,
			"where the ground is dug half a metre down, the land's edge behind goes down with it (%.2f m), and not beside the hole (%.2f m)" % [backdrop._moved[in_hole], backdrop._moved[beside]])
	_check(backdrop._bared[in_hole * 4 + 3] == 255 and backdrop._bared[in_hole * 4] == colour.r8 and backdrop._bared[in_hole * 4 + 2] == colour.b8,
			"and the hole's far side is the colour of the %s laid bare" % driving.soils.names[soil].to_lower())
	_check(backdrop._moved_room >= 0.5, "the nearest land is drawn far enough down for it (%.2f m of room)" % backdrop._moved_room)
	driving.sim.set_ground_chunk(chunk, before, laid["materials"], laid["thicknesses"])
	backdrop.ground_moved_near(x)
	_check(absf(backdrop._moved[in_hole] - was) < 0.01, "filled in again, the land comes back up (%.2f m)" % backdrop._moved[in_hole])


# The most the small shapes the backdrop holds differ from the driven ground's, over the 20 m around x.
func _land_lies_as_ground(driving: Driving, x: float) -> float:
	var backdrop := driving.backdrop
	var route: RouteGround = driving.ground
	var worst := 0.0
	for step in range(-100, 101):
		var reading := roundi(x / Backdrop.SHAPE_STEP) + step
		var held := reading - backdrop._shapes_first
		if held < 0 or held >= Backdrop.SHAPES:
			return INF
		worst = maxf(worst, absf(backdrop._shapes[held] - route.shape(reading * Backdrop.SHAPE_STEP, false)))
	return worst


# The most the physics' ground differs from what its source says now, over the 10 m ahead of the rig.
func _off_its_source(driving: Driving, x: float) -> float:
	var most := 0.0
	for k in 40:
		var at := x + 4.0 + k * 0.25
		most = maxf(most, absf(driving.sim.ground_height(at) - driving.ground.height(at)))
	return most


# Clear the garage floor and build a rig with the tools, click by click, the way a player would.
func _build_a_rig() -> void:
	var garage: Garage = _main.garage
	_main.open_garage()
	_check(_main.garage_layer.visible and not _main.map_layer.visible, "the map leads to the garage")
	garage.shelf = RigShelf.new(RIGS)   # the player's own saved rigs are left alone
	for old in garage.shelf.names():
		garage.shelf.drop(old)
	garage._rig_name.text_changed.emit("Rock hopper")
	garage.keep_rig()
	var as_kept: Dictionary = _main.rig.to_data()
	garage._clear()
	garage._rig_name.text_changed.emit("Bare floor")
	garage.keep_rig()
	_check(garage.shelf.names() == PackedStringArray(["Bare floor", "Rock hopper"]) and garage._kept.item_count == 3, "a rig is saved under the name typed for it, and a second under another name")
	garage._kept.item_selected.emit(2)
	_check(_main.rig.to_data() == as_kept and garage._rig_name.text == "Rock hopper", "a saved rig picked from the list comes back as it was saved")
	# shared as a mod, it is offered in the list of rigs from mods and comes back from there
	garage.mods_folder = MODS   # the player's own mods are left alone
	garage.mod_folders = PackedStringArray([MODS])
	garage.maker_file = ""
	garage._maker.text = ""
	garage.share_rig()
	var unnamed := garage._notice.text
	garage._maker.text = "Game check"
	garage.share_rig()
	_check(unnamed.contains("Made by") and garage._notice.text.begins_with("Shared") and FileAccess.file_exists(MODS.path_join("game_check.rock_hopper/rigs/rock_hopper.json")) and garage._shared.item_count == 2
			and garage._shared.get_item_text(1) == "Rock hopper, by Game check", "Share rig asks for the maker's name, then makes a mod of the rig, and it shows among the rigs from mods: %s" % garage._notice.text)
	garage._clear()
	garage._shared.item_selected.emit(1)
	_check(_main.rig.to_data() == as_kept and garage._notice.text.contains("by Game check"), "a rig picked from a mod comes onto the floor as it was shared")
	# a rig code: copied, pasted back onto a cleared floor, and undone
	var code := RigCode.make(_main.rig.as_built().to_data(true))
	garage._clear()
	garage.paste_code("rubbish, no code here")
	var refused_code: String = garage._notice.text
	var still_bare: bool = _main.rig.tubes.is_empty()
	garage.paste_code("my rig: " + code)
	_check(still_bare and refused_code.contains("not a rig code") and _main.rig.tubes.size() == as_kept["tubes"].size() and _main.rig.parts.size() == as_kept["parts"].size()
			and garage._notice.text.contains("rig code") and code.length() < 4000, "Paste rig code builds the rig from its code (%d letters), and turns away text that is no code: %s" % [code.length(), garage._notice.text])
	garage.undo()
	garage.undo()
	_check(_main.rig.to_data() == as_kept, "and undo brings back the rig that was")
	garage.undo()
	garage.undo()
	for file: String in ["game_check.rock_hopper/rigs/rock_hopper.json", "game_check.rock_hopper/mod.json", "game_check.rock_hopper/preview.png", "game_check.rock_hopper/rigs", "game_check.rock_hopper", ""]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MODS.path_join(file)))
	garage.look_for_mods()
	_check(_main.rig.to_data() == as_kept and garage._shared.item_count == 1, "undo brings back the rig that was, and a mod taken out of the folder is no longer offered")
	garage.undo()
	_check(_main.rig.tubes.is_empty() and _main.rig.name == "Bare floor", "and undo puts back the rig that was on the floor")
	garage._kept.select(1)
	garage.drop_rig()
	_check(garage.shelf.names().size() == 2, "Delete asks before it throws a saved rig away")
	garage.drop_rig()
	_check(garage.shelf.names() == PackedStringArray(["Rock hopper"]), "and asked again, throws away that one only")
	garage.shelf.drop("Rock hopper")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RIGS))
	garage._clear()
	_check(garage._test_drive.disabled, "an empty floor cannot be driven")
	garage.take_up(0)
	for point: Vector2 in [Vector2(-1.3, 0.0), Vector2(1.3, 0.0), Vector2(1.5, 0.8), Vector2(0.3, 1.4), Vector2(-1.5, 0.85), Vector2(-1.3, 0.0)]:
		_click(garage, point)
	garage.in_hand.cancel()
	_check(_main.rig.tubes.size() == 5 and _main.rig.nodes.size() == 5, "six clicks weld a frame of five tubes that closes on its first point")
	garage.take_up(1)
	for point: Vector2 in [Vector2(-1.75, -0.1), Vector2(-0.7, 0.0), Vector2(-1.5, 0.85), Vector2(1.9, -0.1), Vector2(0.9, 0.0), Vector2(1.5, 0.8)]:
		_click(garage, point)
	_check(_main.rig.stations.size() == 2 and garage.check.stations[0] == "" and garage.check.stations[1] == "", "three clicks a pair hang two pairs of wheels that hold")
	var choosers := garage._tool_panel.find_children("*", "OptionButton", true, false)
	var tyres: PackedStringArray = _main.catalog.ids("tyres")
	var rims: PackedStringArray = _main.catalog.ids("rims")
	# the first list is the track pods (none: tyres and rims), then the tyres, the rims and so on
	choosers[1].select(2)
	choosers[1].item_selected.emit(2)
	choosers[2].select(3)
	choosers[2].item_selected.emit(3)
	_check(choosers.size() == 6 and _main.rig.stations[1]["tyre"] == tyres[2] and _main.rig.stations[0]["tyre"] == tyres[0], "the wheels in hand take the tyres picked from the list")
	_check(_main.rig.stations[1]["rim"] == rims[3] and _main.rig.stations[0]["rim"] == rims[0], "and the rims picked from theirs")
	garage.undo()
	garage.undo()
	_check(_main.rig.stations[1]["tyre"] == tyres[0] and _main.rig.stations[1]["rim"] == rims[0], "and undo puts the old ones back")
	var lists := choosers.size()
	garage.in_hand.fit_pods(TrackPods.ids(_main.catalog)[1])   # as the Track pods list does
	garage.refresh_panel()
	var podded := garage._tool_panel.find_children("*", "OptionButton", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	_check(_main.rig.stations[garage.in_hand.selected]["pod"] == TrackPods.ids(_main.catalog)[1] and podded < lists, "track pods picked go on in place of the tyres, and the tyre and rim lists go")
	garage.undo()
	_check(_main.rig.stations[garage.in_hand.selected]["pod"] == "", "and undo puts the tyres back")
	garage.in_hand.fit_gears("g538")
	var geared: float = _main.rig.stations[garage.in_hand.selected]["final_drive"]
	garage.undo()
	_check(is_equal_approx(geared, 5.38) and is_equal_approx(_main.rig.stations[1]["final_drive"], 4.56), "the wheels in hand take the axle gears picked, and undo puts the standard set back")
	garage.take_up(2)
	garage.in_hand.pick_up("bbv8_74")
	garage.in_hand.turn_round()
	_click(garage, Vector2(-0.55, 0.42))
	garage.in_hand.pick_up("lsv8_53")
	_check(garage.in_hand._carrying == "" and _main.rig.parts.size() == 1, "a rig takes one engine: a second is not picked up")
	var engines := PackedStringArray()
	for id in _main.catalog.placeable():
		if _main.catalog.part(id).has("engine"):
			engines.append(id)
	var engine_list: OptionButton = garage._tool_panel.find_children("*", "OptionButton", true, false)[0]
	_check(engine_list.item_count == engines.size() and engine_list.selected == engines.find("bbv8_74"), "the engine list shows every engine, with the one on the rig chosen")
	var was_at: Vector2 = _main.rig.parts[0]["at"]
	engine_list.select(4)
	engine_list.item_selected.emit(4)
	_check(_main.rig.parts.size() == 1 and _main.rig.parts[0]["part"] == engines[4] and _main.rig.parts[0]["at"] == was_at,
			"picking another engine from the list swaps it in where the old one sat (%s: %s)" % [_main.rig.parts[0]["part"], "held" if garage.check.parts[0] == "" else garage.check.parts[0]])
	garage.undo()
	_check(_main.rig.parts[0]["part"] == "bbv8_74", "and undo puts the old engine back")
	garage.in_hand.fit_upgrade("blower", true)
	var blower_on := false
	for piece in _main.rig.fitted():
		blower_on = blower_on or piece["id"] == "blower"
	_check(_main.rig.parts[0]["upgrades"] == ["blower"] and blower_on, "an upgrade ticked in the list goes on the engine")
	garage.in_hand.fit_upgrade("turbo", true)
	garage.in_hand.fit_upgrade("flywheel", true)
	garage.in_hand.fit_upgrade("blower", false)
	_check(_main.rig.parts[0]["upgrades"] == ["flywheel"], "comes off again, and one that does not fit the engine is not put on")
	garage.undo()
	garage.undo()
	garage.undo()
	_check(_main.rig.parts[0]["upgrades"] == [], "and undo takes each step back")
	garage.in_hand.selected = 0
	garage.refresh_panel()
	var pickers := garage._tool_panel.find_children("*", "ColorPickerButton", true, false)
	_check(pickers.size() == 1, "an engine picked out on the rig can be painted from the panel")
	if pickers.size() == 1:
		pickers[0].pressed.emit()
		pickers[0].color_changed.emit(Color("2a5db0"))
	garage.in_hand._set_wear(0.5)
	_check(_main.rig.parts[0]["paint"] == "2a5db0" and _main.rig.parts[0]["wear"] == 0.5, "and takes the colour picked and the rust set")
	garage.undo()
	_check(_main.rig.parts[0]["paint"] == "", "undo strips the paint again")
	garage._rust_changed(0.4)
	_check(_main.rig.rust == 0.4, "the frame rusts by its own slider")
	garage._rust_changed(0.0)
	# the bolt-on parts are listed under headings that stay open once opened, and Shift puts down several
	var parts_tool := garage.in_hand as PartTool
	var can_name: String = _main.catalog.part("jerry_can")["name"]
	garage.refresh_panel()
	_check(_button_saying(garage, can_name) == null and _button_saying(garage, "Fuel and water") != null, "the bolt-on parts are under headings, closed to begin with")
	# the crawler track's parts are in the Wheels & tracks tab, with its settings, and not among the Parts
	var sprocket_name: String = _main.catalog.part("track_sprocket")["name"]
	_check(_button_saying(garage, "Crawler tracks") == null and _button_saying(garage, sprocket_name) == null, "the Parts tab no longer lists the crawler track's parts")
	garage.take_up(1)
	(garage.in_hand as WheelTool).selected = -1
	garage.refresh_panel()
	_check(garage.in_hand is WheelTool and _button_saying(garage, sprocket_name) != null and (garage.in_hand as WheelTool).track_parts.tracks,
			"the Wheels & tracks tab lists the track's sprocket, idler and rollers to put on")
	garage.take_up(2)
	garage.refresh_panel()
	_button_saying(garage, "Fuel and water").pressed.emit()
	garage.refresh_panel()
	var can := _button_saying(garage, can_name)
	if can != null:
		can.button_down.emit()
	_check(can != null and parts_tool._carrying == "jerry_can", "a heading opens its list, and a part picked from it rides on the mouse")
	var parts_before: int = _main.rig.parts.size()
	parts_tool.several = true   # Shift held
	_click(garage, Vector2(0.3, 0.42))
	_click(garage, Vector2(0.6, 0.42))
	garage.refresh_panel()
	_check(_main.rig.parts.size() == parts_before + 2 and parts_tool._carrying == "jerry_can", "with Shift held a part put down stays in hand for the next one")
	_check(_button_saying(garage, can_name) != null, "and the list it came from is still open")
	parts_tool.several = false
	_click(garage, Vector2(0.9, 0.42))
	_check(_main.rig.parts.size() == parts_before + 3 and parts_tool._carrying == "", "without Shift the next click puts down the last")
	parts_tool.several = true
	garage.in_hand.pick_up("bbv8_74")
	_check(parts_tool._carrying == "", "Shift or no, a rig takes one engine")
	parts_tool.several = false
	for n in 3:
		garage.undo()
	garage.in_hand.cancel()
	_check(_main.rig.parts.size() == parts_before, "undo takes them off one by one")
	# a rig put by can be stood on this one and carried, strapped down (CarriedRig)
	var little: RigModel = _main.rig.copy()
	little.name = "Little one"
	garage.shelf.keep(little)
	parts_tool.open_list(PartTool.CARRY, true)
	garage.refresh_panel()
	var to_carry := _button_saying(garage, "Little one")
	if to_carry != null:
		to_carry.button_down.emit()
	var carried_part: String = parts_tool._carrying
	_click(garage, Vector2(0.2, 2.55))
	var stood: Dictionary = _main.rig.parts[-1] if _main.rig.parts.size() == parts_before + 1 else {}
	_check(to_carry != null and carried_part.begins_with(CarriedRig.PART) and not stood.is_empty() and stood["part"] == carried_part
			and _main.catalog.part(carried_part)["name"] == "Little one, carried" and _main.rig.to_data()["parts"][-1].get("rig") is Dictionary,
			"a saved rig picked under 'Carry another rig' is stood on this one, and goes in its file with it")
	garage.undo()
	garage.shelf.drop("Little one")
	# and a rig that came in a mod
	_empty(MODS)
	Mods.share_rig(little, "Game check", MODS, null, "test")
	var mods_before := garage.mods
	garage.mods = Mods.read(PackedStringArray([MODS]), _main.catalog)
	garage.refresh_panel()
	var from_mod := _button_saying(garage, "Little one, by Game check (mod)")
	if from_mod != null:
		from_mod.button_down.emit()
	carried_part = parts_tool._carrying
	_click(garage, Vector2(0.2, 2.55))
	_check(from_mod != null and carried_part.begins_with(CarriedRig.PART) and _main.rig.parts.size() == parts_before + 1 and _main.rig.parts[-1]["part"] == carried_part,
			"a rig from a mod is listed under 'Carry another rig' too, and carried the same way")
	garage.undo()
	garage.mods = mods_before
	_empty(MODS)
	parts_tool.open_list(PartTool.CARRY, false)
	garage.in_hand.cancel()
	_check(_main.rig.parts.size() == parts_before and garage.shelf.names().is_empty(), "and undo takes it off again")
	garage.in_hand.pick_up("cockpit")
	_click(garage, Vector2(0.75, 0.42))
	garage.in_hand.pick_up("fuel_cell_60")
	_click(garage, Vector2(0.2, 1.9))
	_check(garage.check.parts == PackedStringArray(["", "", "touches no tube"]), "parts on the frame hold; one put down in mid air does not")
	garage.take_up(3)
	_click(garage, Vector2(-1.75, -0.1))
	_check(RigDriveline.new(_main.rig).shafts.size() == 1, "a click on the wheels runs a shaft to them")
	_click(garage, Vector2(-0.55, 0.42))
	_click(garage, Vector2(0.6, 0.0))
	_click(garage, Vector2(1.9, -0.1))
	var driveline := RigDriveline.new(_main.rig)
	_check(driveline.shafts.size() == 2 and driveline.has_transfer_case() and _main.rig.stations[1]["shaft"].size() == 1, "a shaft drawn from the engine round a bend drives the other wheels, through a transfer case")
	garage.in_hand.fit_transfer_case("tcase_40")
	var crawler: String = RigDriveline.new(_main.rig).transfer["id"]
	garage.undo()
	_check(crawler == "tcase_40" and RigDriveline.new(_main.rig).transfer["id"] == "tcase_272", "the transfer case can be swapped for the crawler one, and undo puts the standard one back")
	garage.undo()
	_check(RigDriveline.new(_main.rig).shafts.size() == 1, "undo takes the last change back")
	_click(garage, Vector2(1.9, -0.1))
	_check(not garage._test_drive.disabled and garage._problems.text.contains("fuel cell"), "the garage says what is not held")
	_towing(garage)
	_trailer_built(garage)
	_carried_on_trailer(garage)
	_repairs(garage)
	_cut_panels(garage)
	garage._leave(garage.test_drive_requested)
	_check(_main.driving != null and _main.driving.ground is Track and not _main.garage_layer.visible, "Test drive goes out on the proving ground")


# A trailer is picked from the parts tool's list: not without a hitch on the rig; with one it is shown on the
# hitch behind the rig and counted in its numbers, undo takes it off, and it can be left in the yard.
func _towing(garage: Garage) -> void:
	var rig: RigModel = _main.rig
	garage.take_up(2)
	var tool: PartTool = garage.in_hand
	tool.open_list(PartTool.TOW, true)
	var box: Dictionary = RigHitch.ready_made()[0]
	tool.tow_rig(box["data"], box["name"])
	_check(rig.trailer.is_empty() and garage._notice.text.begins_with("Put a tow hitch on"), "with no hitch on the rig a trailer is not taken (%s)" % garage._notice.text)
	var rear := Vector2(INF, 0.0)
	for key in rig.nodes:
		if rig.nodes[key].x < rear.x:
			rear = rig.nodes[key]
	garage.remember()
	rig.add_part("rear_bar", rear + Vector2(-3.0, 1.0), false)   # put down in mid air
	garage.changed()
	tool.tow_rig(box["data"], box["name"])
	_check(rig.trailer.is_empty() and garage._notice.text.begins_with("The hitch is not on the frame"), "a hitch put down in mid air is no hitch, and the garage says why (%s)" % garage._notice.text)
	garage.undo()
	garage.remember()
	rig.add_part("rear_bar", rear + Vector2(-0.05, 0.0), false)
	garage.changed()
	tool.tow_rig(box["data"], box["name"])
	_check(rig.trailer.get("name") == "Box trailer" and (garage.view._trailer_views.size() > 0 and garage.view._trailer_views[0].visible) and garage._numbers.text.contains("Tows Box trailer") and RigHitch.towed(RigCheck.new(rig).held_copy()) != null,
			"with a tow ball on, the box trailer hangs on it behind the rig and is counted (%s)" % garage._numbers.text.get_slice("\n", garage._numbers.text.get_slice_count("\n") - 1))
	garage.undo()
	_check(rig.trailer.is_empty() and not (garage.view._trailer_views.size() > 0 and garage.view._trailer_views[0].visible), "undo takes the trailer off again")
	tool.tow_rig(box["data"], box["name"])
	tool.tow_rig({}, "")
	var left := rig.trailer.is_empty()
	for k in 3:   # back past the trailer, on and off, to before the tow ball
		garage.undo()
	_check(left and rig.trailer.is_empty() and RigHitch.of(rig).is_empty(), "left in the yard, and the tow ball taken off with undo")


# Building the trailer on the garage floor: a bare one, needing no engine; every change is the trailer the
# rig tows, the rig's own file keeps it, and "Back to the rig" brings the rig back towing it.
func _trailer_built(garage: Garage) -> void:
	var rig: RigModel = _main.rig
	var before := rig.to_data()
	var tail := Vector2(INF, 0.0)
	for key in rig.nodes:
		tail = rig.nodes[key] if rig.nodes[key].x < tail.x else tail
	garage.remember()
	rig.add_part("rear_bar", tail + Vector2(-0.1, 0.0), false)
	garage.changed()
	garage.build_trailer(true)
	var trailer := garage.model
	_check(garage.building_trailer() and trailer != rig and trailer.name == "My trailer" and rig.trailer.get("name") == "My trailer" and garage._trailer_bar.visible
			and not garage._problems.text.contains("No engine") and garage._numbers.text.contains("On the ball") and not garage._test_drive.disabled,
			"a new trailer goes on the floor: no engine asked for, its weight on the ball shown, and it is what the rig tows (%s | %s)" % [garage._numbers.text.replace("\n", " / "), garage._problems.text])
	garage.remember()
	trailer.add_part("trailer_brakes", Vector2(-1.1, 0.05), false)
	garage.changed()
	garage.save()
	var kept: Variant = JsonFile.read(garage.save_path)
	var braked := false
	for placed in (kept.get("trailer", {}) as Dictionary).get("parts", []) if kept is Dictionary else []:
		braked = braked or placed["part"] == "trailer_brakes"
	_check(braked and kept.get("name") == rig.name and RigHitch.carries(RigHitch.towed(rig), "trailer_brakes") and garage._numbers.text.contains("Brakes with"),
			"brakes put on the trailer are on the trailer the rig tows, and saved in the rig's own file")
	garage.undo()
	_check(not RigHitch.carries(RigHitch.towed(rig), "trailer_brakes"), "undo works on the trailer while it is on the floor")
	var trailer_parts := trailer.parts.size()
	garage.take_up(2)
	var offered := _button_saying(garage, "Build a new trailer") != null   # a hitch on its back tows another
	garage.back_to_rig()
	_check(offered and not garage.building_trailer() and garage.model == rig and RigHitch.towed(rig).parts.size() == trailer_parts and garage._numbers.text.contains("Tows My trailer")
			and _button_saying(garage, "Build this trailer") != null,
			"back to the rig, which tows the trailer as built (a trailer is offered one to tow too)")
	garage.build_trailer()
	_check(garage.model.name == "My trailer", "\"Build this trailer\" brings the towed one back onto the floor")
	_trailers_in_a_row(garage)
	garage._leave(garage.done)
	_check(garage.model == rig and not garage.building_trailer(), "leaving the garage brings the rig back onto the floor first")
	_main.open_garage()
	for k in 4:   # the first trailer put on the floor again twice (the second time from _trailers_in_a_row), the first, the tow ball
		garage.undo()
	_check(rig.to_data() == before, "undo on the rig takes the trailer and the tow ball off again")


# Jim's 7:06 PM report: a tow hitch on the back of the trailer pulls another trailer. Built from the trailer on
# the floor, the second goes into the first and the first into the rig; back one at a time.
func _trailers_in_a_row(garage: Garage) -> void:
	var rig: RigModel = _main.rig
	var first := garage.model
	var rear := Vector2(INF, 0.0)
	for key in first.nodes:
		rear = first.nodes[key] if first.nodes[key].x < rear.x else rear
	garage.remember()
	first.add_part("hitch_swivel", rear + Vector2(-0.1, 0.0), false)
	garage.changed()
	garage.build_trailer(true)
	var second := garage.model
	second.name = "Second trailer"
	garage._name_typed("Second trailer")
	var row := RigHitch.files(rig)
	_check(second != first and garage.front() == first and row.size() == 2 and row[1].get("name") == "Second trailer" and garage._back_button.text == "Back to My trailer"
			and garage._numbers.text.contains("swivel hitch"),
			"a trailer with a hitch on its back gets a trailer of its own on the floor, and the rig's file has both in a row (%s)" % garage._numbers.text.replace("\n", " / "))
	garage.back_one()
	_check(garage.model == first and garage.building_trailer() and garage._numbers.text.contains("Tows Second trailer") and garage.view._trailer_views.size() >= 1 and garage.view._trailer_views[0].visible,
			"back one: the first trailer is on the floor, towing the second")
	garage.back_one()
	_check(garage.model == rig and garage._numbers.text.contains("Tows 2 in a row") and garage.view._trailer_views.size() >= 2 and garage.view._trailer_views[1].visible,
			"back to the rig, which tows both in a row (%s)" % garage._numbers.text.replace("\n", " / "))
	garage.build_trailer()


# A rig to carry put down over the trailer the rig tows, touching none of the rig's own tubes, is strapped
# down on the trailer; undo takes it back off.
func _carried_on_trailer(garage: Garage) -> void:
	var rig: RigModel = _main.rig
	var before := rig.to_data()
	var rear := Vector2(INF, 0.0)
	for key in rig.nodes:
		rear = rig.nodes[key] if rig.nodes[key].x < rear.x else rear
	garage.remember()
	rig.add_part("hitch_swivel", rear + Vector2(-0.1, 0.0), false)
	garage.changed()
	garage.build_trailer(true)
	garage.back_to_rig()
	var hitch := RigHitch.of(rig)
	var towed := RigHitch.towed(rig)
	if hitch.is_empty() or towed == null:
		_check(false, "the rig has a hitch and tows a bare trailer, to carry a rig on")
		return
	var id := CarriedRig.stock(rig.catalog, JsonFile.read(RigHitch.NEW_TRAILER))
	var tall: float = rig.catalog.part(id)["size"][1]
	var pose := RigHitch.pose(hitch, towed, garage.view._floor)
	var spot := Vector2(pose[0], pose[1]) + Vector2(-1.1, 0.5 * tall).rotated(pose[2])   # standing on the trailer's deck
	var parts_before := rig.parts.size()
	garage.take_up(2)
	var tool: PartTool = garage.in_hand
	tool.pick_up(id)
	tool.press(spot)
	var on_trailer := false
	for placed: Dictionary in RigHitch.towed(rig).parts:
		on_trailer = on_trailer or String(placed["part"]) == id
	_check(rig.parts.size() == parts_before and on_trailer and garage._notice.text.begins_with("Strapped down on the trailer") and rig.trailer["parts"][-1].get("rig") is Dictionary,
			"a rig to carry put down on the trailer behind is strapped down on the trailer, not the rig (%s)" % garage._notice.text)
	garage.undo()
	var gone := true
	for placed: Dictionary in RigHitch.towed(rig).parts:
		gone = gone and String(placed["part"]) != id
	_check(gone and rig.parts.size() == parts_before, "undo takes it off the trailer again")
	for k in 2:   # the trailer put on, and the hitch
		garage.undo()
	_check(rig.to_data() == before, "and the trailer and the hitch with more undo")


# The workshop's counter: a rig that comes in bent is not mended unasked, and its frame can stay bent as long
# as the driver likes. Each single thing is mended when its button is pressed, which cannot be undone; with
# the frame bent only the frame tool is not handed over, and parts still go on and come off.
func _repairs(garage: Garage) -> void:
	var rig: RigModel = _main.rig
	var built := rig.to_data()
	var money: int = _main.book.money
	var roof := Vector2.ZERO   # the middle of the highest tube
	for tube in rig.tubes:
		var middle: Vector2 = (rig.nodes[tube[0]] + rig.nodes[tube[1]]) / 2.0
		if middle.y > roof.y:
			roof = middle
	var op := RigBend.blow(rig, roof, Vector2(0.0, -1.0), 2e6, 4000.0)
	if op.is_empty():
		_check(false, "a blow on the roof bends the rig built in the garage")
		return
	RigBend.apply(rig, op)
	rig.stations[0]["flats"] = 2
	garage.take_up(0)
	_main.open_garage()
	var said := garage._notice.text
	var frame_shut := garage._tool_buttons[0].disabled
	for i in range(1, garage._tool_buttons.size()):
		frame_shut = frame_shut and not garage._tool_buttons[i].disabled
	garage.take_up(0)
	_check(rig.is_damaged() and garage.bent() and _main.book.money == money and garage.in_hand is RepairTool and frame_shut and said.begins_with("The rig has come in with damage")
			and _button_saying(garage, "Repair all: $540") != null and _button_saying(garage, "Straighten the frame: $450") != null and _button_saying(garage, "Touch up the scrapes: free") != null,
			"a bent rig comes into the garage as it is: the Repairs tab is up with its prices, nothing is charged, and only the frame tool is not handed over")
	garage.remember()
	_button_saying(garage, "tyre (2 flat): $45").pressed.emit()
	_check(_main.book.money == money - 45 and rig.stations[0]["flats"] == 1 and garage.bent() and garage._undo.is_empty() and garage._undo_button.disabled and garage._notice.text.contains("The bill: $45")
			and _button_saying(garage, "tyre: $45") != null,
			"one flat tyre mended bills $45 and leaves the other flat and the frame bent; undo does not bring the flat back (%s)" % garage._notice.text)
	garage.take_up(2)
	var parts_before := rig.parts.size()
	garage.in_hand.pick_up("jerry_can")
	_click(garage, rig.nearest_on_tubes(roof)["at"])
	var can := rig.parts.size() - 1
	_check(garage.in_hand is PartTool and rig.parts.size() == parts_before + 1 and rig.straight["parts"].size() == rig.parts.size() and garage.check.parts[can] == "",
			"with the frame still bent a part goes on the bent roof tube and holds")
	garage.in_hand.selected = can
	garage.in_hand.delete()
	_check(rig.parts.size() == parts_before and rig.straight["parts"].size() == parts_before, "and comes off again")
	garage.out_for_a_drive()
	rig.stations[1]["blown"] = 1
	garage.back_from_a_drive()
	_check(garage.bent() and rig.stations[1]["blown"] == 0 and rig.stations[0]["flats"] == 1 and _main.book.money == money - 45 and garage._notice.text.contains("still to do"),
			"a test drive does not straighten for free a frame that went out bent (%s)" % garage._notice.text)
	garage.take_up(Garage.REPAIRS)
	_button_saying(garage, "Straighten the frame").pressed.emit()
	garage.take_up(0)
	_check(not garage.bent() and rig.is_damaged() and rig.stations[0]["flats"] == 1 and _main.book.money == money - 495 and garage.in_hand is FrameTool and garage._tool_buttons[Garage.REPAIRS].text == "Repairs (2)",
			"with the frame straightened ($450) the frame tool is back, and the other flat and the scrapes are still there to choose")
	garage.take_up(Garage.REPAIRS)
	_button_saying(garage, "Repair all: $45").pressed.emit()
	_check(not rig.is_damaged() and rig.to_data() == built and _main.book.money == money - 540 and _button_saying(garage, "Repair") == null,
			"'Repair all' does what is left, and the rig is as it was built")
	garage.take_up(0)


# The panel builder, used the way a player would: click round an outline, move it, reshape it, paint it, stencil it.
func _cut_panels(garage: Garage) -> void:
	var rig: RigModel = _main.rig
	var held := garage.check.held_copy()
	var weighed := RigWeights.new(held, RigDriveline.new(held)).mass
	garage.take_up(4)
	var tool: PanelTool = garage.in_hand
	for point: Vector2 in [Vector2(0.2, 0.02), Vector2(1.28, 0.02), Vector2(1.45, 0.78), Vector2(0.3, 0.9)]:
		_click(garage, point)
	_check(rig.panels.is_empty() and tool.busy(), "four clicks with the Panels tool put down an outline, and nothing is cut yet")
	_click(garage, Vector2(0.2, 0.02))
	_check(rig.panels.size() == 1 and tool.selected == 0 and garage.check.panels[0] == "" and rig.panels[0]["points"].size() == 4, "a click on the first point again cuts the panel, and on the frame it holds")
	_check(garage._numbers.text.contains("%d kg" % roundi(weighed + rig.panel_mass(0))), "the rig weighs the panel's %.1f kg more" % rig.panel_mass(0))
	_click(garage, Vector2(5.0, 5.0))
	for point: Vector2 in [Vector2(3.0, 3.0), Vector2(3.6, 3.0), Vector2(3.6, 3.5)]:
		_click(garage, point)
	tool.key(KEY_ENTER)
	_check(rig.panels.size() == 2 and tool.selected == 1 and garage.check.panels[1] != "" and garage._problems.text.contains("Panel 2"), "Enter cuts an outline too; a panel cut in mid air is not held, and the garage says so")
	var area := rig.panel_area(1)
	tool.press(Vector2(3.45, 3.15))
	tool.drag(Vector2(2.0, 2.0))
	tool.drag(Vector2(0.45, 0.95))
	tool.release(Vector2(0.45, 0.95))
	_check(garage.check.panels[1] == "" and is_equal_approx(rig.panel_area(1), area) and rig.panels[1]["points"][0].is_equal_approx(Vector2(0.0, 0.8)), "dragged onto the frame it holds, the same shape as it was cut")
	garage.undo()
	_check(rig.panels[1]["points"][0].is_equal_approx(Vector2(3.0, 3.0)) and tool.selected == -1, "and one undo puts it back where it was")
	_click(garage, Vector2(0.8, 0.4))
	_check(tool.selected == 0, "a click on a panel picks it out")
	tool.press(Vector2(1.45, 0.78))
	tool.drag(Vector2(1.47, 0.6))
	tool.drag(Vector2(1.6, 0.5))
	tool.release(Vector2(1.6, 0.5))
	_check(rig.panels[0]["points"][2].is_equal_approx(Vector2(1.6, 0.5)), "one of its points dragged reshapes it")
	tool.press(Vector2(1.6, 0.5))
	tool.drag(Vector2(0.9, 0.3))
	tool.drag(Vector2(0.1, 0.4))
	tool.release(Vector2(0.1, 0.4))
	_check(RigModel.outline_ok(rig.panels[0]["points"]) and not rig.panels[0]["points"][2].is_equal_approx(Vector2(0.1, 0.4)), "but not across its own edges")
	_click(garage, Vector2(0.74, 0.02))
	_check(rig.panels[0]["points"].size() == 5 and rig.panels[0]["points"][1].is_equal_approx(Vector2(0.74, 0.02)), "a click on an edge puts a new point there")
	tool.hover(Vector2(0.74, 0.02))
	tool.delete()
	_check(rig.panels[0]["points"].size() == 4 and rig.panels.size() == 2, "Delete over a point takes that point out")
	var pickers := garage._tool_panel.find_children("*", "ColorPickerButton", true, false)
	var sheets := garage._tool_panel.find_children("*", "OptionButton", true, false)
	_check(pickers.size() == 1 and sheets.size() == 1, "the panel picked out has its sheet and its paint in the tool's panel")
	if pickers.size() == 1 and sheets.size() == 1:
		pickers[0].pressed.emit()
		pickers[0].color_changed.emit(Color("2a5db0"))
		sheets[0].select(1)
		sheets[0].item_selected.emit(1)
	_check(rig.panels[0]["paint"] == "2a5db0" and rig.panels[0]["stock"] == _main.catalog.ids("panel_stock")[1], "and takes the colour and the sheet picked there")
	tool.pick_stencil("n7")
	_click(garage, Vector2(3.0, 3.0))
	_check(rig.panels[0]["stickers"].is_empty(), "a stencil in hand is not sprayed on thin air")
	_click(garage, Vector2(0.7, 0.4))
	_check(rig.panels[0]["stickers"].size() == 1 and rig.panels[0]["stickers"][0]["art"] == "n7" and tool.stencil == 0, "a click on the panel sprays it there")
	tool.press(Vector2(0.72, 0.42))
	tool.drag(Vector2(0.76, 0.4))
	tool.drag(Vector2(0.8, 0.35))
	tool.drag(Vector2(2.5, 2.5))
	tool.release(Vector2(2.5, 2.5))
	_check(rig.panels[0]["stickers"][0]["at"].is_equal_approx(Vector2(0.78, 0.33)) and rig.panels[0]["points"].size() == 4, "and it can be dragged about the panel, but not off it")
	var sliders := garage._tool_panel.find_children("*", "HSlider", true, false)
	_check(sliders.size() == 3, "a stencil picked out has its size and its turn beside the panel's rust")
	if sliders.size() == 3:
		sliders[1].drag_started.emit()
		sliders[1].value = 0.5
	_check(is_equal_approx(rig.panels[0]["stickers"][0]["size"], 0.5), "and takes the size set")
	var shown := 0
	for picture in garage.view._rig_view.find_children("*", "PanelArt", true, false):
		shown += 1 + picture.get_child_count()
	_check(shown == 3, "the rig's picture has both panels and the stencil on them")
	tool.delete()
	_check(rig.panels[0]["stickers"].is_empty() and rig.panels.size() == 2, "Delete takes off the stencil picked out, not the panel")
	garage.undo()
	_check(rig.panels[0]["stickers"].size() == 1, "undo sprays it back")
	_click(garage, Vector2(3.4, 3.1))
	tool.delete()
	_check(rig.panels.size() == 1 and tool.selected == -1, "Delete with a panel picked out takes the panel off")
	var saved := RigModel.new(_main.catalog)
	saved.read(rig.to_data())
	_check(saved.panels.size() == 1 and saved.panels[0]["stickers"].size() == 1, "the panel and its stencil are kept with the rig")


# The button in the garage's tool panel whose words hold these, or null.
func _button_saying(garage: Garage, words: String) -> Button:
	for button: Button in garage._tool_panel.find_children("*", "Button", true, false):
		if button.text.contains(words):
			return button
	return null


func _click(garage: Garage, at: Vector2) -> void:
	garage.in_hand.press(at)
	garage.in_hand.release(at)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])


# An obstacle shared from the panel is a mod, and comes back from the mods folder as one of the player's own.
func _obstacles_shared(driving: Driving) -> void:
	var all := Obstacles.shared()
	var panel := driving.obstacle_panel
	var home := Mods.home
	_empty(MODS)
	Mods.home = { "folder": MODS, "folders": PackedStringArray([MODS]), "maker_file": MODS.path_join("maker.json"), "build": "test", "catalog": _main.catalog }
	DirAccess.make_dir_recursive_absolute(MODS)
	panel.look_for_mods()
	var mine := panel.kind
	var had := all.kinds.size()
	panel.share_kind()
	var unnamed := panel.says.text
	Mods.keep_maker("Game check")
	panel.share_kind()
	_check(unnamed.contains("name first") and panel.says.text.begins_with("Shared") and panel.from_mods.item_count == 2 and panel.from_mods.get_item_text(1) == "%s, by Game check" % mine["name"],
			"Share this one asks for the maker's name, then makes a mod of the obstacle shown, and it shows among those from mods: %s" % panel.says.text)
	panel.from_mods.item_selected.emit(1)
	var taken := panel.kind
	_check(all.kinds.size() == had + 1 and taken != mine and taken["id"] != mine["id"] and taken["on"] and taken["name"] == mine["name"] + " 2" and taken["shape"] == mine["shape"]
			and taken["length"] == mine["length"] and taken["tall"] == mine["tall"] and taken["not_on"] == mine["not_on"],
			"picked from there it joins the player's own under a free name, in use, with the same drawing and rules")
	all.remove(taken)
	panel.show_kind(mine)
	panel._list_kinds()
	all.touch()
	# a collection: someone's mod of obstacles, laid on the road as it is, mixed with the player's own or alone
	var pack := MODS.path_join("other.obstacle_pack")
	DirAccess.make_dir_recursive_absolute(pack)
	_write(pack.path_join("mod.json"), JSON.stringify({ "format": 1, "id": "other.obstacle_pack", "name": "Bumpy pack", "author": "Other" }))
	var rows := []
	for name: String in ["Pack bump A", "Pack bump B"]:
		var row := Obstacles.as_shared(mine)
		row["name"] = name
		row["every_m"] = 60.0
		row["not_on"] = []
		row["shape"] = Array(row["shape"])
		rows.append(row)
	_write(pack.path_join("obstacles.json"), JSON.stringify({ "kinds": rows }))
	panel.look_for_mods()
	var tick := _tick_saying(panel.collections, "Bumpy pack, by Other (2)")
	if tick != null:
		tick.button_pressed = true
	var x := driving.position_x()
	var laid := driving.ground.obstacles_between(x, x + 3000.0)
	var from_pack := laid.filter(func(one: Dictionary) -> bool: return one["kind"].has("from"))
	_check(tick != null and all.collections_on.has("other.obstacle_pack") and all.from_mods.size() == 2 and from_pack.size() > 3
			and JsonFile.read(all.path).get("collections_on", []) == ["other.obstacle_pack"],
			"a collection ticked in the panel is laid on the road with the player's own, and kept ticked (%d of its obstacles in 3 km)" % from_pack.size())
	var own := _tick_saying(panel.collections, "My own obstacles")
	if own != null:
		own.button_pressed = false
	laid = driving.ground.obstacles_between(x, x + 3000.0)
	_check(own != null and not all.mine_on and laid.all(func(one: Dictionary) -> bool: return one["kind"].has("from") or one["placed"]) and not laid.is_empty(),
			"with the player's own unticked only the collection is laid")
	if own != null:
		own.button_pressed = true
	if tick != null:
		tick = _tick_saying(panel.collections, "Bumpy pack")
		tick.button_pressed = false
	laid = driving.ground.obstacles_between(x, x + 3000.0)
	_check(all.mine_on and all.collections_on.is_empty() and all.from_mods.is_empty() and not laid.any(func(one: Dictionary) -> bool: return one["kind"].has("from")),
			"and ticked back, the road is the player's own again")
	driving.relay_ground()
	_empty(MODS)
	Mods.home = home


func _tick_saying(box: Node, begins: String) -> CheckBox:
	for child in box.get_children():
		if child is CheckBox and child.text.begins_with(begins):
			return child
	return null


# The player's settings shared as a mod, someone else's taken up, and their own put back.
# A mod turned off and on again on the Mods and sharing screen, and a mod's parts on the shelves.
func _mods_on_and_off() -> void:
	var screen: ModsScreen = _main.planner.mods_screen
	var home := Mods.home
	_empty(MODS)
	var kit := MODS.path_join("other.kit")
	DirAccess.make_dir_recursive_absolute(kit)
	_write(kit.path_join("mod.json"), JSON.stringify({ "format": 1, "id": "other.kit", "name": "Big kit", "author": "Other" }))
	_write(kit.path_join("parts.json"), JSON.stringify({ "tyres": { "mud_40": { "like": "mud_37", "name": "40 in mud terrain", "radius": 0.508 } } }))
	Mods.home = { "folder": MODS, "folders": PackedStringArray([MODS]), "maker_file": MODS.path_join("maker.json"), "build": "test", "catalog": _main.catalog,
			"off_file": MODS.path_join("mods_off.json"), "order_file": MODS.path_join("mods_order.json") }
	screen.bring_up()
	var row := _row_saying(screen._list, "Big kit, by Other")
	_check(row != null and _row_text(row).ends_with("1 part") and _main.catalog.has("tyres", "other.kit/mud_40") and _main.catalog.tyre("other.kit/mud_40")["radius"] == 0.508,
			"a mod with a part is listed with it, and its tyre is on the shelf: %s" % (_row_text(row) if row != null else "no row"))
	if row != null:
		(row.get_child(0) as Button).pressed.emit()
	screen.look()
	row = _row_saying(screen._list, "Big kit, by Other")
	_check(row != null and _row_text(row).ends_with("turned off") and (row.get_child(0) as Button).text.contains("Off") and screen.mods.off.size() == 1 and screen.mods.found.is_empty()
			and Mods.off_ids() == PackedStringArray(["other.kit"]), "its switch turns it off, and it is listed as off: %s" % screen._notice.text)
	if row != null:
		(row.get_child(0) as Button).pressed.emit()
	screen.look()
	_check(screen.mods.found.size() == 1 and screen.mods.off.is_empty(), "and on again")
	DirAccess.make_dir_recursive_absolute(MODS.path_join("abe.kit"))
	_write(MODS.path_join("abe.kit/mod.json"), JSON.stringify({ "format": 2, "id": "abe.kit", "name": "Abe's kit", "author": "Abe", "made_for": { "build": "test" } }))
	screen.look()
	var first: HBoxContainer = _row_saying(screen._list, "Abe's kit")
	var was: Array = screen.mods.listed.map(func(one: Dictionary) -> String: return one["id"])
	for child in first.get_children() if first != null else []:
		if child is Button and child.text == "Down":
			child.pressed.emit()
	screen.look()
	_check(was == ["abe.kit", "other.kit"] and screen.mods.listed.map(func(one: Dictionary) -> String: return one["id"]) == ["other.kit", "abe.kit"] and _row_text(_row_saying(screen._list, "Big kit")).begins_with("1. "),
			"Down moves a mod lower in the load order, and the list shows it there")
	screen.put_away()
	_main.catalog._data["tyres"].erase("other.kit/mud_40")
	_empty(MODS)
	Mods.home = home


# The row in `list` whose words begin so (after its place in the list, "2. ", if it has one), or null.
func _row_saying(list: Node, begins: String) -> HBoxContainer:
	for row in list.get_children():
		if row is VBoxContainer and row.get_child_count() > 0:   # a mod's rows on the Mods and sharing screen
			row = row.get_child(0)
		if row is HBoxContainer and (_row_text(row).begins_with(begins) or _row_text(row).get_slice(". ", 1).begins_with(begins) and _row_text(row).get_slice(". ", 0).is_valid_int()):
			return row
	return null


func _row_text(row: HBoxContainer) -> String:
	for child in row.get_children():
		if child is Label:
			return child.text
	return ""


func _settings_shared() -> void:
	var screen: ModsScreen = _main.planner.mods_screen
	var home := Mods.home
	var own := "user://game_check_beside"
	_empty(MODS)
	_empty(own)
	DirAccess.make_dir_recursive_absolute(own)
	Mods.home = { "folder": MODS, "folders": PackedStringArray([MODS]), "maker_file": MODS.path_join("maker.json"), "build": "test", "catalog": _main.catalog }
	_main.beside = own
	_main._read_settings()   # the game's own values: this folder has no settings yet
	var sand: int = _main.soils.index_of("dry_sand")
	screen.bring_up()
	screen._maker.text = "Game check"
	screen._maker.text_changed.emit("Game check")
	screen.share_settings()
	_check(screen.visible and screen._notice.text.contains("no settings of your own") and screen.mods.found.is_empty(), "with every slider where the game set it there are no settings to share: %s" % screen._notice.text)
	# the player's own: firmer sand and a longer kilometre
	_main.soils.set_value(sand, "firmness", 2.0)
	_main.soils.save_tuning(own.path_join(SettingsFile.SOILS))
	_main.rules.game_m_per_real_km = 300.0
	_main.rules.save_tuning(_main._scale_path())
	screen._title.text = "Firm sand"
	screen.share_settings()
	_check(screen._notice.text.begins_with("Shared") and screen._from.item_count == 2 and screen._from.get_item_text(1) == "Firm sand, by Game check: soils, map scale and water"
			and FileAccess.file_exists(MODS.path_join("game_check.settings_firm_sand/settings/soil_tuning.json")), "the player's settings are shared as a mod, listed with what it holds: %s" % screen._notice.text)
	# someone else's settings, with a value far out of range and a file that is no settings file
	var theirs := MODS.path_join("other.settings_soft")
	DirAccess.make_dir_recursive_absolute(theirs.path_join("settings"))
	_write(theirs.path_join("mod.json"), JSON.stringify({ "format": 1, "id": "other.settings_soft", "name": "Soft going", "author": "Other" }))
	_write(theirs.path_join("settings/soil_tuning.json"), JSON.stringify({ "soils": { "dry_sand": { "firmness": 0.5, "rubber_grip": 1.0e12, "made_up": 3 } } }))
	_write(theirs.path_join("settings/damage_tuning.json"), JSON.stringify({ "on": true, "frame": 4.0, "tyres": "strong" }))
	_write(theirs.path_join("settings/passwords.json"), "{}")
	screen.look()
	var soft := -1
	for item in screen._from.item_count:
		if screen._from.get_item_text(item).begins_with("Soft going, by Other"):
			soft = item
	screen._from.select(soft)
	screen.use_chosen()
	var damage: Variant = JsonFile.read(own.path_join(SettingsFile.DAMAGE))
	_check(soft > 0 and screen.mods.refused.size() == 1 and is_equal_approx(_main.soils.value(sand, "firmness"), 0.5) and is_equal_approx(_main.soils.value(sand, "rubber_grip"), 1.3)
			and damage is Dictionary and damage["frame"] == 4.0 and not damage.has("tyres") and is_equal_approx(_main.rules.game_m_per_real_km, 300.0) and not screen._back.disabled,
			"settings taken from a mod are in use at once, each value held inside its slider's range, and what the mod does not hold is left as it was: %s" % screen._notice.text)
	screen._back.pressed.emit()
	_check(is_equal_approx(_main.soils.value(sand, "firmness"), 2.0) and is_equal_approx(_main.soils.value(sand, "rubber_grip"), _main.soils.book_value(sand, "rubber_grip"))
			and not FileAccess.file_exists(own.path_join(SettingsFile.DAMAGE)) and screen._back.disabled and not DirAccess.dir_exists_absolute(own.path_join(_main.SETTINGS_PUT_BY)),
			"Put my own back brings the player's settings back as they were: %s" % screen._notice.text)
	screen.put_away()
	_empty(own)
	_empty(MODS)
	Mods.home = home
	_main.beside = ""
	_main._read_settings()


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)


# Take a test's folder away, with all that is in it.
func _empty(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for sub in DirAccess.get_directories_at(folder):
		_empty(folder.path_join(sub))
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
