class_name Weather
extends RefCounted
## The weather on a drive: clear, cloudy, overcast, rain, storm, snow or fog, one spell after another. Left to
## itself ("As the place and season") it draws each next spell from the season where the rig is (Seasons.at):
## the wetter the season the more cloud and rain, and where snow lies or the water is frozen what falls is snow.
## The player can hold one kind with the Weather slider on the drive's Land and day panel. From the reviewed
## seasonal weather research of 2026-12-10 (its third clock, the passing weather, on top of the season).
## What it makes of the drive eases in and out over EASE_S: how cloudy the sky (and how dim the light), how
## hard it rains or snows, how thick the fog, how hard the wind blows, and how wet the ground has got (it soaks
## in the rain and dries after it). Driving reads these each frame; the ground's grip goes by `wet`.

enum { AS_PLACE, CLEAR, CLOUDY, OVERCAST, RAIN, STORM, SNOW, FOG }
const NAMES := ["As the place and season", "Clear", "Cloudy", "Overcast", "Rain", "Storm", "Snow", "Fog"]
const WORDS := ["", "Clear", "Cloudy", "Overcast", "Rain", "Storm", "Snow", "Fog"]
# What each kind is like: cloud 0..1, rain 0..1, snow falling 0..1, fog 0..1, wind 0..1
const LOOK := {
	CLEAR: [0.0, 0.0, 0.0, 0.0, 0.25],
	CLOUDY: [0.45, 0.0, 0.0, 0.0, 0.45],
	OVERCAST: [0.85, 0.0, 0.0, 0.12, 0.45],
	RAIN: [0.92, 0.55, 0.0, 0.3, 0.6],
	STORM: [1.0, 1.0, 0.0, 0.45, 1.0],
	SNOW: [0.9, 0.0, 0.7, 0.45, 0.5],
	FOG: [0.6, 0.0, 0.0, 1.0, 0.08],
}
const EASE_S := 40.0            # seconds for the weather to change most of the way to the next spell's
const SPELL_S := [240.0, 720.0] # a spell lasts between these many seconds of driving
const SOAKS_S := 480.0          # in a downpour the ground is wholly wet after this long (a light rain takes longer)
const DRIES_S := 1500.0         # and dries out again over this long after it stops (in sun; slower under cloud)
const COLD_SNOW := 0.3          # where this much of the ground lies under snow, or of the water is frozen, it snows, not rains
const SEEN_CLEAR_M := 20000.0   # how far one sees in no fog at all (the haze of the land behind does the rest)
const SEEN_FOG_M := 120.0       # and in the thickest fog

var chosen := AS_PLACE          # the Weather slider: AS_PLACE, or the kind held
var kind := CLEAR               # the spell now
var cloud := 0.0                # the eased values now, each 0..1
var rain := 0.0
var snow := 0.0
var fog := 0.0
var wind := 0.25
var wet := 0.0                  # how wet the rain has made the ground, 0 dry to 1 soaked
var _left_s := 0.0              # seconds left of this spell
var _rng := RandomNumberGenerator.new()


func _init(seed_from: int = 0) -> void:
	_rng.seed = seed_from


## A first spell for the place, shown at once (not eased in): the weather a drive sets off in.
func start(here: Dictionary) -> void:
	kind = _held(here) if chosen != AS_PLACE else _draw(here)
	_left_s = _rng.randf_range(SPELL_S[0], SPELL_S[1])
	var look: Array = LOOK[kind]
	cloud = look[0]
	rain = look[1]
	snow = look[2]
	fog = look[3]
	wind = look[4]
	wet = clampf(rain * 0.8, 0.0, 1.0)   # it has been raining a while when the drive sets off in rain


## Hold one kind (the slider), or AS_PLACE to let it go by the place again from the next spell.
func choose(what: int, here: Dictionary) -> void:
	chosen = what
	kind = _held(here) if what != AS_PLACE else _draw(here)
	_left_s = _rng.randf_range(SPELL_S[0], SPELL_S[1])


## Move on by `delta` seconds at a place (Seasons.at there, or {} for no seasons).
func step(delta: float, here: Dictionary) -> void:
	_left_s -= delta
	if _left_s <= 0.0:
		_left_s = _rng.randf_range(SPELL_S[0], SPELL_S[1])
		kind = _held(here) if chosen != AS_PLACE else _draw(here)
	elif chosen != AS_PLACE:
		kind = _held(here)
	var look: Array = LOOK[kind]
	var ease := 1.0 - exp(-delta * 2.3 / EASE_S)   # most of the way (90%) over EASE_S
	cloud = lerpf(cloud, look[0], ease)
	rain = lerpf(rain, look[1], ease)
	snow = lerpf(snow, look[2], ease)
	fog = lerpf(fog, look[3], ease)
	wind = lerpf(wind, look[4], ease)
	if rain > 0.05:
		wet = minf(wet + delta * rain / SOAKS_S, 1.0)
	else:
		wet = maxf(wet - delta * (1.0 - 0.6 * cloud) / DRIES_S, 0.0)


## How far one sees through the fog now (metres).
func seen_m() -> float:
	return SEEN_CLEAR_M * pow(SEEN_FOG_M / SEEN_CLEAR_M, fog)


## The weather in a word or two, for the line along the top ("Rain, the ground wet").
func words() -> String:
	var said: String = WORDS[kind]
	if wet > 0.6:
		said += ", the ground soaked"
	elif wet > 0.2:
		said += ", the ground wet"
	return said


# A held kind as the place has it: rain where it is cold enough to snow falls as snow, and the other way round.
func _held(here: Dictionary) -> int:
	if chosen == RAIN or chosen == STORM:
		return SNOW if _cold(here) and chosen == RAIN else chosen
	return chosen


func _cold(here: Dictionary) -> bool:
	return float(here.get("snow", 0.0)) >= COLD_SNOW or float(here.get("frozen", 0.0)) >= COLD_SNOW


# The next spell, drawn by the season: in the wet season clouds and rain are likelier, in the dry clear skies;
# fog most where it is wet; where it is cold, snow in place of rain and storm.
func _draw(here: Dictionary) -> int:
	var wet_season := clampf(float(here.get("wet", 0.3)), 0.0, 1.0)
	var cold := _cold(here)
	var weights := {
		CLEAR: 0.6 + 3.0 * (1.0 - wet_season),
		CLOUDY: 1.4,
		OVERCAST: 0.5 + 1.0 * wet_season,
		RAIN: 0.0 if cold else 0.15 + 1.6 * wet_season,
		STORM: 0.0 if cold else 0.05 + 0.45 * wet_season,
		SNOW: 0.25 + 1.2 * wet_season if cold else 0.0,
		FOG: 0.2 + 0.5 * wet_season,
	}
	var total := 0.0
	for w in weights.values():
		total += w
	var pick := _rng.randf() * total
	for k in weights:
		pick -= weights[k]
		if pick <= 0.0:
			return k
	return CLEAR
