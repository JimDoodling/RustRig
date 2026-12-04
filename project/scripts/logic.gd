class_name Logic
extends RefCounted
## Signal network for the catalog's sensor_logic parts. Every sensor publishes its catalog outputs (altimeter
## altitude and ground clearance, speed, tilt, proximity, fluid level, item count, acceleration, lidar distance).
## Every logic part (gates, comparator, math, timer, counter, SR latch, delay, PID, key input, button panel) reads
## up to two sources and writes one output, which can drive an actuator channel, throttle, brake, thrusters,
## rotors or the gyros, or show on a display. Configured in the Logic panel (O); values are evaluated every frame
## in build order, twice, so chains settle. Programmable controllers run IronScript (see below); the analog axis
## input reads a gamepad stick, or the arrow keys without one.

const SUPPORTED := ["gate_and", "gate_or", "gate_not", "gate_xor", "gate_nand", "gate_nor", "comparator", "math_unit",
	"timer", "counter", "sr_latch", "delay", "pid_controller", "key_input", "button_panel", "display_s", "display_l",
	"controller_mk1", "controller_mk2", "controller_mk3", "axis_input"]
## IronScript: a controller runs one expression over in0..in3 (Godot Expression syntax: + - * / < > == and or not,
## a if cond else b, min, max, abs, clamp, sin, cos, sqrt...), e.g. "1 if in0 > 3 and in1 < 0.5 else 0"
const SLOTS := ["a", "b", "c", "d"]
const CMP_OPS := ["<", "<=", "==", ">=", ">"]
const MATH_OPS := ["+", "-", "*", "/", "min", "max", "abs", "clamp"]
const TARGETS := ["none", "ch1", "ch2", "ch3", "ch4", "throttle", "brake", "thrust", "rotors", "gyro", "flap", "ballast"]

var main
var values := {}       # source key -> float
var state := {}        # part key -> runtime state (edges, timers, integrators)
var outputs := {}      # target -> float (this frame)
var last := {}         # last accel/tilt samples

static func is_sensor(t: String) -> bool:
	var c: Dictionary = Catalog.parts.get(t, {})
	return c.get("subfamily", "") in ["sensor", "lidar"]

static func is_logic(t: String) -> bool:
	return t in SUPPORTED

static func outs_of(t: String) -> Array:
	var c: Dictionary = Catalog.parts.get(t, {})
	return c.get("channels", []).filter(func(ch): return ch.dir == "out").map(func(ch): return ch.name)

func key_of(i: int) -> String:
	var p: Dictionary = main.parts[i]
	return "%s@%d,%d" % [p.t, p.x, p.y]

## every source a logic input can read: keys, sensor outputs, logic outputs, a constant
func sources() -> Array:
	var out := ["const", "key1", "key2", "key3", "key4"]
	for i in main.parts.size():
		var t: String = main.parts[i].t
		if is_sensor(t):
			for o in outs_of(t):
				out.append("%s.%s" % [key_of(i), o])
		elif is_logic(t) and not t.begins_with("display"):
			out.append(key_of(i) + ".q")
	return out

## default wiring for a newly built logic part
static func default_cfg(t: String) -> Dictionary:
	var cfg := {"a": "key1", "b": "const", "c": "const", "d": "const", "k": 0.0, "out": "none", "op": 0, "slot": 0}
	if t.begins_with("controller"):
		cfg["expr"] = "in0"
	match t:
		"comparator": cfg.op = 4
		"timer", "delay": cfg.k = 1.0
		"pid_controller": cfg.merge({"kp": 1.0, "ki": 0.1, "kd": 0.05}, true)
		"display_s", "display_l": cfg.a = "const"
	return cfg

func cfg(p: Dictionary) -> Dictionary:
	if not p.has("logic"):
		p["logic"] = default_cfg(p.t)
	return p.logic

func _read(src: String, cfgd: Dictionary) -> float:
	if src == "const":
		return float(cfgd.get("k", 0.0))
	return float(values.get(src, 0.0))

func _sense(st: Dictionary, dt: float) -> void:
	values.clear()
	for k in 4:
		values["key%d" % (k + 1)] = 1.0 if main.piston_out[k] else 0.0
	if st.is_empty():
		return
	var v: Vector2 = st.vel
	for i in main.parts.size():
		var p: Dictionary = main.parts[i]
		if not is_sensor(p.t):
			continue
		var at: Vector2 = main._part_world(st, i)
		var key := key_of(i)
		var c: Dictionary = Catalog.parts[p.t]
		match p.t:
			"altimeter":
				values[key + ".altitude"] = at.y
				values[key + ".ground_clearance"] = at.y - main.sim.ground_below(at.x, at.y, 200.0)
			"speed_sensor":
				values[key + ".speed"] = v.length()
				values[key + ".vertical_speed"] = v.y
			"tilt_sensor":
				var pitch: float = rad_to_deg(st.angle)
				values[key + ".pitch"] = pitch
				values[key + ".angular_rate"] = (pitch - last.get(key, pitch)) / maxf(dt, 1e-3)
				last[key] = pitch
			"proximity_s", "proximity_l", "lidar_s", "lidar_l":
				var rng: float = float(c.stats.get("range_m", 2.0))
				if p.t.begins_with("lidar"):
					rng = minf(rng * 0.3, 40.0)
				var dir: Vector2 = Vector2.from_angle(-int(p.get("rot", 0)) * PI / 2 + st.angle)
				if p.t.begins_with("lidar"):
					dir = dir.rotated(-deg_to_rad(30.0))
				var d := rng
				var s := 0.25
				while s < rng:
					if main.sim.is_solid(at + dir * s):
						d = s
						break
					s += 0.25
				values[key + ".distance"] = d
				values[key + ".detected"] = 1.0 if d < rng else 0.0
				values[key + ".ground_slope"] = rad_to_deg(st.angle)
			"fluid_level_sensor":
				var fl := 0
				for k in main.econ.cargo:
					if Catalog.is_fluid(k):
						fl += main.econ.cargo[k]
				values[key + ".level"] = float(fl) / maxf(1.0, main.econ.fluid_cap)
			"item_counter":
				values[key + ".count"] = Economy.ore_count(main.econ.cargo)
			"accelerometer":
				var lv: Vector2 = last.get(key, v)
				var a: Vector2 = (v - lv) / maxf(dt, 1e-3)
				values[key + ".ax"] = a.x
				values[key + ".ay"] = a.y
				last[key] = v

func _rising(sk: String, name: String, x: float) -> bool:
	var s: Dictionary = state[sk]
	var was: bool = s.get("edge_" + name, false)
	s["edge_" + name] = x > 0.5
	return x > 0.5 and not was

func _eval_part(i: int, dt: float) -> float:
	var p: Dictionary = main.parts[i]
	var c := cfg(p)
	var a: float = _read(c.a, c)
	var b: float = _read(c.b, c)
	var sk := key_of(i)
	if not state.has(sk):
		state[sk] = {}
	var st: Dictionary = state[sk]
	var q := 0.0
	match p.t:
		"gate_and": q = 1.0 if a > 0.5 and b > 0.5 else 0.0
		"gate_or": q = 1.0 if a > 0.5 or b > 0.5 else 0.0
		"gate_not": q = 0.0 if a > 0.5 else 1.0
		"gate_xor": q = 1.0 if (a > 0.5) != (b > 0.5) else 0.0
		"gate_nand": q = 0.0 if a > 0.5 and b > 0.5 else 1.0
		"gate_nor": q = 0.0 if a > 0.5 or b > 0.5 else 1.0
		"key_input", "button_panel": q = a
		"axis_input":
			# op 0: left stick X (arrow keys left/right), op 1: left stick Y (arrow keys up/down); deadzone from the catalog
			var vert: bool = int(c.op) % 2 == 1
			var v: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y if vert else JOY_AXIS_LEFT_X) * (-1.0 if vert else 1.0)
			if absf(v) < 0.1:
				v = (float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))) if vert else (float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT)))
			q = v
		"comparator":
			match CMP_OPS[int(c.op) % CMP_OPS.size()]:
				"<": q = 1.0 if a < b else 0.0
				"<=": q = 1.0 if a <= b else 0.0
				"==": q = 1.0 if absf(a - b) < 0.01 else 0.0
				">=": q = 1.0 if a >= b else 0.0
				">": q = 1.0 if a > b else 0.0
		"math_unit":
			match MATH_OPS[int(c.op) % MATH_OPS.size()]:
				"+": q = a + b
				"-": q = a - b
				"*": q = a * b
				"/": q = a / b if absf(b) > 1e-6 else 0.0
				"min": q = minf(a, b)
				"max": q = maxf(a, b)
				"abs": q = absf(a)
				"clamp": q = clampf(a, -absf(b), absf(b))
		"timer":
			# square wave while input a is high, period from the constant (seconds)
			if a > 0.5:
				st["t"] = st.get("t", 0.0) + dt
			else:
				st["t"] = 0.0
			var per: float = maxf(0.1, float(c.get("k", 1.0)))
			q = 1.0 if a > 0.5 and fmod(st.t, per) < per * 0.5 else 0.0
		"counter":
			if _rising(sk, "inc", a):
				st["n"] = st.get("n", 0.0) + 1.0
			if _rising(sk, "rst", b):
				st["n"] = 0.0
			q = st.get("n", 0.0)
		"sr_latch":
			if _rising(sk, "set", a):
				st["q"] = 1.0
			if _rising(sk, "rst", b):
				st["q"] = 0.0
			q = st.get("q", 0.0)
		"delay":
			var buf: Array = st.get("buf", [])
			buf.append([main.sim_time, a])
			var hold: float = maxf(0.0, float(c.get("k", 1.0)))
			q = buf[0][1]
			while buf.size() > 1 and main.sim_time - buf[1][0] >= hold:
				buf.pop_front()
				q = buf[0][1]
			st["buf"] = buf
		"pid_controller":
			var err: float = a - b
			st["i"] = clampf(st.get("i", 0.0) + err * dt, -50.0, 50.0)
			var de: float = (err - st.get("e", err)) / maxf(dt, 1e-3)
			st["e"] = err
			q = float(c.get("kp", 1.0)) * err + float(c.get("ki", 0.1)) * st.i + float(c.get("kd", 0.05)) * de
		"display_s", "display_l":
			q = a
		"controller_mk1", "controller_mk2", "controller_mk3":
			q = _run_script(sk, c, [a, b, _read(c.c, c), _read(c.d, c)])
	return q

var _compiled := {}   # part key -> [source, Expression or null, error]

## Godot's Expression accepts "a if c else b" but ignores the condition, so conditionals are rewritten into
## arithmetic first: (c) picks a, otherwise b. Chains ("x if c1 else y if c2 else z") are rewritten recursively.
static func lower_conditionals(src: String) -> String:
	var i := src.find(" if ")
	if i < 0:
		return src
	var j := src.find(" else ", i)
	if j < 0:
		return src
	var a := src.substr(0, i)
	var c := src.substr(i + 4, j - i - 4)
	var b := lower_conditionals(src.substr(j + 6))
	return "(float(bool(%s)) * (%s) + (1.0 - float(bool(%s))) * (%s))" % [c, a, c, b]

func _run_script(sk: String, c: Dictionary, ins: Array) -> float:
	var src: String = c.get("expr", "in0")
	var e: Array = _compiled.get(sk, [])
	if e.is_empty() or e[0] != src:
		var ex := Expression.new()
		var err := ex.parse(lower_conditionals(src), ["in0", "in1", "in2", "in3"])
		e = [src, ex if err == OK else null, "" if err == OK else ex.get_error_text()]
		_compiled[sk] = e
	if e[1] == null:
		c["error"] = e[2]
		return 0.0
	var r = e[1].execute(ins, null, false)
	if e[1].has_execute_failed():
		c["error"] = e[1].get_error_text()
		return 0.0
	c.erase("error")
	if r is bool:
		return 1.0 if r else 0.0
	return float(r) if (r is float or r is int) else 0.0

func tick(st: Dictionary, dt: float) -> void:
	_sense(st, dt)
	outputs.clear()
	for pass_n in 2:
		for i in main.parts.size():
			var p: Dictionary = main.parts[i]
			if not is_logic(p.t):
				continue
			var q: float = _eval_part(i, dt if pass_n == 0 else 0.0)
			values[key_of(i) + ".q"] = q
			p["logic_q"] = q
			var tgt: String = cfg(p).out
			if pass_n == 1 and tgt != "none":
				outputs[tgt] = q

## does any logic part drive this target?
func drives(target: String) -> bool:
	return outputs.has(target)

func out(target: String) -> float:
	return float(outputs.get(target, 0.0))
