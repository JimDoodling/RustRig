class_name RigLamps
## The lamps a rig carries and the light they throw, in real units. A lamp is as bright as its candela along
## the middle of its beam and falls away to the sides, as a round patch thrown on a wall does from its
## middle; the light falling on a thing is that over the square of the metres between them, in lux.
## Lamps cost nothing to run.
## shaders/lamps.gdshaderinc works the same sums for the land beside the route: keep the two alike.

const HALF_LUX := 20.0    # lux that take a thing half way from the night's tint to full lamplight; each 20 more halve what is left
const NEAREST := 0.3      # metres: nearer the glass than this, the light is as strong as here
const WARM := Color(1.0, 0.94, 0.82)   # what full lamplight makes of a thing's own colour: its daylight colour, a little warm
const BEAMS := 3          # beams that light the land beside the route: lamps of one kind pointing one way are one beam, and only the strongest few are kept
const TOGETHER := 0.15    # metres: lamps of one kind this near each other, pointing one way, are drawn shining as one
const SHOWN := 8          # beams drawn on the drive itself, each from its own lamp


## Every lamp on a rig, in drawing order. Each is { at (the middle of its glass, in the rig's frame),
## aim (the way it shines there, one long), candela, spread_deg, lens_m }.
static func of(model: RigModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for piece in model.fitted():
		var def: Dictionary = piece["def"]
		if not def.has("lamp") or not def.has("sprite"):
			continue
		var lamp: Dictionary = def["lamp"]
		var art: Dictionary = def["sprite"]
		var glass := (JsonFile.vec(lamp["lens"]) - JsonFile.vec(art["pivot"])) / float(art["px_per_m"])   # pixels run down the picture
		out.append({ "at": piece["at"] + RigModel.mirrored(Vector2(glass.x, -glass.y), piece["flip"]),
				"aim": RigModel.mirrored(JsonFile.vec(lamp["points"]), piece["flip"]).normalized(),
				"candela": float(lamp["candela"]), "spread_deg": float(lamp["spread_deg"]), "lens_m": float(lamp["lens_m"]) })
	return out


## The beams those lamps make together, strongest first and no more than `most` of them. Lamps with the same
## spread that point the same way, no further than `apart` from one another, shine as one lamp of all their
## candela from the middle of them. For the land beside the route every such lamp on the rig is one beam,
## wherever it is bolted, which is as near as makes no difference a few metres off; on the drive itself a
## beam is seen leaving its lamp, so only lamps bolted together are one (shown). Each is
## { at, aim, candela, spread_deg }.
static func beams(lamps: Array[Dictionary], apart: float = INF, most: int = BEAMS) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for lamp in lamps:
		var joined := false
		for beam in out:
			if is_equal_approx(beam["spread_deg"], lamp["spread_deg"]) and beam["aim"].dot(lamp["aim"]) > 0.999 and (beam["at"] as Vector2).distance_to(lamp["at"]) <= apart:
				var all: float = beam["candela"] + lamp["candela"]
				beam["at"] = (beam["at"] * beam["candela"] + lamp["at"] * lamp["candela"]) / all
				beam["candela"] = all
				joined = true
				break
		if not joined:
			out.append({ "at": lamp["at"], "aim": lamp["aim"], "candela": lamp["candela"], "spread_deg": lamp["spread_deg"] })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["candela"] > b["candela"])
	return out.slice(0, most)


## The beams as they are drawn on the drive: each leaves the lamp it comes from.
static func shown(lamps: Array[Dictionary]) -> Array[Dictionary]:
	return beams(lamps, TOGETHER, SHOWN)


## How tight a beam is. On a wall square to the beam a lamp throws a round patch, brightest in the middle;
## this is what the square of (metres off the middle for each metre to the wall) is multiplied by, so
## that at half the spread to either side the lamp is half as bright. Square to the beam it gives no light.
static func tightness(spread_deg: float) -> float:
	var half := tan(deg_to_rad(spread_deg) * 0.5)
	return log(2.0) / (half * half)


## Lux falling on a thing `ahead` metres along a lamp's beam and `aside` metres off the middle of it.
static func lux(candela: float, tight: float, ahead: float, aside: float) -> float:
	if ahead <= 0.0:
		return 0.0   # behind the glass
	var off := aside / ahead
	return candela * exp(-tight * off * off) / maxf(ahead * ahead + aside * aside, NEAREST * NEAREST)


## How far that many lux take a thing from the night's tint to full lamplight: 0 to 1, and never past it,
## so the brightest beam shows a thing in its own colours and no whiter.
static func lit(lux_there: float) -> float:
	return 1.0 - pow(2.0, -lux_there / HALF_LUX)


## What full lamplight makes of a thing's own colour when the day already makes `daylight` of it: by day
## the sun is brighter than any lamp, and they change nothing.
static func full(daylight: Color) -> Color:
	return Color(maxf(WARM.r, daylight.r), maxf(WARM.g, daylight.g), maxf(WARM.b, daylight.b))
