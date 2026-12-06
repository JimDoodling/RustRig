class_name GarageTool
extends RefCounted
## One of the garage's tools. While it is the tool in hand the garage passes it the mouse (in rig metres)
## and the keys, and it changes the rig through the garage: remember() before a change so it can be undone,
## changed() after.

var garage: Garage


func _init(owner: Garage) -> void:
	garage = owner


func title() -> String:
	return ""


## One or two lines on how to use it.
func hint() -> String:
	return ""


func press(_at: Vector2) -> void:
	pass


func drag(_at: Vector2) -> void:
	pass


func release(_at: Vector2) -> void:
	pass


func hover(_at: Vector2) -> void:
	pass


## The left button has come up, wherever the mouse is. over_rig is false if it is over a panel.
func mouse_up(_at: Vector2, _over_rig: bool) -> void:
	pass


## True while something is half done that a right-click or Esc should let go of.
func busy() -> bool:
	return false


## Let go of whatever is half done or picked out.
func cancel() -> void:
	pass


## The Delete key.
func delete() -> void:
	pass


## Any other key. True if the tool used it.
func key(_keycode: Key) -> bool:
	return false


## Add the tool's own controls to the garage's panel.
func fill_panel(_into: VBoxContainer) -> void:
	pass


func draw(_marks: GarageMarks) -> void:
	pass
