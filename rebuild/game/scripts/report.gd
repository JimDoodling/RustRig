class_name Report
extends CanvasLayer
## The report key (F2, anywhere in the game): the picture on the screen as it is, the rig as it stands and
## a page of everything that tells where the player is and how the game is set, saved together in a folder
## of their own under "reports" beside the game. The game stops while the player types a line about what
## looks wrong (Enter keeps it, Esc leaves it out), then goes on. A report is for whoever is mending the
## game: it says what a photograph of the screen cannot.

const FOLDER := "reports"
const PICTURE := "screenshot.png"
const PAGE := "report.txt"
const RIG := "rig.json"
const BUILD := "res://build.json"   # written by the build: which state of the game this is
const SETTINGS: Array[String] = ["soil_tuning.json", "land_tuning.json", "damage_tuning.json"]   # the player's own, beside the game
const SAID_FOR := 4.0   # seconds the line that says where a report went stays up

var folder := ""        # where reports are kept; set by the game
var last := ""          # the folder of the report made last
var _main: Node
var _box := PanelContainer.new()
var _title := Label.new()
var _line := LineEdit.new()
var _page := PackedStringArray()   # the report being written, less what the player says
var _said_left := 0.0
var _asking := false       # the player is being asked what looks wrong


func _init(main: Node, reports_folder: String) -> void:
	_main = main
	folder = reports_folder
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS   # the game stands still while the player types


func _ready() -> void:
	var holder := CenterContainer.new()   # the middle of the screen, whatever its size
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.08, 0.09, 0.11, 0.95)
	look.border_color = Color(0.95, 0.7, 0.25)
	look.set_border_width_all(2)
	look.set_corner_radius_all(8)
	look.set_content_margin_all(18.0)
	_box.add_theme_stylebox_override("panel", look)
	_box.custom_minimum_size.x = 820.0
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	_title.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY   # a folder's name has few places to break
	_title.add_theme_font_size_override("font_size", 18)
	_line.add_theme_font_size_override("font_size", 18)
	_line.placeholder_text = "What looks wrong? Enter keeps it, Esc leaves it out"
	_line.max_length = 400
	_line.text_submitted.connect(_said)
	rows.add_child(_title)
	rows.add_child(_line)
	_box.add_child(rows)
	_box.visible = false
	holder.add_child(_box)
	add_child(holder)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_F2 and not _asking:
		get_viewport().set_input_as_handled()
		take()
		_ask()
	elif event.physical_keycode == KEY_ESCAPE and _asking:
		get_viewport().set_input_as_handled()
		_said("")


func _process(delta: float) -> void:
	if _box.visible and not _asking:
		_said_left -= delta
		_box.visible = _said_left > 0.0


## Make a report now, with what the player says of it if that is known already. Returns its folder, or ""
## if it could not be written.
func take(says: String = "") -> String:
	var now := Time.get_datetime_dict_from_system()
	var stamp := "%04d-%02d-%02d_%02d-%02d-%02d" % [now["year"], now["month"], now["day"], now["hour"], now["minute"], now["second"]]
	var into := folder.path_join(stamp)
	if DirAccess.make_dir_recursive_absolute(into) != OK:
		push_error("Could not make %s" % into)
		return ""
	last = into
	var picture := "none: the game has no screen"
	if DisplayServer.get_name() != "headless":
		var seen := get_viewport().get_texture().get_image()   # the frame the player was looking at
		if seen != null and seen.save_png(into.path_join(PICTURE)) == OK:
			picture = "%s, %d x %d" % [PICTURE, seen.get_width(), seen.get_height()]
	_page = PackedStringArray(["RustRig report  %s" % stamp.replace("_", " "), "Picture: %s" % picture])
	_page.append_array(_the_game())
	_page.append_array(_the_place())
	_page.append_array(_the_settings(into))
	_write(says)
	return into


# The game stops and the player is asked what looks wrong.
func _ask() -> void:
	if last == "":
		return
	_title.text = "Report saved, with a picture of the screen, in\n%s\nThe game waits. Type what looks wrong, if you like:" % last
	_line.text = ""
	_line.visible = true
	_box.visible = true
	_asking = true
	get_tree().paused = true
	_line.grab_focus()


func _said(words: String) -> void:
	if words.strip_edges() != "":
		_write(words.strip_edges())
	get_tree().paused = false
	_asking = false
	_line.release_focus()
	_line.visible = false
	_title.text = "Report saved in\n%s" % last
	_said_left = SAID_FOR


func _write(says: String) -> void:
	var file := FileAccess.open(last.path_join(PAGE), FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % last.path_join(PAGE))
		return
	var lines := _page.duplicate()
	lines.insert(1, "Says: %s" % (says if says != "" else "(nothing typed)"))
	file.store_string("\n".join(lines) + "\n")


## Which build of the game this is, in a word: the state it was built from, or "" run from the project folder.
static func build_name() -> String:
	var build: Variant = JsonFile.read(BUILD) if FileAccess.file_exists(BUILD) else null
	return String(build.get("commit", "")) if build is Dictionary else ""


# Which game this is and what it is running on.
func _the_game() -> PackedStringArray:
	var lines := PackedStringArray()
	var build: Variant = JsonFile.read(BUILD) if FileAccess.file_exists(BUILD) else null
	lines.append("Build: %s" % ("%s, built %s" % [build.get("commit", "?"), build.get("built", "?")] if build is Dictionary else "not stamped (run from the project folder)"))
	if _main.garage.mods != null:
		lines.append("Mods: %s" % _main.garage.mods.summary())
	var window := get_window()
	lines.append("Window: %d x %d%s    drawn by %s on %s    %d fps" % [window.size.x, window.size.y,
			", full screen" if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN else "",
			RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(), Engine.get_frames_per_second()])
	return lines


# Where the player is: the screen that is up, the map, the route, and on a drive the place and the rig.
func _the_place() -> PackedStringArray:
	var lines := PackedStringArray()
	var driving: Driving = _main.driving
	var on_route: bool = driving != null and driving.ground is RouteGround
	lines.append("Screen: %s" % ("the drive" if on_route else "the test track" if driving != null else "the garage" if _main.garage_layer.visible else "the map"))
	var map: MapData = _main.map
	var rules: RouteRules = _main.rules
	var trip: Trip = _main.trip
	lines.append("Map: %s (%s)" % [map.name, map.pack])
	lines.append("Scale: a real km is driven as %s m, heights times %s" % [rules.game_m_per_real_km, rules.height_scale])
	lines.append("Drought to flood: %s (-1 the worst drought, 0 as the map has it, 1 the worst flood)    as the season: %s (the season's here: %.2f)" % [rules.water,
			"yes" if rules.by_season else "no", rules.season_water])
	lines.append("Route: %s    %.2f km on the map" % [JSON.stringify(trip.route.to_rows()), trip.route.length_km()])
	lines.append("Saved place on the route: km %.3f" % trip.at_km)
	if driving != null:
		lines.append_array(driving.report_lines())
	else:
		lines.append("Time of day: %s (hour %.2f, a day lasts %s minutes)    date %s (day %d of the year)" % [trip.clock.words(), trip.clock.hour, trip.clock.day_minutes,
				trip.clock.date(), trip.clock.day])
	lines.append("Rig: \"%s\", kept in %s" % [_main.rig.name, ProjectSettings.globalize_path(_main.garage.save_path)])
	return lines


# The player's own settings, as they are in their files beside the game, and the rig as it stands.
func _the_settings(into: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var rig: RigModel = _main.driving.rig if _main.driving != null else _main.rig
	var kept := FileAccess.open(into.path_join(RIG), FileAccess.WRITE)
	if kept != null:
		kept.store_string(JSON.stringify(rig.to_data(), "\t", false, true))
		lines.append("The rig as it stands is in %s" % RIG)
	var beside := folder.get_base_dir()
	var files := SETTINGS.duplicate()
	for file in DirAccess.get_files_at(beside):
		if file.begins_with("route_scale") and file.ends_with(".json"):
			files.append(file)
	for file in files:
		var path := beside.path_join(file)
		lines.append("")
		if FileAccess.file_exists(path):
			lines.append("%s:" % file)
			lines.append(FileAccess.get_file_as_string(path).strip_edges())
		else:
			lines.append("%s: none, so as shipped" % file)
	return lines
