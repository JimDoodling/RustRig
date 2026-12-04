extends RefCounted
class_name FireReactionAI
## How an enemy reacts to brush fire and its smoke (BrushFireSystem). Ask it each frame with where the agent is,
## which way it wants to go and what it is after; it answers with the way to actually go, a throttle multiplier, a
## tactical state, whether the agent is hidden in smoke, and whether it would rather shoot than move.
##
## It keeps no per-agent state (every answer comes from the fire grid as it is now), so one instance can serve every
## agent of a kind: combat.gd holds one per archetype.
##
## States:
##   NORMAL              no fire or smoke in the way
##   EVADE_HEAT          standing in flames hotter than it can take: get out, toward the cooler side (throttle 1.5)
##   RAM_FIRE            a narrow band of fire ahead and the agent is built to punch through (throttle 1.4)
##   HOLD_AT_FIRE_EDGE   fire ahead it won't cross: stop at a safe distance (backing off if closer) and shoot across
##   ADVANCE_IN_SMOKE    inside thick smoke: press on, a little slower, hidden
##   RETREAT_TO_SMOKE    told to seek cover (fleeing, hurt): run for the nearest smoke bank over unburned ground
##   CLIMB_OVER_FIRE     a drone with fire ahead or below: climb above the flames and their heat

enum AgentType { GROUND_VEHICLE, INFANTRY, DRONE }

var agent_type: int = AgentType.GROUND_VEHICLE
var heat_tolerance := 0.45            # 0..1 heat it will sit in before it bolts
var can_ram_through_fire := false
var max_ram_width := 6.0              # m: the widest band of flames it will drive through
var uses_smoke_cover := true
var lookahead_distance := 30.0        # m
var safe_standoff_distance := 8.0     # m from the flames' edge it stops at
var cover_density := 0.45             # smoke this thick hides it
var seek_cover := false               # set by the caller for an agent that wants to hide (fleeing)

var fire: BrushFireSystem

func _init(type: int = AgentType.GROUND_VEHICLE, fire_system: BrushFireSystem = null) -> void:
	agent_type = type
	fire = fire_system

## -> {move_dir: Vector2, throttle_multiplier: float, tactical_state: String, is_concealed: bool,
##     wants_suppress_fire: bool}
func update_reaction(_delta: float, current_pos: Vector2, desired_move_dir: Vector2, target_pos: Vector2) -> Dictionary:
	var out := {"move_dir": desired_move_dir, "throttle_multiplier": 1.0, "tactical_state": "NORMAL",
		"is_concealed": false, "wants_suppress_fire": false}
	if fire == null or fire._amax < fire._amin:
		return out   # nothing burning or smoking anywhere in the grid: the cheap common case
	var eye: Vector2 = current_pos + Vector2(0, 1.5 if agent_type != AgentType.DRONE else 0.0)
	var concealed: bool = uses_smoke_cover and fire.get_smoke_density_at_point(eye) >= cover_density
	out.is_concealed = concealed
	var dir_x: float = signf(desired_move_dir.x)

	# 1. in the flames already: get out, toward whichever side is cooler (a drone climbs out as well)
	var heat_here: float = fire.get_heat_at_point(current_pos)
	if heat_here > heat_tolerance:
		var west: float = fire.get_heat_at_point(current_pos + Vector2(-3.0, 0)) + fire.get_heat_at_point(current_pos + Vector2(-6.0, 0))
		var east: float = fire.get_heat_at_point(current_pos + Vector2(3.0, 0)) + fire.get_heat_at_point(current_pos + Vector2(6.0, 0))
		var away: float = -1.0 if west < east else 1.0
		if west == east and dir_x != 0.0:
			away = dir_x   # even both ways: keep going the way it was headed
		out.move_dir = Vector2(away, 1.0).normalized() if agent_type == AgentType.DRONE else Vector2(away, 0)
		out.throttle_multiplier = 1.5
		out.tactical_state = "EVADE_HEAT"
		return out

	# 2. told to hide: run for smoke (if there is any near, and it isn't already in it)
	if seek_cover and uses_smoke_cover and not concealed:
		var cover: Dictionary = fire.find_nearest_smoke_cover(current_pos.x, lookahead_distance, cover_density)
		if cover.found:
			out.move_dir = Vector2(signf(float(cover.target_x) - current_pos.x), 0)
			out.throttle_multiplier = 1.2
			out.tactical_state = "RETREAT_TO_SMOKE"
			return out

	# 3. fire ahead, in the way it wants to go
	if dir_x != 0.0:
		var lo: float = current_pos.x if dir_x > 0.0 else current_pos.x - lookahead_distance
		var hi: float = current_pos.x + lookahead_distance if dir_x > 0.0 else current_pos.x
		var best := {}
		var best_d := INF
		for sp in fire.find_fire_spans_in_range(lo, hi):
			var d: float = (float(sp.start_x) - current_pos.x) if dir_x > 0.0 else (current_pos.x - float(sp.end_x))
			if d >= -0.5 and d < best_d:
				best_d = d
				best = sp
		if not best.is_empty():
			if agent_type == AgentType.DRONE:
				# over it, not through it: climb while it's within reach
				out.move_dir = Vector2(desired_move_dir.x, absf(desired_move_dir.x) + 0.8).normalized()
				out.tactical_state = "CLIMB_OVER_FIRE"
				return out
			var width: float = float(best.end_x) - float(best.start_x)
			if can_ram_through_fire and width <= max_ram_width and agent_type == AgentType.GROUND_VEHICLE:
				out.throttle_multiplier = 1.4   # hit it fast, spend as little time in it as possible
				out.tactical_state = "RAM_FIRE"
				return out
			if best_d <= safe_standoff_distance:
				# won't cross: wait at the edge, back off if too close, and shoot across instead
				out.move_dir = Vector2(-dir_x, 0) if best_d < safe_standoff_distance * 0.5 else Vector2.ZERO
				out.throttle_multiplier = 0.6 if best_d < safe_standoff_distance * 0.5 else 0.0
				out.tactical_state = "HOLD_AT_FIRE_EDGE"
				out.wants_suppress_fire = true
				return out
			# still some way off: close in, slowing as it nears the standoff line
			out.throttle_multiplier = clampf((best_d - safe_standoff_distance) / maxf(1.0, lookahead_distance - safe_standoff_distance) + 0.4, 0.4, 1.0)

	# 4. in smoke: press on, a little slower (it can't see far either), hidden from the target
	if concealed:
		out.throttle_multiplier = minf(float(out.throttle_multiplier), 0.85)
		out.tactical_state = "ADVANCE_IN_SMOKE"
		# can't see the target through it: shooting blind only gives it away
		out.wants_suppress_fire = not fire.is_line_occluded_by_smoke(eye, target_pos)
	return out
