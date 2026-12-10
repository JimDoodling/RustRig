class_name CarriedBounce
extends Sway
## A rig strapped down on another rides on its own springs: its wheels are held to the deck by the straps,
## and its body bobs and pitches on its suspension as the rig carrying it is thrown about (Sway): it squats
## as the deck comes up under it, floats as the deck drops away, and dives as the carrier brakes. A body with
## a spring and a damper for its rise and one for its pitch, tuned to the carried rig's own ride (its
## stations' ride_hz). Drawn only: the carrier feels the carried rig as so much weight where it stands.

const DAMPING := 0.3        # of critical
const MOST_RISE := 0.12     # m up or down before the bump stops
const MOST_PITCH := 0.08    # rad either way
const RIDE_HZ := 1.5        # a rig with no ride tuning

var view: RigView           # the carried rig's own picture
var rig: RigModel
var mirror := 1.0           # -1 if it is carried turned end for end
var rise := 0.0             # m, its body above where it stands still
var pitch := 0.0            # rad, nose up, in the carrier's frame
var _rise_speed := 0.0
var _pitch_speed := 0.0
var _rate := TAU * RIDE_HZ
var _centre := Vector2.ZERO # its centre of mass, in its own frame
var _height := 0.5          # of that above its hubs (m)
var _reach2 := 1.0          # m², how hard it is to pitch for its weight (its radius of gyration, squared)
var _design := PackedFloat64Array()
var _shown_as := Vector2.INF


func setup(carried: RigModel, picture: RigView, at: Vector2, flipped: bool) -> void:
	rig = carried
	view = picture
	mount = at
	mirror = -1.0 if flipped else 1.0
	_design = RigPhysics.design_pose(rig)
	var weights := RigWeights.new(rig, RigDriveline.new(rig))
	_centre = weights.centre
	var hz := 0.0
	var hubs := 0.0
	var front := -INF
	var rear := INF
	for station in rig.stations:
		hz += float(station.get("ride_hz", RIDE_HZ))
		hubs += station["hub"].y
		front = maxf(front, station["hub"].x)
		rear = minf(rear, station["hub"].x)
	if not rig.stations.is_empty():
		_rate = TAU * hz / rig.stations.size()
		_height = maxf(0.1, _centre.y - hubs / rig.stations.size())
	var box := CarriedRig.outline(rig)   # its body turns about its middle as a bar of its length would
	_reach2 = maxf(0.5, pow(0.5 * box.size.x, 2.0) / 3.0)


func _step(dt: float) -> void:
	var push := felt - Vector2(0.0, G)   # what the deck does more than hold it up
	var rise_change := -_rate * _rate * rise - 2.0 * DAMPING * _rate * _rise_speed - push.y
	var pitch_change := -_rate * _rate * pitch - 2.0 * DAMPING * _rate * _pitch_speed - spin_change + _height * push.x / _reach2
	_rise_speed += rise_change * dt
	_pitch_speed += pitch_change * dt
	rise += _rise_speed * dt
	pitch += _pitch_speed * dt
	if absf(rise) > MOST_RISE:   # on the bump stop, or topped out
		rise = signf(rise) * MOST_RISE
		_rise_speed = 0.0
	if absf(pitch) > MOST_PITCH:
		pitch = signf(pitch) * MOST_PITCH
		_pitch_speed = 0.0


func _shown() -> void:
	if view == null or Vector2(rise, pitch).distance_to(_shown_as) < 0.0005:
		return
	_shown_as = Vector2(rise, pitch)
	view.show_bodies(pose(rise, pitch * mirror))


## The carried rig's bodies (RigPhysics.design_pose's layout, its own frame) with its body risen `up` metres
## and pitched `turn` radians about its centre of mass, its wheels where they stand.
func pose(up: float, turn: float) -> PackedFloat64Array:
	var out := _design.duplicate()
	var moved := func(point: Vector2) -> Vector2: return _centre + (point - _centre).rotated(turn) + Vector2(0.0, up)
	var origin: Vector2 = moved.call(Vector2.ZERO)
	out[0] = origin.x
	out[1] = origin.y
	out[2] = turn
	for i in rig.stations.size():
		var at := 3 + i * 10
		var pivot := Vector2(_design[at], _design[at + 1])
		var hub := Vector2(_design[at + 3], _design[at + 4])
		var bottom := Vector2(_design[at + 6], _design[at + 7])
		var top := Vector2(_design[at + 8], _design[at + 9])
		var pivot_now: Vector2 = moved.call(pivot)
		var arm_turn := angle_difference((hub - pivot).angle(), (hub - pivot_now).angle())
		var bottom_now := pivot_now + (bottom - pivot).rotated(arm_turn)
		var top_now: Vector2 = moved.call(top)
		out[at] = pivot_now.x
		out[at + 1] = pivot_now.y
		out[at + 2] = arm_turn
		out[at + 6] = bottom_now.x
		out[at + 7] = bottom_now.y
		out[at + 8] = top_now.x
		out[at + 9] = top_now.y
	return out
