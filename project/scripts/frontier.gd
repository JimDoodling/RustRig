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
