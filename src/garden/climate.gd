class_name Climate
extends RefCounted
## Temperatures in Cottage Hollow through the year, in degrees Fahrenheit. This is the average
## for each date. Day-to-day weather arrives in a later stage.

const YEAR_AVERAGE := 63.0
const SWING := 21.0
## The warmest point of the year falls in late July, 142 real days after Spring 1.
const WARMEST_REAL_DAY := 142.0


static func daytime_high(day: int) -> float:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 0.5
	var real_day := day_of_year * GardenCalendar.REAL_DAYS_PER_YEAR / GardenCalendar.DAYS_PER_YEAR
	return YEAR_AVERAGE + SWING * cos(TAU * (real_day - WARMEST_REAL_DAY) / GardenCalendar.REAL_DAYS_PER_YEAR)


## Soil warms and cools more slowly than the air.
static func soil(day: int) -> float:
	return lerpf(daytime_high(maxi(day - 6, 1)), YEAR_AVERAGE, 0.25) - 4.0


## How much of a good day's light the season gives, from 0 to 1.
static func light(day: int) -> float:
	return 0.6 if GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER else 1.0
