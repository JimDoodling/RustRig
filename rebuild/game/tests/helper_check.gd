extends SceneTree
## Test: the helper's own game (RemoteCommands): a program lays a route, takes a rig, tries a build of its own,
## sets off, is set down along the route, drives, reports and comes back to the map, all by writing a file and
## reading the answer, and nothing of the player's own game is written.
## godot --headless --path rebuild/game -s tests/helper_check.gd -- --helper     (exit code 0 = all passed)

const ROUTE := [[139.369520783424, -25.908332116066], [139.416798338941, -25.8154774451725]]
const PLAYERS := ["user://trip.json", "user://rig.json", "user://haulage.json", "user://panels.json", "user://diggings.json", "user://pack.json", "user://map_layers.json"]
const WAIT := 6000   # frames an answer, or what it set going, is waited for

var _failed := 0
var _main: Node
var _frames := 0
var _step := -1
var _sent_at := 0
var _steps: Array[Array] = []   # [the command, what its answer must be (a Callable taking the answer)]
var _was := {}                  # when each of the player's own files was last written, before the game began
var _pedals := false            # the helper has its foot down
var _throttle := 1.0            # how hard, and which way (under 0: the back pedal)
var _heavy: Dictionary = {}      # a heavy rig that tows a trailer of its own, for the tow rating checks
var _reverse: Variant = null    # the pedals' file's "reverse", if any
var _route_km := 0.0
var _data := {}                 # the rig file the game gave
var _from_x := 0.0              # where the rig stood when the game began to drive it
var _wants_kept := false
var _torn := false
var _torn_from := -1.0
var _marked := false
var _marked_at := 0
var _saw_chip := false          # the dash said the game was driving


func _initialize() -> void:
	Seasons.left_out = true  # this check is not about the seasons: the same on any real day
	for file: String in PLAYERS:
		_was[file] = FileAccess.get_modified_time(file) if FileAccess.file_exists(file) else 0
	# A helper's own games are kept in user://helper: set them aside for the check and put them back after it
	# (it once emptied the folder, and with it a helper's mods, obstacles and reports).
	var helper := ProjectSettings.globalize_path("user://helper")
	var kept := ProjectSettings.globalize_path(KEPT)
	if DirAccess.dir_exists_absolute(helper) and not DirAccess.dir_exists_absolute(kept):
		DirAccess.rename_absolute(helper, kept)
	_clear(helper)
	for file: String in [RemoteCommands.COMMAND_FILE, RemoteCommands.RESULT_FILE, RemoteDrive.DRIVE_FILE, RemoteDrive.STATE_FILE]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_steps = [
		[{ "do": "state" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["screen"] == "map" and a["helper_game"] == true, "the game started with --helper says it is the helper's game, on the map: %s" % a)
			_check(FileAccess.file_exists(RemoteCommands.ALIVE_FILE) and not RemoteCommands.helpers_game_up(true),
					"it keeps a file fresh that tells the player's game to leave the commands and the pedals to it, and takes them itself")
			_check(_main.save_path.begins_with("user://helper/") and _main.rig_path.begins_with("user://helper/") and _main.garage.save_path.begins_with("user://helper/")
					and _main.garage.shelf.folder.begins_with("user://helper/") and _main.report.folder.begins_with("user://helper/") and _main._beside_game("x").begins_with("user://helper/")
					and _main._book_path().begins_with("user://helper/") and _main._scale_path().begins_with("user://helper/") and Obstacles.shared().path.begins_with("user://helper/"),
					"it keeps its trip, rig, shelf, book, scale, obstacles and reports in a folder of its own")],
		[{ "do": "fly" }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["said"].contains("No such command"), "a command it does not know is refused in words: '%s'" % a["said"])],
		[{ "do": "drive" }, func(a: Dictionary) -> void:
			_check(not a["ok"] and _main.driving == null, "with no route laid it will not set off: '%s'" % a["said"])],
		[{ "do": "route", "pack": "australia", "scale": 100, "heights": 1.0, "water": 0.2, "points": ROUTE }, func(a: Dictionary) -> void:
			_route_km = a.get("route_km", 0.0)
			_check(a["ok"] and a["pack"] == "australia" and a["scale"] == 100.0 and is_equal_approx(a["water"], 0.2) and _route_km > 9.0 and _route_km < 13.0 and a["can_drive"] == ""
					and is_equal_approx(a["drive_km"], snappedf(_route_km * 0.1, 0.01)) and _main.trip.route.waypoints() == 2 and _main.trip.at_km == 0.0,
					"a route is laid on the map at the scale asked for: %s" % a["said"])
			_check(FileAccess.file_exists("user://helper/trip.json") and FileAccess.file_exists("user://helper/route_scale.json"), "and kept in the helper's own files")],
		[{ "do": "route", "points": [ROUTE[0], [150.0, -40.0]] }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["said"].contains("sea") and is_equal_approx(a["route_km"], _route_km), "a route with a place in the sea is refused and the old one stays: '%s'" % a["said"])],
		[{ "do": "route", "points": [ROUTE[0], [10.0, 50.0]] }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["said"].contains("off the map"), "so is one with a place off the map: '%s'" % a["said"])],
		[{ "do": "parts" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["parts"].size() > 20 and a["tyres"].has("mud_37") and a["tyres"]["mud_37"]["name"] != "" and a["axles"].size() >= 2, "it tells what is on the shelves to build with")],
		[{ "do": "rig_file" }, func(a: Dictionary) -> void:
			_data = a.get("data", {})
			_check(a["ok"] and _data.get("format") == float(RigModel.FORMAT) and _data["tubes"].size() > 5, "it gives the rig as it stands as a rig file")
			# the helper tries a build of its own: the same rig on other tyres, and a tube more
			_data["name"] = "Helper's try"
			_data["parts"].append({ "part": "toolbox", "at": [-0.6, 0.6], "flip": false })   # to mend with by the road
			for station: Dictionary in _data["stations"]:
				station["tyre"] = "mud_37"
			var nodes: Array = _data["nodes"].keys()
			_data["tubes"].append([nodes[0], nodes[nodes.size() - 1]])
			_steps[_step + 1][0]["data"] = _data],
		[{ "do": "rig", "keep": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["rig"] == "Helper's try" and a["kg"] > 500 and a["long_m"] > 2.0 and a["can_drive"] == true and a["problems"] is Array,
					"a build of the helper's own is taken as the rig: %s kg, %s m long, problems %s" % [a.get("kg"), a.get("long_m"), a.get("problems")])
			_check(_main.rig.name == "Helper's try" and FileAccess.file_exists("user://helper/rig.json") and RigShelf.new("user://helper/rigs").has("Helper's try"),
					"and kept as the helper's rig and on its own shelf")],
		[{ "do": "rig", "data": { "format": RigModel.FORMAT, "name": "Broken", "nodes": { "a": [0, 0] }, "tubes": [["a", "b"]] } }, func(a: Dictionary) -> void:
			_check(not a["ok"] and _main.rig.name == "Helper's try", "a rig file that cannot be read is refused in words and the rig stays: '%s'" % a["said"])],
		[{ "do": "rigs" }, func(a: Dictionary) -> void:
			_check(a["ok"] and "Helper's try" in a["helper_rigs"] and a["player_rigs"] is Array, "the two shelves are listed: %s, %s" % [a.get("helper_rigs"), a.get("player_rigs")])],
		[{ "do": "share", "what": "rig" }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["said"].contains("Made by"), "nothing is shared without a maker's name: '%s'" % a["said"])],
		[{ "do": "share", "what": "rig", "maker": "Helper check" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["mod"] == "helper_check.helper_s_try" and FileAccess.file_exists("user://helper/mods/helper_check.helper_s_try/rigs/helper_s_try.json"), "the helper's rig is shared as a mod in its own mods folder: '%s'" % a["said"])
			var bad := "user://helper/mods/broken.mod"
			DirAccess.make_dir_recursive_absolute(bad)
			FileAccess.open(bad.path_join("mod.json"), FileAccess.WRITE).store_string("{ not a mod")],
		[{ "do": "share", "what": "obstacle", "name": "Washout" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["mod"] == "helper_check.obstacle_washout", "and an obstacle of its list: '%s'" % a["said"])
			var theirs := "user://helper/mods/other.settings_soft/settings"
			DirAccess.make_dir_recursive_absolute(theirs)
			FileAccess.open(theirs.get_base_dir().path_join("mod.json"), FileAccess.WRITE).store_string(JSON.stringify({ "format": 1, "id": "other.settings_soft", "name": "Soft going", "author": "Other" }))
			FileAccess.open(theirs.path_join("soil_tuning.json"), FileAccess.WRITE).store_string(JSON.stringify({ "soils": { "dry_sand": { "firmness": 0.5, "rubber_grip": 99.0 } } }))],
		[{ "do": "rig_code" }, func(a: Dictionary) -> void:
			_check(a["ok"] and String(a.get("code", "")).begins_with(RigCode.PREFIX) and RigCode.read(a["code"], _main.catalog)["ok"], "'rig_code' gives the helper's rig as a rig code that reads back")],
		[{ "do": "mod_order", "mod": "other.settings_soft", "by": -5 }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["order"][0] == "other.settings_soft", "'mod_order' moves a mod to the top of the load order: %s" % [a.get("order")])],
		[{ "do": "mods" }, func(a: Dictionary) -> void:
			var ids: Array = a["mods"].map(func(one: Dictionary) -> String: return one["id"])   # in load order: the one moved to the top first
			var by_id := {}
			for one: Dictionary in a["mods"]:
				by_id[one["id"]] = one
			_check(a["ok"] and ids.size() == 3 and a["order"] == ids and ids[0] == "other.settings_soft" and a["turned_away"].size() == 1 and a["maker"] == "Helper check"
					and by_id.get("helper_check.helper_s_try", {}).get("rigs") == ["Helper's try"] and by_id.get("helper_check.obstacle_washout", {}).get("obstacles") == ["Washout"]
					and by_id.get("other.settings_soft", {}).get("settings") == ["soil_tuning.json"] and not a["own_settings_put_by"]
					and a["own_obstacles"].size() >= 3, "the mods are listed with what each holds, and the broken one as turned away: %s; %s" % [ids, a["turned_away"]])],
		[{ "do": "rig", "name": "Long-travel buggy", "data": JsonFile.read("res://data/rigs/long_travel_buggy.json") }, func(_a: Dictionary) -> void: pass],
		[{ "do": "mod_rig", "name": "Helper's try" }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.rig.name == "Helper's try" and a["left_off"] == 0 and a["can_drive"] == true, "a rig is taken from a mod: '%s'" % a["said"])],
		[{ "do": "collection", "mod": "helper_check.obstacle_washout", "on": true, "mine": false }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["collections_on"] == ["helper_check.obstacle_washout"] and not a["mine_on"] and a["laid_from_collections"] == ["Washout (helper_check.obstacle_washout)"],
					"a mod of obstacles is laid on the road as a collection, without the helper's own: '%s'" % a["said"])],
		[{ "do": "collection", "mod": "helper_check.obstacle_washout", "on": false, "mine": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["collections_on"].is_empty() and a["mine_on"] and a["laid_from_collections"].is_empty(), "and back to its own: '%s'" % a["said"])],
		[{ "do": "collection", "mod": "other.settings_soft", "on": true }, func(a: Dictionary) -> void:
			_check(not a["ok"], "a mod with no obstacles is no collection: '%s'" % a["said"])],
		[{ "do": "mod_obstacle", "name": "Washout" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["name"] == "Washout 2" and Obstacles.shared().kind_of(int(a["obstacle_id"]))["on"], "an obstacle from a mod joins the helper's own, in use: '%s'" % a["said"])
			Obstacles.shared().remove(Obstacles.shared().kind_of(int(a["obstacle_id"])))
			Obstacles.shared().touch()],
		[{ "do": "mod_settings", "mod": "other.settings_soft" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["files"] == ["soil_tuning.json"] and a["soils"]["dry_sand"]["firmness"] == 0.5 and a["soils"]["dry_sand"]["rubber_grip"] == 1.3 and DirAccess.dir_exists_absolute("user://helper/settings_before_mods"),
					"a mod's settings are taken up, each value held in its slider's range, and the helper's own put by: '%s'" % a["said"])],
		[{ "do": "own_settings" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["soils"]["dry_sand"]["firmness"] != 0.5 and not DirAccess.dir_exists_absolute("user://helper/settings_before_mods"), "and its own are put back: '%s'" % a["said"])],
		[{ "do": "mod_on", "mod": "other.settings_soft", "on": false }, func(a: Dictionary) -> void:
			var ids: Array = a["mods"].map(func(one: Dictionary) -> String: return one["id"])
			_check(a["ok"] and a["off"] == ["other.settings_soft"] and not ids.has("other.settings_soft"), "a mod is turned off: '%s', off %s" % [a["said"], a.get("off")])],
		[{ "do": "mod_settings", "mod": "other.settings_soft" }, func(a: Dictionary) -> void:
			_check(not a["ok"], "and what it holds is not to be had: '%s'" % a["said"])],
		[{ "do": "mod_on", "mod": "other.settings_soft", "on": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["off"].is_empty(), "and on again: '%s'" % a["said"])
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://helper/mods_off.json"))
			for file: String in ["helper_check.helper_s_try/rigs/helper_s_try.json", "helper_check.helper_s_try/rigs", "helper_check.helper_s_try/mod.json", "helper_check.helper_s_try", "helper_check.obstacle_washout/obstacles.json",
					"helper_check.obstacle_washout/mod.json", "helper_check.obstacle_washout", "other.settings_soft/settings/soil_tuning.json", "other.settings_soft/settings", "other.settings_soft/mod.json", "other.settings_soft",
					"broken.mod/mod.json", "broken.mod", "../maker.json", ""]:
				DirAccess.remove_absolute(ProjectSettings.globalize_path("user://helper/mods".path_join(file)))],
		[{ "do": "rig", "name": "Nobody's" }, func(a: Dictionary) -> void:
			_check(not a["ok"], "a rig on neither shelf is not found: '%s'" % a["said"])],
		[{ "do": "place", "km": 1.0 }, func(a: Dictionary) -> void:
			_check(not a["ok"], "the rig is not set down anywhere while the map is up: '%s'" % a["said"])],
		[{ "do": "drive" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["screen"] == "drive" and _main.driving != null and _main.driving.ground is RouteGround, "it sets off along the route: '%s'" % a["said"])],
		[{ "do": "place", "km": 2.0 }, func(a: Dictionary) -> void:
			var at: float = (_main.driving.ground as RouteGround).km_at(_main.driving.position_x())
			_check(a["ok"] and absf(at - 2.0) < 0.3, "the rig is set down 2 km along the route: at km %.2f, '%s'" % [at, a["said"]])
			var told: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(not FileAccess.file_exists(RemoteDrive.DRIVE_FILE) and told is Dictionary and told.get("screen") == "drive",
					"a helper that only sends commands (no pedals' file) is told the state on the drive too")
			_pedals = true],
		[{ "do": "state" }, func(a: Dictionary) -> void:   # a good second later
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(state is Dictionary and state.get("screen") == "drive" and state.get("helper_game") == true and state.get("control") == "remote" and state.get("rig") == "Helper's try",
					"on the drive the state says which screen, whose game and who has the pedals")
			_check(_main.driving.remote.live and absf(_main.driving.sim.rig_readings()["speed"]) > 0.3, "and the helper's foot moves the rig: %.1f m/s" % _main.driving.sim.rig_readings()["speed"])
			_pedals = false
			# the engine is torn off its mounts, on both copies of the rig
			var driving: Driving = _main.driving
			for piece in driving.rig.fitted():
				if piece["def"].has("engine"):
					for rig: RigModel in driving.blows._rigs:
						rig.parts[piece["of"]]["broken"] = true
			driving.blows._note_broken()],
		[{ "do": "place", "km": 2.0 }, func(a: Dictionary) -> void:   # stood still, so that the wheels do not turn the engine
			_check(a["ok"], "the rig with the dead engine is stood still")],
		[{ "do": "state" }, func(_a: Dictionary) -> void:   # a good second later
			_check(not RigHarm.engine_runs(_main.driving.rig) and _main.driving.sim.rig_readings()["engine_speed"] < 1.0, "an engine torn off its mounts stops: %.0f rpm" % (_main.driving.sim.rig_readings()["engine_speed"] * 60.0 / TAU))],
		[{ "do": "mend" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["lines"] is Array and not a["lines"].is_empty() and String(a["lines"][0]).contains("lash the engine"), "mending by command says what was done: %s" % [a.get("lines")])],
		[{ "do": "state" }, func(_a: Dictionary) -> void:   # a good second later
			_check(RigHarm.engine_runs(_main.driving.rig) and _main.driving.sim.rig_readings()["engine_speed"] * 60.0 / TAU > 300.0, "and the engine lashed back down is running again: %.0f rpm" % (_main.driving.sim.rig_readings()["engine_speed"] * 60.0 / TAU))],
		[{ "do": "place", "km": 3.0 }, func(a: Dictionary) -> void:   # off the ground the full throttle above dug up
			_check(a["ok"], "the rig is set down afresh")],
		[{ "do": "cruise", "kmh": 20, "for_m": 40 }, func(a: Dictionary) -> void:
			var driving: Driving = _main.driving
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(a["ok"] and driving.remote.cruise.ended == "arrived" and driving.position_x() - _from_x > 38.0 and driving.position_x() - _from_x < 50.0 and driving.remote.cruise.stuck.is_empty() and absf(driving.sim.rig_readings()["speed"]) < 0.5,
					"the game drives 40 m by itself and pulls up: %.1f m made, ended '%s', %s" % [driving.position_x() - _from_x, driving.remote.cruise.ended, driving.remote.cruise.last])
			_check(not driving.remote.live and driving.remote.chip() == "" and state is Dictionary and state.get("cruise") is Dictionary, "and lets the pedals go")
			_check(_wants_kept, "a pedals file written while the game drove (brakes on, then gone quiet) took nothing from what its driving asks for"),
			func() -> bool:
				if _from_x == 0.0:
					_from_x = _main.driving.position_x()
					_saw_chip = false
					_marked = false
				if _main.driving.remote.cruise.on and not _marked:   # once it is driving: a helper's pedals file, brakes on, which then goes quiet
					_marked = true
					_marked_at = _frames
					_main.driving.remote.cruise.wants["four_wheel"] = true
					FileAccess.open(RemoteDrive.DRIVE_FILE, FileAccess.WRITE).store_string(JSON.stringify({ "seq": _frames + 100000, "engage": 4, "throttle": 0.0, "brake": 1.0, "handbrake": true, "name": "Check" }))
				_saw_chip = _saw_chip or (_main.driving.dash._shown["helper"] == "AUTO DRIVE" and _main.driving.remote.control() == "auto")
				if _main.driving.remote.cruise.on and _marked and _frames - _marked_at > 20:
					_wants_kept = _main.driving.remote.cruise.wants.get("four_wheel") == true
				return not _main.driving.remote.cruise.on and _frames - _sent_at > 30],
		[{ "do": "cruise", "kmh": 20, "for_m": 30 }, func(a: Dictionary) -> void:
			var driving: Driving = _main.driving
			var told := " / ".join(driving.remote.cruise.last)
			_check(a["ok"] and _torn and told.contains("stopped to mend") and told.contains("lash the engine") and RigHarm.engine_runs(driving.rig),
					"an engine torn off while the game drives: it pulls up and lashes it back down: %s" % told)
			_check(driving.remote.cruise.ended == "arrived" and driving.position_x() - _torn_from > 28.0, "and drives on to where it was going: %.1f m made, ended '%s'" % [driving.position_x() - _torn_from, driving.remote.cruise.ended]),
			func() -> bool:
				var driving: Driving = _main.driving
				if _torn_from < 0.0:
					_torn_from = driving.position_x()
				if driving.remote.cruise.on and not _torn and driving.position_x() - _torn_from > 6.0:
					_torn = true
					for piece in driving.rig.fitted():
						if piece["def"].has("engine"):
							for rig: RigModel in driving.blows._rigs:
								rig.parts[piece["of"]]["broken"] = true
					driving.blows._note_broken()
				return _torn and not driving.remote.cruise.on],
		[{ "do": "cruise", "kmh": 20 }, func(a: Dictionary) -> void:
			_check(_saw_chip, "while it drove the dash said AUTO DRIVE")
			_check(a["ok"] and _main.driving.remote.cruise.on and _main.driving.remote.cruise.until_x == _main.driving.ground.end_x, "with no distance given it drives for the end of the route: '%s'" % a["said"])
			Input.action_press("go")],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			Input.action_release("go")
			_check(not _main.driving.remote.cruise.on and _main.driving.remote.cruise.ended == "player" and not _main.driving.remote.live, "the player's foot on the pedal takes the rig back from it: ended '%s'" % _main.driving.remote.cruise.ended)],
		[{ "do": "script", "steps": [{ "do": "place", "km": 1.0 }, { "do": "cruise", "kmh": 25, "for_m": 30 }, { "do": "fly", "go_on": true }, { "do": "wait", "seconds": 0.5 }, { "do": "map" }] }, func(a: Dictionary) -> void:
			var diary := FileAccess.get_file_as_string("user://helper/play_log.txt")
			_check(a["ok"] and _main.driving == null and _main.trip.at_km > 1.2 and _main.trip.at_km < 1.6, "a script of steps is run in order, waiting for its cruise: back on the map at km %.2f" % _main.trip.at_km)
			_check(diary.contains("script step 5 of 5, map") and diary.contains(": arrived") and diary.contains("No such command"), "and the diary has each step and what the game's driving did"),
			func() -> bool: return _main.commands._steps.is_empty() and _frames - _sent_at > 30],
		[{ "do": "roam", "km_each": 3, "scale": 100, "kmh": 30, "reports": false }, func(a: Dictionary) -> void:
			var driving: Driving = _main.driving
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(a["ok"] and driving != null and driving.remote.cruise.on and absf(_main.trip.route.length_km() - 3.0) < 0.2 and _main.commands._roam["routes"] >= 1,
					"roaming, the game lays a route of its own (%.1f km) and drives it" % _main.trip.route.length_km())
			_check(state is Dictionary and state.get("roam") is Dictionary and state["roam"]["on"] == true and state.get("control") == "auto", "and the state says so"),
			func() -> bool: return _main.driving != null and _main.driving.position_x() - _main.driving.ground.x_at(0.0) > 25.0],
		[{ "do": "stop" }, func(a: Dictionary) -> void:
			_check(a["ok"] and not _main.driving.remote.cruise.on and _main.commands._roam.is_empty() and _main.driving.remote.cruise.ended == "stopped", "stop ends the roaming and pulls the rig up"),
			func() -> bool: return not _main.driving.remote.cruise.on],
		[{ "do": "report", "words": "the helper saw nothing wrong" }, func(a: Dictionary) -> void:
			var page: String = a.get("folder", "").path_join(Report.PAGE)
			_check(a["ok"] and a["folder"].replace("\\", "/").contains("/helper/reports/") and FileAccess.file_exists(page) and FileAccess.get_file_as_string(page).contains("Says: the helper saw nothing wrong"),
					"a report with the helper's words goes in the helper's own reports: %s" % a.get("folder"))],
		[{ "do": "route", "points": ROUTE }, func(a: Dictionary) -> void:
			_check(not a["ok"] and _main.driving != null, "no route is laid from the drive: '%s'" % a["said"])],
		[{ "do": "map" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["screen"] == "map" and _main.driving == null and a["at_km"] > 0.2, "back on the map, the place on the route is kept: km %s" % a.get("at_km"))],
		[{ "do": "proving_ground" }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.driving != null and not (_main.driving.ground is RouteGround), "the proving ground is driven by command too")],
		# Muse 2026-12-10: obstacles made and put down at exact metres by command, for a test course
		[{ "do": "obstacle", "kind": { "name": "Check ledge", "length": 6 } }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["said"].contains("shape"), "a kind with no shape is refused in words: '%s'" % a["said"])],
		[{ "do": "obstacle", "kind": { "name": "Check ledge", "shape": [0, 1, 1, 1, 0], "length": 6, "tall": 0.3, "size": [1, 1] } }, func(a: Dictionary) -> void:
			var kind := Obstacles.shared().kind_of(int(a.get("obstacle_id", 0)))
			_check(a["ok"] and kind.get("name") == "Check ledge" and not kind["on"] and is_equal_approx(kind["tall"], 0.3) and a["kind"]["steepest_deg"] > 5.0,
					"a kind is made live, laid only where put: '%s'" % a["said"])
			var ground: GroundSource = _main.driving.ground
			var long: float = 6.0 * Obstacles.shared().stretch
			var x: float = _main.driving.position_x() + 60.0
			while ground.obstacle_fits(x, x + 3.0 * long) == "" or ground.obstacle_fits(x - 20.0, x) == "":
				x += 5.0
			_steps[_step + 1][0]["from_m"] = x
			_steps[_step + 2][0]["from_m"] = x + long],
		[{ "do": "put_obstacle", "name": "Check ledge", "count": 3 }, func(a: Dictionary) -> void:
			var from: float = a["put"][0]["from_m"] if a.get("put") is Array else 0.0
			var found: Array[Dictionary] = _main.driving.ground.obstacles_between(from, from + 0.1)
			_check(a["ok"] and a["put"].size() == 3 and is_equal_approx(a["put"][1]["from_m"], a["put"][0]["to_m"]) and not found.is_empty() and found[0]["placed"]
					and absf(found[0]["from"] - from) < 0.05 and absf(found[0]["to"] - found[0]["from"] - 6.0 * Obstacles.shared().stretch) < 0.05 and absf(a["high_m"] - 0.3) < 0.01
					and absf(_main.driving.ground._obstacles.height(from + 3.0) - 0.3) < 0.01,
					"three are put down end to end at exact metres, 0.3 m high in their middles: '%s'" % a["said"])],
		[{ "do": "put_obstacle", "name": "Check ledge" }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["said"].contains("lie over"), "one is not put down over another: '%s'" % a["said"])],
		[{ "do": "obstacle", "kind": { "name": "Check ledge", "shape": [0, 1, 0], "length": 6, "tall": 0.5, "size": [1, 1] } }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["said"].contains("changed") and Obstacles.shared().kinds.filter(func(kind: Dictionary) -> bool: return kind["name"] == "Check ledge").size() == 1,
					"a kind of the same name is changed, not made twice: '%s'" % a["said"])],
		[{ "do": "obstacles" }, func(a: Dictionary) -> void:
			var mine: Array = a["placed"].filter(func(one: Dictionary) -> bool: return one["name"] == "Check ledge")
			_check(a["ok"] and mine.size() == 3 and mine.all(func(one: Dictionary) -> bool: return one.has("at_m")) and a["all"]["severe"] > 0.0 and "track" in a["surfaces"],
					"obstacles lists the kinds and those put down, with where each lies: %d put down" % mine.size())],
		[{ "do": "take_obstacles", "all": true, "name": "Check ledge" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["taken"] == 3 and Obstacles.shared().placed.is_empty(), "and they are taken away: '%s'" % a["said"])],
		[{ "do": "obstacle", "name": "Check ledge", "remove": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and Obstacles.shared().kinds.all(func(kind: Dictionary) -> bool: return kind["name"] != "Check ledge"), "and the kind off the list: '%s'" % a["said"])],
		# Muse's playtest of 2026-12-10: stop and map while a cruise runs; the driver back in the seat after a stop
		[{ "do": "cruise", "kmh": 20, "for_m": 400 }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.driving.remote.cruise.on, "cruising again"),
			func() -> bool: return _main.driving.remote.cruise.on and absf(_main.driving.sim.rig_readings()["speed"]) > 3.0],
		[{ "do": "stop" }, func(a: Dictionary) -> void:
			_check(a["ok"] and not _main.driving.remote.cruise.on and _main.driving.remote.cruise.ended == "stopped" and absf(_main.driving.sim.rig_readings()["speed"]) < 1.0,
					"stop while it cruises pulls the rig up and ends it: ended '%s', %.1f m/s" % [_main.driving.remote.cruise.ended, _main.driving.sim.rig_readings()["speed"]]),
			func() -> bool: return not _main.driving.remote.cruise.on],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			_main.driving.throw_out()   # as a hard knock throws the driver out
			_check(_main.driving.on_foot.out, "the driver is thrown out of the seat")],
		[{ "do": "mend" }, func(a: Dictionary) -> void:
			_check(a["ok"] and not _main.driving.on_foot.out and a["said"].contains("back in the seat"), "mend puts the driver back in the seat: '%s'" % a["said"])],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			_main.driving.throw_out()],
		[{ "do": "cruise", "kmh": 20, "for_m": 400 }, func(a: Dictionary) -> void:
			_check(a["ok"] and not _main.driving.on_foot.out and _main.driving.remote.cruise.on, "and so does cruise, which then drives: '%s'" % a["said"]),
			func() -> bool: return absf(_main.driving.sim.rig_readings()["speed"]) > 0.0],
		[{ "do": "map" }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.driving == null, "map while it cruises ends the drive")],
		[{ "do": "tow", "ready": "box_trailer", "hitch": "rear_bar" }, func(a: Dictionary) -> void:
			_check(a["ok"] and RigHitch.towed(_main.rig) != null and a["ball_kg"] > 20 and a["towed_kg"] > 500 and not a["needs_towbar"],
					"tow puts a tow ball on the helper's rig and a box trailer on it: %s" % a)],
		[{ "do": "tow", "ready": "box_trailer", "hitch": "pintle_hook" }, func(a: Dictionary) -> void:   # Muse 2026-12-10: the hitch asked for was not fitted over another
			var ids: Array = []
			for one: Dictionary in _main.rig.parts:
				if _main.catalog.part(one["part"]).has("hitch"):
					ids.append(one["part"])
			_check(a["ok"] and ids == ["pintle_hook"] and a["tow_kg"] == 8000 and a["tows"].size() == 1,
					"a hitch asked for takes the place of the one on the rig: %s, %s" % [ids, a])],
		[{ "do": "tow", "ready": "box_trailer", "hitch": "rear_bar" }, func(a: Dictionary) -> void:
			var heavy := JsonFile.read("res://data/rigs/crawler.json") as Dictionary
			heavy["trailer"] = JsonFile.read("res://data/rigs/trailers/box_trailer.json")
			for i in 3:   # three more engines aboard: well over 3750 kg
				heavy["parts"].append(heavy["parts"][0].duplicate(true))
			_heavy = heavy
			_check(a["ok"], "back on the tow ball")],
		[{ "do": "tow", "data": "HEAVY" }, func(a: Dictionary) -> void:
			_check(not a["ok"] and a["towed_kg"] > 3750 and a["tow_kg"] == 2500, "a rig far over the hitch's rating is refused: %s" % a)],
		[{ "do": "tow", "data": "HEAVY", "anyway": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["tows"].size() == 1 and (a["over_rating"] == (a["towed_kg"] > 2500)),
					"unless anyway, and its own trailer stays in the yard: %s" % a)],
		[{ "do": "tow", "data": "HEAVY", "anyway": true, "its_row": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["tows"].size() == 2, "its_row takes its own trailer along too: %s" % [a.get("tows")])],
		[{ "do": "tow", "data": JsonFile.read("res://data/rigs/long_travel_buggy.json") }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["needs_towbar"] and a["towbar"] == "", "a vehicle towed with no towbar is said to need one: %s" % a)],
		[{ "do": "tow", "data": JsonFile.read("res://data/rigs/long_travel_buggy.json"), "towbar": "towbar" }, func(a: Dictionary) -> void:
			_check(a["ok"] and not a["needs_towbar"] and a["towbar"] == "A-frame towbar" and a["ball_kg"] < 20 and absf(a["bar_rise_m"]) < 0.3,
					"and with a towbar pinned to its nose it is coupled by that: %s" % a)],
		[{ "do": "proving_ground" }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.driving.towed != null, "the next drive takes it along")],
		[{ "do": "place", "m": 95 }, func(a: Dictionary) -> void:   # Muse 2026-12-11: at_m read 120 after place m 95
			_check(a["ok"] and absf(_main.driving.position_x() - 95.0) < 0.5 and a["asked_m"] == 95.0, "place m stands the rig there: '%s'" % a["said"])],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(state is Dictionary and absf(state["at_m"] - 95.0) < 1.0 and not FileAccess.file_exists(RemoteDrive.STATE_FILE + ".part"),
					"and the state, written whole, says so: %s" % [state.get("at_m") if state is Dictionary else state])],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			var row: Array = state.get("towing", []) if state is Dictionary else []
			_check(row.size() == 1 and row[0]["hitched"] and row[0]["towbar"] and absf(row[0]["ball_kg"]) < 40, "the state tells the towed rig, hitched on its towbar, and the ball's load: %s" % [row])],
		[{ "do": "hitch" }, func(a: Dictionary) -> void:
			_check(a["ok"] and not a["towing"][0]["hitched"], "hitch lets it off, as C does: '%s'" % a["said"])],
		[{ "do": "hitch" }, func(a: Dictionary) -> void:
			_check(a["ok"] and a["towing"][0]["hitched"], "and hitches it again: '%s'" % a["said"])],
		[{ "do": "state" }, func(_a: Dictionary) -> void:   # Muse's 2026-12-10 test: the back pedal from the pedals' file backs the rig up
			_throttle = -0.5
			_pedals = true],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			var driving: Driving = _main.driving
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(driving.driver.reversing and driving.driver.throttle > 0.4 and driving.sim.rig_readings()["speed"] < -0.01 and state is Dictionary and state["pedals_read"]["back"] == 0.5,
					"a helper's back pedal (throttle under 0) puts it in reverse and backs it up: %.2f m/s, reversing %s, throttle %.2f, read %s" % [driving.sim.rig_readings()["speed"], driving.driver.reversing, driving.driver.throttle, state.get("pedals_read") if state is Dictionary else null])
			_throttle = 0.5
			_reverse = false],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			_check(not _main.driving.driver.reversing and _main.driving.sim.rig_readings()["speed"] > 0.05, "\"reverse\": false and the throttle drive it forward again: %.2f m/s" % _main.driving.sim.rig_readings()["speed"])
			_reverse = true],
		[{ "do": "state" }, func(_a: Dictionary) -> void:
			_check(_main.driving.driver.reversing, "and \"reverse\": true puts it back in reverse once it is all but stopped")
			_reverse = null
			_pedals = false
			_throttle = 1.0],
		[{ "do": "map" }, func(a: Dictionary) -> void:
			_main.menu.open("title", true)   # left up, as when the helper's window is not in front
			_check(a["ok"] and _main.menu.visible, "back on the map, the menu up")],
		[{ "do": "tow", "none": true }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.rig.trailer.is_empty() and not _main.menu.visible, "a helper's command puts the menu away (it covered the report pictures), and tow none tows nothing")],
		[{ "do": "proving_ground" }, func(a: Dictionary) -> void:
			_check(a["ok"] and _main.driving.towed == null and _main.driving.sim.trailer_count() == 0, "on the proving ground once more, towing nothing")],
		[{ "do": "map" }, func(a: Dictionary) -> void:
			var state: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteDrive.STATE_FILE))
			_check(a["ok"] and _main.driving == null, "and left")
			_check(state is Dictionary, "the state file is still a whole one")],
	]


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 3:
		return false
	if _frames == 3 and not _main.helper_game:
		print("FAIL  run this check with:  -- --helper")
		_put_back()
		quit(1)
		return true
	if _pedals:
		FileAccess.open(RemoteDrive.DRIVE_FILE, FileAccess.WRITE).store_string(JSON.stringify({ "seq": _frames, "engage": 3, "throttle": _throttle, "name": "Check" } if _reverse == null else { "seq": _frames, "engage": 3, "throttle": _throttle, "name": "Check", "reverse": _reverse }))
	if _step < 0 or _answered():
		_step += 1
		if _step >= _steps.size():
			return _finish()
		var order: Dictionary = _steps[_step][0]
		order["id"] = _step + 1
		if order.get("data") is String and order["data"] == "HEAVY":
			order = order.duplicate()
			order["data"] = _heavy
		FileAccess.open(RemoteCommands.COMMAND_FILE, FileAccess.WRITE).store_string(JSON.stringify(order))
		_sent_at = _frames
	elif _frames - _sent_at > WAIT:
		_check(false, "no answer to %s" % _steps[_step][0].get("do"))
		return _finish()
	return false


# True once the game has answered the command sent (and the answer has been checked). A "state" asked on a
# drive is left a good second first, for the pedals to be felt.
func _answered() -> bool:
	var order: Dictionary = _steps[_step][0]
	if order["do"] == "state" and _main.driving != null and _frames - _sent_at < 150:
		return false
	if _steps[_step].size() > 2 and not (_steps[_step][2] as Callable).call():
		return false
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(RemoteCommands.RESULT_FILE)) if FileAccess.file_exists(RemoteCommands.RESULT_FILE) else null
	if not (answer is Dictionary) or answer.get("id") != float(_step + 1):
		return false
	_check(answer.has("ok") and answer.get("said") is String and answer.has("screen"), "'%s' is answered with ok, words and where the game stands" % order["do"])
	(_steps[_step][1] as Callable).call(answer)
	return true


func _finish() -> bool:
	_put_back()
	for file: String in PLAYERS:
		var now := FileAccess.get_modified_time(file) if FileAccess.file_exists(file) else 0
		_check(now == _was[file], "the player's own %s is as it was" % file.get_file())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteDrive.DRIVE_FILE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RemoteCommands.COMMAND_FILE))
	print("helper_check: %s" % ("all passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)
	return true


func _clear(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		_clear(folder.path_join(inner))
		DirAccess.remove_absolute(folder.path_join(inner))


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("%s  %s" % ["ok  " if ok else "FAIL", what])


const KEPT := "user://helper_kept_by_check"

# The helper's own folder back as it was before the check.
func _put_back() -> void:
	var kept := ProjectSettings.globalize_path(KEPT)
	if DirAccess.dir_exists_absolute(kept):
		var helper := ProjectSettings.globalize_path("user://helper")
		_clear(helper)
		DirAccess.remove_absolute(helper)
		DirAccess.rename_absolute(kept, helper)
