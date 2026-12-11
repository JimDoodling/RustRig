class_name WalkerView
extends Node2D
## The person on foot. Standing, walking, running, jumping and landing are whole painted pictures of the 3D
## model in its own animations (WalkerFrames); for the rest (the ladder, the pick and shovel, a shovelful
## carried) the painted body with joints that sits in the seat and goes limp when thrown, posed by WalkerPose.
## Legs move with the ground covered, so feet never slide.

const STRIDE := { "walk": 1.5, "run": 2.4 }  # metres covered in one turn of the legs (two steps)
const CLIMB_STRIDE := 0.6           # metres climbed in one turn on the ladder (two rungs)
const SWING_TIME := 0.8             # seconds for one swing of the tool
const LIFT := 0.65                  # share of a swing spent lifting it
const LAND_TIME := 0.25             # seconds the knees take to give and straighten on landing
const RUNS_ABOVE := 2.2             # m/s: faster than this is a run (a mix of walk and run up to RUN_BY)
const RUN_BY := 3.0
const STILL_BELOW := 0.1            # m/s
const SHOVELFUL := Vector2(0.62, 0.98)   # where a shovelful is held out on the blade, from the feet (facing +x)

var body := RagdollView.new()   # the jointed body (hidden on foot: the pictures show the person; `pose` still says where the shovel is)
var frames := WalkerFrames.new()
var pose: Array[Vector2] = []       # the points shown last (from the feet, facing +x)
var _standing_for := 0.0
var _swinging_for := 0.0
var blade := SHOVELFUL              # where the load on the shovel is, from the feet, facing +x (as drawn: times grown)
var _held := SHOVELFUL              # the same for a 1.75 m person
var grown := 1.0                    # drawn this many times a 1.75 m person: the size the rig's seat has the driver
                                    # (Jim 2026-12-10, F2: "driver scale too big on foot"), so the same man gets out


func _ready() -> void:
	show_behind_parent = true   # the marks of the work and the shovelful are drawn over the person
	add_child(body)
	add_child(frames)


func show_walker(walker: Walker, space: ViewSpace, delta: float, hands: Digger) -> void:
	position = space.point(walker.x, walker.y)
	_standing_for += delta
	_swinging_for = _swinging_for + delta if hands.breaking else 0.0
	var pace := absf(walker.speed)
	if walker.climbing:
		pose = WalkerPose.climbing(walker.y, CLIMB_STRIDE)
	elif hands.breaking and walker.on_floor and pace < STILL_BELOW:
		var swing := fmod(_swinging_for, SWING_TIME) / SWING_TIME
		pose = WalkerPose.swinging(swing, LIFT) if hands.with_pick else WalkerPose.shovelling(swing)
	elif not walker.on_floor:
		pose = WalkerPose.jumping(walker.rise)
	elif walker.landed_ago < LAND_TIME and pace < RUNS_ABOVE:
		pose = WalkerPose.landing(walker.landed_ago / LAND_TIME)
	elif pace < STILL_BELOW:
		pose = WalkerPose.holding(SHOVELFUL, _standing_for) if hands.load >= 0 else WalkerPose.standing(_standing_for)
		_held = SHOVELFUL
	else:
		var run := clampf((pace - RUNS_ABOVE) / (RUN_BY - RUNS_ABOVE), 0.0, 1.0) if pace > RUNS_ABOVE else 0.0
		var stride := lerpf(STRIDE["walk"], STRIDE["run"], run)
		pose = WalkerPose.striding(fposmod(walker.walked / stride, 1.0), run)
		if hands.load >= 0:   # walking with a shovelful: the arms and shovel as held standing, the legs walking
			var held := WalkerPose.holding(SHOVELFUL, _standing_for)
			var lift := pose[Ragdoll.SHOULDER] - held[Ragdoll.SHOULDER]   # carried along with the walking body
			pose = WalkerPose._arms_to(pose, held[Ragdoll.HAND] + lift, held[Ragdoll.HAND_FAR] + lift)
			pose.append(held[Ragdoll.FOOT_FAR + 1] + lift)
			pose.append(held[Ragdoll.FOOT_FAR + 2] + lift)
			_held = SHOVELFUL + lift

	blade = _held * grown
	_show_frames(walker, hands, pace)


# The whole painted pictures: the model's own animations for standing, walking, running and jumping; the
# model posed as the jointed body is (WalkerPose) for the pick, the shovel, the ladder and a shovelful carried.
func _show_frames(walker: Walker, hands: Digger, pace: float) -> void:
	body.visible = false
	frames.visible = true
	var clip := ""
	var share := 0.0
	if walker.climbing:
		clip = "climb"
		share = fposmod(walker.y / CLIMB_STRIDE, 1.0)
	elif hands.breaking and walker.on_floor and pace < STILL_BELOW:
		clip = "pick" if hands.with_pick else "shovel"
		share = fmod(_swinging_for, SWING_TIME) / SWING_TIME
	elif not walker.on_floor:
		var up := clampf(walker.rise / 3.0, -1.0, 1.0)
		var at := lerpf(WalkerFrames.JUMP_TOP, WalkerFrames.JUMP_LEAVES, up) if up > 0.0 else lerpf(WalkerFrames.JUMP_TOP, WalkerFrames.JUMP_REACHES, -up)
		frames.show_frame("jump", WalkerFrames.nearest("jump", at), walker.facing, grown)
		return
	elif walker.landed_ago < LAND_TIME and pace < RUNS_ABOVE:
		var at := lerpf(WalkerFrames.JUMP_LANDS, WalkerFrames.JUMP_STANDS, walker.landed_ago / LAND_TIME)
		frames.show_frame("jump", WalkerFrames.nearest("jump", at), walker.facing, grown)
		return
	elif pace < STILL_BELOW:
		if hands.load >= 0:
			clip = "hold"
		else:
			frames.show_frame("idle", int(_standing_for / WalkerFrames.frame_time("idle")), walker.facing, grown)
			return
	elif hands.load >= 0:
		clip = "carry"
		share = fposmod(walker.walked / STRIDE["walk"], 1.0)
	else:
		var run := clampf((pace - RUNS_ABOVE) / (RUN_BY - RUNS_ABOVE), 0.0, 1.0) if pace > RUNS_ABOVE else 0.0
		clip = "run" if run > 0.5 else "walk"
		share = fposmod(walker.walked / (WalkerFrames.stride(clip, STRIDE[clip]) * grown), 1.0)
	frames.show_frame(clip, int(share * WalkerFrames.count(clip)), walker.facing, grown)
