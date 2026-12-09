class_name Ragdoll
extends RefCounted
## The driver gone limp: a body of eleven points (head, shoulders, hips, two elbows, hands, knees and feet)
## held together by bones of a real person's lengths, with joints that bend only the ways a body bends.
## It falls under gravity, tumbles over the front ground, slides and stops by friction, and floats a little
## in water. Real units: metres, kilograms, seconds. A driver thrown from the rig goes out of the side of it,
## so the rig, a body's width away, rolls on past them and never meets them.
## Points are stepped by Verlet integration: a point's speed is where it is less where it was.

const GRAVITY := 9.81
const SUBSTEPS := 4
const ITERATIONS := 6
const FRICTION := 0.6        # of clothes and skin on earth
const FACE := 0.2             # m: ground that rises more than this in one move is a face to stop against, not a slope to ride up
const BOUNCES := 0.1          # share of its speed a point keeps, backwards, off a face it struck
const AIR_DRAG := 0.02       # share of speed lost each second in air (a body falls nearly free)
const WATER_DRAG := 2.0      # share of speed lost each second under water
const FLOATS := 0.97         # share of its weight that water holds up (a body is nearly as heavy as water)
const STILL_BELOW := 0.25    # m/s: no point moving faster than this is a body at rest,
const STILL_FOR := 1.5       # for this many seconds before the person gets up
const GIVE_UP_AFTER := 8.0   # seconds limp at most (a body that never quite settles gets up anyway)
const TONE := 0.01 # share of the way back to a joint's resting bend each pass (what is left of muscle in a limp body)
const TONE_GONE_BELOW := 3.0   # m/s: a body slower than twice this has its full tone, slower than this none
const ARM_FROM := deg_to_rad(-105.0)   # from straight up, the far side of the arc an arm cannot reach (see _hold_joints)
const KNEE_REST := deg_to_rad(-25.0)   # a limp knee settles a little bent, an elbow more
const ELBOW_REST := deg_to_rad(50.0)
const ROD_TO_REST := 0.85    # share of a hand's full reach that bones keep apart at least (no arm folds through itself)

enum { HEAD, SHOULDER, HIP, ELBOW, HAND, KNEE, FOOT, ELBOW_FAR, HAND_FAR, KNEE_FAR, FOOT_FAR }
## kg at each point: about the share of an 80 kg body nearest it.
const MASS: Array[float] = [5.5, 26.0, 20.0, 2.2, 1.6, 7.5, 3.5, 2.2, 1.6, 7.5, 3.5]
## metres: how far the body stands out about each point.
const RADIUS: Array[float] = [0.11, 0.14, 0.13, 0.05, 0.05, 0.07, 0.06, 0.05, 0.05, 0.07, 0.06]
## The bones are as long as in the painted driver's pieces (data/driver_body.json, from a 1.75 m model drawn
## in the walker's proportions: hips 0.83 m and shoulders 1.39 m off the ground).
const NECK := 0.26           # shoulders to the middle of the head
const SPINE := 0.56          # shoulders to hips
const UPPER_ARM := 0.27
const FOREARM := 0.37        # elbow to the middle of the hand
const THIGH := 0.38
const SHIN := 0.45           # knee to the sole
## [from, to, length]
const BONES: Array = [
	[SHOULDER, HEAD, NECK], [SHOULDER, HIP, SPINE],
	[SHOULDER, ELBOW, UPPER_ARM], [ELBOW, HAND, FOREARM], [SHOULDER, ELBOW_FAR, UPPER_ARM], [ELBOW_FAR, HAND_FAR, FOREARM],
	[HIP, KNEE, THIGH], [KNEE, FOOT, SHIN], [HIP, KNEE_FAR, THIGH], [KNEE_FAR, FOOT_FAR, SHIN],
]

var at: Array[Vector2] = []       # where each point is now, in the world (y up)
var was: Array[Vector2] = []      # where it was one substep ago
var facing := 1.0                 # the way the chest faced when the body went limp: 1 toward +x
var size := 1.0                   # how big a person, times one 1.75 m tall (the driver is as big as the cockpit drawn fits)
var limp_for := 0.0
var still_for := 0.0
var last_fastest := 0.0      # m/s, the fastest point at the last step
var _tone_left := 1.0
var touched := false              # some point is on the ground
var hardest := 0.0                # m/s: the fastest any point has struck the ground
var _h := 1.0 / 480.0             # seconds in a substep


## The pose of a person standing, facing +x, from the point between the feet.
static func standing() -> Array[Vector2]:
	var hip := Vector2(0.0, SHIN + THIGH)
	var shoulder := hip + Vector2(0.0, SPINE)
	return [shoulder + Vector2(0.02, NECK), shoulder, hip, shoulder + Vector2(0.03, -UPPER_ARM), shoulder + Vector2(0.08, -UPPER_ARM - FOREARM + 0.02),
			hip + Vector2(0.06, -THIGH), Vector2(0.06, 0.0), shoulder + Vector2(-0.03, -UPPER_ARM), shoulder + Vector2(-0.05, -UPPER_ARM - FOREARM),
			hip + Vector2(-0.02, -THIGH), Vector2(-0.05, 0.0)]


## Go limp from a pose (as `standing` or SeatedBody.pose give, facing +x, for a person of `big` times 1.75 m)
## placed at `origin`, turned by `angle` (radians, anticlockwise) and mirrored if `faces` is -1. `speed_of`
## gives each point's speed in m/s from where it is in the world: the body keeps the speed it had at the moment
## it let go.
func go_limp(pose: Array[Vector2], origin: Vector2, angle: float, faces: float, speed_of: Callable, delta: float, big := 1.0) -> void:
	facing = faces
	size = big
	at.clear()
	was.clear()
	var h := delta / SUBSTEPS
	for p in pose:
		var world := origin + Vector2(p.x * faces, p.y).rotated(angle)
		var speed: Vector2 = speed_of.call(world)
		at.append(world)
		was.append(world - speed * h)
	# a pose drawn by hand is not quite true to the bones: set it true before letting go, moving where each
	# point was by as much, so that setting it right gives nothing a speed
	for k in ITERATIONS * 4:
		var before := at.duplicate()
		_hold_bones()
		_hold_joints()
		for i in at.size():
			was[i] += at[i] - before[i]
	limp_for = 0.0
	still_for = 0.0
	hardest = 0.0


## The point between the hips.
func hips() -> Vector2:
	return at[HIP]


## How fast the body as a whole moves, m/s (the speed of its middle of mass).
func speed(delta: float) -> Vector2:
	var sum := Vector2.ZERO
	var kg := 0.0
	var h := delta / SUBSTEPS
	for i in at.size():
		sum += (at[i] - was[i]) / h * MASS[i]
		kg += MASS[i]
	return sum / kg


## Has the body come to rest (or been limp long enough that the person should get up anyway)?
func at_rest() -> bool:
	return still_for >= STILL_FOR or limp_for >= GIVE_UP_AFTER


## Where to stand the person up: the x of the hips, on the ground.
func stands_at() -> float:
	return at[HIP].x


## Move on by delta seconds.
func step(ground: FrontGround, delta: float) -> void:
	var h := delta / SUBSTEPS
	_h = h
	var fastest := 0.0
	touched = false
	for n in SUBSTEPS:
		for i in at.size():
			var v := at[i] - was[i]
			var wet := ground.water_over(at[i].x, at[i].y) > 0.0
			var pull := Vector2(0.0, -GRAVITY * (1.0 - FLOATS) if wet else -GRAVITY)
			v *= 1.0 - (WATER_DRAG if wet else AIR_DRAG) * h
			was[i] = at[i]
			at[i] += v + pull * h * h
		_tone()
		for k in ITERATIONS:
			_hold_bones()
			_hold_joints()
		for i in at.size():
			_off_the_ground(ground, i)
		if n == SUBSTEPS - 1:
			for i in at.size():
				fastest = maxf(fastest, (at[i] - was[i]).length() / h)
	last_fastest = fastest
	limp_for += delta
	still_for = still_for + delta if fastest < STILL_BELOW and touched else 0.0


# Bones keep their lengths. The heavier end moves less.
func _hold_bones() -> void:
	for bone: Array in BONES:
		_hold_apart(bone[0], bone[1], bone[2] * size, bone[2] * size)
	# a limb does not fold flat onto itself: hand and foot stay some way from shoulder and hip
	_hold_apart(SHOULDER, HAND, (UPPER_ARM + FOREARM) * (1.0 - ROD_TO_REST) * size, INF)
	_hold_apart(SHOULDER, HAND_FAR, (UPPER_ARM + FOREARM) * (1.0 - ROD_TO_REST) * size, INF)
	_hold_apart(HIP, FOOT, (THIGH + SHIN) * 0.35 * size, INF)
	_hold_apart(HIP, FOOT_FAR, (THIGH + SHIN) * 0.35 * size, INF)
	_hold_apart(HEAD, HIP, (SPINE + NECK * 0.7) * size, INF)   # the neck bends, but the chin does not reach the belt


func _hold_apart(a: int, b: int, least: float, most: float) -> void:
	var gap := at[b] - at[a]
	var length := gap.length()
	if length < 1e-6:
		return
	var want := clampf(length, least, most)
	if want == length:
		return
	var wa := 1.0 / MASS[a]
	var wb := 1.0 / MASS[b]
	var shift := gap * ((length - want) / length / (wa + wb))
	at[a] += shift * wa
	at[b] -= shift * wb


# Knees bend only backward and elbows only forward; hips kept within a person's reach, the head within a
# neck's. Each correction moves both sides of the joint, heavier side less, so the body is never set spinning
# by its own joints.
func _hold_joints() -> void:
	_hinge(HIP, KNEE, FOOT, -1.0)
	_hinge(HIP, KNEE_FAR, FOOT_FAR, -1.0)
	_hinge(SHOULDER, ELBOW, HAND, 1.0)
	_hinge(SHOULDER, ELBOW_FAR, HAND_FAR, 1.0)
	_within(HIP, KNEE, SHOULDER, deg_to_rad(-30.0), deg_to_rad(120.0))
	_within(HIP, KNEE_FAR, SHOULDER, deg_to_rad(-30.0), deg_to_rad(120.0))
	_within(SHOULDER, HEAD, HIP, deg_to_rad(-35.0), deg_to_rad(35.0))
	# an arm swings anywhere but up behind the back: hanging, forward, over the head and on a little past
	# upright, and back to 60 degrees behind hanging (measured here from the middle of the arc it cannot reach)
	_within(SHOULDER, ELBOW, HIP, deg_to_rad(-135.0), deg_to_rad(135.0), HAND, ARM_FROM)
	_within(SHOULDER, ELBOW_FAR, HIP, deg_to_rad(-135.0), deg_to_rad(135.0), HAND_FAR, ARM_FROM)
	# a knee folds to about 160 degrees and an elbow to about 145, no further
	_within(KNEE, FOOT, HIP, deg_to_rad(-160.0), deg_to_rad(2.0))
	_within(KNEE_FAR, FOOT_FAR, HIP, deg_to_rad(-160.0), deg_to_rad(2.0))
	_within(ELBOW, HAND, SHOULDER, deg_to_rad(-2.0), deg_to_rad(145.0))
	_within(ELBOW_FAR, HAND_FAR, SHOULDER, deg_to_rad(-2.0), deg_to_rad(145.0))


# The middle point of a limb stays on the side it bends to. bends: 1 if, facing +x, the limb folds
# anticlockwise from its upper bone (an elbow), -1 if clockwise (a knee).
func _hinge(root: int, middle: int, end: int, bends: float) -> void:
	var upper := at[middle] - at[root]
	var lower := at[end] - at[middle]
	if upper.cross(lower) * bends * facing >= 0.0:
		return
	# overstraightened: the joint goes back onto the straight line from root to end, and a hair past it the way
	# it bends; root and end give the other way
	var line := at[end] - at[root]
	var length_sq := line.length_squared()
	if length_sq < 1e-8:
		return
	var share := clampf((at[middle] - at[root]).dot(line) / length_sq, 0.0, 1.0)
	var on_line := at[root] + line * share
	var nudge := line.orthogonal().normalized() * (-bends * facing) * 0.003
	var move := on_line + nudge - at[middle]
	var wm := 1.0 / MASS[middle]
	var wr := (1.0 - share) / MASS[root]
	var we := share / MASS[end]
	var sum := wm + (1.0 - share) * wr + share * we
	at[middle] += move * (wm / sum)
	at[root] -= move * (wr / sum)
	at[end] -= move * (we / sum)


# A bone from a joint (root to tip) stays within an angle of the body's own line through that joint (from
# `other` through root, onward), measured anticlockwise facing +x. Past one end of the range it is turned back
# to whichever end is nearer round the circle, the tip one way and `other` the other way about the joint.
func _within(root: int, tip: int, other: int, least: float, most: float, carried := -1, from := 0.0) -> void:
	var bone := at[tip] - at[root]
	var reference := at[root] - at[other]
	if bone.length_squared() < 1e-8 or reference.length_squared() < 1e-8:
		return
	var angle := wrapf(reference.angle_to(bone) * facing - from, -PI, PI)
	if angle >= least and angle <= most:
		return
	# the end it went out by: the one nearer to where the bone stood the step before (a limb that whips
	# through the barred arc in one step must not come out at the far end of it)
	var came := angle
	var bone_was := was[tip] - was[root]
	var reference_was := was[root] - was[other]
	if bone_was.length_squared() > 1e-8 and reference_was.length_squared() > 1e-8:
		came = wrapf(reference_was.angle_to(bone_was) * facing - from, -PI, PI)
	var held := least if absf(angle_difference(came, least)) < absf(angle_difference(came, most)) else most
	var turn := (held - angle) * facing   # anticlockwise, in the world
	var it := MASS[tip] * bone.length_squared()          # how hard each is to turn about the joint
	var them := MASS[other] * reference.length_squared()
	var moved: Array[int] = [root, tip, other]
	var before: Array[Vector2] = [at[root], at[tip], at[other]]
	if carried >= 0:   # the limb's next bone turns with it, so turning a limb back does not stretch it
		it += MASS[carried] * (at[carried] - at[root]).length_squared()
		moved.append(carried)
		before.append(at[carried])
		at[carried] = at[root] + (at[carried] - at[root]).rotated(turn * them / (it + them))
	at[tip] = at[root] + bone.rotated(turn * them / (it + them))
	at[other] = at[root] - reference.rotated(-turn * it / (it + them))
	# turning both ways about the joint must not push the body along as a whole: all of them shift back by
	# what the turn gave them together
	var push := Vector2.ZERO
	var kg := 0.0
	for k in moved.size():
		push += (at[moved[k]] - before[k]) * MASS[moved[k]]
		kg += MASS[moved[k]]
	for k in moved:
		at[k] -= push / kg


# Limp joints ease toward their resting bends, moving where each point was by as much, so the easing gives
# the body no speed of its own.
func _tone() -> void:
	# what muscle is left shows while the body tumbles; lying on the ground it lets go, or it would
	# fight the ground and twitch for ever
	_tone_left = clampf((last_fastest - TONE_GONE_BELOW) / TONE_GONE_BELOW, 0.0, 1.0)
	if _tone_left == 0.0:
		return
	var before := at.duplicate()
	_toward(KNEE, FOOT, HIP, KNEE_REST)
	_toward(KNEE_FAR, FOOT_FAR, HIP, KNEE_REST)
	_toward(ELBOW, HAND, SHOULDER, ELBOW_REST)
	_toward(ELBOW_FAR, HAND_FAR, SHOULDER, ELBOW_REST)
	for i in at.size():
		was[i] += at[i] - before[i]


# A joint eases a little toward its resting bend (measured as in _within), both sides turning, heavier less.
func _toward(root: int, tip: int, other: int, rest: float) -> void:
	var bone := at[tip] - at[root]
	var reference := at[root] - at[other]
	if bone.length_squared() < 1e-8 or reference.length_squared() < 1e-8:
		return
	var turn := angle_difference(reference.angle_to(bone) * facing, rest) * TONE * _tone_left * facing
	var it := MASS[tip] * bone.length_squared()
	var them := MASS[other] * reference.length_squared()
	at[tip] = at[root] + bone.rotated(turn * them / (it + them))
	at[other] = at[root] - reference.rotated(-turn * it / (it + them))


func _off_the_ground(ground: FrontGround, i: int) -> void:
	var p := at[i]
	var r := RADIUS[i] * size
	var floor_y := ground.floor_between(p.x, was[i].y - 3.0, p.y + r)
	if is_nan(floor_y):
		floor_y = ground.top(p.x)
	if p.y - r >= floor_y:
		return
	if floor_y - (p.y - r) > FACE:
		# the ground here stands more than a step above the point: it ran into a bank or a rock face. Lifting it
		# onto the top would fling the whole body up the bank, so it goes back out of the side it is nearest to
		# (the side it came from first) and stops against the face
		var came := signf(was[i].x - p.x)
		for k in range(1, 26):
			for side: float in ([came] if came != 0.0 else [1.0, -1.0]) + ([-came] if came != 0.0 else []):
				var x := p.x + side * k * 0.02
				var low := ground.floor_between(x, p.y - r - 3.0, p.y - r + FACE)
				if is_nan(low) and ground.top(x) <= p.y - r + FACE:
					low = ground.top(x)
				if is_nan(low):
					continue
				var v := at[i] - was[i]
				hardest = maxf(hardest, absf(v.x) / _h)
				touched = true
				at[i].x = x
				if v.x * side < 0.0:   # what it had of speed into the face comes back, a little, the other way
					v.x *= -BOUNCES
				v.y *= 1.0 - FRICTION
				was[i] = at[i] - v
				if low > p.y - r:   # a small step at the foot of the face: onto it
					_contact(i, Vector2.UP, low - (p.y - r))
				return
	# the slope of the ground here gives the way out of it
	var dx := 0.05
	var normal := Vector2(ground.top(p.x - dx) - ground.top(p.x + dx), 2.0 * dx).normalized()
	if absf(ground.top(p.x) - floor_y) > 0.05:
		normal = Vector2.UP   # inside a dug hole the top of the column says nothing of this floor's slope
	normal.y = absf(normal.y)
	var depth := (floor_y - (p.y - r)) * normal.y
	_contact(i, normal, depth)


# Push a point out along `normal` by `depth`; what it had of speed into the surface is gone, and friction
# takes some of its speed along it.
func _contact(i: int, normal: Vector2, depth: float) -> void:
	touched = true
	var v := at[i] - was[i]   # the speed it came with: being pushed out gives it none
	at[i] += normal * depth
	var into := v.dot(normal)
	if into < 0.0:
		hardest = maxf(hardest, -into / _h)
		v -= normal * into
	var along := v - normal * v.dot(normal)
	var grip := FRICTION * (depth + maxf(-into, 0.0))
	v -= along.limit_length(grip)
	was[i] = at[i] - v
