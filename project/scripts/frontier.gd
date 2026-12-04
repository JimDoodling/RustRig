class_name Frontier
extends Node2D
## The land you leave behind: the frontier is the farthest east the rig has been (Road Log max_x). From BEHIND_M
## behind it raiders and beasts pick over the land you've passed, so trouble comes more often there (Combat reads
## danger()). You can always go back: turn the rig round (TURN) and drive to anything on the road log. The haze that
## once hid the land behind is gone.

const BEHIND_M := 250.0
const FADE_M := 220.0
const CULL_M := 1200.0   # further back than this the world is forgotten (Main.cull_behind)

var main

## the frontier: the farthest east reached
func line() -> float:
	return float(main.road_log.counts.get("max_x", 0.0)) if main != null and main.get("road_log") != null else 0.0

## 0 at or ahead of BEHIND_M behind the frontier, rising to 1 a FADE_M further back
func danger(x: float) -> float:
	return clampf((line() - BEHIND_M - x) / FADE_M, 0.0, 1.0)

func _process(_dt: float) -> void:
	pass   # (no haze: the land behind stays in view for return trips)

func _draw() -> void:
	return   # the haze is retired (kept below for reference)
	if main == null or main.camera == null:
		return
	var x0: float = line() - BEHIND_M
	var cam_m: float = main.camera.position.x / main.PPM
	var half: float = get_viewport().get_visible_rect().size.x / main.PPM / main.camera.zoom.x * 0.5 + 20.0
	if cam_m - half > x0:
		return
	var cy: float = -main.camera.position.y / main.PPM
	var hh: float = get_viewport().get_visible_rect().size.y / main.PPM / main.camera.zoom.y * 0.5 + 20.0
	var dark := Color(0.04, 0.03, 0.06, 0.72)
	var clear := Color(0.04, 0.03, 0.06, 0.0)
	# the fade: clear at the line, full haze FADE_M behind it, solid beyond
	var a: float = x0 - FADE_M
	var pts := PackedVector2Array([Vector2(a, cy - hh), Vector2(x0, cy - hh), Vector2(x0, cy + hh), Vector2(a, cy + hh)])
	draw_polygon(pts, PackedColorArray([dark, clear, clear, dark]))
	var left: float = minf(a, cam_m - half)
	if left < a:
		draw_rect(Rect2(left, cy - hh, a - left, 2.0 * hh), dark)
