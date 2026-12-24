extends RefCounted
## Day one of each rotation brings back the original six butterflies.
const GUIDE := preload("res://src/garden/field_guide.gd")
const ORIGINAL := 6
const CYCLE := 11
const IDS := ["blue", "lemon", "rose", "peacock", "copper", "snow"] + GUIDE.BUG_IDS
const NAMES := GUIDE.BUG_NAMES
const COLORS := GUIDE.BUG_COLORS
const REACH := 2.35


static func is_bee(index: int) -> bool:
	return index >= ORIGINAL + 10 and index < ORIGINAL + 20


static func species(path: int, day: int) -> int:
	var slot := (GardenCalendar.day_of_season(day) - 1) % CYCLE
	if slot == 0:
		return path - 1 if path > 0 else 2 + GardenCalendar.season_of(day)
	return ORIGINAL + (slot - 1) * 3 + path


static func trail(index: int) -> int:
	if index < ORIGINAL:
		return index + 1 if index < 2 else 0
	return (index - ORIGINAL) % 3


static func bird(path: int, day: int) -> int:
	return ((day - 1) * 3 + path) % GUIDE.BIRD_NAMES.size()


static func perching(hour: float) -> bool:
	return (hour >= 6.0 and hour < 7.0) or (hour >= 18.0 and hour < 21.0)


static func next_visit(index: int, day: int, hour: float, is_bird: bool) -> String:
	var path := index % 3 if is_bird else trail(index)
	var first := 1 if hour >= (21.0 if is_bird else 18.0) else 0
	for offset in range(first, GardenCalendar.DAYS_PER_YEAR + 1):
		var guest := bird(path, day + offset) if is_bird else species(path, day + offset)
		if guest == index:
			if offset == 0:
				return "Today"
			return "%s %d" % [GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(day + offset)], GardenCalendar.day_of_season(day + offset)]
	return ""


static func flying(hour: float) -> bool:
	return hour >= 7.0 and hour < 18.0
