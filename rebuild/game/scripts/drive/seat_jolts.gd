class_name SeatJolts
extends RefCounted
## What the driver feels in the seat: how many g the seat pushes on them (1 sitting still, more in a
## bump, a landing or a crash), how much of that the belt must take (the seat's back and bottom can only push
## the body along with the rig; when the rig is slowed hard, or flung down from under them, only the belt holds
## them in), and how their body moves in the seat: it sways forward and back on the belt with the rig's pushes
## and pulls, lags behind when the rig pitches, nods into a bump, and sinks into the seat cushion on a bump and
## lifts off it as the rig drops away.
## Also keeps the rig's last few poses, so a driver who is thrown out leaves at the speed they had just
## before the blow that threw them.

const WINDOW := 6        # physics ticks over which the seat's speed is taken, before and after: a jolt is measured over twice
                         # this (a tenth of a second at 120 a second, as long as a crash's blow lasts), so the physics' own
                         # tick-to-tick shudder is not felt as one
const LEAN_PER_G := 0.22 # radians the body sways for each g of push along the rig
const LEAN_MOST := 0.35  # radians the belt lets it sway at most
const SWAY_HZ := 1.6     # how quickly a body on a belt sways back and forth
const SWAY_DAMPING := 0.45
const NOD_PER_G := 0.10  # radians the body nods forward for each g a bump pushes up more than sitting still
const PITCH_LAG := 0.7   # share of the rig's own pitching the body is slow to follow (it has its own weight to turn)
const SINK_PER_G := 0.025  # metres the body sinks into the cushion for each g of push up more than sitting still
const SINK_MOST := 0.05    # metres it sinks at most,
const LIFT_MOST := 0.04    # and lifts off the seat at most (the belt holds it down)
const BOUNCE_HZ := 3.0     # how quickly a body bounces on a seat cushion
const BOUNCE_DAMPING := 0.35
const NOD_HZ := 2.6        # how quickly the head nods on the neck, faster than the body sways
const NOD_DAMPING := 0.3
const NOD_MOST := 0.45     # radians the neck lets the head nod forward or back

var g := 1.0             # what the seat and belt push on the driver now, in g
var belt := 0.0          # what of that the belt takes, in g: the body held back from going on ahead, or up out of the seat
var lean := 0.0          # radians the driver's body leans in the seat, forward positive
var _lean_speed := 0.0
var nod := 0.0           # radians the head nods forward (positive) or back on the neck
var _nod_speed := 0.0
var bob := 0.0           # metres the body sits up off (positive) or down into (negative) the seat
var _bob_speed := 0.0
var _turning := 0.0      # how fast the rig was turning (pitching) at the last tick, radians a second
var _seats: Array[Vector2] = []             # where the seat was over the last ticks (newest last)
var _poses: Array[PackedFloat64Array] = []  # the rig's frame [x, y, angle] over the same ticks
var _delta := 1.0 / 120.0


## Call after each physics step with RigSim.rig_bodies() and where the seat is in the rig's frame.
## faces: 1 if the driver faces the rig's nose (+x in its frame), -1 if the other way.
func feel(bodies: PackedFloat64Array, seat: Vector2, faces: float, delta: float) -> void:
	if bodies.is_empty():
		return
	_delta = delta
	var pose := PackedFloat64Array([bodies[0], bodies[1], bodies[2]])
	_poses.append(pose)
	_seats.append(Vector2(bodies[0], bodies[1]) + seat.rotated(bodies[2]))
	while _seats.size() > 2 * WINDOW + 2:
		_seats.pop_front()
		_poses.pop_front()
	if _seats.size() < 2 * WINDOW + 1:
		g = 1.0
		belt = 0.0
		return
	var n := _seats.size()
	var span := WINDOW * delta
	var now := (_seats[n - 1] - _seats[n - 1 - WINDOW]) / span
	var then := (_seats[n - 1 - WINDOW] - _seats[n - 1 - 2 * WINDOW]) / span
	var push := (now - then) / span + Vector2(0.0, Walker.GRAVITY)   # what the seat does to the body, per kg
	g = push.length() / Walker.GRAVITY
	var felt := push.rotated(-bodies[2])   # in the rig's frame
	belt = Vector2(minf(felt.x * faces, 0.0), minf(felt.y, 0.0)).length() / Walker.GRAVITY
	# the body sways on the belt: forward when the rig slows, back when it speeds up
	var along := felt.x * faces
	var over := felt.y / Walker.GRAVITY - 1.0   # g of push up more than sitting still (negative: the rig drops away)
	var want := clampf((-along / Walker.GRAVITY * LEAN_PER_G) + over * NOD_PER_G, -LEAN_MOST, LEAN_MOST)
	var w := TAU * SWAY_HZ
	# the rig pitching faster or slower leaves the body behind for a moment: nose up, the body stays as it was and so
	# leans forward in the seat
	var turning := angle_difference(_poses[n - 2][2], bodies[2]) / delta
	var pitch_kick := (turning - _turning) * faces * PITCH_LAG
	_turning = turning
	_lean_speed += (w * w * (want - lean) - 2.0 * SWAY_DAMPING * w * _lean_speed) * delta + pitch_kick
	lean = clampf(lean + _lean_speed * delta, -LEAN_MOST, LEAN_MOST)
	# the head on the neck: pushed the same ways as the body, but lighter and quicker to swing
	var h := TAU * NOD_HZ
	_nod_speed += (h * h * (want - nod) - 2.0 * NOD_DAMPING * h * _nod_speed) * delta + pitch_kick
	nod = clampf(nod + _nod_speed * delta, -NOD_MOST, NOD_MOST)
	var b := TAU * BOUNCE_HZ
	var sink := clampf(-over * SINK_PER_G, -SINK_MOST, LIFT_MOST)
	_bob_speed += (b * b * (sink - bob) - 2.0 * BOUNCE_DAMPING * b * _bob_speed) * delta
	bob = clampf(bob + _bob_speed * delta, -SINK_MOST, LIFT_MOST)


## The rig was moved or carried, not driven: what it did meanwhile is no jolt.
func forget() -> void:
	_seats.clear()
	_poses.clear()
	g = 1.0
	belt = 0.0
	_turning = 0.0


## The speed, in m/s, that a point riding on the rig at `world` had just before the last jolt began.
func speed_before(world: Vector2) -> Vector2:
	var n := _poses.size()
	if n < 2:
		return Vector2.ZERO
	var last := _poses[n - 1]
	var local := (world - Vector2(last[0], last[1])).rotated(-last[2])
	var k := maxi(n - 1 - WINDOW, 0)
	var from := maxi(k - WINDOW, 0)
	if k == from:
		return Vector2.ZERO
	return (_place(_poses[k], local) - _place(_poses[from], local)) / ((k - from) * _delta)


static func _place(pose: PackedFloat64Array, local: Vector2) -> Vector2:
	return Vector2(pose[0], pose[1]) + local.rotated(pose[2])
