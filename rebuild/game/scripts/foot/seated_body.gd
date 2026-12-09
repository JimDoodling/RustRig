class_name SeatedBody
extends RefCounted
## The driver sitting in the cockpit as a body with joints: hips on the seat, back against the seat's back,
## hands held on the wheel and feet on the pedals. The neck, shoulders, elbows, waist, hips and knees are
## worked out each moment from where the hands and feet are held and how the body sways (inverse kinematics:
## each arm and leg is two bones, and its middle joint goes where both bones reach, bent the way that limb bends).
## Points are in the same order as Ragdoll's, in metres from the driver part's own position, facing +x, y up.

const HEAD_KEPT_UP := 0.7   # share of the seat back's lean the head does not follow (a driver looks ahead, not at the roof)
const HEAD_FORWARD := 0.12  # radians the head is held forward of that, watching the ground ahead
const FAR_HAND := Vector2(-0.03, -0.04)   # the far hand on the wheel's rim, from the near one (times the body's size)
const FAR_FOOT := Vector2(-0.05, 0.02)    # the far foot on the other pedal, from the near one
const LEAN_FURTHEST := 0.6                # radians further forward the arms may pull the body, at most


## The driver's pose. body: the driver part's "body" (parts.json). lean: radians the body leans forward from
## the seat's back (negative: pressed back into it); nod: radians the head nods forward on the neck; bob: metres
## the hips sit up off the seat.
static func pose(body: Dictionary, lean: float, nod: float, bob: float) -> Array[Vector2]:
	var size: float = body["size"]
	var hips := JsonFile.vec(body["hips"]) + Vector2(0.0, bob)
	var hand := JsonFile.vec(body["hands"])
	# hands held on the wheel hold the body to it: it leans back no further than the arms reach
	var reach := (Ragdoll.UPPER_ARM + Ragdoll.FOREARM) * size * 0.98
	var back := deg_to_rad(float(body["back_deg"])) - lean
	if _shoulder(hips, back, size).distance_to(hand) > reach:
		var short := back                   # leaning back this far the hands do not reach,
		var held := back - LEAN_FURTHEST    # this far forward they do: halve the gap till it is small
		for k in 12:
			var middle := 0.5 * (short + held)
			if _shoulder(hips, middle, size).distance_to(hand) > reach:
				short = middle
			else:
				held = middle
		back = held
	var shoulder := _shoulder(hips, back, size)
	var neck := back * (1.0 - HEAD_KEPT_UP) - HEAD_FORWARD - nod
	var head := shoulder + Vector2(-sin(neck), cos(neck)) * Ragdoll.NECK * size
	var foot := JsonFile.vec(body["feet"])
	var arm := Vector2(Ragdoll.UPPER_ARM, Ragdoll.FOREARM) * size
	var leg := Vector2(Ragdoll.THIGH, Ragdoll.SHIN) * size
	var near_arm := limb(shoulder, hand, arm, 1.0)
	var far_arm := limb(shoulder, hand + FAR_HAND * size, arm, 1.0)
	var near_leg := limb(hips, foot, leg, -1.0)
	var far_leg := limb(hips, foot + FAR_FOOT * size, leg, -1.0)
	return [head, shoulder, hips, near_arm[0], near_arm[1], near_leg[0], near_leg[1], far_arm[0], far_arm[1], far_leg[0], far_leg[1]]


static func _shoulder(hips: Vector2, back: float, size: float) -> Vector2:
	return hips + Vector2(-sin(back), cos(back)) * Ragdoll.SPINE * size


## A limb of two bones (lengths.x from the root, lengths.y on) reaching from root for target: [middle joint,
## end]. The end is on the target if it is in reach, otherwise as near as the limb reaches. bends: 1 if the
## limb folds anticlockwise from its first bone (an elbow, facing +x), -1 if clockwise (a knee).
static func limb(root: Vector2, target: Vector2, lengths: Vector2, bends: float) -> Array[Vector2]:
	var to := target - root
	var reach := clampf(to.length(), absf(lengths.x - lengths.y) + 1e-4, lengths.x + lengths.y - 1e-4)
	var way := to.normalized() if to.length_squared() > 1e-12 else Vector2.DOWN
	var along := (lengths.x * lengths.x - lengths.y * lengths.y + reach * reach) / (2.0 * reach)
	var out := sqrt(maxf(lengths.x * lengths.x - along * along, 0.0))
	var end := root + way * reach
	# of the two places the middle joint could be, the one on the side the limb bends to
	var middle := root + way * along + way.orthogonal() * out * bends
	return [middle, end]
