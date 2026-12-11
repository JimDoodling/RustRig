class_name OnFoot
extends Node2D
## The player out of the rig, on foot. Moves the person by the player's keys, works their hands by the
## mouse, and shows them. While nobody is out, there is nothing here to see. A person thrown from the rig, or
## who drops further than legs can take, goes limp (a ragdoll) until they come to rest, then gets up.

signal got_up   # a limp body has come to rest and the person is on their feet again

const MARK := Color(1.0, 1.0, 1.0, 0.55)
const CLOD := 0.07   # metres: how big a thrown shovelful is drawn
const FALL_LIMP := 7.0   # m/s: landing faster than this (a drop of about 2.5 m) knocks the person off their feet

var walker := Walker.new()
var body := Ragdoll.new()
var limp := false            # the person is a ragdoll: thrown, or fallen, and not yet up
var hands: Digger
var out := false
var aim_with_mouse := true   # tests point and work the hands themselves
var aim_x := 0.0             # where the player points, in the world
var aim_y := 0.0
var digging := false         # left button: break ground
var shovelling := false      # right button: lift loose dirt, and throw it on letting go
var _ground: FrontGround
var _space: ViewSpace
var _soil_colours: Array[Color] = []
var _mouse_at := Vector2.ZERO   # where the mouse is on the screen

@onready var view: WalkerView = $Person
var limp_view := RagdollView.new()


func setup(ground: FrontGround, space: ViewSpace, soils: SoilTable) -> void:
	_ground = ground
	_space = space
	hands = Digger.new(ground.diggings, soils)
	for look in soils.looks:
		_soil_colours.append(Color(String(look["light"])).lerp(Color(String(look["dark"])), 0.4))
	FootInput.set_up()
	if limp_view.get_parent() == null:
		add_child(limp_view)
	limp_view.visible = false
	visible = false


## The person steps down onto the ground at x, drawn `size` times a 1.75 m person (the size the rig's seat has them).
func step_out(x: float, size := 1.0) -> void:
	view.grown = size
	walker.stand_at(_ground, x)
	out = true
	limp = false
	visible = true
	view.visible = true
	limp_view.visible = false
	view.show_walker(walker, _space, 0.0, hands)


## The person goes limp in a pose (Ragdoll.standing or SeatedBody.pose, for a person `size` times 1.75 m) set at
## `origin`, turned by `angle` and facing `faces`, each part keeping the speed `speed_of` gives for where it is
## (see Ragdoll.go_limp).
func go_limp(pose: Array[Vector2], origin: Vector2, angle: float, faces: float, speed_of: Callable, delta: float, size := 1.0) -> void:
	body.go_limp(pose, origin, angle, faces, speed_of, delta, size)
	out = true
	limp = true
	visible = true
	digging = false
	shovelling = false
	view.visible = false
	_follow_body()
	limp_view.show_ragdoll(body, _space)


func get_in() -> void:
	out = false
	limp = false
	visible = false
	digging = false
	shovelling = false


## Call once per physics tick while the person is out.
func walk(delta: float) -> void:
	if limp:
		body.step(_ground, delta)
		_follow_body()
		if body.at_rest():
			_get_up()
		return
	var wish := FootInput.wish()
	var falling := walker.rise if not walker.on_floor and not walker.climbing else 0.0
	walker.step(_ground, delta, wish, FootInput.jog(), FootInput.jump(), FootInput.climb())
	if walker.on_floor and walker.landed_ago == 0.0 and falling < -FALL_LIMP:
		# legs cannot take a drop like that: down they go, still moving as they were
		var moving := Vector2(walker.speed, falling)
		go_limp(Ragdoll.standing(), Vector2(walker.x, walker.y + 0.05), 0.0, walker.facing, func(_at: Vector2) -> Vector2: return moving, delta, view.grown)
		return
	if aim_with_mouse:
		# the view moves under a mouse that is resting, so where it points is worked out afresh each time
		var mouse := get_viewport().get_canvas_transform().affine_inverse() * _mouse_at
		aim_x = _space.x_at(mouse)
		aim_y = _space.y_at(mouse)
	hands.step(walker.x, walker.y, aim_x, aim_y, digging, shovelling, delta)
	if wish == 0.0 and (hands.breaking or hands.load >= 0):
		walker.facing = 1.0 if aim_x >= walker.x else -1.0   # they face their work


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse_at = event.position


func _unhandled_input(event: InputEvent) -> void:
	if out and not limp and aim_with_mouse and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			digging = event.pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			shovelling = event.pressed


# The person comes to their feet where the body lies.
func _get_up() -> void:
	walker.stand_at(_ground, body.stands_at())
	walker.facing = body.facing
	limp = false
	view.visible = true
	limp_view.visible = false
	got_up.emit()


# While limp, the person is where their hips are (the camera, the reach to the seat and to jobs go by it).
func _follow_body() -> void:
	var hips := body.hips()
	walker.x = hips.x
	walker.y = hips.y - 0.5
	walker.speed = 0.0
	walker.rise = 0.0


func _process(delta: float) -> void:
	if out and limp:
		limp_view.show_ragdoll(body, _space)
		queue_redraw()
	elif out:
		view.show_walker(walker, _space, delta, hands)
		queue_redraw()


# The marks of the hands: the face of earth pointed at (filling as it is broken), where a shovelful will
# land, and the shovelfuls in the air.
func _draw() -> void:
	if not out or limp:
		return
	var side := Diggings.CELL * ViewSpace.PIXELS_PER_METRE
	if hands.load >= 0:
		draw_rect(_cell_rect(hands.gap, side), MARK, false, 2.0)
		draw_circle(_space.point(walker.x + walker.facing * view.blade.x, walker.y + view.blade.y + CLOD * 0.6), CLOD * ViewSpace.PIXELS_PER_METRE, _soil_colours[hands.load])
	elif hands.has_face:
		var rect := _cell_rect(hands.face, side)
		draw_rect(rect, MARK, false, 2.0)
		if hands.breaking:
			draw_rect(Rect2(rect.position + Vector2(0.0, side * (1.0 - hands.done)), Vector2(side, side * hands.done)), Color(MARK, 0.3))
	for clod in hands.thrown:
		var gone := Digger.flight(clod)
		draw_circle(_space.point(clod["x"] + gone.x, clod["y"] + gone.y), CLOD * ViewSpace.PIXELS_PER_METRE, _soil_colours[clod["soil"]])


func _cell_rect(cell: Vector2i, side: float) -> Rect2:
	return Rect2(_space.point(cell.x * Diggings.CELL, (cell.y + 1) * Diggings.CELL), Vector2(side, side))
