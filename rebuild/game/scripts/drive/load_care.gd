class_name LoadCare
extends RefCounted
## How a load fares on a drive. It feels what the frame under it does: standing still, the 1 g that holds
## it up; over corrugations at speed, off a washout's lip or onto the bump stops, several. Knocks harder
## than the cargo takes wear its condition down: by the square of how far over they are, so that one hard
## landing does more than a long rattle, and for as long as they last.

const G := 9.81
const OVER := 4        # physics steps a knock is measured over: a single step's worth is the solver's own chatter
const LEAP := 5.0      # m in one step: the rig was set down somewhere else, which is no knock
const OVER_AT := 1.75  # radians of pitch past which the rig has gone over, and some of the load is spilt
const UP_AT := 0.8     # and back under which it is on its wheels again, to go over another time

var condition := 1.0   # how whole the load is, 1 to 0
var felt := 1.0        # g on the load now
var worst := 1.0       # the hardest it has felt on this drive,
var worst_at := 0.0    # where the rig was then (metres along the ground),
var worst_pace := 0.0  # how fast the load was going (m/s),
var worst_pitch := 0.0 # and how the rig was pitched (radians): a report says so, so a knock can be traced
var hurt_for := 0.0    # seconds of this drive in which the load was being harmed
var _at := Vector2.ZERO   # where the load's weight is centred, in the rig's frame
var _takes := INF      # g it takes unharmed
var _loss := 0.0       # share of it lost each second of a knock 1 g over that; four times that at 2 g over
var _spill := 0.0      # share of it lost each time the rig goes over
var _is_over := false
var _was := Vector2.ZERO
var _speeds: Array[Vector2] = []
var _set_down := true  # the rig has been set down afresh: where it was before is nothing to measure from


## at: where the load rides (Loading.carried); takes_g, loss: the cargo's own; spill: the share lost when
## the rig goes over; whole: its condition so far.
func setup(at: Vector2, takes_g: float, loss: float, spill: float, whole: float) -> void:
	_at = at
	_takes = takes_g
	_loss = loss
	_spill = spill
	condition = whole
	_speeds.clear()


## The rig has been stood somewhere by hand (set upright, hauled out, carried by a barge): that is no knock.
func forget() -> void:
	_set_down = true
	_speeds.clear()


## Call after every physics step with RigSim.rig_bodies(). True if the load was harmed in it.
func feel(bodies: PackedFloat64Array, delta: float) -> bool:
	var here := Vector2(bodies[0], bodies[1]) + _at.rotated(bodies[2])
	var pitch := absf(wrapf(bodies[2], -PI, PI))
	var spilt := false
	if pitch > OVER_AT and not _is_over:
		_is_over = true
		spilt = _spill > 0.0 and condition > 0.0
		condition = maxf(0.0, condition - _spill)
	elif pitch < UP_AT:
		_is_over = false
	var moved := here - _was
	_was = here
	if _set_down or moved.length() > LEAP:
		_set_down = false
		_speeds.clear()
		return spilt
	_speeds.append(moved / delta)
	if _speeds.size() <= OVER:
		felt = 1.0
		return spilt
	var change: Vector2 = (_speeds[OVER] - _speeds[0]) / (OVER * delta)
	_speeds.remove_at(0)
	felt = (change + Vector2(0.0, G)).length() / G
	if felt > worst:
		worst = felt
		worst_at = bodies[0]
		worst_pace = _speeds[-1].length()
		worst_pitch = bodies[2]
	if felt <= _takes or condition <= 0.0:
		return spilt
	hurt_for += delta
	condition = maxf(0.0, condition - _loss * (felt - _takes) * (felt - _takes) * delta)
	return true
