class_name DayClock
extends RefCounted
## The time of day, and what it does to the light: where the sun and the moon stand over a place, the
## colour of the sky, and what the daylight makes of the colours of things. The year stands still at an
## equinox, so everywhere the sun is up from six to six, and the moon is always full: it rises as the sun sets.

const SKY_ACROSS := 0.84   # of the screen's width lies between where the sun comes up and where it goes down
const SKY_UP := 0.4        # screen heights above the horizon it stands at noon
const SKY_UNDER := 0.04    # screen heights under the horizon by which it is no longer drawn
const START_HOUR := 9.0
const DAY_MINUTES := 40.0   # real minutes a day and a night take, as the game comes
const NO_PLACE := -25.0     # the latitude of ground that is nowhere on a map

# By the sun's height in degrees: what daylight makes of a thing's own colour, what it makes of the far
# haze (and so of the foot of the sky), and the colour of the top of the sky.
const LOOKS := [
	[-18.0, Color(0.16, 0.19, 0.33), Color(0.07, 0.09, 0.19), Color(0.015, 0.025, 0.07)],
	[-12.0, Color(0.22, 0.25, 0.42), Color(0.14, 0.16, 0.30), Color(0.03, 0.05, 0.13)],
	[-6.0, Color(0.42, 0.42, 0.58), Color(0.56, 0.42, 0.50), Color(0.08, 0.12, 0.28)],
	[0.0, Color(0.95, 0.68, 0.48), Color(1.12, 0.70, 0.44), Color(0.20, 0.28, 0.52)],
	[8.0, Color(1.0, 0.92, 0.80), Color(1.08, 0.95, 0.82), Color(0.25, 0.42, 0.70)],
	[25.0, Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), Color(0.24, 0.47, 0.78)],
]

var hour := START_HOUR          # 0 to 24
var day_minutes := DAY_MINUTES  # 0: time stands still
var elapsed := 0.0              # hours that have gone by, however the hands have been set: deadlines are kept by this


## Let `seconds` of real time go by.
func pass_time(seconds: float) -> void:
	if day_minutes > 0.0:
		var hours := seconds / (day_minutes * 60.0) * 24.0
		hour = fposmod(hour + hours, 24.0)
		elapsed += hours


## Work that takes `minutes` of the day is done: the clock goes on by that much, whatever a day lasts.
func spend(minutes: float) -> void:
	hour = fposmod(hour + minutes / 60.0, 24.0)
	elapsed += minutes / 60.0


## Where the sun shows on the screen at an hour of the day: x in screen widths right of the middle, y in
## screen heights above the horizon. It comes up at the left at six, stands highest in the middle at noon
## and goes down at the right at six, whichever way a drive runs: the drive is seen from the side, and a
## sun or a moon that swung across the sky at every bend of the route would be the route's doing, not the
## day's. The light itself (sun_height, daylight) keeps the same hours. Under the horizon it is down.
static func on_screen(at_hour: float) -> Vector2:
	var turn := (fposmod(at_hour, 24.0) - 6.0) / 12.0 * PI
	return Vector2(-0.5 * SKY_ACROSS * cos(turn), SKY_UP * sin(turn))


## The way to the sun from a place at this latitude: east, north and up, one long.
func sun(latitude: float) -> Vector3:
	return _in_the_sky(hour, latitude)


## The way to the moon.
func moon(latitude: float) -> Vector3:
	return _in_the_sky(hour + 12.0, latitude)


## How high the sun stands, in degrees; under 0 it is down.
func sun_height(latitude: float) -> float:
	return rad_to_deg(asin(sun(latitude).z))


## What the daylight makes of a thing's own colour: white at midday, warm when the sun is low, dim and
## blue by the moon.
func daylight(latitude: float) -> Color:
	return _look(sun_height(latitude), 1)


## What it makes of the far haze, which is the colour of the foot of the sky.
func haze_light(latitude: float) -> Color:
	return _look(sun_height(latitude), 2)


## The colour of the top of the sky.
func zenith(latitude: float) -> Color:
	return _look(sun_height(latitude), 3)


## How far the night has come on: 0 while the sun is up, 1 when the stars are all out.
func night(latitude: float) -> float:
	return smoothstep(-2.0, -14.0, sun_height(latitude))


## The time as a clock on the dash would show it: "2:35 PM".
func words() -> String:
	var minutes := int(hour * 60.0) % 1440
	var by_twelve := (minutes / 60) % 12
	return "%d:%02d %s" % [12 if by_twelve == 0 else by_twelve, minutes % 60, "AM" if minutes < 720 else "PM"]


func _in_the_sky(at_hour: float, latitude: float) -> Vector3:
	var turn := deg_to_rad((at_hour - 12.0) * 15.0)   # past the meridian
	var lat := deg_to_rad(latitude)
	return Vector3(-sin(turn), -sin(lat) * cos(turn), cos(lat) * cos(turn))


static func _look(height: float, what: int) -> Color:
	if height <= LOOKS[0][0]:
		return LOOKS[0][what]
	for n in range(1, LOOKS.size()):
		if height <= LOOKS[n][0]:
			return (LOOKS[n - 1][what] as Color).lerp(LOOKS[n][what], (height - LOOKS[n - 1][0]) / (LOOKS[n][0] - LOOKS[n - 1][0]))
	return LOOKS[-1][what]
