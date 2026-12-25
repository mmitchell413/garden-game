extends Weather
## Weather that is whatever the gallery asks for, on every day and at every hour.

const MILD := Vector2(68.0, 50.0)

var kind := DayWeather.Kind.SUN
var has_frost := false
var snow := 0.0


func choose(new_kind: DayWeather.Kind, frost: bool, new_snow: float) -> void:
	kind = new_kind
	has_frost = frost
	snow = new_snow
	_days.clear()


func _make_day(day: int) -> DayWeather:
	var made := DayWeather.new()
	made.day = day
	made.climate = climate
	made.kind = kind
	made.high = MILD.x
	made.low = MILD.y
	if kind == DayWeather.Kind.HEAT:
		made.high = 98.0
	elif kind == DayWeather.Kind.SNOW:
		made.high = 33.0
	if has_frost or kind == DayWeather.Kind.SNOW:
		made.low = 24.0
	if TIMES.has(kind):
		# From well before the day begins until well after it ends.
		made.starts = -4.0
		made.ends = 30.0
	return made


func snow_depth(_day: int, _hour: float) -> float:
	return snow
