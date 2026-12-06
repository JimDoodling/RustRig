class_name WalkerView
extends Sprite2D
## The picture of the person on foot: the right frame for what they are doing, standing on their feet.
## Legs move with the ground covered, so feet never slide.

const ART := "res://art/driver/"
const PX_PER_M := 106.67            # the frames were drawn at this size for a person 1.75 m tall
const FEET := Vector2(128.0, 234.67) # the pixel between the feet in every frame
const FRAMES := { "idle": 8, "walk": 8, "run": 8, "air": 5, "land": 3, "climb": 8, "pick": 20 }
const STRIDE := { "walk": 1.5, "run": 2.4 }  # metres covered in one turn of the frames (two steps)
const CLIMB_STRIDE := 0.6           # metres climbed in one turn of the climbing frames (two rungs)
const SWING_TIME := 0.8             # seconds for one swing of the tool
const LIFT := 0.65                  # share of a swing spent lifting it
const IDLE_RATE := 6.0              # frames a second, standing
const LAND_TIME := 0.25             # seconds the landing frames take
const RUNS_ABOVE := 2.2             # m/s: faster than this is drawn as a run
const STILL_BELOW := 0.1            # m/s
const AIR_RISE := 3.0               # m/s up or down at which the first or last air frame shows

var _frames: Dictionary[String, Array] = {}
var _standing_for := 0.0
var _swinging_for := 0.0


func _ready() -> void:
	centered = false
	offset = -FEET
	scale = Vector2.ONE * ViewSpace.PIXELS_PER_METRE / PX_PER_M
	for state: String in FRAMES:
		var textures: Array[Texture2D] = []
		for i in FRAMES[state]:
			textures.append(load("%s%s_%d.png" % [ART, state, i]))
		_frames[state] = textures


func show_walker(walker: Walker, space: ViewSpace, delta: float, hands: Digger) -> void:
	position = space.point(walker.x, walker.y)
	flip_h = walker.facing < 0.0
	_standing_for += delta
	_swinging_for = _swinging_for + delta if hands.breaking else 0.0
	var pace := absf(walker.speed)
	if walker.climbing:
		_show("climb", posmod(int(walker.y / CLIMB_STRIDE * 8.0), 8))
	elif hands.breaking and walker.on_floor and pace < STILL_BELOW:
		# the tool goes up and back for most of a swing, and comes down fast
		var swing := fmod(_swinging_for, SWING_TIME) / SWING_TIME
		_show("pick", mini(int(swing / LIFT * 20.0), 19) if swing < LIFT else 19 - mini(int((swing - LIFT) / (1.0 - LIFT) * 20.0), 19))
	elif not walker.on_floor:
		_show("air", clampi(roundi((1.0 - walker.rise / AIR_RISE) * 2.0), 0, 4))
	elif walker.landed_ago < LAND_TIME and pace < RUNS_ABOVE:
		_show("land", mini(int(walker.landed_ago / LAND_TIME * 3.0), 2))
	elif pace < STILL_BELOW:
		_show("idle", int(_standing_for * IDLE_RATE) % 8)
	else:
		var state := "run" if pace > RUNS_ABOVE else "walk"
		_show(state, int(walker.walked / STRIDE[state] * 8.0) % 8)


func _show(state: String, frame: int) -> void:
	texture = _frames[state][frame]
