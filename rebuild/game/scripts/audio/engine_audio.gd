class_name EngineAudio
extends Node
## The engine's voice: three recordings (idling, revving free, pulling hard) mixed and pitched by what the
## engine is really doing.

const FADE_IN := 1.2  # seconds after the starter before the running loops are at full volume
## The recordings are of a V8 that idles at 750 rpm and was run to 5,500. Pitch follows the real revs on
## that engine's scale, so another V8 at the same revs sounds the same note; the mix between the three
## recordings follows where the engine is in its own range.
const RECORDED_IDLE_RPM := 750.0
const RECORDED_TOP_RPM := 5500.0

var _idle_rpm := 750.0
var _redline_rpm := 5500.0
var _idle := _loop("res://audio/engine_idle.ogg")
var _free := _loop("res://audio/engine_high.ogg")
var _pull := _loop("res://audio/engine_load.ogg")
var _starter := AudioStreamPlayer.new()
var _load := 0.0
var _running_for := 0.0


func setup(idle_rpm: float, redline_rpm: float) -> void:
	_idle_rpm = idle_rpm
	_redline_rpm = redline_rpm
	_starter.stream = load("res://audio/engine_start.ogg")
	_starter.volume_db = -8.0
	_starter.bus = &"Engine"   # the Sound settings' engine slider
	add_child(_starter)
	crank()
	for player: AudioStreamPlayer in [_idle, _free, _pull]:
		add_child(player)
		player.play()


## The starter turns the engine over: play it, and let the running sound come up behind it.
func crank() -> void:
	_starter.play()
	_running_for = 0.0


func update(rpm: float, throttle: float, delta: float) -> void:
	_running_for += delta
	_load = lerpf(_load, throttle, 1.0 - exp(-8.0 * delta))
	var revs := clampf((rpm - _idle_rpm) / (_redline_rpm - _idle_rpm), 0.0, 1.0)
	var note := clampf((rpm - RECORDED_IDLE_RPM) / (RECORDED_TOP_RPM - RECORDED_IDLE_RPM), 0.0, 1.3)
	var up := smoothstep(0.04, 0.3, revs)
	var turning := smoothstep(0.1, 0.6, rpm / _idle_rpm)  # an engine running down to a stop goes quiet
	var master := clampf(_running_for / FADE_IN, 0.0, 1.0) * 0.6 * turning
	_mix(_idle, master * (1.0 - up), clampf(rpm / RECORDED_IDLE_RPM, 0.85, 1.5))
	_mix(_free, master * up * (1.0 - 0.7 * _load), lerpf(0.75, 2.1, note))
	_mix(_pull, master * maxf(up, 0.35) * _load, lerpf(0.7, 2.0, note))


static func _loop(path: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = &"Engine"
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	player.stream = stream
	player.volume_db = -80.0
	return player


static func _mix(player: AudioStreamPlayer, volume: float, pitch: float) -> void:
	player.volume_db = linear_to_db(maxf(volume, 0.0001))
	player.pitch_scale = pitch
