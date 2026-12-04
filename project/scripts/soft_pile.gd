class_name SoftPile
extends Node2D
## Mud, snow and sand piled round the tyres' feet, drawn over the rig through shaders/soft_pile.gdshader: one quad
## per wheel standing in soft ground, tilted to the ground's slope. main fills `lips` each frame (wheel index ->
## [pile height above the contact in m, ground colour]) and hands over the wheel states; the ruts themselves are
## real terrain. Rendering only. Lives in the y-up, metre-scaled world node.

var lips: Dictionary = {}
var wheels: Array = []
var tire_sink := 0.0
var sim = null

func _ready() -> void:
	pass

func set_ppm(_ppm: float) -> void:
	pass

func _process(_dt: float) -> void:
	queue_redraw()

## the tyre clipped into soft ground: the sim sank its collision circle `clip` m into the ground, so the drawn tyre's
## tread hangs below the ground line by that much. Cover exactly that part, flush with the ground line (tilted to the
## slope under the tyre) and no higher, in the ground's colour, with a wet edge along the line
func _draw() -> void:
	for w in wheels:
		var lip = lips.get(int(w.part))
		if lip == null:
			continue
		var clip: float = float(lip[0])
		if clip < 0.01:
			continue
		var rr: float = float(w.r) + tire_sink + 0.02      # the drawn tyre, and its outline
		var c: Vector2 = w.pos
		var ang := 0.0
		if sim != null:
			ang = atan2(sim.surface_height(c.x + 0.5) - sim.surface_height(c.x - 0.5), 1.0)
			ang = clampf(ang, -0.6, 0.6)
		var ax := Vector2.from_angle(ang)
		var up := Vector2(-ax.y, ax.x)
		var line: float = float(w.r) - clip                 # the ground line's distance below the wheel centre
		if line >= rr:
			continue
		var half: float = sqrt(rr * rr - line * line)        # where the line crosses the tyre
		var a0 := atan2(-line, -half)
		var a1 := atan2(-line, half)
		if a0 > a1:
			a0 -= TAU
		var pts := PackedVector2Array()
		var ext := 0.12
		var n := 18
		for k in n + 1:
			var a: float = lerpf(a0, a1, float(k) / n)
			pts.append(c + ax * cos(a) * rr + up * sin(a) * rr)
		var col: Color = lip[1]
		draw_colored_polygon(pts, col)
		draw_line(c + ax * -(half + ext) + up * -line, c + ax * (half + ext) + up * -line, col.lightened(0.18), 0.035)
