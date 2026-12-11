class_name GameSettings
extends RefCounted
## The player's settings for the game itself (not for the ground or the rig): how it is drawn, how much
## detail the land carries, how loud it is, how big the panels are, and who they are on a network. Kept in
## user://settings.json, read at the start and put to use at once whenever one is changed.
##
## The graphics presets set several at once. Low is for old or weak computers (built-in graphics): it draws
## the game at a lower resolution and stretches it up, caps the frame rate, and leaves out the fine detail,
## the far plants and the land behind the road. Changing any one setting by hand makes the preset "custom".

signal changed(key: String)

const FILE := "user://settings.json"
const FORMAT := 1

const PRESET_NAMES := ["low", "medium", "high", "ultra"]
## What each preset sets. Measured on Jim's PC (rebuild-land-cost): the land behind is the biggest cost on
## the graphics card, then the fine ground detail and the plants.
const PRESETS := {
	"low": { "render_scale": 0.6, "msaa": 0, "fps_cap": 30, "ground_detail": 0.0, "plants": "none", "land_behind": false },
	"medium": { "render_scale": 0.8, "msaa": 0, "fps_cap": 60, "ground_detail": 0.5, "plants": "near", "land_behind": true },
	"high": { "render_scale": 1.0, "msaa": 2, "fps_cap": 0, "ground_detail": 1.0, "plants": "all", "land_behind": true },
	"ultra": { "render_scale": 1.0, "msaa": 4, "fps_cap": 0, "ground_detail": 1.0, "plants": "all", "land_behind": true },
}
const DEFAULTS := {
	"preset": "high",
	"window": "fullscreen",      # fullscreen, windowed or exclusive
	"vsync": "on",               # on, off or adaptive
	"render_scale": 1.0,         # share of the screen's pixels the game is drawn at (0.5 to 1)
	"msaa": 2,                   # smoothing of edges: 0, 2, 4 or 8 samples
	"fps_cap": 0,                # 0 is no cap
	"ground_detail": 1.0,        # the fine things painted on the land (0 draws quickest)
	"plants": "all",             # all, near (only the nearer bands) or none
	"land_behind": true,         # the land beside the route, drawn behind the drive
	"master": 0.8,
	"engine": 1.0,
	"effects": 1.0,
	"mute_in_background": true,
	"ui_size": 1.0,              # panels and words, 0.75 to 1.5
	"hints": true,               # lines of help under tools and panels
	"camera_height": 1.2,        # metres the drive's view is centred above the rig (ChaseCamera.rise)
	"title_at_start": true,      # the game opens on its title page
	"globe": true,               # the map screen joins all the maps on a turning globe (zoom out past a whole map, or the Globe button)
	"globe_spins": true,         # the globe turns slowly by itself when left alone
	"player_name": "",
	"port": 24670,
	"join_address": "",
}
const CAMERA_LOWEST := -2.0    # metres: the rig high on the screen, more ground under it
const CAMERA_HIGHEST := 8.0    # the rig low on the screen, more sky and land behind over it
const RENDER_SCALES := [0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const FPS_CAPS := [0, 30, 45, 60, 75, 90, 120, 144, 165, 240]
const MSAA := [0, 2, 4, 8]
const BASE := Vector2i(1920, 1080)   # the size the screens are laid out at (project.godot)
## The settings a preset sets: changing one by hand makes the preset "custom".
const PRESET_KEYS := ["render_scale", "msaa", "fps_cap", "ground_detail", "plants", "land_behind"]

static var _shared: GameSettings

var values := DEFAULTS.duplicate(true)
var path := FILE
var _window: Window


static func shared() -> GameSettings:
	if _shared == null:
		_shared = load_saved(FILE)
	return _shared


## The settings kept at `file` (the defaults where it says nothing, or there is no file).
static func load_saved(file: String) -> GameSettings:
	var made := GameSettings.new()
	made.path = file
	if FileAccess.file_exists(file):
		var data: Variant = JsonFile.read(file)
		if data is Dictionary and int(data.get("format", 0)) == FORMAT and data.get("settings") is Dictionary:
			for key: String in data["settings"]:
				if DEFAULTS.has(key) and typeof(data["settings"][key]) in _types(DEFAULTS[key]):
					made.values[key] = data["settings"][key]
	made._clean()
	return made


static func _types(like: Variant) -> Array:
	if like is float or like is int:
		return [TYPE_FLOAT, TYPE_INT]
	return [typeof(like)]


func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


## Change one setting, keep it, and put it to use.
func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		return
	values[key] = value
	if key in PRESET_KEYS:
		values["preset"] = _matching_preset()
	_clean()
	save()
	apply_one(key)
	changed.emit(key)


## Take a preset: every setting it covers at once.
func use_preset(preset: String) -> void:
	if not PRESETS.has(preset):
		return
	for key: String in PRESETS[preset]:
		values[key] = PRESETS[preset][key]
	values["preset"] = preset
	save()
	apply_all()
	changed.emit("preset")


## Every setting back to how the game comes.
func reset() -> void:
	values = DEFAULTS.duplicate(true)
	save()
	apply_all()
	changed.emit("preset")


## A preset for a computer like this one, the first time the game starts: low on built-in graphics or with
## little memory, medium on a small graphics card, high otherwise.
static func suggested_preset() -> String:
	var card := RenderingServer.get_video_adapter_name().to_lower()
	var kind := RenderingServer.get_video_adapter_type()
	var memory_gb := float(OS.get_memory_info().get("physical", 8 << 30)) / float(1 << 30)
	if kind == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or card.contains("intel") and not card.contains("arc") or memory_gb < 6.0:
		return "low"
	if card.contains("gt 7") or card.contains("gtx 9") or card.contains("gtx 10") or card.contains("rx 5") and not card.contains("rx 5700") or memory_gb < 10.0:
		return "medium"
	return "high"


func save() -> void:
	if path == "":   # a test's own settings, kept nowhere
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return
	file.store_string(JSON.stringify({ "format": FORMAT, "settings": values }, "\t"))
	file.close()


## Put every setting to use on this window.
func apply_all(window: Window = null) -> void:
	if window != null:
		_window = window
	for key: String in DEFAULTS:
		apply_one(key)


func apply_one(key: String) -> void:
	match key:
		"window":
			if _window != null and not _headless():
				var mode: String = values["window"]
				_window.mode = Window.MODE_WINDOWED if mode == "windowed" else Window.MODE_EXCLUSIVE_FULLSCREEN if mode == "exclusive" else Window.MODE_FULLSCREEN
		"vsync":
			if not _headless():
				var sync: String = values["vsync"]
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if sync == "off" else DisplayServer.VSYNC_ADAPTIVE if sync == "adaptive" else DisplayServer.VSYNC_ENABLED)
		"fps_cap":
			Engine.max_fps = int(values["fps_cap"])
		"msaa":
			if _window != null:
				var samples := int(values["msaa"])
				_window.msaa_2d = Viewport.MSAA_DISABLED if samples == 0 else Viewport.MSAA_2X if samples == 2 else Viewport.MSAA_4X if samples == 4 else Viewport.MSAA_8X
		"render_scale", "ui_size":
			_apply_scale()
		"ground_detail":
			RenderingServer.global_shader_parameter_set("floor_detail", float(values["ground_detail"]))
		"master", "engine", "effects":
			_set_bus("Master" if key == "master" else "Engine" if key == "engine" else "Effects", float(values[key]))


## The land's detail on a drive: plants and the land behind, as set. Called when a drive begins too.
func apply_to_backdrop(backdrop: Node) -> void:
	if backdrop == null:
		return
	var land: bool = values["land_behind"]
	var plants: String = values["plants"]
	var bands: Array[Node] = []
	for child in backdrop.get_children():
		if child is BackdropSlice:
			child.visible = land
		else:
			bands.append(child)
	# the bands are added far ones first: "near" keeps the nearest half
	for n in bands.size():
		bands[n].visible = land and (plants == "all" or plants == "near" and n >= bands.size() / 2)


# Draw at a share of the screen's pixels and stretch the picture up (old graphics cards), and make the
# panels and words bigger or smaller. Laid out at BASE size either way, so nothing moves on the screen.
func _apply_scale() -> void:
	if _window == null:
		return
	var draw_at := clampf(float(values["render_scale"]), 0.5, 1.0)
	var ui := clampf(float(values["ui_size"]), 0.75, 1.5)
	if draw_at >= 0.999:
		_window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		_window.content_scale_size = BASE
		_window.content_scale_factor = ui
	else:
		_window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		_window.content_scale_size = Vector2i(Vector2(BASE) * draw_at)
		_window.content_scale_factor = ui * draw_at


func _set_bus(bus_name: String, volume: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(bus, volume <= 0.001)


## The game went into the background, or came back: quiet while away, if the player wants it so.
func focus_changed(focused: bool) -> void:
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, (not focused and bool(values["mute_in_background"])) or float(values["master"]) <= 0.001)


func _matching_preset() -> String:
	for preset: String in PRESET_NAMES:
		var same := true
		for key: String in PRESETS[preset]:
			same = same and str(values.get(key)) == str(PRESETS[preset][key])
		if same:
			return preset
	return "custom"


func _clean() -> void:
	values["render_scale"] = clampf(float(values["render_scale"]), 0.5, 1.0)
	values["ui_size"] = clampf(float(values["ui_size"]), 0.75, 1.5)
	values["ground_detail"] = clampf(float(values["ground_detail"]), 0.0, 1.0)
	for key: String in ["master", "engine", "effects"]:
		values[key] = clampf(float(values[key]), 0.0, 1.0)
	values["msaa"] = int(values["msaa"]) if int(values["msaa"]) in MSAA else 2
	values["fps_cap"] = _nearest(maxi(int(values["fps_cap"]), 0), FPS_CAPS)   # one the menu offers
	values["render_scale"] = _nearest(values["render_scale"], RENDER_SCALES)
	values["port"] = clampi(int(values["port"]), 1024, 65535)
	values["camera_height"] = clampf(float(values["camera_height"]), CAMERA_LOWEST, CAMERA_HIGHEST)
	if values["plants"] not in ["all", "near", "none"]:
		values["plants"] = "all"
	if values["window"] not in ["fullscreen", "windowed", "exclusive"]:
		values["window"] = "fullscreen"
	if values["vsync"] not in ["on", "off", "adaptive"]:
		values["vsync"] = "on"
	if values["preset"] != "custom" and values["preset"] not in PRESET_NAMES:
		values["preset"] = _matching_preset()


static func _nearest(value: float, offered: Array) -> Variant:
	var best: Variant = offered[0]
	for one: Variant in offered:
		if absf(float(one) - value) < absf(float(best) - value):
			best = one
	return best


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"
