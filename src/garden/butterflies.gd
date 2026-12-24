extends RefCounted
## The insects and birds along the flower trails. Each garden has its own. See wild_homes.gd.
const GUIDE := preload("res://src/garden/field_guide.gd")
const HOMES := preload("res://src/garden/wild_homes.gd")
const ORIGINAL := 6
const IDS := ["blue", "lemon", "rose", "peacock", "copper", "snow"] + GUIDE.BUG_IDS
const NAMES := GUIDE.BUG_NAMES
const COLORS := GUIDE.BUG_COLORS
const REACH := 2.35


static func is_bee(index: int) -> bool:
	return index >= ORIGINAL + 10 and index < ORIGINAL + 20


## Each path of a garden has its own guest, and they change places every day.
static func species(path: int, day: int, place_id := Place.here.id) -> int:
	var pool := HOMES.bugs(place_id)
	return pool[((day - 1) * 3 + path) % pool.size()]


static func bird(path: int, day: int, place_id := Place.here.id) -> int:
	var pool := HOMES.birds(place_id, GardenCalendar.season_of(day))
	return pool[((day - 1) * 3 + path) % pool.size()]


static func perching(hour: float) -> bool:
	return (hour >= 6.0 and hour < 7.0) or (hour >= 18.0 and hour < 21.0)


## The day and path where an animal can next be seen in the garden everyone is in, as
## {"day", "path"}, or an empty dictionary if it lives elsewhere.
static func next_sighting(index: int, day: int, hour: float, is_bird: bool) -> Dictionary:
	var first := 1 if hour >= (21.0 if is_bird else 18.0) else 0
	for offset in range(first, GardenCalendar.DAYS_PER_YEAR + 1):
		for path in Market.TRAILS.size():
			if index == (bird(path, day + offset) if is_bird else species(path, day + offset)):
				return {"day": day + offset, "path": path}
	return {}


## "Today", a date here, or the garden to look in.
static func next_visit(index: int, day: int, hour: float, is_bird: bool, opened := {}) -> String:
	var visit := next_sighting(index, day, hour, is_bird)
	if visit.is_empty():
		return HOMES.home_of(GUIDE.BIRD_NAMES[index] if is_bird else NAMES[index], opened, GardenCalendar.season_of(day))
	if visit.day == day:
		return "Today"
	return "%s %d" % [GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(visit.day)], GardenCalendar.day_of_season(visit.day)]


static func flying(hour: float) -> bool:
	return hour >= 7.0 and hour < 18.0
