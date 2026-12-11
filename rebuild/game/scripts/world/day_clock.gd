class_name DayClock
extends RefCounted
## The time of day and the day of the year, and what they do to the light: where the sun and the moon stand
## over a place, the colour of the sky, and what the daylight makes of the colours of things. The sun keeps its
## real seasons: on a day of the year it stands over the latitude it really does (its declination), so the
## days are long in summer and short in winter, the sun never sets near the pole in summer and never rises
## there in winter, in both hemispheres. The moon is always full: it stands opposite the sun.

const SKY_ACROSS := 0.84   # of the screen's width lies between where the sun comes up and where it goes down
const SKY_UP := 0.4        # screen heights above the horizon it stands at noon
const SKY_UNDER := 0.04    # screen heights under the horizon by which it is no longer drawn
const START_HOUR := 9.0
const DAY_MINUTES := 40.0   # real minutes a day and a night take, as the game comes
const NO_PLACE := -25.0     # the latitude of ground that is nowhere on a map
const YEAR_DAYS := 365      # no leap years
const EQUINOX := 79         # the day of the year (0 is 1 January) of the March equinox, 21 March: the sun stands over the equator
const TILT := 23.44         # degrees: how far north and south of the equator the sun goes over the year
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const MONTH_DAYS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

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
var day := DayClock.today()     # the day of the year, 0 (1 January) to 364: a new trip sets off on today's date
var year := 1                   # the year of the trip, counted from 1; it turns over after 31 December


## Let `seconds` of real time go by.
func pass_time(seconds: float) -> void:
	if day_minutes > 0.0:
		_go_on(seconds / (day_minutes * 60.0) * 24.0)


## Work that takes `minutes` of the day is done: the clock goes on by that much, whatever a day lasts.
func spend(minutes: float) -> void:
	_go_on(minutes / 60.0)


# The hands go on by so many hours; past midnight it is the next day, and past 31 December the next year.
func _go_on(hours: float) -> void:
	var days := floori((hour + hours) / 24.0)
	hour = fposmod(hour + hours, 24.0)
	elapsed += hours
	if days != 0:
		set_day(day + days)


## Set the day of the year (0 is 1 January); one past the year's end is the next year's first.
func set_day(to: int) -> void:
	year = maxi(year + floori(float(to) / YEAR_DAYS), 1)
	day = posmod(to, YEAR_DAYS)


## Today's date on the player's own calendar, as a day of the year (0 is 1 January).
static func today() -> int:
	if Seasons.left_out:
		return EQUINOX
	var now := Time.get_date_dict_from_system()
	return day_of(int(now["month"]), int(now["day"]))


## The day of the year (0 is 1 January) of a day of a month (1 to 12, 1 to 31).
static func day_of(month: int, of_month: int) -> int:
	var at := 0
	for m in clampi(month, 1, 12) - 1:
		at += MONTH_DAYS[m]
	return clampi(at + of_month - 1, 0, YEAR_DAYS - 1)


## The month (0 is January) a day of the year falls in, and how far through it the day is (0 to 1 at its middle 0.5).
static func month_of(of_year: int) -> Vector2:
	var left := posmod(of_year, YEAR_DAYS)
	for m in 12:
		if left < MONTH_DAYS[m]:
			return Vector2(m, (left + 0.5) / MONTH_DAYS[m])
		left -= MONTH_DAYS[m]
	return Vector2(11, 1.0)


## A day of the year as a calendar shows it: "11 Dec".
static func date_words(of_year: int) -> String:
	var left := posmod(of_year, YEAR_DAYS)
	for m in 12:
		if left < MONTH_DAYS[m]:
			return "%d %s" % [left + 1, MONTHS[m]]
		left -= MONTH_DAYS[m]
	return "31 Dec"


## The trip's date: "11 Dec, year 1".
func date() -> String:
	return "%s, year %d" % [DayClock.date_words(day), year]


## How far north of the equator the sun stands today, in degrees (south is less than 0): over the equator at
## the equinoxes, over the Tropic of Cancer about 20 June and over the Tropic of Capricorn about 20 December.
## (A sine over the year: the real one is a day or two out at most.)
static func declination(of_year: float) -> float:
	return TILT * sin(TAU * (of_year - EQUINOX) / YEAR_DAYS)


# The day of the year to the hour, counted from its midday: the equinox day's noon is EQUINOX itself.
func _year_day() -> float:
	return day + (hour - 12.0) / 24.0


## The hours the sun comes up and goes down at a latitude today, as a Vector2 (rise, set), for the middle of
## the sun crossing the horizon. Where it stays up all day (the midnight sun) rise is 0 and set 24; where it
## stays down (the polar night) both are 12.
func sun_hours(latitude: float) -> Vector2:
	return DayClock._up_hours(latitude, DayClock.declination(_year_day()))


static func _up_hours(latitude: float, declination_deg: float) -> Vector2:
	var across := -tan(deg_to_rad(latitude)) * tan(deg_to_rad(declination_deg))   # the cosine of the half day's turn
	if across <= -1.0:
		return Vector2(0.0, 24.0)
	if across >= 1.0:
		return Vector2(12.0, 12.0)
	var half := rad_to_deg(acos(across)) / 15.0
	return Vector2(12.0 - half, 12.0 + half)


## Where the sun shows on the screen at an hour of the day: x in screen widths right of the middle, y in
## screen heights above the horizon. It comes up at the left at six, stands highest in the middle at noon
## and goes down at the right at six, whichever way a drive runs: the drive is seen from the side, and a
## sun or a moon that swung across the sky at every bend of the route would be the route's doing, not the
## day's. The light itself (sun_height, daylight) keeps the same hours. Under the horizon it is down.
static func on_screen(at_hour: float) -> Vector2:
	var turn := (fposmod(at_hour, 24.0) - 6.0) / 12.0 * PI
	return Vector2(-0.5 * SKY_ACROSS * cos(turn), SKY_UP * sin(turn))


## Where the sun shows on the screen today at a latitude (the moon: `moon` true, at the hour it is). It is
## on_screen's arc, made to fit the day: it comes up at the left at sunrise and goes down at the right at
## sunset, whatever hours those are, and stands as high at noon as the sun really does, to SKY_UP for a sun
## 30 degrees up or more (a low winter sun stays low). Under the midnight sun it never reaches the horizon;
## in the polar night it never comes over it.
func on_screen_at(latitude: float, moon_too: bool = false) -> Vector2:
	var at_hour := fposmod(hour + (12.0 if moon_too else 0.0), 24.0)
	var leans := DayClock.declination(_year_day()) * (-1.0 if moon_too else 1.0)   # a full moon stands where the sun will in half a year
	var up := DayClock._up_hours(latitude, leans)
	var turn := 0.0
	if up.y - up.x <= 0.0 or up.y - up.x >= 24.0:   # it does not rise or set: across with the hours, as at an equinox
		turn = (at_hour - 6.0) / 12.0 * PI
	elif at_hour >= up.x and at_hour <= up.y:   # up: from the left at rising to the right at setting
		turn = (at_hour - up.x) / (up.y - up.x) * PI
	else:   # down: on round under the horizon to the next rising
		turn = PI + fposmod(at_hour - up.y, 24.0) / (24.0 - (up.y - up.x)) * PI
	var height := _in_the_sky(at_hour, latitude, leans).z   # the sine of how high it truly stands
	var noon := sin(deg_to_rad(maxf(90.0 - absf(latitude - leans), 30.0)))
	return Vector2(-0.5 * SKY_ACROSS * cos(turn), SKY_UP * height / noon)


## The way to the sun from a place at this latitude: east, north and up, one long.
func sun(latitude: float) -> Vector3:
	return _in_the_sky(hour, latitude, DayClock.declination(_year_day()))


## The way to the moon: full, so opposite the sun.
func moon(latitude: float) -> Vector3:
	return _in_the_sky(hour + 12.0, latitude, -DayClock.declination(_year_day()))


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


# The way to something in the sky that stands over `declination` degrees of latitude: east, north and up.
static func _in_the_sky(at_hour: float, latitude: float, declination_deg: float = 0.0) -> Vector3:
	var turn := deg_to_rad((at_hour - 12.0) * 15.0)   # past the meridian
	var lat := deg_to_rad(latitude)
	var over := deg_to_rad(declination_deg)
	return Vector3(-cos(over) * sin(turn), cos(lat) * sin(over) - sin(lat) * cos(over) * cos(turn), sin(lat) * sin(over) + cos(lat) * cos(over) * cos(turn))


static func _look(height: float, what: int) -> Color:
	if height <= LOOKS[0][0]:
		return LOOKS[0][what]
	for n in range(1, LOOKS.size()):
		if height <= LOOKS[n][0]:
			return (LOOKS[n - 1][what] as Color).lerp(LOOKS[n][what], (height - LOOKS[n - 1][0]) / (LOOKS[n][0] - LOOKS[n - 1][0]))
	return LOOKS[-1][what]
