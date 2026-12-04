class_name GameSettings
extends RefCounted
## Player settings: what the Esc menu's Settings screen offers, applied straight away and kept in user://settings.cfg.

const PATH := "user://settings.cfg"

## every setting: key -> {label, options [[value, text]], default value}
const DEFS := {
	"window_mode": {"label": "Window", "options": [["windowed", "Windowed"], ["fullscreen", "Fullscreen"]], "default": "windowed"},
	"vsync": {"label": "VSync", "options": [[true, "On"], [false, "Off"]], "default": true},
	"max_fps": {"label": "Frame rate cap", "options": [[0, "Unlimited"], [30, "30 fps"], [60, "60 fps"], [120, "120 fps"], [144, "144 fps"], [240, "240 fps"]], "default": 60},   # 60: headroom for big rigs
	"cam_smoothing": {"label": "Camera smoothing", "options": [[0.0, "Off"], [10.0, "Light"], [5.0, "Smooth"], [2.5, "Heavy"]], "default": 5.0},
	"cam_lead": {"label": "Camera look-ahead", "options": [[true, "On"], [false, "Off"]], "default": true},
	"show_fps": {"label": "FPS counter", "options": [[false, "Off"], [true, "On"]], "default": false},
	"time_of_day": {"label": "Time of day", "options": [["cycle", "Dusk to night"], ["dusk", "Always dusk"], ["night", "Always night"]], "default": "cycle"},
	"detail": {"label": "Visual detail", "options": [[true, "High"], [false, "Flat"]], "default": true},
	"vol_master": {"label": "Master volume", "options": [[0.0, "Off"], [0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]], "default": 0.75},
	"vol_effects": {"label": "Effects volume", "options": [[0.0, "Off"], [0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]], "default": 1.0},
	"dev_tools": {"label": "Developer tools (F12)", "options": [[false, "Off"], [true, "On"]], "default": false},
	"vol_music": {"label": "Music volume", "options": [[0.0, "Off"], [0.25, "25%"], [0.5, "50%"], [0.75, "75%"], [1.0, "100%"]], "default": 0.5},
}
const ORDER := ["window_mode", "vsync", "max_fps", "detail", "time_of_day", "cam_smoothing", "cam_lead", "show_fps", "vol_master", "vol_effects", "vol_music", "dev_tools"]

var values := {}

func _init() -> void:
	for k in DEFS:
		values[k] = DEFS[k].default

func get_value(k: String):
	return values.get(k, DEFS[k].default)

## index of the current value among the setting's options (0 if a stored value is no longer offered)
func option_index(k: String) -> int:
	var opts: Array = DEFS[k].options
	for i in opts.size():
		if opts[i][0] == get_value(k):
			return i
	return 0

func option_text(k: String) -> String:
	return DEFS[k].options[option_index(k)][1]

## step a setting to its next (dir 1) or previous (dir -1) option
func cycle(k: String, dir: int) -> void:
	var opts: Array = DEFS[k].options
	values[k] = opts[(option_index(k) + dir + opts.size()) % opts.size()][0]

func load_file() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	for k in DEFS:
		values[k] = cf.get_value("settings", k, DEFS[k].default)

func save_file() -> void:
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("settings", k, values[k])
	cf.save(PATH)

## push the settings into the engine and the game (camera); main reads cam_lead and show_fps itself
func apply(main) -> void:
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if get_value("window_mode") == "fullscreen" else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_value("vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(get_value("max_fps"))
	if main != null and main.has_method("apply_detail_setting"):
		main.apply_detail_setting()
	if main != null and main.get("sfx") != null:
		main.sfx.set_volumes(float(get_value("vol_master")), float(get_value("vol_effects")), float(get_value("vol_music")))
	if main != null and main.camera != null:
		var s: float = get_value("cam_smoothing")
		main.camera.position_smoothing_enabled = s > 0.0
		if s > 0.0:
			main.camera.position_smoothing_speed = s
