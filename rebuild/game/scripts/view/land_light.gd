class_name LandLight
extends RefCounted
## The colour distant land shows: its own colour, lit by a sun that stands still, then lost to the haze.

var haze := Color("dbd1bd")
var haze_km := 45.0
var _sun_east := 0.0   # the way to the sun, one long
var _sun_north := 0.0
var _sun_up := 1.0
var shade := 0.45     # how bright ground is with no sun on it, where level ground in the sun is 1
var _sun := 0.55       # how much the sun adds to ground square on to it


## look: the "sun", "shade" and haze of data/backdrop.json. The sun's bearing there is for the southern
## half of the world, where it stands in the north; north of the equator it stands as far round to the south.
func _init(look: Dictionary, north_of_equator: bool = false) -> void:
	haze = Color(String(look["haze"]))
	haze_km = look["haze_km"]
	var bearing := deg_to_rad(look["sun"]["bearing_deg"])
	var height := deg_to_rad(look["sun"]["height_deg"])
	_sun_east = sin(bearing) * cos(height)
	_sun_north = cos(bearing) * cos(height) * (-1.0 if north_of_equator else 1.0)
	_sun_up = sin(height)
	shade = look["shade"]
	_sun = (1.0 - shade) / _sun_up  # level ground in the sun shows its own colour


## How much of land's colour the air has taken at a real distance, 0..1.
func hazed(km: float) -> float:
	return 1.0 - exp(-km / haze_km)


## How much brighter ground gets for each metre per metre it falls in the direction `heading` (east, north);
## rising that way it gets darker by as much. Right for gentle slopes.
func along(heading: Vector2) -> float:
	return _sun * (_sun_east * heading.x + _sun_north * heading.y)


## The colour of ground that rises `along` per metre in the direction `heading` (east, north) and `back` per
## metre to the left of it, with `lost` of it gone to the haze.
func lit(ground: Color, along: float, back: float, heading: Vector2, lost: float) -> Color:
	# the ground's normal is (-along, -back, 1) in (heading, left of heading, up)
	var toward := -along * (_sun_east * heading.x + _sun_north * heading.y) - back * (_sun_north * heading.x - _sun_east * heading.y) + _sun_up
	var light := shade + _sun * maxf(toward / sqrt(along * along + back * back + 1.0), 0.0)
	return Color(lerpf(ground.r * light, haze.r, lost), lerpf(ground.g * light, haze.g, lost), lerpf(ground.b * light, haze.b, lost))
