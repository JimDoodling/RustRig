class_name Winching
extends Node2D
## The rig's winch on a drive. With the rig stopped, the player takes the hook at the winch with the mouse,
## drags the rope out and lets go over the ground where it is to be made fast: the winch's anchor is dug in
## there and holds what the soil lets it (RigWinch.holds). From the seat the winch winds in and pays out;
## taking the hook again, or the key for it, brings the rope home. The pulling is the physics' (RigSim).

signal told(line: String)   # something for the driver or the person on foot to read

const KEYS := { "winch_in": [KEY_I], "winch_out": [KEY_O], "winch_home": [KEY_U] }
const PAD_BUTTONS := { "winch_in": JOY_BUTTON_LEFT_SHOULDER, "winch_out": JOY_BUTTON_RIGHT_STICK, "winch_home": JOY_BUTTON_LEFT_STICK }
const STOPPED := 0.5      # m/s: the rig must be slower than this for the hook to be taken
const GRAB := 0.3         # metres round the hook that the mouse takes it
const GRAB_PIXELS := 22.0 # and never fewer screen pixels than this, however far out the view is
const HOME := 0.8         # metres from the winch within which a hook let go is hung back on it
const ROPE := Color(0.9, 0.5, 0.14)        # synthetic rope
const TOO_FAR := Color(0.95, 0.25, 0.18)
const STEEL := Color(0.2, 0.2, 0.22)
const ROPE_THICK := 0.025 # metres as drawn, so it can be seen; the rope is half that
const STAKE := 0.4        # metres of the anchor's shank that stand out of the ground
const SPANS := 24         # straight pieces the rope is drawn in

var winch := {}            # RigWinch.of the rig: {} when it has no winch with a rope
var dragging := false      # the hook is in the player's hand
var use_mouse := true      # tests take the hook and carry it themselves
var carried := Vector2.ZERO   # where the hook is while it is carried, in the world
var motor := 0             # 1 winding in, -1 paying out
var _sim: RigSim
var _space: ViewSpace
var _ground: GroundSource
var _front: FrontGround
var _soils: SoilTable
var _mouse_at := Vector2.ZERO
var _line := {}            # the physics' word on the rope (rig_readings()["winch"])


func setup(model: RigModel, sim: RigSim, space: ViewSpace, ground: GroundSource, front: FrontGround, soils: SoilTable) -> void:
	_sim = sim
	_space = space
	_ground = ground
	_front = front
	_soils = soils
	winch = RigWinch.of(model)
	if winch.is_empty():
		dragging = false
	for action: String in KEYS:
		if InputMap.has_action(action):
			continue  # set up by an earlier drive
		InputMap.add_action(action, 0.25)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		var button := InputEventJoypadButton.new()
		button.button_index = PAD_BUTTONS[action]
		InputMap.action_add_event(action, button)


## True when the rope is made fast to something.
func hooked() -> bool:
	return _line.get("hooked", false)


## Where the hook is in the world: at the winch, or where it is made fast.
func hook_place() -> Vector2:
	if hooked():
		return Vector2(_line["x"], _line["y"])
	return _fairlead()


## Take the hook in hand, off whatever it is made fast to. "" if it is taken, else why it cannot be.
func take() -> String:
	if winch.is_empty():
		return "No winch with a rope on this rig"
	if absf(_sim.rig_readings()["speed"]) > STOPPED:
		return "Stop to take the winch rope"
	_sim.winch_unhook()
	_line = {}
	dragging = true
	carried = _fairlead()
	return ""


## What letting the hook go over x would do: { x, y (where the anchor would go, on the ground), away (m of
## rope to there), soil, holds (N; 0 for whatever the rope can), home (it is back at the winch), reach (the
## rope is long enough) }.
func would_hold(x: float) -> Dictionary:
	var from := _fairlead()
	var y := _front.surface(x)
	var away := from.distance_to(Vector2(x, y))
	var soil := RigWinch.soil_at_depth(_ground.stack(x, y), winch["depth"])
	return { "x": x, "y": y, "away": away, "soil": soil, "holds": RigWinch.holds(winch, _soils, soil), "home": absf(x - from.x) < HOME, "reach": away <= winch["rope"] }


## Let the hook go over x: it is made fast to the ground there, or hung back on the winch if that is where
## it is. True if the rope is now made fast.
func let_go(x: float) -> bool:
	if not dragging:
		return false
	dragging = false
	var there := would_hold(x)
	if there["home"]:
		return false
	if not there["reach"]:
		told.emit("The rope is %d m long: that is %.0f m off" % [roundi(winch["rope"]), there["away"]])
		return false
	if not _sim.winch_hook(there["x"], there["y"], there["holds"]):
		return false
	_line = _sim.rig_readings()["winch"]
	told.emit("Anchor dug into %s: it holds %s.  I winds in, O pays out, U unhooks" % [_soils.names[there["soil"]].to_lower(), _strength(there["holds"])])
	return true


## Bring the rope home: unhooked and wound in.
func home() -> void:
	dragging = false
	if hooked():
		_sim.winch_unhook()
		_line = {}
		told.emit("Winch rope unhooked and wound in")


## Call before every physics step. in_seat: someone is at the winch's switch.
func work(in_seat: bool) -> void:
	motor = 0
	if winch.is_empty():
		return
	if Input.is_action_just_pressed("winch_home"):
		home()
	var wind := int(Input.is_action_pressed("winch_in")) - int(Input.is_action_pressed("winch_out"))
	if wind != 0 and not hooked():
		if Input.is_action_just_pressed("winch_in") or Input.is_action_just_pressed("winch_out"):
			told.emit("The winch rope is not made fast: drag its hook to the ground with the mouse")
	elif wind != 0 and not in_seat:
		if Input.is_action_just_pressed("winch_in") or Input.is_action_just_pressed("winch_out"):
			told.emit("The winch's switch is in the cab")
	else:
		motor = wind
	_sim.set_winch(motor)


## Call every frame with RigSim.rig_readings(). Returns a line on what the rope is doing ("" for nothing).
func show_line(readings: Dictionary) -> String:
	_line = readings.get("winch", {})
	visible = not winch.is_empty() and (dragging or hooked())
	if not visible:
		return ""
	queue_redraw()
	if dragging:
		if use_mouse:
			# the view moves under a mouse that is resting, so where it points is worked out afresh each time
			var mouse := get_viewport().get_canvas_transform().affine_inverse() * _mouse_at
			carried = Vector2(_space.x_at(mouse), _space.y_at(mouse))
		var there := would_hold(carried.x)
		if there["home"]:
			return "Let go here to hang the hook back on the winch"
		if not there["reach"]:
			return "Too far: %.0f m, and the rope is %d m" % [there["away"], roundi(winch["rope"])]
		return "Let go to dig the anchor in: %s holds %s  (%.0f of %d m of rope)" % [_soils.names[there["soil"]].to_lower(), _strength(there["holds"]), there["away"], roundi(winch["rope"])]
	var doing := "winding in" if _line["motor"] > 0 else "paying out" if _line["motor"] < 0 else "held"
	return "Winch %s: %.1f m of rope out, pulling %.1f kN" % [doing, _line["out"], snappedf(_line["tension"] / 1000.0, 0.5)]


func _strength(holds: float) -> String:
	return "all the rope can pull" if holds <= 0.0 or holds >= winch["strength"] else "%d kN" % roundi(holds / 1000.0)


func _fairlead() -> Vector2:
	var bodies := _sim.rig_bodies()
	return Vector2(bodies[0], bodies[1]) + (winch["at"] as Vector2).rotated(bodies[2])


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse_at = event.position


func _unhandled_input(event: InputEvent) -> void:
	if winch.is_empty() or not use_mouse or not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed and not dragging:
		var to_canvas := get_viewport().get_canvas_transform()
		var hook := hook_place()
		var reach := maxf(GRAB * ViewSpace.PIXELS_PER_METRE * to_canvas.get_scale().x, GRAB_PIXELS)
		if (to_canvas * _space.point(hook.x, hook.y)).distance_to(event.position) > reach:
			return
		var why := take()
		if why != "":
			told.emit(why)
		get_viewport().set_input_as_handled()   # the hand that took the hook breaks no ground
	elif not event.pressed and dragging:
		var mouse := get_viewport().get_canvas_transform().affine_inverse() * (event.position as Vector2)
		let_go(_space.x_at(mouse))
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if winch.is_empty():
		return
	var from := _fairlead()
	var thick := maxf(ROPE_THICK * ViewSpace.PIXELS_PER_METRE, 2.5 / get_viewport().get_canvas_transform().get_scale().x)
	if dragging:
		var there := would_hold(carried.x)
		var colour := ROPE if there["reach"] or there["home"] else TOO_FAR
		_draw_rope(from, carried, from.distance_to(carried) * 1.03, colour, thick)
		_draw_hook(carried, thick, colour)
		if there["reach"] and not there["home"]:   # where the anchor would go
			_draw_anchor(Vector2(there["x"], there["y"]), from, thick, Color(STEEL, 0.55))
	elif hooked():
		var to := Vector2(_line["x"], _line["y"])
		_draw_rope(from, to, _line["out"], ROPE, thick)
		_draw_anchor(to, from, thick, STEEL)


# The rope from the winch to its hook with `out` metres off the drum: straight when it is tight, hanging
# when it is slack, and lying on the ground where it would hang lower than that.
func _draw_rope(from: Vector2, to: Vector2, out: float, colour: Color, thick: float) -> void:
	var span := from.distance_to(to)
	var sag := sqrt(3.0 * span * maxf(out - span, 0.0) / 8.0)   # the dip of a shallow hanging rope that much longer than its span
	var points := PackedVector2Array()
	for k in SPANS + 1:
		var t := float(k) / SPANS
		var at := from.lerp(to, t)
		at.y -= 4.0 * sag * t * (1.0 - t)
		if k > 0 and k < SPANS:
			at.y = maxf(at.y, _front.surface(at.x) + ROPE_THICK)
		points.append(_space.point(at.x, at.y))
	draw_polyline(points, colour.darkened(0.45), thick * 1.7, true)
	draw_polyline(points, colour, thick, true)


func _draw_hook(at: Vector2, thick: float, colour: Color) -> void:
	var centre := _space.point(at.x, at.y)
	draw_arc(centre + Vector2(0.0, thick * 2.5), thick * 2.5, -PI * 0.5, PI * 0.9, 12, STEEL, thick * 1.2, true)
	draw_circle(centre, thick * 1.1, colour)


# The anchor: what shows of it above the ground, a steel shank leaning away from the pull with the rope at its foot.
func _draw_anchor(at: Vector2, pulled_from: Vector2, thick: float, colour: Color) -> void:
	var lean := signf(at.x - pulled_from.x) if not is_equal_approx(pulled_from.x, at.x) else 1.0
	var foot := _space.point(at.x, at.y - 0.03)
	var top := _space.point(at.x + lean * STAKE * 0.45, at.y + STAKE)
	draw_line(foot, top, colour, thick * 2.2, true)
	draw_circle(top, thick * 1.5, colour)
	draw_circle(_space.point(at.x, at.y + 0.03), thick * 1.6, colour)
