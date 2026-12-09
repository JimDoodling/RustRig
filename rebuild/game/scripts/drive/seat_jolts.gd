class_name SeatJolts
extends RefCounted
## What the driver feels in the seat: how many g the seat pushes on them (1 sitting still, more in a
## bump, a landing or a crash), how much of that the belt must take (the seat's back and bottom can only push
## the body along with the rig; when the rig is slowed hard, or flung down from under them, only the belt holds
## them in), and how far their body sways on the belt with the rig's pushes and pulls.
## Also keeps the rig's last few poses, so a driver who is thrown out leaves at the speed they had just
## before the blow that threw them.

const WINDOW := 6        # physics ticks over which the seat's speed is taken, before and after: a jolt is measured over twice
                         # this (a tenth of a second at 120 a second, as long as a crash's blow lasts), so the physics' own
                         # tick-to-tick shudder is not felt as one
const LEAN_PER_G := 0.22 # radians the body sways for each g of push along the rig
const LEAN_MOST := 0.35  # radians the belt lets it sway at most
const SWAY_HZ := 1.6     # how quickly a body on a belt sways back and forth
const SWAY_DAMPING := 0.45

var g := 1.0             # what the seat and belt push on the driver now, in g
var belt := 0.0          # what of that the belt takes, in g: the body held back from going on ahead, or up out of the seat
var lean := 0.0          # radians the driver's body leans in the seat, forward positive
var _lean_speed := 0.0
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
	var along := push.rotated(-bodies[2]).x * faces
	var want := clampf(-along / Walker.GRAVITY * LEAN_PER_G, -LEAN_MOST, LEAN_MOST)
	var w := TAU * SWAY_HZ
	_lean_speed += (w * w * (want - lean) - 2.0 * SWAY_DAMPING * w * _lean_speed) * delta
	lean = clampf(lean + _lean_speed * delta, -LEAN_MOST, LEAN_MOST)


## The rig was moved or carried, not driven: what it did meanwhile is no jolt.
func forget() -> void:
	_seats.clear()
	_poses.clear()
	g = 1.0
	belt = 0.0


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
