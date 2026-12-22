class_name Climate
extends RefCounted
## What the weather is usually like in one garden through the year, in degrees Fahrenheit.
## This is the average for each date. Weather adds the ups and downs of each day.

## The warmest point of the year falls in late July, 142 real days after Spring 1.
const WARMEST_REAL_DAY := 142.0
## Nights lag a little, which puts Cottage Hollow's last frost near Spring 14 and its first
## near Autumn 14.
const WARMEST_REAL_NIGHT := 135.0
## How much colder than usual a cold night can be.
const COLD_SPELL := 4.0
## A plant of the tropics can live outdoors where winter days come this near to what it likes.
const NEAR_ENOUGH := 6.0
## The order in which weather has always been drawn, so that no garden's past weather changes.
const KINDS: Array[String] = ["sun", "cloud", "fog", "drizzle", "rain", "wind", "storm", "snow"]

## Between these days of the year nights stay above freezing.
var last_frost := 0
var first_frost := 0
## Spring frosts after this day are light ones, which nip plants without ending them.
var last_hard_frost := 0
## How far warm and cool spells take a day from the average.
var spell := 0.0
## How fast soil dries here, compared with Cottage Hollow.
var drying := 1.0
## Clouds and dry spells slow plants a little, so forecasts count on this share of a good night.
var clearness := 0.9
## How much cloud and rain usually take off a day's warmth, beyond what clearness allows for.
var cooling := 0.0
## The first day of a new garden, whose weather is kept gentle.
var first_day := 1
## The days of the year between which each year's hailstorms, heatwaves and snowy spells begin.
var hail: Array = []
var heatwaves: Array = []
var snow: Array = []

var _day_average := 0.0
var _day_swing := 0.0
var _night_average := 0.0
var _night_swing := 0.0
## The light of a good day in each season, from 0 to 1.
var _light: Array = []
var _chances: Array[Dictionary] = []


## The climate of the garden everyone is in.
static func here() -> Climate:
	return Place.here.climate


func _init(entry: Dictionary, begins_on: int) -> void:
	first_day = begins_on
	_day_average = entry["high"][0]
	_day_swing = entry["high"][1]
	_night_average = entry["night"][0]
	_night_swing = entry["night"][1]
	spell = entry["spell"]
	drying = entry["drying"]
	clearness = entry.get("clearness", 0.9)
	cooling = entry.get("cooling", 0.0)
	last_frost = int(entry["last_frost"])
	first_frost = int(entry["first_frost"])
	last_hard_frost = int(entry["last_hard_frost"])
	hail = entry["hail"]
	heatwaves = entry["heatwaves"]
	snow = entry["snow"]
	_light = entry["light"]
	for season: Dictionary in entry["chances"]:
		var chances := {}
		for kind in KINDS:
			if season[kind] > 0:
				chances[DayWeather.Kind[kind.to_upper()]] = int(season[kind])
		_chances.append(chances)


func daytime_high(day: int) -> float:
	return _day_average + _day_swing * _wave(day, WARMEST_REAL_DAY)


## The coldest moment of the night after this day.
func night_low(day: int) -> float:
	return _night_average + _night_swing * _wave(day, WARMEST_REAL_NIGHT)


## 1 at the warmest time of year and -1 at the coldest.
static func _wave(day: int, warmest: float) -> float:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 0.5
	var real_day := day_of_year * GardenCalendar.REAL_DAYS_PER_YEAR / GardenCalendar.DAYS_PER_YEAR
	return cos(TAU * (real_day - warmest) / GardenCalendar.REAL_DAYS_PER_YEAR)


## Soil warms and cools more slowly than the air.
func soil(day: int) -> float:
	return lerpf(daytime_high(maxi(day - 6, 1)), _day_average, 0.25) - 4.0


## How much of a good day's light the season gives, from 0 to 1.
func light(day: int) -> float:
	return _light[GardenCalendar.season_of(day)]


## Chances out of 100 for each kind of day. Heatwaves, hail and snowy spells come on top.
func chances(day: int) -> Dictionary:
	return _chances[GardenCalendar.season_of(day)]


func has_frost() -> bool:
	return last_frost > 0


## Whether winters are cold enough for the plants that need to be chilled.
func has_chill() -> bool:
	return _night_average - _night_swing < Species.CHILL_BELOW


## Whether a plant of the tropics needs a heated glasshouse here.
func needs_glass(species: Species) -> bool:
	return species.wants_glass and (_night_average - _night_swing - COLD_SPELL < species.hardy_to
		or _day_average - _day_swing < species.best_low - NEAR_ENOUGH)
