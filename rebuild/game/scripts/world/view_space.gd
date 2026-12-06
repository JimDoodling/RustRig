class_name ViewSpace
extends RefCounted
## Turns physics positions (metres, y up, 64-bit) into canvas positions (pixels, y down).
## The canvas only has 32-bit numbers, so everything is drawn relative to an origin that follows the rig:
## a thousand kilometres from the start the picture is as steady as at the start.

signal origin_moved

const PIXELS_PER_METRE := 100.0
const RECENTRE_BEYOND := 2000.0  # metres from the origin before it is moved

var origin_x := 0.0
var origin_y := 0.0


func point(x: float, y: float) -> Vector2:
	return Vector2((x - origin_x) * PIXELS_PER_METRE, -(y - origin_y) * PIXELS_PER_METRE)


## Where a canvas position is in the physics' metres: along, and up.
func x_at(canvas: Vector2) -> float:
	return origin_x + canvas.x / PIXELS_PER_METRE


func y_at(canvas: Vector2) -> float:
	return origin_y - canvas.y / PIXELS_PER_METRE


## A point or offset in a rig's own frame (x toward the nose, y up) as canvas pixels.
static func local(v: Vector2) -> Vector2:
	return Vector2(v.x, -v.y) * PIXELS_PER_METRE


func follow(x: float, y: float) -> void:
	if absf(x - origin_x) < RECENTRE_BEYOND and absf(y - origin_y) < RECENTRE_BEYOND:
		return
	origin_x = snappedf(x, 256.0)
	origin_y = snappedf(y, 256.0)
	origin_moved.emit()
