class_name Telemetry
extends PanelContainer
## The numbers behind the drive, for tuning and for the curious. F1 shows and hides it.

const REFRESH := 0.2  # seconds

var _label := Label.new()
var _since := 0.0


func _ready() -> void:
	_label.add_theme_font_size_override("font_size", 15)
	add_child(_label)
	visible = false


func show_readings(readings: Dictionary, bodies: PackedFloat64Array, station_names: PackedStringArray, place: String, delta: float) -> void:
	if not visible:
		return
	_since += delta
	if _since < REFRESH:
		return
	_since = 0.0
	var lines := PackedStringArray()
	lines.append("%s    %.1f m along    %d fps" % [place, bodies[0], Engine.get_frames_per_second()])
	lines.append("rig %.0f kg    pitch %+.1f deg    speed %.1f km/h" % [readings["mass"], rad_to_deg(bodies[2]), readings["speed"] * 3.6])
	lines.append("engine %.0f rpm, %.0f N m    converter out %.0f rpm" % [_rpm(readings["engine_speed"]), readings["engine_torque"], _rpm(readings["turbine_speed"])])
	lines.append("gearbox %.2f : 1    transfer case %.2f : 1" % [readings["gear_ratio"], readings["transfer_ratio"]])
	var stations: Array = readings["stations"]
	for i in stations.size():
		var s: Dictionary = stations[i]
		lines.append("%s:  load %5.0f N   drive %+5.0f N m   slip %+5.2f m/s   rut %4.1f cm   shock %.3f m, %5.0f N" % [
				station_names[i], s["load"], s["drive_torque"], s["slip_speed"], s["sinkage"] * 100.0, s["shock_length"], s["shock_force"]])
	_label.text = "\n".join(lines)


static func _rpm(rad_s: float) -> float:
	return rad_s * 60.0 / TAU
