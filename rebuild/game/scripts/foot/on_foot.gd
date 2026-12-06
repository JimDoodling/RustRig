class_name OnFoot
extends Node2D
## The player out of the rig, on foot. Moves the person by the player's keys, works their hands by the
## mouse, and shows them. While nobody is out, there is nothing here to see.

const MARK := Color(1.0, 1.0, 1.0, 0.55)
const CLOD := 0.07   # metres: how big a thrown shovelful is drawn

var walker := Walker.new()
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


func setup(ground: FrontGround, space: ViewSpace, soils: SoilTable) -> void:
	_ground = ground
	_space = space
	hands = Digger.new(ground.diggings, soils)
	for look in soils.looks:
		_soil_colours.append(Color(String(look["light"])).lerp(Color(String(look["dark"])), 0.4))
	FootInput.set_up()
	visible = false


## The person steps down onto the ground at x.
func step_out(x: float) -> void:
	walker.stand_at(_ground, x)
	out = true
	visible = true
	view.show_walker(walker, _space, 0.0, hands)


func get_in() -> void:
	out = false
	visible = false
	digging = false
	shovelling = false


## Call once per physics tick while the person is out.
func walk(delta: float) -> void:
	var wish := FootInput.wish()
	walker.step(_ground, delta, wish, FootInput.jog(), FootInput.jump(), FootInput.climb())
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
	if out and aim_with_mouse and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			digging = event.pressed
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			shovelling = event.pressed


func _process(delta: float) -> void:
	if out:
		view.show_walker(walker, _space, delta, hands)
		queue_redraw()


# The marks of the hands: the face of earth pointed at (filling as it is broken), where a shovelful will
# land, and the shovelfuls in the air.
func _draw() -> void:
	if not out:
		return
	var side := Diggings.CELL * ViewSpace.PIXELS_PER_METRE
	if hands.load >= 0:
		draw_rect(_cell_rect(hands.gap, side), MARK, false, 2.0)
		draw_circle(_space.point(walker.x + walker.facing * 0.45, walker.y + 1.0), CLOD * ViewSpace.PIXELS_PER_METRE, _soil_colours[hands.load & Diggings.SOIL])
	elif hands.has_face:
		var rect := _cell_rect(hands.face, side)
		draw_rect(rect, MARK, false, 2.0)
		if hands.breaking:
			draw_rect(Rect2(rect.position + Vector2(0.0, side * (1.0 - hands.done)), Vector2(side, side * hands.done)), Color(MARK, 0.3))
	for clod in hands.thrown:
		var gone := Digger.flight(clod)
		draw_circle(_space.point(clod["x"] + gone.x, clod["y"] + gone.y), CLOD * ViewSpace.PIXELS_PER_METRE, _soil_colours[clod["dirt"] & Diggings.SOIL])


func _cell_rect(cell: Vector2i, side: float) -> Rect2:
	return Rect2(_space.point(cell.x * Diggings.CELL, (cell.y + 1) * Diggings.CELL), Vector2(side, side))
