class_name Walker
extends RefCounted
## A person on foot: where they are and how they move over the front ground. Real sizes and speeds:
## walking pace on a slope is Tobler's hiking function (5 km/h on the flat, slower up and steeply down),
## a jog is a little over twice that, and a standing jump lifts the feet under half a metre.
## x, y is the point on the ground between the feet.

const HEIGHT := 1.75          # metres
const HALF_WIDTH := 0.2
const GRAVITY := 9.81         # m/s2
const JOG := 2.3              # times walking pace
const PICK_UP := 6.0          # m/s2 getting up to pace and stopping
const AIR_STEER := 2.0        # m/s2 of steering while off the ground
const STEP_UP := 0.3          # metres: a ledge this high is stepped onto without breaking stride
const STEP_DOWN := 0.3        # and one this deep is stepped off; deeper is a drop
const JUMP_HEIGHT := 0.45     # metres the feet rise in a standing jump
const STEEPEST := 1.2         # metres up per metre along: ground rising faster than this just ahead cannot be walked up
const REACH := 0.3            # metres ahead that is looked at for that
const STRIDE := 0.75          # metres of walking over which the climb is felt: a kerb costs one stride, a hill costs all the way
const WADE_DEPTH := 1.0       # metres of water that slow a walk the most
const WADE_SLOWS := 0.6       # share of pace lost at that depth

var x := 0.0
var y := 0.0
var speed := 0.0      # m/s along x
var rise := 0.0       # m/s upward, while off the ground
var grade := 0.0      # metres up per metre toward +x that the feet have been climbing over the last stride
var on_floor := true
var facing := 1.0     # 1 looking toward +x, -1 the other way
var walked := 0.0     # metres covered on the ground, for the stride
var landed_ago := INF # seconds since the feet last came down from the air


## Walking pace in m/s on ground that rises `slope` in the direction walked (negative: downhill).
static func pace(slope: float) -> float:
	return 6.0 / 3.6 * exp(-3.5 * absf(slope + 0.05))


## Stand at x on the ground there, still.
func stand_at(ground: FrontGround, at_x: float) -> void:
	x = at_x
	y = ground.top(at_x)
	speed = 0.0
	rise = 0.0
	grade = 0.0
	on_floor = true
	landed_ago = INF


## Move for delta seconds. wish: -1 to 1, the way the player wants to go.
func step(ground: FrontGround, delta: float, wish: float, jog: bool, jump: bool) -> void:
	landed_ago += delta
	if wish != 0.0:
		facing = signf(wish)
	if on_floor:
		var want := 0.0
		if wish != 0.0 and (ground.top(x + facing * REACH) - y) / REACH <= STEEPEST:
			var wading := 1.0 - WADE_SLOWS * clampf(ground.water_over(x, y) / WADE_DEPTH, 0.0, 1.0)
			want = wish * pace(grade * facing) * (JOG if jog else 1.0) * wading
		speed = move_toward(speed, want, PICK_UP * delta)
		if jump:
			rise = sqrt(2.0 * GRAVITY * JUMP_HEIGHT)
			on_floor = false
	elif wish != 0.0:
		speed = move_toward(speed, wish * pace(0.0), AIR_STEER * delta)
	_move_along(ground, speed * delta)
	if not on_floor:
		var up := (rise - 0.5 * GRAVITY * delta) * delta
		rise -= GRAVITY * delta
		_move_up(ground, up)


func _move_along(ground: FrontGround, by: float) -> void:
	var to := x + by
	var lead := to + signf(by) * HALF_WIDTH
	if on_floor:
		# a wall too high to step onto, or a roof too low to walk under, stops the walk
		if by != 0.0 and ground.solid(lead, y + STEP_UP + 0.01):
			speed = 0.0
			to = x
		var floor_here := ground.floor_between(to, y - STEP_DOWN, y + STEP_UP)
		if is_nan(floor_here):
			if ground.solid(to, y + STEP_UP + 0.01):
				speed = 0.0
				return
			x = to
			on_floor = false   # walked off an edge, or the ground has gone from under the feet
			rise = 0.0
		elif by != 0.0 and ground.solid(to, floor_here + HEIGHT - 0.05):
			speed = 0.0
		else:
			var along := absf(to - x)
			if along > 0.0:
				grade = lerpf(grade, (floor_here - y) / (to - x), 1.0 - exp(-along / STRIDE))
			walked += along
			x = to
			y = floor_here
	elif by != 0.0:
		if ground.solid(lead, y + 0.02) or ground.solid(lead, y + HEIGHT * 0.5) or ground.solid(lead, y + HEIGHT):
			speed = 0.0
		else:
			x = to


func _move_up(ground: FrontGround, by: float) -> void:
	var to := y + by
	if by > 0.0:
		if ground.solid(x, to + HEIGHT):
			rise = 0.0   # head meets the roof
		else:
			y = to
		return
	var floor_here := ground.floor_between(x, to, y)
	if is_nan(floor_here):
		y = to
	else:
		y = floor_here
		rise = 0.0
		grade = 0.0
		on_floor = true
		landed_ago = 0.0
