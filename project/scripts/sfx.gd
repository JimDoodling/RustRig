extends Node
## All of IRONROAD's sound: the engine, brakes and doors are recorded samples (res://audio, below); the rest is synthesized when the game starts: a fallback engine voice whose pitch and
## grit follow throttle and speed, looping beds (tyre rumble, wind, lake water, a slow music pad) and one-shots
## (guns, cannon, explosions, impacts, metal clangs, digging, splashes, UI clicks, toast blips, goal chime).
## Effects and music go through their own buses so the Settings menu can set each volume. Headless runs (tests) make
## no sound at all and skip the synthesis.

const RATE := 22050
var enabled := false
var _shots := {}          # name -> AudioStreamWAV
var _pool: Array = []     # one-shot players, round robin
var _next := 0
var _loops := {}          # name -> AudioStreamPlayer
var _gen: AudioStreamGeneratorPlayback
var _gen_player: AudioStreamPlayer
var _phase := 0.0
var _phase2 := 0.0
var _rpm := 0.0
var gear_rpm := -1.0     # the gearbox's revs (0.28 idle .. 1 redline, a little over on the limiter), set by main; -1: work it out from speed
var _drive_fx: AudioEffectDistortion
var _load := 0.0
var _run := false
var _last := {}           # name -> time last played (rate limit)
var _rng := RandomNumberGenerator.new()
var _t := 0.0

func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	if not enabled:
		return
	_rng.seed = 7
	_buses()
	_make_shots()
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_loop("tyres", _noise_loop(1.6, 0.06, 0.25), "SFX")
	_loop("wind", _noise_loop(3.0, 0.015, 0.6), "SFX")
	_loop("water", _water_loop(), "SFX")
	_loop("music", _music_loop(), "Music")
	_loops.music.volume_db = -6.0
	_load_samples()
	var gs := AudioStreamGenerator.new()
	gs.mix_rate = RATE
	gs.buffer_length = 0.12
	_gen_player = AudioStreamPlayer.new()
	_gen_player.stream = gs
	_gen_player.bus = "SFX"
	_gen_player.volume_db = -8.0
	add_child(_gen_player)
	_gen_player.play()
	_gen = _gen_player.get_stream_playback()

## recorded engine sound (res://audio): three seamless engine loops layered by RPM and load (idle, high revs, under
## power) and the launch roar, cut from muscle-car recordings by tools/art_pipeline/engine_sounds_cut.py (the old truck
## set is in art_source/audio_truck_backup); one-shots for start-up, shut-off, brakes, air hiss, doors, a car going by.
## When they are there the synthesized engine voice stays silent; without them it is the fallback.
const ENGINE_LOOPS := ["engine_idle", "engine_high", "engine_load"]
const SAMPLE_VARIANTS := ["dig", "door_slam"]   # a pick biting into the ground (cut from a recording of digging); a car door, a truck door
var _vars := {}            # name -> [AudioStream] takes
const SAMPLE_SHOTS := ["engine_start", "engine_stop", "launch", "brake_squeal", "air_hiss", "door_open", "driveby"]
var _sampled := false
var _eng := {}            # loop name -> AudioStreamPlayer
var _was_running := false
var _start_t := -99.0
var _braking := false
var _brake_speed := 0.0
var _prev_load := 0.0

func _load_samples() -> void:
	for n in ENGINE_LOOPS:
		var path := "res://audio/%s.ogg" % n
		if not ResourceLoader.exists(path):
			return
	for n in ENGINE_LOOPS:
		var s: AudioStream = load("res://audio/%s.ogg" % n)
		if s is AudioStreamOggVorbis:
			s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Engine"
		p.volume_db = -80.0
		add_child(p)
		p.play()
		_eng[n] = p
	for n in SAMPLE_SHOTS:
		var path := "res://audio/%s.ogg" % n
		if ResourceLoader.exists(path):
			_shots[n] = load(path)
	# sounds recorded as several takes (dig_0, dig_1, ...): each play picks one of them
	for n in SAMPLE_VARIANTS:
		var takes := []
		for i in 16:
			var path := "res://audio/%s_%d.ogg" % [n, i]
			if not ResourceLoader.exists(path):
				break
			takes.append(load(path))
		if not takes.is_empty():
			_vars[n] = takes
			_shots[n] = takes[0]
	_sampled = true

## the sampled engine: idle fades under load and gives way to the fast idle as revs rise; the under-power loop comes
## in with the throttle; every layer's pitch follows RPM. After a start-up the loops come in as the starter finishes.
func _engine_samples(dt: float) -> void:
	var r := clampf(_rpm, 0.0, 1.2)
	var l := clampf(_load, 0.0, 1.0)
	var on := 1.0 if _run else 0.0
	on *= clampf((_t - _start_t - 1.4) / 0.8, 0.0, 1.0)
	var hi := smoothstep(0.4, 0.85, r)
	var top := smoothstep(0.7, 1.0, r)          # the top of the rev range: louder, harder, rougher
	# on the rev limiter the engine bounces off the cut: the drive stutters
	var cut := 1.0
	if r > 1.0:
		cut = 0.55 + 0.45 * absf(sin(_t * 38.0))
	var want := {
		"engine_idle": on * (1.0 - 0.65 * l) * (1.0 - 0.8 * hi),
		"engine_high": on * hi * (0.75 - 0.2 * l + 0.45 * top) * cut,
		"engine_load": on * l * (0.45 + 0.75 * r + 0.5 * top) * cut,
	}
	# the pitch climbs with the revs, but held low: a deep engine even near redline
	var rp := minf(r, 1.0)   # no higher than redline: past it the loops turned shrill
	var pitch := {"engine_idle": 0.85 + 0.3 * rp, "engine_high": 0.85 + 0.35 * rp + 0.05 * top, "engine_load": 0.82 + 0.4 * rp + 0.05 * top}
	for n in _eng:
		var p: AudioStreamPlayer = _eng[n]
		p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(0.0003, float(want[n]) * 0.85)), minf(1.0, dt * 8.0))
		p.pitch_scale = lerpf(p.pitch_scale, float(pitch[n]), minf(1.0, dt * 7.0))
	# overdrive with the revs and the load, and the raw synth rasp mixed in at the top
	if _drive_fx != null:
		_drive_fx.drive = clampf(0.05 + 0.18 * top + 0.08 * l * hi, 0.0, 0.3)
		_drive_fx.post_gain = -1.5 * top
	# no synth rasp over the recordings: its sawtooth buzzed high-pitched at the top of the revs (held there at speed)
	_gen_player.volume_db = linear_to_db(0.0003)

## engine events, from the running state and throttle: the starter on start-up, a shut-off, and a launch roar when
## the throttle goes down hard from a standstill
func _engine_events(speed: float) -> void:
	if _run and not _was_running:
		_start_t = _t
		play("engine_start", 0.85, 1.0, 1.0)
	elif _was_running and not _run and _t > 2.0:
		play("engine_stop", 0.7, 1.0, 1.0)
	_was_running = _run
	if _run and _load > 0.7 and _prev_load < 0.15 and speed < 1.5 and _t - _start_t > 2.0:
		play("launch", 0.5, 5.0)
	_prev_load = _load

## brakes, from main each frame: a squeal when they bite at speed, and an air hiss as the rig comes to rest
func brakes(on: bool, speed: float) -> void:
	if not enabled or not _sampled:
		return
	if on and not _braking and speed > 4.0:
		play("brake_squeal", clampf(speed / 14.0, 0.35, 0.8), 2.0)
	if on:
		_brake_speed = maxf(_brake_speed, speed)
	if _braking and speed < 0.6 and _brake_speed > 3.0:
		play("air_hiss", 0.5, 3.0)
		_brake_speed = 0.0
	_braking = on and speed > 0.6

func _buses() -> void:
	for b in ["SFX", "Music"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	# the engine's own bus, into SFX: an overdrive whose drive climbs with the revs, so the engine snarls at the top
	if AudioServer.get_bus_index("Engine") < 0:
		AudioServer.add_bus()
		var ei := AudioServer.bus_count - 1
		AudioServer.set_bus_name(ei, "Engine")
		AudioServer.set_bus_send(ei, "SFX")
		var d := AudioEffectDistortion.new()
		d.mode = AudioEffectDistortion.MODE_OVERDRIVE
		d.drive = 0.0
		d.pre_gain = 0.0
		d.post_gain = 0.0
		d.keep_hf_hz = 3500.0   # the overdrive keeps the growl, not a fizz on top
		AudioServer.add_bus_effect(ei, d)
	_drive_fx = AudioServer.get_bus_effect(AudioServer.get_bus_index("Engine"), 0) as AudioEffectDistortion

## volumes 0..1 (Settings menu)
func set_volumes(master: float, effects: float, music: float) -> void:
	for pair in [["Master", master], ["SFX", effects], ["Music", music]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, pair[1])))
			AudioServer.set_bus_mute(i, pair[1] <= 0.001)

# ---------------- synthesis ----------------
func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size():
		b.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = s.size()
	return w

## a one-shot: `tone` Hz sine sweeping to `tone2`, mixed with low-passed noise, under an attack/decay envelope
func _shot(dur: float, tone: float, tone2: float, noise: float, lp: float, decay: float, gain := 0.8) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(tone, tone2, t / dur)
		ph += TAU * f / RATE
		y += (_rng.randf_range(-1.0, 1.0) - y) * lp
		var env := minf(1.0, t * 400.0) * exp(-t * decay)
		s[i] = (sin(ph) * (1.0 - noise) + y * noise * 2.2) * env * gain
	return _wav(s)

func _make_shots() -> void:
	_shots["gun"] = _shot(0.12, 260.0, 90.0, 0.8, 0.5, 38.0, 0.7)
	_shots["cannon"] = _shot(0.6, 90.0, 35.0, 0.6, 0.18, 7.0, 0.95)
	_shots["boom"] = _shot(1.2, 60.0, 25.0, 0.75, 0.08, 3.5, 1.0)
	_shots["thud"] = _shot(0.25, 110.0, 55.0, 0.45, 0.12, 18.0, 0.8)
	_shots["clang"] = _metal(0.5)
	_shots["dig"] = _shot(0.14, 180.0, 120.0, 0.9, 0.35, 30.0, 0.5)
	_shots["dig_grind"] = _shots["dig"]   # the drill and dirt digging: short and synthesized (the recorded takes are the pick)
	_shots["splash"] = _shot(0.7, 300.0, 120.0, 0.9, 0.25, 5.5, 0.6)
	_shots["click"] = _shot(0.03, 1800.0, 1200.0, 0.1, 0.5, 120.0, 0.35)
	_shots["blip"] = _shot(0.07, 880.0, 990.0, 0.0, 0.5, 40.0, 0.18)
	_shots["chime"] = _chime()
	_shots["winch"] = _shot(0.35, 520.0, 380.0, 0.4, 0.4, 8.0, 0.35)
	_shots["laser"] = _shot(0.18, 1400.0, 500.0, 0.05, 0.5, 14.0, 0.4)
	# the guns, each its own voice (weapon_fx.gd picks them)
	_shots["gun_light"] = _layer([_shot(0.09, 420.0, 140.0, 0.85, 0.6, 45.0, 0.6), _shot(0.05, 2400.0, 1800.0, 0.6, 0.9, 80.0, 0.25)])
	_shots["gatling"] = _shot(0.07, 380.0, 160.0, 0.85, 0.55, 55.0, 0.55)
	_shots["autocannon"] = _layer([_shot(0.25, 160.0, 60.0, 0.7, 0.3, 16.0, 0.75), _shot(0.06, 1600.0, 900.0, 0.5, 0.8, 60.0, 0.25)])
	_shots["recoilless"] = _layer([_shot(0.9, 70.0, 30.0, 0.85, 0.12, 4.5, 0.95), _shot(0.5, 900.0, 300.0, 0.95, 0.5, 7.0, 0.35)])
	_shots["thump"] = _shot(0.3, 120.0, 70.0, 0.35, 0.1, 14.0, 0.85)
	_shots["flak"] = _layer([_shot(0.35, 200.0, 90.0, 0.75, 0.25, 11.0, 0.75), _shot(0.08, 2800.0, 2000.0, 0.5, 0.9, 50.0, 0.2)])
	_shots["twang"] = _twang(0.45, 110.0)
	_shots["harpoon"] = _layer([_shot(0.2, 140.0, 60.0, 0.6, 0.2, 15.0, 0.7), _twang(0.35, 160.0)])
	_shots["whoosh"] = _whoosh(0.9)
	_shots["laser_big"] = _shot(0.35, 900.0, 220.0, 0.08, 0.5, 7.0, 0.5)
	_shots["rail"] = _layer([_shot(0.12, 3200.0, 600.0, 0.1, 0.5, 18.0, 0.4), _shot(0.5, 90.0, 40.0, 0.8, 0.3, 6.0, 0.8)])
	_shots["flame"] = _shot(0.3, 90.0, 80.0, 1.0, 0.12, 5.0, 0.45)
	_shots["hiss"] = _shot(0.3, 100.0, 100.0, 1.0, 0.7, 6.0, 0.3)
	# what the rounds hit
	_shots["ricochet"] = _shot(0.22, 3200.0, 1400.0, 0.25, 0.7, 14.0, 0.25)
	_shots["thunk"] = _shot(0.12, 180.0, 120.0, 0.5, 0.25, 30.0, 0.6)
	_shots["boom_s"] = _shot(0.7, 80.0, 30.0, 0.8, 0.1, 5.5, 0.85)
	_shots["sizzle"] = _shot(0.25, 600.0, 600.0, 0.95, 0.85, 10.0, 0.25)
	_shots["splat"] = _shot(0.25, 400.0, 200.0, 0.9, 0.35, 14.0, 0.35)

## several one-shots mixed into one (a bang under a crack, a thump under a twang)
func _layer(list: Array) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	for w in list:
		var d: PackedByteArray = w.data
		var n := d.size() / 2
		if out.size() < n:
			out.resize(n)
		for i in n:
			out[i] += float(d.decode_s16(i * 2)) / 32000.0
	return _wav(out)

## a bowstring or cable let go: a low plucked note that wobbles down, with a slap at the start
func _twang(dur: float, f0: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += TAU * f0 * (1.0 + 0.25 * exp(-t * 20.0)) * (1.0 + 0.02 * sin(t * 60.0)) / RATE
		var v := sin(ph) * 0.6 + sin(ph * 2.0) * 0.25 + sin(ph * 3.0) * 0.1
		var slap := _rng.randf_range(-1.0, 1.0) * exp(-t * 120.0)
		s[i] = (v * exp(-t * 7.0) + slap * 0.6) * minf(1.0, t * 1500.0) * 0.6
	return _wav(s)

## a rocket motor lighting and going away: noise rising out of a low rumble, fading
func _whoosh(dur: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	for i in n:
		var t := float(i) / RATE
		var lp := lerpf(0.08, 0.5, minf(1.0, t / (dur * 0.3)))
		y += (_rng.randf_range(-1.0, 1.0) - y) * lp
		var env := minf(1.0, t * 30.0) * exp(-t * 3.5)
		s[i] = y * env * 1.3
	return _wav(s)

func _metal(dur: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := sin(TAU * 523.0 * t) * 0.5 + sin(TAU * 1367.0 * t) * 0.3 + sin(TAU * 2219.0 * t) * 0.2
		s[i] = v * exp(-t * 9.0) * minf(1.0, t * 800.0) * 0.45
	return _wav(s)

func _chime() -> AudioStreamWAV:
	var n := int(1.1 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in 3:
			var st := k * 0.12
			if t >= st:
				v += sin(TAU * [523.25, 659.25, 783.99][k] * (t - st)) * exp(-(t - st) * 4.0)
		s[i] = v * 0.22
	return _wav(s)

func _noise_loop(dur: float, lp: float, gain: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var y := 0.0
	var y2 := 0.0
	for i in n:
		y += (_rng.randf_range(-1.0, 1.0) - y) * lp
		y2 += (y - y2) * lp
		s[i] = y2 * gain * 6.0
	# cross-fade the ends so the loop has no click
	var fade := int(0.05 * RATE)
	for i in fade:
		var a := float(i) / fade
		s[i] = s[i] * a + s[n - fade + i] * (1.0 - a)
	s.resize(n - fade)
	return _wav(s, true)

func _water_loop() -> AudioStreamWAV:
	var w := _noise_loop(2.5, 0.05, 0.35)
	return w

## a slow minor-key pad: four chords, two seconds each, soft sine voices with a fifth and a sub
func _music_loop() -> AudioStreamWAV:
	var chords := [[110.0, 130.81, 164.81], [87.31, 110.0, 130.81], [98.0, 123.47, 146.83], [82.41, 103.83, 123.47]]
	var per := 2.0
	var n := int(per * chords.size() * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var cn := int(per * RATE)
	for c in chords.size():
		var ch: Array = chords[c]
		for i in cn:
			var t := float(i) / RATE
			var env := minf(1.0, t * 1.2) * minf(1.0, (per - t) * 1.2)
			var v := 0.0
			for f in ch:
				v += sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)
			v += 0.6 * sin(TAU * ch[0] * 0.5 * t)
			s[c * cn + i] = v * env * 0.08
	return _wav(s, true)

func _loop(name: String, w: AudioStreamWAV, bus: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.bus = bus
	p.volume_db = -60.0
	add_child(p)
	p.play()
	_loops[name] = p

# ---------------- playing ----------------
## a one-shot; `vol` 0..1, pitch jittered a little, at most one per `gap` seconds for the same sound
func play(name: String, vol := 1.0, gap := 0.04, pitch := 1.0) -> void:
	if enabled and not _shots.has(name) and name.begins_with("res://") and ResourceLoader.exists(name):
		_shots[name] = load(name)   # a sound file attached to an item in the Asset Studio
	if not enabled or not _shots.has(name) or vol <= 0.01:
		return
	if _t - float(_last.get(name, -9.0)) < gap:
		return
	_last[name] = _t
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _vars[name][_rng.randi() % _vars[name].size()] if _vars.has(name) else _shots[name]
	p.volume_db = linear_to_db(clampf(vol, 0.0, 1.0))
	p.pitch_scale = pitch * _rng.randf_range(0.93, 1.07)
	p.play()

## a one-shot at a world point: quieter with distance from the camera centre (metres)
func play_at(name: String, at: Vector2, cam: Vector2, vol := 1.0, gap := 0.04) -> void:
	var d := at.distance_to(cam)
	play(name, vol * clampf(1.0 - d / 45.0, 0.0, 1.0), gap)

## per frame from main: engine (running, load 0..1, speed m/s), tyres on the ground, wind, water nearby
func update(dt: float, running: bool, load: float, speed: float, tyres: float, in_water: float, altitude: float) -> void:
	_t += dt
	if not enabled:
		return
	_run = running
	_load = lerpf(_load, load, minf(1.0, dt * 4.0))
	var rpm_want: float = ((gear_rpm if gear_rpm >= 0.0 else (0.25 + 0.75 * clampf(speed / 18.0, 0.0, 1.0)) * (0.6 + 0.4 * _load))) if running else 0.0
	_rpm = lerpf(_rpm, rpm_want, minf(1.0, dt * (6.0 if gear_rpm >= 0.0 else 2.5)))
	if _sampled:
		_engine_events(speed)
		_engine_samples(dt)
	_fill_engine()
	_bed("tyres", clampf(tyres * speed / 10.0, 0.0, 1.0) * 0.8, dt)
	_bed("wind", 0.12 + clampf(speed / 25.0, 0.0, 0.5) + clampf(altitude / 30.0, 0.0, 0.4), dt)
	_bed("water", clampf(in_water, 0.0, 1.0) * 0.6, dt)

func _bed(name: String, vol: float, dt: float) -> void:
	var p: AudioStreamPlayer = _loops[name]
	var want := linear_to_db(maxf(0.0005, vol))
	p.volume_db = lerpf(p.volume_db, want, minf(1.0, dt * 3.0))

func _fill_engine() -> void:
	if _gen == null:
		return
	var n := _gen.get_frames_available()
	if n <= 0:
		return
	var f := 32.0 + 70.0 * _rpm + 90.0 * smoothstep(0.6, 1.1, _rpm)   # climbs harder toward redline
	var amp := (0.12 + 0.28 * _load) * clampf(_rpm * 3.0, 0.0, 1.0)
	var buf := PackedVector2Array()
	buf.resize(n)
	for i in n:
		_phase = fmod(_phase + f / RATE, 1.0)
		_phase2 = fmod(_phase2 + f * 0.5 / RATE, 1.0)
		# a firing pulse train (sawtooth with a sharp edge) over a half-speed rumble, plus a little grit
		var saw := 1.0 - 2.0 * _phase
		var v := saw * 0.55 + sin(TAU * _phase2) * 0.35 + _rng.randf_range(-1.0, 1.0) * (0.12 * _load + 0.25 * smoothstep(0.75, 1.1, _rpm))
		buf[i] = Vector2(v, v) * amp
	_gen.push_buffer(buf)
