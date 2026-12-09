class_name RagdollView
extends Node2D
## The picture of the driver gone limp: each bone drawn as a rounded limb in the colours of the driver's
## own clothes (brown jacket, khaki trousers, boots, the air tank on the back), far limbs behind and
## shaded, near limbs in front.

const OUTLINE := Color("2e2218")
const JACKET := Color("6b5039")
const SLEEVE := Color("57412e")
const TROUSERS := Color("a89a70")
const BOOT := Color("443426")
const SKIN := Color("d7976e")
const HAIR := Color("3c2d21")
const TANK := Color("8a9296")
const COLLAR := Color("bf4a2f")
const FAR := 0.62          # how much of its light a far limb keeps
const EDGE := 0.018        # metres of dark outline about each piece
## metres across each piece
const ARM := 0.10
const FOREARM := 0.085
const THIGH := 0.15
const SHIN := 0.12
const BODY := 0.32
const TANK_SIZE := Vector2(0.40, 0.16)   # along the back, and how far it stands off it

var _body: Ragdoll
var _space: ViewSpace


func show_ragdoll(body: Ragdoll, space: ViewSpace) -> void:
	_body = body
	_space = space
	visible = true
	queue_redraw()


func _draw() -> void:
	if _body == null or _body.at.is_empty():
		return
	var p := _body.at
	var f := _body.facing
	var spine := p[Ragdoll.HIP] - p[Ragdoll.SHOULDER]
	var front := Vector2(-spine.y, spine.x).normalized() * f   # the way the chest faces, in the world (y up)
	# far side, shaded
	_limb(p[Ragdoll.SHOULDER], p[Ragdoll.ELBOW_FAR], ARM, SLEEVE.darkened(1.0 - FAR))
	_limb(p[Ragdoll.ELBOW_FAR], p[Ragdoll.HAND_FAR], FOREARM, SLEEVE.darkened(1.0 - FAR))
	_dot(p[Ragdoll.HAND_FAR], 0.05, SKIN.darkened(1.0 - FAR))
	_limb(p[Ragdoll.HIP], p[Ragdoll.KNEE_FAR], THIGH, TROUSERS.darkened(1.0 - FAR))
	_limb(p[Ragdoll.KNEE_FAR], p[Ragdoll.FOOT_FAR], SHIN, TROUSERS.darkened(1.0 - FAR))
	_boot(p[Ragdoll.KNEE_FAR], p[Ragdoll.FOOT_FAR], front, BOOT.darkened(1.0 - FAR))
	# the tank on the back, then the body
	var back_mid := p[Ragdoll.SHOULDER].lerp(p[Ragdoll.HIP], 0.4) - front * (BODY * 0.5 + TANK_SIZE.y * 0.4)
	var along := -spine.normalized()
	_limb(back_mid - along * TANK_SIZE.x * 0.5, back_mid + along * TANK_SIZE.x * 0.5, TANK_SIZE.y, TANK)
	_limb(p[Ragdoll.SHOULDER], p[Ragdoll.HIP], BODY, JACKET)
	_limb(p[Ragdoll.HIP] + along * 0.04, p[Ragdoll.HIP] - along * 0.02, BODY * 0.96, TROUSERS)   # the seat of the trousers
	# the head: face to the front, hair over the top and back
	var head := p[Ragdoll.HEAD]
	var up := (head - p[Ragdoll.SHOULDER]).normalized()
	var head_front := Vector2(up.y, -up.x) * f
	_limb(p[Ragdoll.SHOULDER], head - up * 0.06, 0.09, SKIN)   # neck
	_dot(p[Ragdoll.SHOULDER] + up * 0.02, 0.07, COLLAR)
	_dot(head, 0.105, SKIN)
	_dot(head - head_front * 0.025 + up * 0.03, 0.09, HAIR, false)
	_dot(head + head_front * 0.1 - up * 0.01, 0.025, SKIN, false)   # nose
	# near side
	_limb(p[Ragdoll.HIP], p[Ragdoll.KNEE], THIGH, TROUSERS)
	_limb(p[Ragdoll.KNEE], p[Ragdoll.FOOT], SHIN, TROUSERS)
	_boot(p[Ragdoll.KNEE], p[Ragdoll.FOOT], front, BOOT)
	_limb(p[Ragdoll.SHOULDER], p[Ragdoll.ELBOW], ARM, SLEEVE)
	_limb(p[Ragdoll.ELBOW], p[Ragdoll.HAND], FOREARM, SLEEVE)
	_dot(p[Ragdoll.HAND], 0.05, SKIN)


# A rounded piece from a to b (world metres), `wide` metres across, with a dark edge.
func _limb(a: Vector2, b: Vector2, wide: float, colour: Color) -> void:
	var pa := _space.point(a.x, a.y) - position
	var pb := _space.point(b.x, b.y) - position
	var px := ViewSpace.PIXELS_PER_METRE
	draw_line(pa, pb, OUTLINE, (wide + 2.0 * EDGE) * px)
	draw_circle(pa, (wide * 0.5 + EDGE) * px, OUTLINE)
	draw_circle(pb, (wide * 0.5 + EDGE) * px, OUTLINE)
	draw_line(pa, pb, colour, wide * px)
	draw_circle(pa, wide * 0.5 * px, colour)
	draw_circle(pb, wide * 0.5 * px, colour)


func _dot(at: Vector2, radius: float, colour: Color, edged := true) -> void:
	var pa := _space.point(at.x, at.y) - position
	var px := ViewSpace.PIXELS_PER_METRE
	if edged:
		draw_circle(pa, (radius + EDGE) * px, OUTLINE)
	draw_circle(pa, radius * px, colour)


# A boot at the foot, its toe to the front of the shin.
func _boot(knee: Vector2, foot: Vector2, front: Vector2, colour: Color) -> void:
	var shin := (foot - knee).normalized()
	var toe_way := (front - shin * front.dot(shin)).normalized()
	if toe_way.length_squared() < 0.5:
		toe_way = front
	_limb(foot - shin * 0.06 - toe_way * 0.03, foot + toe_way * 0.13, 0.10, colour)
