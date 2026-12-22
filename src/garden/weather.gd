class_name Weather
extends RefCounted
## All the weather a garden will ever have, worked out from one number. Every player's
## computer gets the same answer for the same day, so only that number is shared and saved,
## and a forecast is simply a look at the coming days.

const FORECAST_DAYS := 3
## Chances out of 100 for each kind of day. Heatwaves and hail are placed by hand below.
const CHANCES: Array[Dictionary] = [
	{DayWeather.Kind.SUN: 40, DayWeather.Kind.CLOUD: 18, DayWeather.Kind.FOG: 5, DayWeather.Kind.DRIZZLE: 14,
		DayWeather.Kind.RAIN: 14, DayWeather.Kind.WIND: 7, DayWeather.Kind.STORM: 2},
	{DayWeather.Kind.SUN: 60, DayWeather.Kind.CLOUD: 15, DayWeather.Kind.FOG: 1, DayWeather.Kind.DRIZZLE: 6,
		DayWeather.Kind.RAIN: 8, DayWeather.Kind.WIND: 4, DayWeather.Kind.STORM: 6},
	{DayWeather.Kind.SUN: 38, DayWeather.Kind.CLOUD: 20, DayWeather.Kind.FOG: 10, DayWeather.Kind.DRIZZLE: 10,
		DayWeather.Kind.RAIN: 12, DayWeather.Kind.WIND: 7, DayWeather.Kind.STORM: 3},
	{DayWeather.Kind.SUN: 40, DayWeather.Kind.CLOUD: 24, DayWeather.Kind.FOG: 6, DayWeather.Kind.WIND: 6,
		DayWeather.Kind.SNOW: 24},
]
## Hours at which each kind can start, and how long it lasts.
const TIMES := {
	DayWeather.Kind.FOG: [6.0, 6.0, 3.5, 5.5],
	DayWeather.Kind.DRIZZLE: [6.0, 12.0, 5.0, 9.0],
	DayWeather.Kind.RAIN: [6.0, 13.0, 5.0, 9.0],
	DayWeather.Kind.STORM: [12.0, 15.0, 3.0, 5.0],
	DayWeather.Kind.HAIL: [13.0, 16.0, 1.0, 1.6],
	DayWeather.Kind.SNOW: [6.0, 10.0, 8.0, 14.0],
}
const HEATWAVE_DAYS := 3
const HEATWAVE_EXTRA := 12.0
## Between these days of the year nights stay above freezing.
const LAST_FROST := 14
const FIRST_FROST := 70
## Spring frosts after this day are light ones, which nip plants without ending them.
const LAST_HARD_FROST := 5
const LIGHT_FROST := 30.0
## A new garden opens with mild days, so the first radish sprouts on the first night.
const GENTLE_DAYS := 2
const GENTLE_HIGH := 52.0
## Snow left on the ground is worked out from this many days before.
const SNOW_MEMORY := 14
const SNOW_PER_DAY := 0.55

var garden_seed := 0

var _days: Dictionary[int, DayWeather] = {}


func _init(from_seed := 0) -> void:
	garden_seed = from_seed


## Small enough to survive the arithmetic in _dice.
static func new_seed() -> int:
	return randi() % 1000000 + 1


func on(day: int) -> DayWeather:
	if not _days.has(day):
		_days[day] = _make_day(day)
	return _days[day]


## Snow lying on the ground, from 0 to 1. It builds up while it falls and melts by day.
func snow_depth(day: int, hour: float) -> float:
	var depth := 0.0
	for past in range(maxi(day - SNOW_MEMORY, 1), day):
		depth = _snow_after(depth, on(past), 1.0, 1.0)
	return _snow_after(depth, on(day), on(day).fallen_by(hour), clampf((hour - 9.0) / 9.0, 0.0, 1.0))


static func _snow_after(depth: float, weather: DayWeather, fallen: float, melted: float) -> float:
	if weather.kind == DayWeather.Kind.SNOW:
		return minf(depth + SNOW_PER_DAY * fallen, 1.0)
	return maxf(depth - maxf(weather.high - 34.0, 0.0) * 0.035 * melted, 0.0)


## A dice roll that belongs to one day (or year) and purpose.
func _dice(number: int, purpose: int) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = (garden_seed * 1000003 + number) * 31 + purpose
	# Neighboring seeds start out alike, so stir before use.
	for i in 3:
		dice.randi()
	return dice


func _make_day(day: int) -> DayWeather:
	var weather := DayWeather.new()
	weather.day = day
	var dice := _dice(day, 1)
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	# Warm and cool spells last a few days, with a little wobble on top.
	var spell := _spell(day) * 7.0 + dice.randf_range(-2.5, 2.5)
	weather.high = Climate.daytime_high(day) + spell
	weather.low = Climate.night_low(day) + spell * 0.8
	weather.kind = _pick_kind(day, day_of_year, dice)
	match weather.kind:
		DayWeather.Kind.HEAT:
			weather.high = maxf(weather.high, Climate.daytime_high(day)) + HEATWAVE_EXTRA
			weather.low += 8.0
		DayWeather.Kind.SUN:
			# Clear skies lose their warmth at night.
			weather.low -= 3.0
		DayWeather.Kind.SNOW:
			weather.high = minf(weather.high, 34.0)
			weather.low = minf(weather.low, 28.0)
		DayWeather.Kind.WIND, DayWeather.Kind.CLOUD:
			weather.high -= 2.0
		_:
			weather.high -= 5.0
			weather.low += 3.0
	if day_of_year > LAST_FROST and day_of_year < FIRST_FROST:
		weather.low = maxf(weather.low, DayWeather.FREEZING + 2.0)
	elif day_of_year > LAST_HARD_FROST and day_of_year <= LAST_FROST:
		weather.low = maxf(weather.low, LIGHT_FROST)
	if day <= GENTLE_DAYS:
		weather.high = maxf(weather.high, GENTLE_HIGH)
	# Whole degrees, so what the forecast shows is exactly what the plants feel.
	weather.high = roundf(weather.high)
	weather.low = roundf(minf(weather.low, weather.high - 6.0))
	if TIMES.has(weather.kind):
		var times: Array = TIMES[weather.kind]
		weather.starts = dice.randf_range(times[0], times[1])
		weather.ends = weather.starts + dice.randf_range(times[2], times[3])
	return weather


## Glides between a random value for every third day, from -1 to 1.
func _spell(day: int) -> float:
	var step := floori(day / 3.0)
	var from := _dice(step, 2).randf_range(-1.0, 1.0)
	var to := _dice(step + 1, 2).randf_range(-1.0, 1.0)
	return lerpf(from, to, smoothstep(0.0, 1.0, day / 3.0 - step))


func _pick_kind(day: int, day_of_year: int, dice: RandomNumberGenerator) -> DayWeather.Kind:
	# The very first days are gentle, and the first rain shows what rain is for.
	if day <= GENTLE_DAYS:
		return DayWeather.Kind.SUN
	if day == GENTLE_DAYS + 1:
		return DayWeather.Kind.RAIN
	if day_of_year == _hail_day(day):
		return DayWeather.Kind.HAIL
	for start in _heatwaves(day):
		if day_of_year >= start and day_of_year < start + HEATWAVE_DAYS:
			return DayWeather.Kind.HEAT
	if day_of_year in _snowy_days(day):
		return DayWeather.Kind.SNOW
	var chances := CHANCES[GardenCalendar.season_of(day)]
	var total := 0
	for kind: DayWeather.Kind in chances:
		total += chances[kind]
	var roll := dice.randi_range(1, total)
	for kind: DayWeather.Kind in chances:
		roll -= chances[kind]
		if roll <= 0:
			# Late winter and early spring turn cold drizzle into a last dusting of snow.
			if kind == DayWeather.Kind.SNOW and Climate.daytime_high(day) > 48.0:
				return DayWeather.Kind.DRIZZLE
			return kind
	return DayWeather.Kind.SUN


# Every year has one hailstorm, two heatwaves and a snowy spell, so no year feels plain.

func _hail_day(day: int) -> int:
	return _dice(GardenCalendar.year_of(day), 3).randi_range(20, 52)


func _heatwaves(day: int) -> Array[int]:
	var dice := _dice(GardenCalendar.year_of(day), 4)
	return [dice.randi_range(32, 38), dice.randi_range(44, 51)]


func _snowy_days(day: int) -> Array[int]:
	var start := _dice(GardenCalendar.year_of(day), 5).randi_range(90, 98)
	return [start, start + 1, start + 3]
