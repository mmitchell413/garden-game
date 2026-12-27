extends RefCounted
## The insects and birds that roam the garden. Each garden has its own. See wild_homes.gd.
const GUIDE := preload("res://src/garden/field_guide.gd")
const HOMES := preload("res://src/garden/wild_homes.gd")
const ORIGINAL := 6
const IDS := ["blue", "lemon", "rose", "peacock", "copper", "snow"] + GUIDE.BUG_IDS
const NAMES := GUIDE.BUG_NAMES
const COLORS := GUIDE.BUG_COLORS
const DAILY := 3
const BUG_RANGE := 3.0
const BIRD_RANGE := 6.0


static func photo_range(is_bird: bool) -> float:
	return BIRD_RANGE if is_bird else BUG_RANGE


static func is_bee(index: int) -> bool:
	return index >= ORIGINAL + 10 and index < ORIGINAL + 20


## The first three visitors keep their old rotation, including saved outings.
static func species(slot: int, day: int, place_id := Place.here.id) -> int:
	var pool := HOMES.bugs(place_id)
	return pool[((day - 1) * DAILY + slot) % pool.size()]


static func bird(slot: int, day: int, place_id := Place.here.id) -> int:
	var pool := HOMES.birds(place_id, GardenCalendar.season_of(day))
	return pool[((day - 1) * DAILY + slot) % pool.size()]


## Even on a butterfly day there is a local bee working the flower beds.
static func visitors(day: int, is_bird: bool, place_id := Place.here.id) -> Array[int]:
	var guests: Array[int] = []
	for slot in DAILY:
		guests.append(bird(slot, day, place_id) if is_bird else species(slot, day, place_id))
	if not is_bird and not guests.any(is_bee):
		var bees := HOMES.bugs(place_id).filter(is_bee)
		if not bees.is_empty():
			guests.append(bees[(day - 1) % bees.size()])
	return guests


static func perching(hour: float) -> bool:
	return (hour >= 6.0 and hour < 7.0) or (hour >= 18.0 and hour < 21.0)


## The next day this animal visits the current garden, or zero if it lives elsewhere.
static func next_sighting(index: int, day: int, hour: float, is_bird: bool) -> int:
	var first := 1 if hour >= (21.0 if is_bird else 18.0) else 0
	for offset in range(first, GardenCalendar.DAYS_PER_YEAR + 1):
		if index in visitors(day + offset, is_bird):
			return day + offset
	return 0


## "Today", a date, or the garden to look in.
static func next_visit(index: int, day: int, hour: float, is_bird: bool, opened := {}) -> String:
	var visit := next_sighting(index, day, hour, is_bird)
	if not visit:
		return HOMES.home_of(GUIDE.BIRD_NAMES[index] if is_bird else NAMES[index], opened, GardenCalendar.season_of(day))
	if visit == day:
		return "Today"
	return "%s %d" % [GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(visit)], GardenCalendar.day_of_season(visit)]


static func flying(hour: float) -> bool:
	return hour >= 7.0 and hour < 18.0
