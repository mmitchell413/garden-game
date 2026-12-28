extends RefCounted
## After the two that stay all year, each group of four follows the season order. Every
## garden's pond has its own fish. See wild_homes.gd.
const GUIDE := preload("res://src/garden/field_guide.gd")
const HOMES := preload("res://src/garden/wild_homes.gd")
const COLORS := GUIDE.FISH_COLORS
const NAMES := GUIDE.FISH_NAMES
const IDS := GUIDE.FISH_IDS
const MIN_CM := GUIDE.MIN_CM
const MAX_CM := GUIDE.MAX_CM
const MODELS := GUIDE.FISH_MODELS


## Use half the 32-bit hash range. Revisits, reloads and guests get the same daily roll.
static func spawns(place_id: String, day: int, garden_seed: int) -> bool:
	return hash(["fishing", garden_seed, place_id, day]) < 0x80000000


static func season(index: int) -> int:
	return (index - 2) % GardenCalendar.SEASONS_PER_YEAR


static func available(index: int, day: int, place_id := Place.here.id) -> bool:
	return index in HOMES.fish(place_id) and (index < 2 or season(index) == GardenCalendar.season_of(day))


## When an uncaught fish can be found, and where if it is not here.
static func whereabouts(index: int, opened: Dictionary) -> String:
	var when: String = "Year round" if index < 2 else GardenCalendar.SEASON_NAMES[season(index)]
	return when if index in HOMES.fish(Place.here.id) else "%s  ·  %s" % [when, HOMES.home_of(NAMES[index], opened)]


## The kinds in this pond today that are not in the journal yet.
static func unmet(records: Dictionary, day: int) -> Array[int]:
	var kinds: Array[int] = []
	for i in IDS.size():
		if available(i, day) and not records.has(IDS[i]):
			kinds.append(i)
	return kinds


## The kinds in this pond today that can still be caught larger than before.
static func outgrown(records: Dictionary, day: int) -> Array[int]:
	var kinds: Array[int] = []
	for i in IDS.size():
		if available(i, day) and records.get(IDS[i], MAX_CM[i]) < MAX_CM[i]:
			kinds.append(i)
	return kinds


## "shown" is what Puddle has found: a "new" kind, one "bigger" than any before, or "".
static func land(records: Dictionary, day: int, shown := "") -> Dictionary:
	var pool: Array[int] = []
	var least := 0
	if shown == "new":
		pool = unmet(records, day)
	elif shown == "bigger":
		pool = outgrown(records, day)
		least = 1
	for i in IDS.size() if pool.is_empty() else 0:
		if available(i, day):
			# Give an unseen fish three chances to turn up.
			for ticket in (1 if records.has(IDS[i]) else 3):
				pool.append(i)
	var index: int = pool.pick_random()
	var previous: int = records.get(IDS[index], 0)
	var length := randi_range(maxi(MIN_CM[index], (previous + 1) * least), MAX_CM[index]) if previous < MAX_CM[index] else randi_range(MIN_CM[index], MAX_CM[index])
	records[IDS[index]] = maxi(length, previous)
	return {"index": index, "cm": length, "first": previous == 0, "best": length > previous}
