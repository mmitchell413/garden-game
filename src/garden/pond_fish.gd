extends RefCounted
## The two residents are joined by one seasonal visitor. Lengths are in centimetres.
const NAMES := ["Mint minnow", "Reed perch", "Petal dace", "Honey sunfish", "Maple carp", "Frost trout"]
const IDS := ["minnow", "perch", "petal", "sun", "maple", "frost"]
const MIN_CM := [4, 12, 9, 13, 22, 18]
const MAX_CM := [12, 31, 19, 27, 54, 46]
const MODELS := [
	preload("res://assets/models/structures/fish_minnow.glb"),
	preload("res://assets/models/structures/fish_perch.glb"),
	preload("res://assets/models/structures/fish_petal.glb"),
	preload("res://assets/models/structures/fish_sun.glb"),
	preload("res://assets/models/structures/fish_maple.glb"),
	preload("res://assets/models/structures/fish_frost.glb"),
]


static func available(index: int, day: int) -> bool:
	return index < 2 or index == 2 + GardenCalendar.season_of(day)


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
