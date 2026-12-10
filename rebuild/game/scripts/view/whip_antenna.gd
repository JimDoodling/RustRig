class_name WhipAntenna
extends Sway
## A whip antenna: a long thin fibreglass rod on a spring base, with a pennant at its tip. It bends back as
## the rig pulls away, whips forward as it brakes, and rings on after a bump. The rod is a chain of points
## that keep their spacing and try to lie straight on from each other (stiffer at the foot), moved by what
## the rig's frame does (Sway). Drawn only.

const POINTS := 14
const BASE_TALL := 0.12          # m: the spring base and its clamp
const ROD_WIDE := Vector2(0.016, 0.006)   # m: at the foot, at the tip
const RING_HZ := 1.4             # how fast a 2.4 m whip swings to and fro; a shorter one faster
const RINGS := 0.1              # its damping, of critical: it rings on after a bump
const GIVES := 0.045             # rad of bend at the tip for each m/s/s pushed across it, for a 2.4 m whip
const MOST_BEND := 0.9           # rad at the tip, laid right over
const FLAG := Vector2(0.34, 0.2)    # m: the pennant, out and down
const ROD := Color("1b1b1d")
const BASE := Color("3a3a3e")
const SPRING := Color("8b8d91")
const PENNANT := Color("f26a1b")

var long := 1.8                  # m of rod
var bend := 0.0                  # rad: the angle of the rod's tip from upright, toward the rig's nose (+) or tail (-)
var _bending := 0.0              # rad/s
var _rate := TAU * RING_HZ
var _gives := GIVES
var _at := PackedVector2Array()  # the rod's points as drawn, rig frame, from the top of the base up
var _flap := 0.0


func setup(at: Vector2, rod_long: float) -> void:
	mount = at
	long = rod_long
	position = ViewSpace.local(at)
	_rate = TAU * RING_HZ * sqrt(2.4 / long)
	_gives = GIVES * pow(long / 2.4, 2.0)   # a shorter rod is stiffer
	_lay()


## How far the tip stands off from straight up over the base, in the rig's frame (m).
func tip_off() -> Vector2:
	return _at[POINTS - 1] - (mount + Vector2(0.0, BASE_TALL + long))


# A whip bends as a rod held at its foot: its tip goes over most. One way of swinging, with the push
# across the rod (the deck's push, the other way, and the frame's turning sped up or slowed) bending it.
func _step(dt: float) -> void:
	var pushed := -felt.x + spin_change * (BASE_TALL + 0.6 * long)   # along the rig, toward its nose (its weight hardly bends it)
	var change := -_rate * _rate * bend - 2.0 * RINGS * _rate * _bending + _gives * _rate * _rate * pushed * cos(bend)
	_bending += change * dt
	bend += _bending * dt
	if absf(bend) > MOST_BEND:
		bend = signf(bend) * MOST_BEND
		_bending = 0.0
	_flap += dt


# Lay the rod's points out along its bend: the slope at a share u of the way up goes as 3u - 1.5u² of the
# tip's (a rod held at its foot and pushed along its length).
func _lay() -> void:
	_at.resize(POINTS)
	var piece := long / float(POINTS - 1)
	var point := mount + Vector2(0.0, BASE_TALL)
	_at[0] = point
	for i in range(1, POINTS):
		var u := (i - 0.5) / float(POINTS - 1)
		var lean := bend * (2.0 * u - u * u) / 1.0
		point += Vector2(sin(lean), cos(lean)) * piece
		_at[i] = point


func _shown() -> void:
	_lay()
	queue_redraw()


func _draw() -> void:
	if _at.is_empty():
		return
	var px := ViewSpace.PIXELS_PER_METRE
	# the spring base on its clamp
	draw_rect(Rect2(ViewSpace.local(Vector2(-0.035, 0.03)), Vector2(0.07, 0.03) * px), BASE)
	for k in 4:
		var y := 0.035 + k * 0.022
		draw_line(ViewSpace.local(Vector2(-0.018, y)), ViewSpace.local(Vector2(0.018, y + 0.011)), SPRING, maxf(1.5, 0.008 * px))
	var points := PackedVector2Array()
	for point in _at:
		points.append(ViewSpace.local(point - mount))
	for i in range(1, points.size()):
		var wide := lerpf(ROD_WIDE.x, ROD_WIDE.y, i / float(points.size() - 1)) * px
		draw_line(points[i - 1], points[i], ROD, maxf(1.0, wide), true)
	# the pennant: along the top of the rod, streaming back from the way the rig goes, and flapping
	var top := _at[POINTS - 1] - mount
	var below := _at[POINTS - 3] - mount
	var along := (top - below).normalized()
	var back := -signf(_speed_x()) if absf(_speed_x()) > 0.5 else -1.0
	var out := along.orthogonal() * (1.0 if along.orthogonal().x * back > 0.0 else -1.0)
	var flutter := 0.03 * sin(_flap * 9.0) * clampf(absf(_speed_x()) / 8.0, 0.2, 1.0)
	var flag := PackedVector2Array([ViewSpace.local(top), ViewSpace.local(top - along * FLAG.y),
			ViewSpace.local(top - along * (0.5 * FLAG.y + flutter) + out * FLAG.x)])
	draw_colored_polygon(flag, PENNANT)


# How fast the rig goes along its own length, m/s.
func _speed_x() -> float:
	return _speed.rotated(-_pose.z).x
