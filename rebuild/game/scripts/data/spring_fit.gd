class_name SpringFit
## Springs for a wheel station, fitted to the weight it carries: stiff enough for the chosen ride (how many
## times a second the rig bounces on them) and wound up so that the rig, standing on level ground, sits
## exactly as it was drawn.

const COILOVERS_PER_AXLE := 2
const LEAST_SPRUNG := 20.0  # kg: an axle that carries almost nothing is still sprung as if it carried this


## The share of the wheel's travel the coilover sees: 1 if it stands right over the hub, less the further
## in along the arm and the more it leans. Near 0 it is in line with the arm and holds nothing up.
static func leverage(model: RigModel, station: int) -> float:
	var s := model.stations[station]
	var bottom := model.shock_bottom(station)
	var reach: Vector2 = s["hub"] - s["arm_pivot"]
	if absf(reach.x) < 1e-6:
		return 0.0
	return absf((bottom - s["arm_pivot"]).cross((s["shock_top"] - bottom).normalized()) / reach.x)


## How far the wheel can move from where it is drawn: { "up": m before the bump stop, "down": m of droop }.
static func travel(model: RigModel, station: int) -> Dictionary:
	var shock := model.coilover_of(station)
	var length := model.shock_length(station)
	var per_metre := maxf(leverage(model, station), 1e-6)
	return { "up": (length - shock["compressed"] - shock["bump_stop"]) / per_metre, "down": (shock["extended"] - length) / per_metre }


## The coilover entry of the physics' station spec.
static func coilover(model: RigModel, station: int, weights: RigWeights) -> Dictionary:
	var s := model.stations[station]
	var shock := model.coilover_of(station)
	var out := {
		"count": COILOVERS_PER_AXLE,
		"max_length": shock["extended"],
		"min_length": shock["compressed"],
		"damping_bump": shock["damping_bump_ns_m"],
		"damping_rebound": shock["damping_rebound_ns_m"],
		"bump_stop_length": shock["bump_stop"],
		"bump_stop_rate": shock["bump_stop_kn_m"] * 1000.0,
	}
	# The arm is in balance about its pivot: the ground pushes the hub up, the arm's and wheels' own weight
	# pull down, and the coilover pushes down on the arm with whatever is left.
	var bottom := model.shock_bottom(station)
	var along: Vector2 = (s["shock_top"] - bottom).normalized()
	var lever: float = (bottom - s["arm_pivot"]).cross(along)  # m the shock shortens per radian the arm swings
	var reach_x: float = s["hub"].x - s["arm_pivot"].x
	var arm_mass: float = model.axle_of(station)["arm_mass"]
	var unsprung := RigWeights.wheel_end(model, station) + arm_mass / 2.0
	var push := 0.0
	if absf(lever) > 1e-6:
		push = maxf(0.0, reach_x * (weights.loads[station] - unsprung * RigWeights.G) / lever)
	var per_metre := maxf(leverage(model, station), 1e-3)
	var sprung := maxf(weights.loads[station] / RigWeights.G - unsprung, LEAST_SPRUNG)
	var wheel_rate: float = sprung * pow(TAU * s["ride_hz"], 2.0)  # N per metre the wheel moves
	var soft: float = wheel_rate / (per_metre * per_metre) / COILOVERS_PER_AXLE  # N/m, one coilover, both its springs working
	# Two springs stacked: together they give the soft rate the ride asks for, until the coilover has
	# shortened by its soft travel; from there the main spring works alone.
	var ratio: float = shock["main_spring_ratio"]
	out["spring_rate"] = soft * ratio
	out["tender_rate"] = soft * ratio / (ratio - 1.0)
	out["crossover_length"] = model.shock_length(station) - shock["soft_travel"]
	out["free_length"] = model.shock_length(station) + push / COILOVERS_PER_AXLE / soft
	return out
