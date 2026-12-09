class_name DamageTuning
extends RefCounted
## How easily the rig is hurt, as the player has set it in the damage panel. Each strength is a number of
## times what the part takes as built: at 2 a frame takes twice the blow before it gives, a tyre twice the
## load before its rim cuts it, a coilover twice the slam before it loses its oil, a shaft twice the twist
## before it snaps, a track twice the slack before it comes off and twice the pull before a pin shears. A
## strength at the top of its range is a part that never gives. With damage off nothing bends, scrapes or
## breaks; what is already broken stays broken.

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
	{ "key": "tracks", "label": "Tracks", "hint": "how slack a crawler track can run before it comes off, and how hard a pull before a pin shears" },
]

const BELT_LEAST := 4.0   # g: the weakest a belt can be set to hold,
const BELT_MOST := 60.0   # and at this it never lets go
const BELT_STEP := 1.0
const BELT_AS_BUILT := 12.0   # g a belted driver is held to before being thrown out

var on := true
var thrown := true            # the driver can be thrown out of the seat in a crash
var belt_g := BELT_AS_BUILT   # the jolt the belt holds the driver through
var strength := { "frame": 1.0, "tyres": 1.0, "coilovers": 1.0, "shafts": 1.0, "tracks": 1.0 }


func set_strength(part: String, times: float) -> void:
	strength[part] = clampf(times, LEAST, MOST)


func set_belt(g: float) -> void:
	belt_g = clampf(g, BELT_LEAST, BELT_MOST)


## Does a jolt of so many g throw the driver out of the seat?
func throws(g: float) -> bool:
	return thrown and belt_g < BELT_MOST and g > belt_g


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
	if data.get("thrown") is bool:
		thrown = data["thrown"]
	if data.get("belt_g") is float:
		set_belt(data["belt_g"])
	for part: String in strength:
		if data.get(part) is float:
			set_strength(part, data[part])


func save(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
		return false
	var data := { "about": "How easily the rig is hurt, set in the damage panel on a drive (T). 1 is as built, 2 takes twice as much, %s never gives; on false is no damage at all. thrown: the driver can be thrown out of the seat by a jolt over belt_g g (%s never)." % [MOST, BELT_MOST], "on": on, "thrown": thrown, "belt_g": belt_g }
	data.merge(strength)
	file.store_string(JSON.stringify(data, "\t"))
	return true
