class_name DayClock
extends RefCounted
## The time of day and the running day number. Holds no scene state, so tests can drive it.

## The waking day runs from 6 AM to midnight. The night is skipped while gnomes sleep.
const DAY_START_HOUR := 6.0
const DAY_END_HOUR := 24.0
const REAL_SECONDS_PER_DAY := 15.0 * 60.0
## All gardens share one day, so every garden the group opens after the first makes it longer.
const REAL_SECONDS_PER_GARDEN := 3.0 * 60.0

var day := 1
var hour := DAY_START_HOUR + 2.0


## Real seconds from morning to midnight, for a group with this many open gardens.
static func day_length(gardens: int) -> float:
	return REAL_SECONDS_PER_DAY + maxi(gardens - 1, 0) * REAL_SECONDS_PER_GARDEN


static func hours_in(seconds: float, gardens: int) -> float:
	return seconds * (DAY_END_HOUR - DAY_START_HOUR) / day_length(gardens)


## Moves time forward by real seconds. Returns true when a new day began.
func advance(seconds: float, gardens := 1) -> bool:
	return advance_hours(hours_in(seconds, gardens))


func advance_hours(hours: float) -> bool:
	hour += hours
	if hour < DAY_END_HOUR:
		return false
	start_next_day()
	return true


func start_next_day() -> void:
	day += 1
	hour = DAY_START_HOUR


func time_label() -> String:
	var minutes := floori(hour * 60.0 / 10.0) * 10
	var hour_24 := floori(minutes / 60.0) % 24
	var hour_12 := 12 if hour_24 % 12 == 0 else hour_24 % 12
	return "%d:%02d %s" % [hour_12, minutes % 60, "AM" if hour_24 < 12 else "PM"]
