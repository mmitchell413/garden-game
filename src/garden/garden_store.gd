class_name GardenStore
extends RefCounted
## Keeps the garden on the host's computer. Writes to a spare file first and keeps the last
## good copy, so a power cut never costs more than the most recent changes.

const AWAY := preload("res://src/garden/away_growth.gd")
const DEFAULT_PATH := "user://garden.save"
const NAME_LIMIT := 24
const VERSION := 3
## From when there was only Cottage Hollow.
const OLDEST_VERSION := 1


## Slot one keeps the original filename, including its recovery copy.
static func slot_path(slot: int, base := DEFAULT_PATH) -> String:
	return base if slot == 1 else "%s-%d.save" % [base.get_basename(), slot]


## A label can be changed before the first play or without rewriting a saved world.
static func has_slot_name(slot: int, base := DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(slot_path(slot, base) + ".name")


static func slot_name(slot: int, base := DEFAULT_PATH) -> String:
	var file := FileAccess.open(slot_path(slot, base) + ".name", FileAccess.READ)
	var label := file.get_line().strip_edges().left(NAME_LIMIT) if file else ""
	return label if not label.is_empty() else "Garden %d" % slot


static func rename_slot(slot: int, label: String, base := DEFAULT_PATH) -> Error:
	label = label.strip_edges()
	if label.is_empty() or label.length() > NAME_LIMIT or "\n" in label or "\r" in label:
		return ERR_INVALID_PARAMETER
	var path := slot_path(slot, base) + ".name"
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var written := file.store_string(label)
	file.close()
	if not written:
		return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(path + ".new", path)


static func slots(base := DEFAULT_PATH) -> Array[int]:
	var result: Array[int] = []
	var prefix := base.get_file().get_basename() + "-"
	if exists(base) or has_slot_name(1, base):
		result.append(1)
	for file in DirAccess.get_files_at(base.get_base_dir()):
		if not file.begins_with(prefix):
			continue
		var name := file.trim_suffix(".old") if file.ends_with(".old") else file.trim_suffix(".name")
		var slot := name.trim_prefix(prefix).trim_suffix(".save").to_int()
		if slot > 1 and name == slot_path(slot, base).get_file() and not result.has(slot):
			result.append(slot)
	result.sort()
	return result


static func exists(path := DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(_backup(path))


## "others" are the gardens nobody is in now, as Session keeps them.
static func save(path: String, garden: Garden, clock: DayClock, weather: Weather, place := Place.here, others := {}) -> Error:
	var spare := path + ".new"
	var file := FileAccess.open(spare, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var waiting := {}
	for id: String in others:
		waiting[id] = _pack(others[id]["garden"], clock.day, clock.hour, others[id]["weather"])
		# Everyone shares one purse, which the garden they are in looks after.
		waiting[id]["garden"].erase("market")
	file.store_var(_pack(garden, clock.day, clock.hour, weather).merged({"version": VERSION, "place": place.id, "others": waiting}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	if FileAccess.file_exists(path):
		error = DirAccess.rename_absolute(path, _backup(path))
		if error != OK:
			return error
	return DirAccess.rename_absolute(spare, path)


## Returns "garden", "day", "hour", "weather", "place", "others" and whether any garden
## "caught_up" with the date of another, or an empty dictionary if nothing readable is there.
static func open(path := DEFAULT_PATH) -> Dictionary:
	for candidate: String in [path, _backup(path)]:
		var found := _read(candidate)
		if not found.is_empty():
			return found
	return {}


## Puts the old garden aside, in case it is missed.
static func set_aside(path := DEFAULT_PATH) -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	for candidate: String in [path, _backup(path)]:
		if FileAccess.file_exists(candidate):
			DirAccess.rename_absolute(candidate, "%s.%s" % [candidate, stamp])


static func _backup(path: String) -> String:
	return path + ".old"


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return {}
	var raw: Variant = file.get_var()
	if not raw is Dictionary or not raw.get("version") is int or raw["version"] < OLDEST_VERSION or raw["version"] > VERSION:
		return {}
	var place := Place.find(str(raw.get("place", Place.HOME)))
	if place == null:
		return {}
	var found := _unpack(raw, place)
	if found.is_empty():
		return {}
	found["place"] = place
	found["others"] = {}
	var others: Variant = raw.get("others", {})
	if not others is Dictionary:
		return {}
	for id: Variant in others:
		var other := Place.find(str(id))
		if other == null or not others[id] is Dictionary or not others[id].get("garden") is Dictionary:
			return {}
		var with_purse: Dictionary = others[id].duplicate()
		with_purse["garden"] = others[id]["garden"].merged({"market": raw["garden"]["market"]})
		var waiting := _unpack(with_purse, other)
		if waiting.is_empty():
			return {}
		waiting["garden"].market = found["garden"].market
		found["others"][other.id] = waiting
	_share_date(found)
	return found


## Gardens used to keep dates of their own. Those that are behind catch up with the furthest,
## as if everyone had been away for the nights between, so nothing is lost.
static func _share_date(found: Dictionary) -> void:
	var market: Market = found["garden"].market
	var latest: int = found["others"].values().reduce(func(most: int, left: Dictionary) -> int: return maxi(most, left["day"]), found["day"])
	for left: Dictionary in found["others"].values() + [found]:
		for day in range(left["day"], latest):
			AWAY.grow(left["garden"], left["weather"].on(day), left["weather"].on(day + 1))
		found["caught_up"] = found.get("caught_up", false) or left["day"] < latest
	found["day"] = latest
	for id: String in found["others"]:
		found["others"][id].erase("day")
		found["others"][id].erase("hour")
		# From before the market kept count of visits.
		if not market.left_on.has(id):
			market.left_on[id] = -1


static func _pack(garden: Garden, day: int, hour: float, weather: Weather) -> Dictionary:
	return {"day": day, "hour": hour, "weather": weather.garden_seed, "garden": garden.to_dictionary()}


static func _unpack(raw: Dictionary, place: Place) -> Dictionary:
	var day: Variant = raw.get("day")
	var hour: Variant = raw.get("hour")
	var garden := Garden.from_dictionary(raw["garden"]) if raw.get("garden") is Dictionary else null
	if garden == null or not day is int or day < 1 or not hour is float:
		return {}
	return {
		"garden": garden, "day": day,
		"hour": clampf(hour, DayClock.DAY_START_HOUR, DayClock.DAY_END_HOUR - 0.1),
		# Gardens from before there was weather get some now.
		"weather": Weather.new(raw["weather"] if raw.get("weather") is int else Weather.new_seed(), place.climate),
	}
