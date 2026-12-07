class_name RigWinch
## The winch a rig carries, as the physics takes it, and what its anchor holds in the ground.
## The anchor is a steel plate dug in at a slope and pulled along the ground: before it comes out it has to
## shear the soil in front of it. What a buried plate bears before the soil gives is, for each square metre
## of it, 9 times the soil's cohesion plus the weight of soil over it (density x g x depth) times
## Nq = e^(pi tan phi) tan^2(45 + phi / 2), the textbook factor for how friction spreads that weight. So
## clay holds by sticking, sand by its weight and friction, and wet mud holds little. Rock holds anything:
## the hook goes round it.


## The first winch on a rig that still has its rope: { part (its place in the rig's parts), at (where the
## rope leaves it, in the rig's frame), pull N, speed m/s, rope m, stiffness N, strength N, plate m2,
## depth m }. {} if there is none.
static func of(model: RigModel) -> Dictionary:
	for i in model.parts.size():
		var placed := model.parts[i]
		var def := model.catalog.part(placed["part"])
		if not def.has("winch") or placed.get("used", 0) > 0:
			continue
		var winch: Dictionary = def["winch"]
		var art: Dictionary = def["sprite"]
		var hook := (JsonFile.vec(winch["hook"]) - JsonFile.vec(art["pivot"])) / float(art["px_per_m"])   # pixels run down the picture
		return { "part": i, "at": placed["at"] + RigModel.mirrored(Vector2(hook.x, -hook.y), placed["flip"]),
				"pull": winch["pull_kn"] * 1000.0, "speed": float(winch["line_m_per_s"]), "rope": float(winch["rope_m"]),
				"stiffness": winch["rope_stretch_kn"] * 1000.0, "strength": winch["rope_breaks_kn"] * 1000.0,
				"plate": float(winch["anchor_plate_m2"]), "depth": float(winch["anchor_depth_m"]) }
	return {}


## What the physics is told of it (RigSim.place_rig's "winch").
static func spec(winch: Dictionary) -> Dictionary:
	return { "at": winch["at"], "pull": winch["pull"], "speed": winch["speed"], "rope": winch["rope"], "stiffness": winch["stiffness"], "strength": winch["strength"] }


## True if a winch on the rig has parted its rope.
static func parted(model: RigModel) -> bool:
	for placed in model.parts:
		if placed.get("used", 0) > 0 and model.catalog.part(placed["part"]).has("winch"):
			return true
	return false


## The rope of the rig's winch has parted: it is no use until the workshop fits another.
static func part_rope(model: RigModel) -> void:
	var winch := of(model)
	if not winch.is_empty():
		model.parts[winch["part"]]["used"] = 1


## N the winch's anchor holds dug into a soil. 0 for rock, which holds whatever the rope can.
static func holds(winch: Dictionary, soils: SoilTable, soil: int) -> float:
	if soils.is_rock(soil):
		return 0.0
	var tan_phi := tan(deg_to_rad(soils.value(soil, "friction_angle_deg")))
	var spread := exp(PI * tan_phi) * pow(tan_phi + sqrt(1.0 + tan_phi * tan_phi), 2.0)   # tan(45 + phi/2) = tan phi + 1/cos phi
	var over: float = soils.value(soil, "density_kg_m3") * 9.81 * winch["depth"]
	return winch["plate"] * (9.0 * soils.value(soil, "cohesion_kpa") * 1000.0 + over * spread)


## The soil a plate dug `depth` under the top of the ground sits in, from the soils there (GroundSource.stack).
static func soil_at_depth(stack: Array, depth: float) -> int:
	var down := 0.0
	for layer: Array in stack:
		down += float(layer[1])
		if down >= depth:
			return int(layer[0])
	return int(stack[-1][0]) if not stack.is_empty() else 0
