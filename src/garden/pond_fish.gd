extends RefCounted
## After the two residents, each group of four follows the season order.
const GUIDE := preload("res://src/garden/field_guide.gd")
const COLORS := GUIDE.FISH_COLORS
const NAMES := GUIDE.FISH_NAMES
const IDS := GUIDE.FISH_IDS
const MIN_CM := GUIDE.MIN_CM
const MAX_CM := GUIDE.MAX_CM
const MODELS := GUIDE.FISH_MODELS


static func season(index: int) -> int:
	return (index - 2) % GardenCalendar.SEASONS_PER_YEAR


static func available(index: int, day: int) -> bool:
	return index < 2 or season(index) == GardenCalendar.season_of(day)


static func land(records: Dictionary, day: int) -> Dictionary:
	var pool: Array[int] = []
	for i in IDS.size():
		if available(i, day):
			# Give an unseen fish three chances to turn up.
			for ticket in (1 if records.has(IDS[i]) else 3):
				pool.append(i)
	var index: int = pool.pick_random()
	var length := randi_range(MIN_CM[index], MAX_CM[index])
	var previous: int = records.get(IDS[index], 0)
	records[IDS[index]] = maxi(length, previous)
	return {"index": index, "cm": length, "first": previous == 0, "best": length > previous}
