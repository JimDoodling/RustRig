class_name WalkerPose
extends RefCounted
## The person on foot as a body with joints (the same body that sits in the seat and goes limp): where each of
## Ragdoll's points is for standing, walking, running, jumping, landing, climbing a ladder and swinging the
## pick, worked out by kinematics from the stride, the swing and the time. Metres from the point on the ground
## between the feet, facing +x, y up; the bones are Ragdoll's lengths.

const PICK := 0.8            # metres of handle, from the end held to the head
const GRIP_FROM_END := 0.08  # where the back hand holds it, and the front hand this much further up:
const GRIP_APART := 0.3
const HANDS_REACH := 0.42    # metres from the shoulder to the hands on the handle


## Standing, breathing: t is seconds standing. Arms, body and head move as the model's own idle does; the
## legs stand nearly straight on feet a little apart.
static func standing(t: float) -> Array[Vector2]:
	var f := _clip("idle", t * CLIP_FPS / _frames("idle"))
	var sway := sin(t * TAU / 7.0)   # weight shifting slowly between the feet
	var breath := sin(t * TAU / 2.5)
	var hip := Vector2(0.01 * sway, Ragdoll.THIGH + Ragdoll.SHIN - 0.02 - 0.004 * breath)
	var pose := _body(hip, f["lean"] + 0.04, f["nod"] - 0.02, _bent(f["arms"][0], 0.08), _bent(f["arms"][1], 0.15), [0, 0], [0, 0], 0.0)
	return _legs_to(pose, Vector2(0.1, 0.0), Vector2(-0.06, 0.0))


## Walking or running: stride is the share (0 to 1) of a turn of two steps; run 0 walks, 1 runs (between, a mix).
## The joints move as the model's own walk and run cycles do (its run is a little ahead of its walk).
static func striding(stride: float, run: float) -> Array[Vector2]:
	var w := _clip("walk", stride)
	var r := _clip("run", stride + RUN_AHEAD)
	var f := _mix(w, r, run)
	var hip := Vector2(0.0, Ragdoll.THIGH + Ragdoll.SHIN)
	var pose := _body(hip, f["lean"] + 0.03, f["nod"] - 0.03, f["arms"][0], f["arms"][1], f["legs"][0], f["legs"][1], 0.0)
	# the lower foot on the ground, and the hips rise and fall as the model's do through the cycle
	var low := minf(pose[Ragdoll.FOOT].y, pose[Ragdoll.FOOT_FAR].y)
	var flight: float = run * maxf(0.0, f["hip"][1] - RUN_HIPS) * 0.6   # both feet off the ground between running steps
	for i in pose.size():
		pose[i].y += flight - low
	return pose


## In the air: rise is m/s upward (positive going up, negative coming down). The model's own jump: arms
## swung up and legs straight leaving the ground, tucked at the top, legs reaching for the ground coming down.
static func jumping(rise: float) -> Array[Vector2]:
	var up := clampf(rise / 3.0, -1.0, 1.0)
	var frame := lerpf(JUMP_TOP, JUMP_LEAVES, up) if up > 0.0 else lerpf(JUMP_TOP, JUMP_REACHES, -up)
	var f := _clip("jump", frame / _frames("jump"))
	var hip := Vector2(0.0, Ragdoll.THIGH + Ragdoll.SHIN - 0.05)
	return _body(hip, f["lean"] - 0.15, f["nod"] - 0.15, f["arms"][0], f["arms"][1], f["legs"][0], f["legs"][1], 0.0)


## Landing: share is 0 as the feet come down to 1 standing again (knees give, then straighten).
static func landing(share: float) -> Array[Vector2]:
	var give := sin(clampf(share, 0.0, 1.0) * PI) * 0.8 + (1.0 - clampf(share * 2.0, 0.0, 1.0)) * 0.2
	var drop := give * 0.2
	var hip := Vector2(-0.04 * give, Ragdoll.THIGH + Ragdoll.SHIN - drop)
	return _legs_to(_body(hip, 0.12 + 0.45 * give, 0.05 - 0.3 * give, [0.35 + 0.4 * give, 0.6 + 0.3 * give], [0.15 + 0.5 * give, 0.7 + 0.3 * give], [0, 0], [0, 0], 0.0),
		Vector2(0.12, 0.0), Vector2(-0.1, 0.0))


## On a ladder in front of them: climbed is metres climbed (two rungs a turn of CLIMB_STRIDE).
static func climbing(climbed: float, stride: float) -> Array[Vector2]:
	var a := climbed / stride * TAU
	var rungs := 0.22   # feet: half the rise between the low foot and the high one
	var hip := Vector2(-0.06, 0.95 + 0.03 * sin(a * 2.0))
	var pose := _body(hip, 0.2, 0.05, [0, 0], [0, 0], [0, 0], [0, 0], 0.0)
	# going up turn about: one hand reaches a rung above the head while the other pulls at the chin, the foot
	# on the other side steps high while the other stands low
	pose = _arms_to(pose, Vector2(0.24, 1.68 + 0.38 * sin(a)), Vector2(0.22, 1.68 - 0.38 * sin(a)))
	return _legs_to(pose, Vector2(0.22, 0.25 - rungs * sin(a)), Vector2(0.2, 0.25 + rungs * sin(a)))


## Swinging the pick: swing is the share of a swing (0 to 1), lift the share of it spent lifting. The points,
## then the handle's end and head ([12] and [13]).
static func swinging(swing: float, lift: float) -> Array[Vector2]:
	# the handle's angle from straight ahead (radians, up positive): down at the ground ahead, lifted back over the head
	var down := deg_to_rad(-55.0)
	var over := deg_to_rad(150.0)
	var raised: float
	var hold := 0.12   # share of the swing held where the pick bit in
	if swing < hold:
		raised = 0.0
	elif swing < lift:
		raised = smoothstep(0.0, 1.0, (swing - hold) / (lift - hold))
	else:
		var s := (swing - lift) / (1.0 - lift)
		raised = 1.0 - s * s   # comes down fast
	var angle := lerpf(down, over, raised)
	var hip := Vector2(-0.06, Ragdoll.THIGH + Ragdoll.SHIN - 0.03 - 0.09 * (1.0 - raised))
	var lean := lerpf(0.62, -0.2, raised)   # bent 35 degrees at the hips on the strike, arched back with it lifted
	var pose := _body(hip, lean, 0.25 - 0.45 * raised, [0, 0], [0, 0], [0, 0], [0, 0], 0.0)
	var shoulder := pose[Ragdoll.SHOULDER]
	var way := Vector2(cos(angle), sin(angle))
	# the hands swing on a circle about a point ahead of the shoulder, so the arms pass in front of the face
	var turn := lerpf(-0.9, 1.85, raised)   # at the top the hands go back over the head, clear of the face
	var grip := shoulder + Vector2(0.14, -0.02) + Vector2(cos(turn), sin(turn)) * HANDS_REACH
	var end := grip - way * GRIP_FROM_END
	pose = _arms_to(pose, end + way * (GRIP_FROM_END + GRIP_APART), grip)
	pose = _legs_to(pose, Vector2(0.2, 0.0), Vector2(-0.17, 0.0))
	pose.append(end)
	pose.append(end + way * PICK)
	return pose


const SHOVEL := 1.0   # metres of shovel handle, to where the blade starts
const BLADE := 0.15   # and to the middle of the blade beyond that


## Holding a shovelful out in front, the body leaning back against its weight: the points, then the shovel's
## handle end and blade ([11] and [12]). The middle of the blade is held at `load` from the feet.
static func holding(load: Vector2, t: float) -> Array[Vector2]:
	var breath := sin(t * TAU / 2.5)
	var hip := Vector2(-0.03, Ragdoll.THIGH + Ragdoll.SHIN - 0.03)
	var pose := _body(hip, -0.14 + 0.02 * breath, 0.12, [0, 0], [0, 0], [0, 0], [0, 0], 0.0)
	pose = _legs_to(pose, Vector2(0.14, 0.0), Vector2(-0.12, 0.0))
	var way := Vector2(cos(deg_to_rad(12.0)), sin(deg_to_rad(12.0)))   # the blade a little up, so the load stays on
	var start := load - way * BLADE
	var end := start - way * SHOVEL
	pose = _arms_to(pose, end + way * 0.62, end + way * 0.1)
	pose.append(end)
	pose.append(start)
	return pose


## Digging loose ground with the shovel: swing is the share of a stroke (0 to 1): driven in low ahead, then
## levered up. The points, then the handle end and blade.
static func shovelling(swing: float) -> Array[Vector2]:
	var push := sin(swing * PI)                    # 0 drawn back, 1 driven in
	var hip := Vector2(-0.08 + 0.06 * push, Ragdoll.THIGH + Ragdoll.SHIN - 0.06 - 0.12 * push)
	var pose := _body(hip, 0.2 + 0.5 * push, 0.1, [0, 0], [0, 0], [0, 0], [0, 0], 0.0)
	pose = _legs_to(pose, Vector2(0.22, 0.0), Vector2(-0.2, 0.0))
	var angle := deg_to_rad(lerpf(-25.0, -55.0, push))
	var way := Vector2(cos(angle), sin(angle))
	var tip := Vector2(lerpf(0.55, 0.95, push), lerpf(0.5, -0.06, push))   # the blade's middle at the ground ahead
	var start := tip - way * BLADE
	var end := start - way * SHOVEL
	pose = _arms_to(pose, end + way * 0.5, end + way * 0.08)
	pose.append(end)
	pose.append(start)
	return pose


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


const CLIP_FPS := 24.0
const RUN_HIPS := 0.62       # metres: the model's running hips above this are in the air between steps
const RUN_AHEAD := 0.3      # share of a turn the model's run is ahead of its walk (the same foot leads)
const JUMP_LEAVES := 8.0    # frames of the model's jump: leaving the ground, at the top, reaching for the ground
const JUMP_TOP := 12.0
const JUMP_REACHES := 16.0
static var _clips := {}


static func _frames(clip: String) -> float:
	_load_clips()
	return float((_clips[clip] as Array).size())


# The model's pose `share` of the way through a clip (looping), between its frames.
static func _clip(clip: String, share: float) -> Dictionary:
	_load_clips()
	var frames: Array = _clips[clip]
	var at := fposmod(share, 1.0) * frames.size()
	var a: Dictionary = frames[int(at) % frames.size()]
	var b: Dictionary = frames[(int(at) + 1) % frames.size()]
	return _mix(a, b, at - floorf(at))


static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for key: String in a:
		out[key] = _lerp_deep(a[key], b[key], t)
	return out


static func _lerp_deep(a: Variant, b: Variant, t: float) -> Variant:
	if a is Array:
		var out := []
		for i in (a as Array).size():
			out.append(_lerp_deep(a[i], b[i], t))
		return out
	return lerpf(a, b, t)


# An arm's angles with the elbow bent a little more.
static func _bent(arm: Array, more: float) -> Array:
	return [arm[0], arm[1] + more]


static func _load_clips() -> void:
	if not _clips.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/driver_clips.json"))
	_clips = data["clips"]
