class_name SettingsFile
## The player's settings files as they travel in a mod: how each soil is tuned, how easily the rig is hurt,
## where the land behind the road starts, and each continent's scale and wetness. A settings file that
## came from someone else is not copied as it stands: `clean` reads out only the values the game knows,
## each held inside the range its own slider has, and writes them afresh. So a settings mod can do no more
## than a player could with the sliders.

const SOILS := "soil_tuning.json"
const LAND := "land_tuning.json"
const DAMAGE := "damage_tuning.json"
const SCALE := "route_scale.json"            # the first continent's; another's is route_scale_<its folder>.json
const BYTES_MOST := 256 * 1024
const SOILS_MOST := 64
const SCALE_M_PER_KM := Vector2(50.0, 1000.0)   # as the map screen's sliders
const SCALE_HEIGHTS := Vector2(0.2, 2.0)

## What each kind of file is called on the list a player reads.
const WORDS := { SOILS: "soils", LAND: "land behind the road", DAMAGE: "damage", SCALE: "map scale and water" }


## Whether a file name is one of the settings files.
static func is_name(file: String) -> bool:
	return kind_of(file) != ""


## Which settings file a name is one of (SOILS, LAND, DAMAGE or SCALE); "" if none.
static func kind_of(file: String) -> String:
	if file in [SOILS, LAND, DAMAGE, SCALE]:
		return file
	var pack := file.trim_prefix("route_scale_").trim_suffix(".json")
	if file.begins_with("route_scale_") and file.ends_with(".json") and pack != "" and pack.length() <= 40 and Mods.plain(pack) == pack:
		return SCALE
	return ""


## A settings file's contents with nothing in them but what the game knows, in range; null if they are not
## a settings file of that name at all.
static func clean(file: String, data: Variant) -> Variant:
	if not (data is Dictionary):
		return null
	match kind_of(file):
		SOILS:
			var soils: Variant = data.get("soils")
			if not (soils is Dictionary) or soils.size() > SOILS_MOST:
				return null
			var out := {}
			for id: Variant in soils:
				if not (id is String and id.length() <= 40 and soils[id] is Dictionary):
					return null
				var values := {}
				for spec: Dictionary in TuningPanel.SLIDERS:
					if _is_number(soils[id].get(spec["key"])):
						values[spec["key"]] = clampf(soils[id][spec["key"]], spec["min"], spec["max"])
				if not values.is_empty():
					out[id] = values
			return { "about": "Values that differ from the measured ones in soils.json.", "soils": out }
		LAND:
			if not _is_number(data.get(Backdrop.STARTS_BELOW)):
				return null
			return { "about": "How the land behind the drive is drawn, set in the tuning panel. Laid over data/backdrop.json.",
					Backdrop.STARTS_BELOW: clampf(data[Backdrop.STARTS_BELOW], 0.0, Backdrop.STARTS_BELOW_MOST) }
		DAMAGE:
			var out := { "about": "How easily the rig is hurt, set in the damage panel on a drive.", "on": data.get("on") if data.get("on") is bool else true }
			for part: Dictionary in DamageTuning.PARTS:
				if _is_number(data.get(part["key"])):
					out[part["key"]] = clampf(float(data[part["key"]]), DamageTuning.LEAST, DamageTuning.MOST)
			return out
		SCALE:
			var out := { "about": "The scale of the drive and how wet the times are, set on the map screen. Laid over data/route_ground.json." }
			if _is_number(data.get("game_m_per_real_km")):
				out["game_m_per_real_km"] = clampf(data["game_m_per_real_km"], SCALE_M_PER_KM.x, SCALE_M_PER_KM.y)
			if _is_number(data.get("height_scale")):
				out["height_scale"] = clampf(data["height_scale"], SCALE_HEIGHTS.x, SCALE_HEIGHTS.y)
			if _is_number(data.get("water")):
				out["water"] = clampf(data["water"], -1.0, 1.0)
			return out if out.size() > 1 else null
	return null


## Why contents that `clean` turned away are not that settings file, in words.
static func fault(file: String) -> String:
	match kind_of(file):
		SOILS:
			return "%s has no \"soils\" list of soils, each with its values by name" % file
		LAND:
			return "%s has no number for \"%s\"" % [file, Backdrop.STARTS_BELOW]
		SCALE:
			return "%s has none of \"game_m_per_real_km\", \"height_scale\" or \"water\" as a number" % file
	return "%s is not a set of settings" % file


## What a set of settings files covers, in words: "soils, damage, map scale and water".
static func words(files: Array) -> String:
	var out := PackedStringArray()
	for kind: String in [SOILS, DAMAGE, LAND, SCALE]:
		if files.any(func(file: String) -> bool: return kind_of(file) == kind):
			out.append(WORDS[kind])
	return ", ".join(out)


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
