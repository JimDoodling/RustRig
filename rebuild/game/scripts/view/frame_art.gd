class_name FrameArt
extends Node2D
## A rig's welded tube frame, drawn once in the rig's own frame and then only moved.

const RUSTING := preload("res://shaders/tube.gdshader")

var _tubes: Array[PackedVector2Array] = []
var _radius := 2.2
var _paint := Color.WHITE


func setup(model: RigModel, paint: Color) -> void:
	if model.rust > 0.0:
		var look := ShaderMaterial.new()
		look.shader = RUSTING
		look.set_shader_parameter("paint", paint)
		look.set_shader_parameter("wear", model.rust)
		material = look
	else:
		material = null
	_tubes.clear()
	for i in model.tubes.size():
		_tubes.append(model.tube_ends(i))
	_radius = model.tube_radius() * ViewSpace.PIXELS_PER_METRE
	_paint = paint
	queue_redraw()


func _draw() -> void:
	for tube in _tubes:
		TubeArt.tube(self, ViewSpace.local(tube[0]), ViewSpace.local(tube[1]), _radius, _paint)
	for tube in _tubes:
		TubeArt.joint(self, ViewSpace.local(tube[0]), _radius, _paint)
		TubeArt.joint(self, ViewSpace.local(tube[1]), _radius, _paint)
