class_name Dash
extends Control
## The driver's instruments: revs, speed, gear, range, drive and what each axle is standing on.
## It is redrawn only when something it shows has changed.

const FACE := Color(0.137, 0.106, 0.09, 0.93)   # the panels' warm dark steel
const INK := UiTheme.INK
const DIM := Color(0.93, 0.9, 0.84, 0.32)
const AMBER := Color(1.0, 0.72, 0.2)
const RED := Color(0.95, 0.25, 0.18)
const FAULT := Color(1.0, 0.45, 0.36)   # red that reads as text on the dark plate
const GREEN := Color(0.45, 0.85, 0.4)
const SIZE := Vector2(700.0, 176.0)
const DIAL_FROM := deg_to_rad(140.0)
const DIAL_SWEEP := deg_to_rad(260.0)
const SLIP_LAMP := 1.0  # m/s of tyre slip that lights the lamp
const NO_ENGINE_DIAL := 5500.0  # what the rev counter is marked up to on a rig with no engine

var _font: Font = ThemeDB.fallback_font
var _redline_rpm := 5500.0
var _dial_top := 6000.0
var _axles := PackedStringArray()
var _has_transfer_case := true
var _shown := {}
var _notice := ""
var _notice_left := 0.0
var _fuel := [0, 0.0, false]   # litres in the tank, what it holds, low (set_fuel)
var _faults := PackedStringArray()
var _winch := ""


## axles: what to call each station, in station order.
func setup(redline_rpm: float, axles: PackedStringArray, has_transfer_case: bool) -> void:
	_axles = axles
	_has_transfer_case = has_transfer_case
	_redline_rpm = redline_rpm
	_dial_top = ceilf(redline_rpm / 1000.0 + 0.5) * 1000.0
	custom_minimum_size = SIZE
	size = SIZE


## What is broken on the rig, a line each: they stand in red over the dash until told otherwise.
func set_faults(lines: PackedStringArray) -> void:
	_faults = lines
	queue_redraw()


## A line on what the winch is doing ("" for nothing): it stands over the dash with what is broken.
func set_winch(line: String) -> void:
	if line != _winch:
		_winch = line
		queue_redraw()


## The fuel in the tank: litres, what the tank holds (0: no gauge, as on the proving ground), and whether
## that is low.
func set_fuel(litres: float, holds: float, low: bool) -> void:
	var now := [roundi(litres) if litres >= 9.5 else snappedf(litres, 0.1), holds, low]
	if now != _fuel:
		_fuel = now
		queue_redraw()


## Show a line to the driver for a little while (longer for one there is more to read in).
func flash(text: String, seconds: float = 2.0) -> void:
	_notice = text
	_notice_left = seconds
	queue_redraw()


## readings: RigSim.rig_readings(); names: the soil under each station, in station order.
func show_readings(readings: Dictionary, driver: DriverInput, soil_names: PackedStringArray, delta: float, helper := "") -> void:
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice = ""
	var stations: Array = readings["stations"]
	var now := {
		"rpm": snappedf(readings["engine_speed"] * 60.0 / TAU, 20.0),
		"kmh": roundi(absf(readings["speed"]) * 3.6),
		"gear": readings["gear"],
		"selector": driver.selector(),
		"low": driver.low_range,
		"crawl": driver.crawl_range,
		"drive": driver.drive_chip(),
		"four": driver.four_wheel_drive,
		"handbrake": driver.handbrake,
		"lamps": driver.has_lamps,
		"lamps_on": driver.lamps_on,
		"notice": _notice,
		"helper": helper,   # a helper program has the pedals (RemoteDrive.chip)
		"ground": [],
	}
	var track_shown := false   # the road wheels under a crawler track are one line: the track's
	for i in stations.size():
		var station: Dictionary = stations[i]
		if station.get("tracked", false):
			if track_shown:
				continue
			track_shown = true
			var track: Dictionary = readings.get("track", {})
			now["ground"].append([soil_names[i] if track.get("load", 0.0) > 50.0 else "in the air", roundi(station["sinkage"] * 100.0), absf(station["slip_speed"]) > SLIP_LAMP, "Track"])
			continue
		now["ground"].append([soil_names[i] if station["load"] > 50.0 else "in the air", roundi(station["sinkage"] * 100.0), absf(station["slip_speed"]) > SLIP_LAMP, _axles[i] if i < _axles.size() else ""])
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if _shown.is_empty():
		return
	draw_style_box(_panel(), Rect2(Vector2.ZERO, SIZE))
	_draw_tach(Vector2(92.0, 92.0), 72.0)
	_text(Vector2(176.0, 82.0), str(_shown["kmh"]), 64, INK, HORIZONTAL_ALIGNMENT_RIGHT, 130.0)
	_text(Vector2(314.0, 82.0), "km/h", 18, DIM)
	_draw_selector(Vector2(196.0, 124.0))
	_draw_lamps(Vector2(410.0, 26.0))
	_draw_ground(Vector2(410.0, 98.0))
	if _shown["notice"] != "":
		_text(Vector2(0.0, -14.0), _shown["notice"], 26, AMBER, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x)
	var over := PackedStringArray([_winch] if _winch != "" else [])
	over.append_array(_faults)
	if not over.is_empty():   # the winch's line and what is broken stand on their own dark plate over the dash, to read on any ground
		var widest := 0.0
		for line in over:
			widest = maxf(widest, _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x)
		var tall := 24.0 * over.size() + 12.0
		draw_style_box(_panel(), Rect2((SIZE.x - widest) / 2.0 - 16.0, -44.0 - tall, widest + 32.0, tall))
		for k in over.size():
			_text(Vector2(0.0, -56.0 - 24.0 * (over.size() - 1 - k)), over[k], 17, INK if k == 0 and _winch != "" else FAULT, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x)


func _draw_tach(centre: Vector2, radius: float) -> void:
	var red_from := DIAL_FROM + DIAL_SWEEP * _redline_rpm / _dial_top
	draw_arc(centre, radius, DIAL_FROM, red_from, 48, INK, 3.0, true)
	draw_arc(centre, radius, red_from, DIAL_FROM + DIAL_SWEEP, 12, RED, 5.0, true)
	for k in int(_dial_top / 1000.0) + 1:
		var angle := DIAL_FROM + DIAL_SWEEP * k * 1000.0 / _dial_top
		var out := Vector2.from_angle(angle)
		draw_line(centre + out * (radius - 10.0), centre + out * radius, INK, 2.0, true)
		_text(centre + out * (radius - 24.0) + Vector2(-10.0, 6.0), str(k), 15, INK, HORIZONTAL_ALIGNMENT_CENTER, 20.0)
	var needle := Vector2.from_angle(DIAL_FROM + DIAL_SWEEP * clampf(_shown["rpm"] / _dial_top, 0.0, 1.0))
	draw_line(centre - needle * 10.0, centre + needle * (radius - 6.0), AMBER, 3.0, true)
	draw_circle(centre, 6.0, AMBER, true, -1.0, true)
	_text(centre + Vector2(-40.0, 46.0), "rpm x1000", 12, DIM, HORIZONTAL_ALIGNMENT_CENTER, 80.0)


func _draw_selector(at: Vector2) -> void:
	var letters := ["R", "N", "D", "2", "1"]  # in RigSim.Selector order
	for k in letters.size():
		var lit: bool = k == _shown["selector"]
		_text(at + Vector2(k * 28.0, 0.0), letters[k], 24, AMBER if lit else DIM)
	var gear: int = _shown["gear"]
	var label := "reverse" if gear < 0 else ("neutral" if gear == 0 else "gear %d" % gear)
	_text(at + Vector2(0.0, 24.0), label, 15, INK)


func _draw_lamps(at: Vector2) -> void:
	if _has_transfer_case:
		_chip(at, _shown["drive"], GREEN if _shown["four"] else INK)
		_chip(at + Vector2(78.0, 0.0), "CRAWL" if _shown["crawl"] else "LOW" if _shown["low"] else "HIGH", AMBER if _shown["low"] else INK)
	_chip(at + Vector2(164.0, 0.0), "HANDBRAKE", RED if _shown["handbrake"] else DIM)
	if _shown["lamps"]:   # only a rig that carries lamps has a lamp for them
		_chip(at + Vector2(-84.0, 0.0), "LAMPS", AMBER if _shown["lamps_on"] else DIM)
	if _shown["helper"] != "":
		_chip(at + Vector2(0.0, -70.0), _shown["helper"], AMBER)
	if _fuel[1] > 0.0:   # the fuel gauge: litres left, amber when low, red when dry
		_chip(at + Vector2(-142.0, 91.0), "FUEL %s L" % str(_fuel[0]), RED if _fuel[0] <= 0.0 else AMBER if _fuel[2] else INK)


func _draw_ground(at: Vector2) -> void:
	var ground: Array = _shown["ground"]
	for i in ground.size():
		var row := at + Vector2(0.0, i * 30.0)
		var slipping: bool = ground[i][2]
		draw_circle(row + Vector2(7.0, -6.0), 6.0, AMBER if slipping else DIM, true, -1.0, true)
		var text: String = "%s: %s" % [ground[i][3], ground[i][0]]
		if ground[i][1] > 0:
			text += ", %d cm deep" % ground[i][1]
		_text(row + Vector2(22.0, 0.0), text, 17, INK)


func _chip(at: Vector2, text: String, colour: Color) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 18.0
	draw_rect(Rect2(at, Vector2(width, 26.0)), colour, false, 1.5)
	_text(at + Vector2(9.0, 19.0), text, 16, colour)


func _text(at: Vector2, text: String, font_size: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(_font, at, text, align, width, font_size, colour)


func _panel() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = FACE
	box.set_corner_radius_all(14)
	return box
