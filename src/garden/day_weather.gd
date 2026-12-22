class_name DayWeather
extends RefCounted
## The weather of one day and the night after it. Temperatures are in degrees Fahrenheit.

enum Kind { SUN, CLOUD, FOG, DRIZZLE, RAIN, STORM, WIND, HAIL, SNOW, HEAT }

const NAMES: Array[String] = [
	"Sunny", "Cloudy", "Foggy", "Drizzle", "Rain", "Storm", "Windy", "Hail", "Snow", "Heatwave",
]
## Soil moisture that a whole day of it brings.
const RAINFALL: Array[float] = [0.0, 0.0, 0.05, 0.3, 0.7, 0.9, 0.0, 0.3, 0.12, 0.0]
## How much of a clear day's light gets through.
const LIGHT: Array[float] = [1.0, 0.95, 0.9, 0.88, 0.82, 0.8, 1.0, 0.85, 0.85, 1.0]
## How fast soil dries, compared with a clear day.
const DRYING: Array[float] = [1.0, 0.75, 0.6, 0.5, 0.4, 0.5, 1.25, 0.6, 0.5, 1.7]
const CLOUDS: Array[float] = [0.35, 0.85, 0.8, 0.9, 1.0, 1.0, 0.5, 0.9, 1.0, 0.1]
const BREEZE: Array[float] = [0.3, 0.35, 0.05, 0.3, 0.45, 1.0, 0.9, 0.6, 0.25, 0.1]
const FREEZING := 32.0
## Below this, frost ends tender plants instead of only nipping them.
const HARD_FROST := 28.0
## Hours for a shower to build up or fade away.
const RAMP := 0.4

var day := 1
var climate := Climate.here()
var kind := Kind.SUN
var high := 65.0
## The coldest moment of the coming night.
var low := 45.0
## When the fog, rain, snow or hail starts and ends. Both are 0 on dry days.
var starts := 0.0
var ends := 0.0


## An average day for the date, for looking ahead further than the forecast.
static func usual(for_day: int) -> DayWeather:
	var weather := DayWeather.new()
	weather.day = for_day
	weather.high = weather.climate.daytime_high(for_day)
	weather.low = maxf(weather.climate.night_low(for_day), FREEZING + 1.0)
	return weather


func name_text() -> String:
	return NAMES[kind]


func rainfall() -> float:
	return RAINFALL[kind]


## How much of the day's rain has come down by this hour, from 0 to 1.
func fallen_by(hour: float) -> float:
	return clampf(inverse_lerp(starts, ends, hour), 0.0, 1.0) if ends > starts else 0.0


## How hard it is coming down right now, from 0 to 1.
func strength_at(hour: float) -> float:
	if ends <= starts:
		return 0.0
	return smoothstep(starts - RAMP, starts + RAMP, hour) * (1.0 - smoothstep(ends - RAMP, ends + RAMP, hour))


func light() -> float:
	return LIGHT[kind] * climate.light(day)


func has_frost() -> bool:
	return low <= FREEZING


func has_hard_frost() -> bool:
	return low < HARD_FROST


func is_wet() -> bool:
	return rainfall() >= RAINFALL[Kind.DRIZZLE]
