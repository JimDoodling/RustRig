class_name WalkerPose
extends RefCounted
## The person on foot as a body with joints (the same body that sits in the seat and goes limp): where each of
## Ragdoll's points is for standing, walking, running, jumping, landing, climbing a ladder and swinging the
## pick, worked out by kinematics from the stride, the swing and the time. Metres from the point on the ground
## between the feet, facing +x, y up; the bones are Ragdoll's lengths.

const WALK := { "swing": 0.42, "knee": 0.95, "knee_stand": 0.06, "arm": 0.32, "elbow": 0.3, "lean": 0.05, "bob": 0.0 }
const RUN := { "swing": 0.72, "knee": 1.7, "knee_stand": 0.3, "arm": 0.75, "elbow": 1.45, "lean": 0.24, "bob": 0.05 }
const PICK := 0.8            # metres of handle, from the end held to the head
const GRIP_FROM_END := 0.08  # where the back hand holds it, and the front hand this much further up:
const GRIP_APART := 0.3
const HANDS_REACH := 0.42    # metres from the shoulder to the hands on the handle


## Standing, breathing: t is seconds standing.
static func standing(t: float) -> Array[Vector2]:
	var breath := sin(t * TAU / 4.0)
	var hip := Vector2(0.0, Ragdoll.THIGH + Ragdoll.SHIN - 0.01)
	return _body(hip, 0.03 + 0.012 * breath, 0.02, [0.05 + 0.01 * breath, 0.18], [-0.04, 0.22], [0.02, 0.04], [-0.02, 0.04], 0.0)


## Walking or running: stride is the share (0 to 1) of a turn of two steps; run 0 walks, 1 runs (between, a mix).
static func striding(stride: float, run: float) -> Array[Vector2]:
	var g := {}
	for key: String in WALK:
		g[key] = lerpf(WALK[key], RUN[key], run)
	var a := stride * TAU
	var near_leg := _leg_angles(a, g)
	var far_leg := _leg_angles(a + PI, g)
	var near_arm := [-g["arm"] * sin(a), g["elbow"] + 0.15 * g["elbow"] * cos(a)]
	var far_arm := [g["arm"] * sin(a), g["elbow"] - 0.15 * g["elbow"] * cos(a)]
	var hip := Vector2(0.0, Ragdoll.THIGH + Ragdoll.SHIN)
	var pose := _body(hip, g["lean"], 0.03, near_arm, far_arm, near_leg, far_leg, 0.0)
	# set the lower foot on the ground (a run leaves it a little between steps)
	var low := minf(pose[Ragdoll.FOOT].y, pose[Ragdoll.FOOT_FAR].y)
	var flight: float = g["bob"] * absf(sin(a))
	for i in pose.size():
		pose[i].y += flight - low
	return pose


## In the air: rise is m/s upward (positive going up, negative coming down).
static func jumping(rise: float) -> Array[Vector2]:
	var up := clampf(rise / 3.0, -1.0, 1.0)   # 1 leaving the ground, -1 coming down to it
	var tuck := 1.0 - absf(up)                # most tucked at the top
	var hip := Vector2(0.0, Ragdoll.THIGH + Ragdoll.SHIN - 0.05)
	var reach := maxf(-up, 0.0)               # legs reach for the ground coming down
	return _body(hip, 0.12, 0.0, [0.5 + 0.5 * maxf(up, 0.0), 0.6], [0.2 + 0.4 * maxf(up, 0.0), 0.8],
		[0.35 + 0.5 * tuck - 0.25 * reach, 0.5 + 0.9 * tuck - 0.4 * reach], [0.1 + 0.3 * tuck, 0.4 + 0.8 * tuck - 0.3 * reach], 0.0)


## Landing: share is 0 as the feet come down to 1 standing again (knees give, then straighten).
static func landing(share: float) -> Array[Vector2]:
	var give := sin(clampf(share, 0.0, 1.0) * PI) * 0.6 + (1.0 - clampf(share * 2.0, 0.0, 1.0)) * 0.2
	var drop := give * 0.22
	var hip := Vector2(-0.04 * give, Ragdoll.THIGH + Ragdoll.SHIN - drop)
	return _legs_to(_body(hip, 0.1 + 0.4 * give, 0.05, [0.4 * give + 0.1, 0.4 + 0.4 * give], [0.3 * give, 0.5], [0, 0], [0, 0], 0.0),
		Vector2(0.08, 0.0), Vector2(-0.06, 0.0))


## On a ladder in front of them: climbed is metres climbed (two rungs a turn of CLIMB_STRIDE).
static func climbing(climbed: float, stride: float) -> Array[Vector2]:
	var a := climbed / stride * TAU
	var hip := Vector2(-0.05, Ragdoll.THIGH + Ragdoll.SHIN - 0.12)
	var pose := _body(hip, 0.08, -0.15, [0, 0], [0, 0], [0, 0], [0, 0], 0.0)
	var rungs := 0.15   # half a rung's rise, hands and feet going up turn about
	var hand_near := Vector2(0.24, 1.55 + rungs * sin(a))
	var hand_far := Vector2(0.22, 1.55 - rungs * sin(a))
	var foot_near := Vector2(0.18, 0.12 - rungs * sin(a) + rungs)
	var foot_far := Vector2(0.16, 0.12 + rungs * sin(a) + rungs)
	pose = _arms_to(pose, hand_near, hand_far)
	return _legs_to(pose, foot_near, foot_far)


## Swinging the pick: swing is the share of a swing (0 to 1), lift the share of it spent lifting. The points,
## then the handle's end and head ([12] and [13]).
static func swinging(swing: float, lift: float) -> Array[Vector2]:
	# the handle's angle from straight ahead (radians, up positive): down at the ground ahead, lifted back over the head
	var down := deg_to_rad(-55.0)
	var over := deg_to_rad(125.0)
	var raised: float
	if swing < lift:
		raised = smoothstep(0.0, 1.0, swing / lift)
	else:
		var s := (swing - lift) / (1.0 - lift)
		raised = 1.0 - s * s   # comes down fast
	var angle := lerpf(down, over, raised)
	var hip := Vector2(-0.03, Ragdoll.THIGH + Ragdoll.SHIN - 0.04 - 0.05 * (1.0 - raised))
	var lean := lerpf(0.35, -0.08, raised)
	var pose := _body(hip, lean, 0.1 - 0.2 * raised, [0, 0], [0, 0], [0.08, 0.14], [-0.1, 0.1], 0.0)
	var shoulder := pose[Ragdoll.SHOULDER]
	var way := Vector2(cos(angle), sin(angle))
	# the hands swing on a circle about a point a little in front of the shoulder
	var grip := shoulder + Vector2(0.06, -0.05) + Vector2(cos(lerpf(-1.0, 1.75, raised)), sin(lerpf(-1.0, 1.75, raised))) * HANDS_REACH
	var end := grip - way * GRIP_FROM_END
	pose = _arms_to(pose, end + way * (GRIP_FROM_END + GRIP_APART), grip)
	pose = _legs_to(pose, Vector2(0.12, 0.0), Vector2(-0.14, 0.0))
	pose.append(end)
	pose.append(end + way * PICK)
	return pose


## Holding a shovelful out in front: the hands at hands (from the feet).
static func holding(hands: Vector2, t: float) -> Array[Vector2]:
	return _arms_to(standing(t), hands, hands + Vector2(-0.04, 0.03))


# The body from the hips: lean forward (radians), head nod, arms [angle forward from hanging, elbow bend],
# legs [angle forward from hanging, knee bend], each pair near then far.
static func _body(hip: Vector2, lean: float, nod: float, near_arm: Array, far_arm: Array, near_leg: Array, far_leg: Array, _spare: float) -> Array[Vector2]:
	var shoulder := hip + Vector2(sin(lean), cos(lean)) * Ragdoll.SPINE
	var head := shoulder + Vector2(sin(lean * 0.5 + nod), cos(lean * 0.5 + nod)) * Ragdoll.NECK
	var ne := _arm(shoulder, near_arm)
	var fa := _arm(shoulder, far_arm)
	var nl := _leg(hip, near_leg)
	var fl := _leg(hip, far_leg)
	return [head, shoulder, hip, ne[0], ne[1], nl[0], nl[1], fa[0], fa[1], fl[0], fl[1]]


static func _arm(shoulder: Vector2, angles: Array) -> Array[Vector2]:
	var up: float = angles[0]
	var bend: float = angles[1]
	var elbow := shoulder + Vector2(sin(up), -cos(up)) * Ragdoll.UPPER_ARM
	return [elbow, elbow + Vector2(sin(up + bend), -cos(up + bend)) * Ragdoll.FOREARM]


static func _leg(hip: Vector2, angles: Array) -> Array[Vector2]:
	var forward: float = angles[0]
	var bend: float = angles[1]
	var knee := hip + Vector2(sin(forward), -cos(forward)) * Ragdoll.THIGH
	return [knee, knee + Vector2(sin(forward - bend), -cos(forward - bend)) * Ragdoll.SHIN]


# A leg's [swing forward, knee bend] at angle a of the stride: the knee folds as the leg swings through.
static func _leg_angles(a: float, g: Dictionary) -> Array:
	var forward: float = g["swing"] * sin(a)
	var through := maxf(0.0, sin(a + 0.6 * PI))   # swinging forward, off the ground
	return [forward, g["knee_stand"] + g["knee"] * through * through]


static func _arms_to(pose: Array[Vector2], near: Vector2, far: Vector2) -> Array[Vector2]:
	var lengths := Vector2(Ragdoll.UPPER_ARM, Ragdoll.FOREARM)
	var n := SeatedBody.limb(pose[Ragdoll.SHOULDER], near, lengths, 1.0)
	var f := SeatedBody.limb(pose[Ragdoll.SHOULDER], far, lengths, 1.0)
	pose[Ragdoll.ELBOW] = n[0]
	pose[Ragdoll.HAND] = n[1]
	pose[Ragdoll.ELBOW_FAR] = f[0]
	pose[Ragdoll.HAND_FAR] = f[1]
	return pose


static func _legs_to(pose: Array[Vector2], near: Vector2, far: Vector2) -> Array[Vector2]:
	var lengths := Vector2(Ragdoll.THIGH, Ragdoll.SHIN)
	var n := SeatedBody.limb(pose[Ragdoll.HIP], near, lengths, -1.0)
	var f := SeatedBody.limb(pose[Ragdoll.HIP], far, lengths, -1.0)
	pose[Ragdoll.KNEE] = n[0]
	pose[Ragdoll.FOOT] = n[1]
	pose[Ragdoll.KNEE_FAR] = f[0]
	pose[Ragdoll.FOOT_FAR] = f[1]
	return pose
