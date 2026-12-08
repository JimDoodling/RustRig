class_name Walker
extends RefCounted
## A person on foot: where they are and how they move over the front ground. Real sizes and speeds:
## walking pace on a slope is Tobler's hiking function (5 km/h on the flat, slower up and steeply down),
## a jog is a little over twice that, a standing jump lifts the feet under half a metre, and a ladder is
## climbed at about a rung a second.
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
const REACH := 0.4            # metres ahead that is looked at for that
const KNEE := 0.7             # metres: the body is stopped by what stands higher than this; lower things are for the feet
const STRIDE := 0.75          # metres of walking over which the climb is felt: a kerb costs one stride, a hill costs all the way
const CLIMB := 0.4            # m/s up or down a ladder
const WADE_DEPTH := 1.0       # metres of water that slow a walk the most
const WADE_SLOWS := 0.6       # share of pace lost at that depth

var x := 0.0
var y := 0.0
var speed := 0.0      # m/s along x
var rise := 0.0       # m/s upward, while off the ground
var grade := 0.0      # metres up per metre toward +x that the feet have been climbing over the last stride
var on_floor := true
var climbing := false # holding a ladder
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
	climbing = false
	landed_ago = INF


## Move for delta seconds. wish: -1 to 1, the way the player wants to go along. climb: -1 to 1, down or up
## a ladder, if there is one in reach.
func step(ground: FrontGround, delta: float, wish: float, jog: bool, jump: bool, climb: float = 0.0) -> void:
	landed_ago += delta
	if wish != 0.0:
		facing = signf(wish)
	if ground.solid(x, y + 0.01):
		_climb_out(ground, not on_floor)
	if climbing or (climb != 0.0 and _take_hold(ground, climb)):
		_on_the_ladder(ground, delta, wish, climb)
		return
	if on_floor:
		var want := 0.0
		if wish != 0.0 and _rise_ahead(ground) / REACH <= STEEPEST:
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


# How far the ground a short step ahead stands above the feet. 0 where it falls away or is a wall.
func _rise_ahead(ground: FrontGround) -> float:
	var ahead := ground.floor_between(x + facing * REACH, y, y + HEIGHT)
	return 0.0 if is_nan(ahead) else ahead - y


# Dirt has come down around the feet: step up onto it. Feet that are in the earth with nowhere to stand within
# their own height (`buried`: or that are in it at all while off the ground) are not left there to sink
# through it: nothing falls through earth. They are stood on the highest ground there is at that place.
func _climb_out(ground: FrontGround, buried: bool = false) -> void:
	var up := ground.floor_between(x, y, y + HEIGHT)
	if is_nan(up) and (buried or ground.solid(x, y + HEIGHT)):
		up = ground.top(x)
		buried = true
	if is_nan(up):
		return
	y = up
	if buried:
		speed = 0.0
		rise = 0.0
		grade = 0.0
		on_floor = true
		climbing = false
		landed_ago = 0.0


# Reach for a ladder: one beside the body to go up, one below a ledge's edge to go down. True if one is held.
func _take_hold(ground: FrontGround, climb: float) -> bool:
	var rung := ground.ladder_near(x, y + 0.05) if climb > 0.0 else ground.ladder_near(x, y - 0.05)
	if is_nan(rung):
		return false
	if climb < 0.0 and not is_nan(ground.floor_between(rung, y - 0.1, y)):
		return false   # at the foot of the ladder already
	x = rung
	climbing = true
	on_floor = false
	speed = 0.0
	rise = 0.0
	grade = 0.0
	return true


func _on_the_ladder(ground: FrontGround, delta: float, wish: float, climb: float) -> void:
	# step off sideways where there is room to: onto the ledge if one is there, otherwise a drop
	if wish != 0.0 and not ground.solid(x + wish * (HALF_WIDTH + 0.05), y + 0.02):
		climbing = false
		speed = wish * pace(0.0)
		_move_along(ground, speed * delta)
		_move_up(ground, -0.001)
		return
	if is_nan(ground.ladder_near(x, y)) and is_nan(ground.ladder_near(x, y - 0.05)):
		climbing = false   # the ladder has gone from under the hands
		return
	var to := y + climb * CLIMB * delta
	if climb < 0.0:
		var foot := ground.floor_between(x, to, y)
		if not is_nan(foot):
			y = foot
			climbing = false
			on_floor = true
			return
		y = to
	elif climb > 0.0 and not is_nan(ground.ladder_near(x, to)) and not ground.solid(x, to + HEIGHT):
		y = to


func _move_along(ground: FrontGround, by: float) -> void:
	var to := x + by
	var lead := to + signf(by) * HALF_WIDTH
	if on_floor:
		# a wall too high to step onto, or a roof too low to walk under, stops the walk
		if by != 0.0 and ground.solid(lead, y + KNEE):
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
		# in the air, earth anywhere from the feet to the head stops the body: a ledge thinner than the body
		# is tall is not passed through
		var up := 0.02
		while up < HEIGHT and not ground.solid(lead, y + up):
			up += 0.9 * Diggings.CELL
		if up < HEIGHT or ground.solid(lead, y + HEIGHT):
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
		if ground.solid(x, to):
			_climb_out(ground, true)   # there is earth where the feet would go and nowhere to land on it: nothing falls through earth
		else:
			y = to
	else:
		y = floor_here
		rise = 0.0
		grade = 0.0
		on_floor = true
		landed_ago = 0.0
