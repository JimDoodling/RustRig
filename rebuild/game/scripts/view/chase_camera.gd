class_name ChaseCamera
extends Camera2D
## Follows the rig: looks ahead of it in the direction it is going, pulls back a little with speed,
## and lets the mouse wheel choose how much ground is in view.

const LOOK_AHEAD_SECONDS := 0.45
const LOOK_AHEAD_MAX := 5.0       # metres
const RISE := 1.2                 # metres the camera looks above the rig, so there is sky over it
const MIN_VIEW := 3.0             # metres of world from top to bottom of the screen
const MAX_VIEW := 40.0
const PULL_BACK_MOST := 4.0       # metres more in view at speed
const KEEP_UNDER := 3.0           # metres under the rig's middle kept on screen however far in the view is and
                                  # however high the camera is set: the wheels and the ground they stand on (Jim's
                                  # F2 of 2026-12-11, zoomed in to 10 m with the camera 4 m up: the ground had gone)
const GLIDE := 3.0                # how briskly the view eases when told to glide (per second)

var view_height := 10.0
var rise := RISE   # metres the view is centred above the rig: the player's "Camera height" (Settings, Interface)
var _space: ViewSpace
var _x := 0.0
var _y := 0.0
var _ahead := 0.0
var _pull_back := 0.0
var _started := false
var _glide_to := 0.0  # metres of view being eased to; 0 when the view is where the player put it


func setup(space: ViewSpace) -> void:
	_space = space


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			view_height = maxf(MIN_VIEW, view_height / 1.12)
			_glide_to = 0.0
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			view_height = minf(MAX_VIEW, view_height * 1.12)
			_glide_to = 0.0


## Ease the view in or out until it shows this many metres top to bottom. The wheel takes over at any time.
func glide_to(metres: float) -> void:
	_glide_to = clampf(metres, MIN_VIEW, MAX_VIEW)


## Call every frame with where the rig is (metres) and how fast it is going (m/s, forward positive).
func track(x: float, y: float, speed: float, delta: float) -> void:
	if not _started:
		_x = x
		_y = y
		_started = true
	if _glide_to > 0.0:
		view_height = lerpf(view_height, _glide_to, 1.0 - exp(-GLIDE * delta))
		if absf(view_height - _glide_to) < 0.01:
			view_height = _glide_to
			_glide_to = 0.0
	_ahead = lerpf(_ahead, clampf(speed * LOOK_AHEAD_SECONDS, -LOOK_AHEAD_MAX, LOOK_AHEAD_MAX), 1.0 - exp(-2.0 * delta))
	_pull_back = lerpf(_pull_back, minf(absf(speed) * 0.12, PULL_BACK_MOST), 1.0 - exp(-1.5 * delta))
	_x = x  # never lags along the road: the rig stays put on screen and the look-ahead does the easing
	_y = lerpf(_y, y, 1.0 - exp(-6.0 * delta))
	position = _space.point(_x + _ahead, centre_y())
	var pixels := (view_height + _pull_back) * ViewSpace.PIXELS_PER_METRE
	zoom = Vector2.ONE * get_viewport_rect().size.y / pixels


## Where the middle of the screen is on the drive, in metres.
func centre_x() -> float:
	return _x + _ahead


func centre_y() -> float:
	return _y + minf(rise, 0.5 * view_metres() - KEEP_UNDER)


## Metres of the drive the screen shows from top to bottom.
func view_metres() -> float:
	return view_height + _pull_back


## Forget the easing, for when the rig is put somewhere else.
func snap() -> void:
	_started = false
	_ahead = 0.0
