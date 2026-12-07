class_name DamageTuning
extends RefCounted
## How easily the rig is hurt, as the player has set it in the damage panel. Each strength is a number of
## times what the part takes as built: at 2 a frame takes twice the blow before it gives, a tyre twice the
## load before its rim cuts it, a coilover twice the slam before it loses its oil, a shaft twice the twist
## before it snaps. A strength at the top of its range is a part that never gives. With damage off nothing
## bends, scrapes or breaks; what is already broken stays broken.

const FILE := "damage_tuning.json"   # kept beside the soil tuning file
const LEAST := 0.25
const MOST := 10.0   # and at this, the part never gives
const STEP := 0.25
## key: its name here and in the file.
const PARTS: Array[Dictionary] = [
	{ "key": "frame", "label": "Frame", "hint": "how hard a blow the tubes take before they bend" },
	{ "key": "tyres", "label": "Tyres", "hint": "how hard a hit on the rim before one is cut" },
	{ "key": "coilovers", "label": "Coilovers", "hint": "how hard a slam onto the stop before one blows" },
	{ "key": "shafts", "label": "Shafts", "hint": "how much twist before one snaps" },
]

var on := true
var strength := { "frame": 1.0, "tyres": 1.0, "coilovers": 1.0, "shafts": 1.0 }


func set_strength(part: String, times: float) -> void:
	strength[part] = clampf(times, LEAST, MOST)


## How many times its strength as built a part has; 0 if it never gives.
func holds(part: String) -> float:
	return 0.0 if strength[part] >= MOST else strength[part]


func load_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JsonFile.read(path)
	if not data is Dictionary:
		return
	if data.get("on") is bool:
		on = data["on"]
	for part: String in strength:
		if data.get(part) is float:
			set_strength(part, data[part])


func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	var data := { "about": "How easily the rig is hurt, set in the damage panel on a drive (T). 1 is as built, 2 takes twice as much, %s never gives; on false is no damage at all." % MOST, "on": on }
	data.merge(strength)
	file.store_string(JSON.stringify(data, "\t"))
	return true
