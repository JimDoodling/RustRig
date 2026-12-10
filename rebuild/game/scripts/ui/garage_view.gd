class_name GarageView
extends Control
## The garage's window on the rig: shows it standing as drawn, lets the mouse wheel zoom and a right or
## middle drag move the view, and says what the left button does, in rig metres. It changes nothing itself.

signal pressed(at: Vector2)
signal dragged(at: Vector2)
signal released(at: Vector2)
signal hovered(at: Vector2)
signal cancelled  # a right-click that was not a drag

const WALL := Color("2b2621")   # a workshop wall: warm, dark, out of the way
const FLOOR := Color("1c1815")
const INK := Color(0.93, 0.9, 0.84, 0.4)
const CLOSEST := 700.0   # pixels per metre
const FURTHEST := 40.0
const CLICK_SLACK := 5.0  # pixels the mouse can wander and it is still a click
const EDGE := 20.0

var pixels_per_metre := 150.0
var _clear_left := 0.0  # pixels at the left that a panel covers
var _world := Node2D.new()
var _rig_view := RigView.new()
var _trailer_views: Array[RigView] = []   # the rigs towed in a row, each on the hitch of the one in front
var _space := ViewSpace.new()
var _carried := Node2D.new()  # the pictures of a part being carried on the mouse
var _floor := 0.0       # height, in the rig's frame, of the ground it stands on
var _left_down := false
var _pan_button := MOUSE_BUTTON_NONE
var _pan_moved := 0.0
var _font: Font = ThemeDB.fallback_font


func _init() -> void:
	clip_contents = true
	add_child(_world)
	_world.add_child(_rig_view)
	_carried.z_index = 100  # over the panels too: a part picked from a list is seen all the way to the rig
	_carried.modulate = Color(1.0, 1.0, 1.0, 0.85)
	_world.add_child(_carried)


## Redraw the rig after it has changed.
func show_rig(model: RigModel) -> void:
	_rig_view.setup(model, _space)
	_rig_view.show_bodies(RigPhysics.design_pose(model))
	var lowest := INF
	for i in model.stations.size():
		lowest = minf(lowest, model.stations[i]["hub"].y - model.tyre_of(i)["radius"])
	for point in RigTrack.loop(model):   # a crawler stands on its track
		lowest = minf(lowest, point.y)
	if lowest == INF:
		for key in model.nodes:
			lowest = minf(lowest, model.nodes[key].y - model.tube_radius())
	_floor = 0.0 if lowest == INF else lowest
	var row := RigHitch.train(model)
	var poses := RigHitch.train_poses(model, _floor)
	while _trailer_views.size() < row.size():
		var view := RigView.new()
		_world.add_child(view)
		_world.move_child(view, _rig_view.get_index())   # behind the rig
		_trailer_views.append(view)
	for k in _trailer_views.size():
		_trailer_views[k].visible = k < row.size()
		if k >= row.size():
			continue
		_trailer_views[k].setup(row[k]["rig"], _space)
		_trailer_views[k].seat_driver(false)
		_trailer_views[k].show_bodies(poses[k])
		var front := PackedFloat64Array([0.0, 0.0, 0.0]) if k == 0 else poses[k - 1]
		_trailer_views[k].aim_towbars(Vector2(front[0], front[1]) + (row[k]["hitch"]["at"] as Vector2).rotated(front[2]), poses[k])
		_trailer_views[k].stow_jockey(true)   # on the ball, its jockey wheel is swung up
	queue_redraw()


## Put the whole rig in view, clear of a panel `clear_left` pixels wide on the left, `clear_right` on the
## right and `clear_top` along the top.
func look_at_rig(model: RigModel, clear_left: float, clear_right := 0.0, clear_top := 0.0) -> void:
	_clear_left = clear_left
	var box := Rect2(-2.5, -0.6, 5.0, 2.6)  # an empty garage shows about a car's worth of room
	var first := true
	for key in model.nodes:
		box = Rect2(model.nodes[key], Vector2.ZERO) if first else box.expand(model.nodes[key])
		first = false
	for i in model.stations.size():
		var hub: Vector2 = model.stations[i]["hub"]
		var radius: Vector2 = Vector2.ONE * model.tyre_of(i)["radius"]
		box = Rect2(hub - radius, radius * 2.0) if first else box.expand(hub - radius).expand(hub + radius)
		first = false
	var row := RigHitch.train(model)   # and the trailers behind it
	var poses := RigHitch.train_poses(model, _floor)
	for k in row.size():
		var towed: RigModel = row[k]["rig"]
		var outline := CarriedRig.outline(towed)
		var at := Vector2(poses[k][0], poses[k][1])
		var back := at + (Vector2(outline.position.x, 0.0) - RigHitch.coupling(towed)).rotated(poses[k][2])
		box = box.expand(Vector2(back.x, box.position.y))
	var room := _size() - Vector2(clear_left + clear_right, clear_top)
	pixels_per_metre = clampf(minf(room.x / (box.size.x + 2.0), room.y / (box.size.y + 2.0)), FURTHEST, 220.0)
	var centre := box.get_center()
	_world.position = Vector2(clear_left + room.x / 2.0, clear_top + room.y / 2.0) - Vector2(centre.x, -centre.y) * pixels_per_metre
	_apply()


## Show a part on the mouse: its pieces as RigModel.pieces() lists them for a part at (0, 0). An empty
## list puts it down.
func carry(pieces: Array[Dictionary]) -> void:
	for child in _carried.get_children():
		_carried.remove_child(child)
		child.queue_free()
	for piece in pieces:
		var picture := PartArt.of(piece)
		if picture != null:
			_carried.add_child(picture)


## Where the carried part is, in rig metres.
func carry_at(at: Vector2) -> void:
	_carried.position = ViewSpace.local(at)


## Where the mouse is, in rig metres.
func pointer() -> Vector2:
	return to_metres(get_local_mouse_position())


func to_screen(metres: Vector2) -> Vector2:
	return _world.position + Vector2(metres.x, -metres.y) * pixels_per_metre


func to_metres(screen: Vector2) -> Vector2:
	var offset := (screen - _world.position) / pixels_per_metre
	return Vector2(offset.x, -offset.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_left_down = event.pressed
				(pressed if event.pressed else released).emit(to_metres(event.position))
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				if event.pressed:
					_pan_button = event.button_index
					_pan_moved = 0.0
				elif _pan_button == event.button_index:
					_pan_button = MOUSE_BUTTON_NONE
					if event.button_index == MOUSE_BUTTON_RIGHT and _pan_moved <= CLICK_SLACK:
						cancelled.emit()
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_zoom(1.15, event.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_zoom(1.0 / 1.15, event.position)
	elif event is InputEventMouseMotion:
		if _pan_button != MOUSE_BUTTON_NONE:
			_pan_moved += event.relative.length()
			if _pan_moved > CLICK_SLACK:
				_world.position += event.relative
				_apply()
		elif _left_down:
			dragged.emit(to_metres(event.position))
		else:
			hovered.emit(to_metres(event.position))


func _zoom(by: float, about: Vector2) -> void:
	var under := to_metres(about)
	pixels_per_metre = clampf(pixels_per_metre * by, FURTHEST, CLOSEST)
	_world.position = about - Vector2(under.x, -under.y) * pixels_per_metre
	_apply()


func _apply() -> void:
	_world.scale = Vector2.ONE * pixels_per_metre / ViewSpace.PIXELS_PER_METRE
	queue_redraw()
	for child in get_children():
		if child is Control:
			child.queue_redraw()


func _draw() -> void:
	var area := _size()
	var ground := clampf(to_screen(Vector2(0.0, _floor)).y, 0.0, area.y)
	draw_rect(Rect2(Vector2.ZERO, Vector2(area.x, ground)), WALL)
	draw_rect(Rect2(0.0, ground, area.x, area.y - ground), FLOOR)
	draw_line(Vector2(0.0, ground), Vector2(area.x, ground), INK, 1.5)
	# a one metre rule, so sizes can be judged without a grid
	var from := Vector2(area.x - EDGE - pixels_per_metre, area.y - EDGE - 6.0)
	draw_line(from, from + Vector2(pixels_per_metre, 0.0), INK, 2.0)
	for end: float in [0.0, pixels_per_metre]:
		draw_line(from + Vector2(end, -6.0), from + Vector2(end, 6.0), INK, 2.0)
	draw_string(_font, from + Vector2(0.0, -10.0), "1 m", HORIZONTAL_ALIGNMENT_CENTER, pixels_per_metre, 14, INK)


func _size() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size
