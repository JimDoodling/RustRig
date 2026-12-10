class_name Sway
extends Node2D
## Something on a rig that moves of itself as the rig is thrown about: a whip antenna, a rig strapped down on
## the deck. It is drawn only; the physics does not know of it, and it does not push back on the rig. The
## rig's view says where the rig's frame is (carrier_at) each time it draws it; from that this works out what
## a passenger at `mount` would feel, in the rig's frame: the push of the deck (a rig standing still is
## pushed up at 9.81 m/s/s, braking hard it is pushed back too) and how fast the frame's turning changes.
## Then each kind moves to that in `_step`.

const G := 9.81
const JUMP := 40.0       # m/s: the frame went further than this in a physics step: it was set down somewhere new
const MOST_FELT := 80.0  # m/s/s more than standing: a hit, not felt in full by something sprung
const SMOOTH := 0.03     # seconds: what is felt is smoothed over about this long (the drawing and the physics keep different time)
const STEP := 1.0 / 240.0

var mount := Vector2.ZERO          # where it stands, in the rig's frame (m)
var felt := Vector2(0.0, G)        # the deck's push, per kg, in the rig's frame
var spin_change := 0.0             # rad/s/s: how fast the frame's turning is changing
var _pose := Vector3.ZERO          # the rig's frame: x, y, angle
var _last_pose := Vector3.INF
var _last_tick := -1
var _speed := Vector2.ZERO         # of `mount`, m/s, world
var _turning := 0.0
var _samples := 0
var _owed := 0.0                   # seconds not yet stepped


## The rig's frame is here now: x, y (m) and its angle (radians, y up), as the physics has it.
func carrier_at(pose: Vector3) -> void:
	_pose = pose
	if pose == _last_pose:
		return
	var tick := Engine.get_physics_frames()
	var ticks := maxi(tick - _last_tick, 1)
	var dt := float(ticks) / Engine.physics_ticks_per_second
	var at := Vector2(pose.x, pose.y) + mount.rotated(pose.z)
	if _samples > 0:
		var was := Vector2(_last_pose.x, _last_pose.y) + mount.rotated(_last_pose.z)
		var speed := (at - was) / dt
		var turning := angle_difference(_last_pose.z, pose.z) / dt
		if speed.length() > JUMP:   # set down somewhere new, or carried a long way at once: nothing felt
			_samples = 0
		else:
			if _samples > 1:
				var change := ((speed - _speed) / dt).limit_length(MOST_FELT)
				var now := (change + Vector2(0.0, G)).rotated(-pose.z)
				var share := clampf(dt / SMOOTH, 0.0, 1.0)
				felt = felt.lerp(now, share)
				spin_change = lerpf(spin_change, clampf((turning - _turning) / dt, -40.0, 40.0), share)
			_speed = speed
			_turning = turning
			_samples = mini(_samples + 1, 2)
	else:
		_samples = 1
	_last_pose = pose
	_last_tick = tick


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	felt = felt.lerp(Vector2(0.0, G).rotated(-_pose.z), clampf(delta / 0.5, 0.0, 1.0)) if _last_tick >= 0 and Engine.get_physics_frames() - _last_tick > 6 else felt   # the rig has stood still a while: what is felt settles
	_owed = minf(_owed + delta, 0.1)
	while _owed >= STEP:
		_owed -= STEP
		_step(STEP)
	_shown()


## One step of its own movement (seconds).
func _step(_dt: float) -> void:
	pass


## Draw it as it now stands.
func _shown() -> void:
	pass
