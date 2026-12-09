class_name WalkerView
extends Node2D
## The person on foot: the same painted body with joints that sits in the seat and goes limp when thrown,
## posed by WalkerPose for what they are doing, standing on their feet. Legs move with the ground covered,
## so feet never slide.

const STRIDE := { "walk": 1.5, "run": 2.4 }  # metres covered in one turn of the legs (two steps)
const CLIMB_STRIDE := 0.6           # metres climbed in one turn on the ladder (two rungs)
const SWING_TIME := 0.8             # seconds for one swing of the tool
const LIFT := 0.65                  # share of a swing spent lifting it
const LAND_TIME := 0.25             # seconds the knees take to give and straighten on landing
const RUNS_ABOVE := 2.2             # m/s: faster than this is a run (a mix of walk and run up to RUN_BY)
const RUN_BY := 3.0
const STILL_BELOW := 0.1            # m/s
const SHOVELFUL := Vector2(0.62, 0.98)   # where a shovelful is held out on the blade, from the feet (facing +x)

var body := RagdollView.new()
var pose: Array[Vector2] = []       # the points shown last (from the feet, facing +x)
var _standing_for := 0.0
var _swinging_for := 0.0
var blade := SHOVELFUL              # where the load on the shovel is, from the feet, facing +x


func _ready() -> void:
	show_behind_parent = true   # the marks of the work and the shovelful are drawn over the person
	add_child(body)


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
		blade = SHOVELFUL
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
			blade = SHOVELFUL + lift
	body.tool = "pick" if hands.with_pick and hands.breaking else "shovel"
	var points: Array[Vector2] = []
	for p in pose:
		points.append(Vector2(p.x * walker.facing, p.y))
	body.show_points(points, walker.facing, 1.0, Transform2D(0.0, Vector2(1.0, -1.0) * ViewSpace.PIXELS_PER_METRE, 0.0, Vector2.ZERO))
