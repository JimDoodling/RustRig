class_name ArmArt
extends Node2D
## One wheel station's swinging arm with the end of its axle housing. Drawn once in the arm's own frame
## (its frame pivot at the origin), then only moved.

const IRON := Color(0.2, 0.2, 0.22)

var _hub := Vector2.ZERO
var _arm_radius := 2.6
var _housing_radius := 19.0
var _shock_at := Vector2.ZERO


## reach: from the arm's pivot to the hub, metres. shock_on_arm: how far along that the coilover is bolted.
func setup(reach: Vector2, shock_on_arm: float, housing_radius: float) -> void:
	_hub = ViewSpace.local(reach)
	_shock_at = ViewSpace.local(reach * shock_on_arm)
	_housing_radius = housing_radius * ViewSpace.PIXELS_PER_METRE
	queue_redraw()


func _draw() -> void:
	TubeArt.tube(self, Vector2.ZERO, _hub, _arm_radius, IRON.lightened(0.12))
	TubeArt.bolt(self, Vector2.ZERO, _arm_radius * 1.5)
	TubeArt.bolt(self, _shock_at, _arm_radius * 1.3)
	draw_circle(_hub, _housing_radius, IRON.darkened(0.35), true, -1.0, true)
	draw_circle(_hub, _housing_radius * 0.82, IRON, true, -1.0, true)
	for k in 8:
		TubeArt.bolt(self, _hub + Vector2.from_angle(k * TAU / 8.0) * _housing_radius * 0.62, _housing_radius * 0.09)
	draw_circle(_hub, _housing_radius * 0.3, IRON.lightened(0.25), true, -1.0, true)
