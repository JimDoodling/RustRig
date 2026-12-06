class_name OnFoot
extends Node2D
## The player out of the rig, on foot. Moves the person by the player's keys and shows them. While nobody
## is out, there is nothing here to see.

var walker := Walker.new()
var out := false
var _ground: FrontGround
var _space: ViewSpace

@onready var view: WalkerView = $Person


func setup(ground: FrontGround, space: ViewSpace) -> void:
	_ground = ground
	_space = space
	FootInput.set_up()
	visible = false


## The person steps down onto the ground at x.
func step_out(x: float) -> void:
	walker.stand_at(_ground, x)
	out = true
	visible = true
	view.show_walker(walker, _space, 0.0)


func get_in() -> void:
	out = false
	visible = false


## Call once per physics tick while the person is out.
func walk(delta: float) -> void:
	walker.step(_ground, delta, FootInput.wish(), FootInput.jog(), FootInput.jump())


func _process(delta: float) -> void:
	if out:
		view.show_walker(walker, _space, delta)
