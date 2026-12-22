class_name Climate
extends RefCounted
## Temperatures in Cottage Hollow through the year, in degrees Fahrenheit. This is the average
## for each date. Weather adds the ups and downs of each day.

const YEAR_AVERAGE := 63.0
const SWING := 21.0
## The warmest point of the year falls in late July, 142 real days after Spring 1.
const WARMEST_REAL_DAY := 142.0
const NIGHT_AVERAGE := 40.0
const NIGHT_SWING := 17.0
## Nights lag a little, which puts the last frost near Spring 14 and the first near Autumn 14.
const WARMEST_REAL_NIGHT := 135.0


static func daytime_high(day: int) -> float:
	return YEAR_AVERAGE + SWING * _wave(day, WARMEST_REAL_DAY)


## The coldest moment of the night after this day.
static func night_low(day: int) -> float:
	return NIGHT_AVERAGE + NIGHT_SWING * _wave(day, WARMEST_REAL_NIGHT)


## 1 at the warmest time of year and -1 at the coldest.
static func _wave(day: int, warmest: float) -> float:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 0.5
	var real_day := day_of_year * GardenCalendar.REAL_DAYS_PER_YEAR / GardenCalendar.DAYS_PER_YEAR
	return cos(TAU * (real_day - warmest) / GardenCalendar.REAL_DAYS_PER_YEAR)


## Soil warms and cools more slowly than the air.
static func soil(day: int) -> float:
	return lerpf(daytime_high(maxi(day - 6, 1)), YEAR_AVERAGE, 0.25) - 4.0


## How much of a good day's light the season gives, from 0 to 1.
static func light(day: int) -> float:
	return 0.6 if GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER else 1.0
