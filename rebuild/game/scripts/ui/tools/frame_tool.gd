class_name FrameTool
extends GarageTool
## Welds the frame: points wherever they are clicked and tubes between them. Nothing snaps to a grid; a
## click on a point or a tube that is already there welds onto it.

var _from: Variant = null       # where the tube being welded starts (a Vector2), or null
var _grabbed := ""              # the point being dragged
var _grab_offset := Vector2.ZERO
var _press_at := Vector2.ZERO
var _moved := false
var _pointer := Vector2.ZERO


func title() -> String:
	return "Frame"


func hint() -> String:
	return "Click to put a point down, click again and a tube is welded between them. Click a point or a tube to weld onto it. Drag a point to move it. Right-click ends the run. Delete removes the point or tube under the mouse."


func press(at: Vector2) -> void:
	_pointer = at
	var model := garage.model
	if _from == null:
		var node := model.node_near(at, garage.reach())
		if node != "":
			_grabbed = node
			_grab_offset = model.nodes[node] - at
			_press_at = at
			_moved = false
		else:
			_from = _spot(at)
		garage.redraw()
		return
	var to := _spot(at)
	if to.distance_to(_from) < RigModel.SHORTEST_TUBE:
		garage.say("Too short to be a tube.")
		return
	garage.remember()
	var a := _node_at(_from)
	var b := _node_at(to)
	if not model.add_tube(a, b):
		garage.say("There is a tube there already.")
	_from = model.nodes[b]
	garage.changed()


func drag(at: Vector2) -> void:
	_pointer = at
	if _grabbed == "":
		return
	if not _moved:
		if at.distance_to(_press_at) < garage.reach() * 0.3:
			return
		_moved = true
		garage.remember()
	garage.model.move_node(_grabbed, at + _grab_offset)
	garage.changed()


func release(_at: Vector2) -> void:
	if _grabbed != "" and not _moved:
		_from = garage.model.nodes[_grabbed]  # a click on a point: the next tube starts here
	_grabbed = ""
	garage.redraw()


func hover(at: Vector2) -> void:
	_pointer = at
	garage.redraw()


func busy() -> bool:
	return _from != null


func cancel() -> void:
	_from = null
	garage.redraw()


func delete() -> void:
	var model := garage.model
	var node := model.node_near(_pointer, garage.reach())
	var on := model.nearest_on_tubes(_pointer)
	if node == "" and on["distance"] > garage.reach() + model.tube_radius():
		return
	garage.remember()
	if node != "":
		model.remove_node(node)
	else:
		model.remove_tube(on["tube"])
	_from = null
	garage.changed()


func draw(marks: GarageMarks) -> void:
	var model := garage.model
	var near := model.node_near(_pointer, garage.reach())
	for key in model.nodes:
		if not model.is_bend(key):   # a bend a blow left is not the builder's to move
			marks.ring(model.nodes[key], 5.0, Color(GarageMarks.INK, 0.55), 1.5)
	if near != "":
		marks.ring(model.nodes[near], 9.0, GarageMarks.GOOD)
	elif _grabbed == "":
		var on := model.nearest_on_tubes(_pointer)
		if on["distance"] <= garage.reach() + model.tube_radius():
			var ends := model.tube_ends(on["tube"])
			marks.line(ends[0], ends[1], Color(GarageMarks.GOOD, 0.7), 3.0)
			marks.dot(on["at"], 4.0, GarageMarks.GOOD)
	if _from != null:
		var to := _spot(_pointer)
		marks.dot(_from, 5.0, GarageMarks.WARN)
		marks.line(_from, to, GarageMarks.WARN)
		marks.label(to, "%.2f m" % to.distance_to(_from), GarageMarks.WARN)


# What a click at a place means: the point that is there, the spot on the tube that is there, or just there.
func _spot(at: Vector2) -> Vector2:
	var model := garage.model
	var node := model.node_near(at, garage.reach())
	if node != "":
		return model.nodes[node]
	var on := model.nearest_on_tubes(at)
	if on["distance"] <= garage.reach() + model.tube_radius():
		return on["at"]
	return at


# The node at a spot: the one that is there, a new one cut into the tube that is there, or a new one.
func _node_at(spot: Vector2) -> String:
	var model := garage.model
	var node := model.node_near(spot, 0.001)
	if node != "":
		return node
	var on := model.nearest_on_tubes(spot)
	if on["distance"] <= 0.001:
		return model.split_tube(on["tube"], spot)
	return model.add_node(spot)
