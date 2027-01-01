class_name GardenStore
extends RefCounted
## Keeps the garden on the host's computer. Writes to a spare file first and keeps the last
## good copy, so a power cut never costs more than the most recent changes.

const AWAY := preload("res://src/garden/away_growth.gd")
const SAVE_LOCK := preload("res://src/core/save_lock.gd")
const DEFAULT_PATH := "user://garden.save"
const NAME_LIMIT := 24
const VERSION := 3
## From when there was only Cottage Hollow.
const OLDEST_VERSION := 1
enum SlotStatus { EMPTY, READY, RECOVERED, NEWER, UNREADABLE }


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


## "others" are the gardens nobody is in now, as Session keeps them. The revision
## returned by load_slot follows the open garden and changes after each save.
static func save(path: String, garden: Garden, clock: DayClock, weather: Weather, place := Place.here, others := {}, revision := {}, fresh := false) -> Error:
	# Each running game writes its own spare, outside the short commit lock.
	var spare := "%s.new-%d" % [path, OS.get_process_id()]
	var file := FileAccess.open(spare, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var waiting := {}
	for id: String in others:
		waiting[id] = _pack(others[id]["garden"], clock.day, clock.hour, others[id]["weather"])
		# Everyone shares one purse, which the garden they are in looks after.
		waiting[id]["garden"].erase("market")
	var written := file.store_var(_pack(garden, clock.day, clock.hour, weather).merged({"version": VERSION, "place": place.id, "others": waiting}))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK and not written:
		error = ERR_FILE_CANT_WRITE
	if error == OK:
		var guard := SAVE_LOCK.new()
		if guard.acquire(path):
			error = _commit(path, spare, revision, fresh, guard)
			guard.release()
		else:
			error = ERR_BUSY
	if error != OK and FileAccess.file_exists(spare):
		DirAccess.remove_absolute(spare)
	return error


static func _commit(path: String, spare: String, revision: Dictionary, fresh: bool, guard: SAVE_LOCK) -> Error:
	if fresh and (exists(path) or FileAccess.file_exists(path + ".name")):
		return ERR_ALREADY_EXISTS
	if revision.is_empty():
		# Standalone copies have no prior read. Never replace an unknown save.
		var slot := load_slot(path)
		if slot.status in [SlotStatus.NEWER, SlotStatus.UNREADABLE]:
			return ERR_FILE_UNRECOGNIZED
		revision.merge(slot.revision)
	else:
		var current := _revision(path)
		if current.is_empty():
			return ERR_FILE_CANT_READ
		if revision.primary != current.primary or revision.backup != current.backup:
			return ERR_ALREADY_IN_USE
	var digest := FileAccess.get_sha256(spare)
	if digest.is_empty():
		return ERR_FILE_CANT_READ
	if not guard.held():
		return ERR_BUSY
	var error := OK
	# If we loaded .old, leave it in place. A bad primary must never replace it.
	if revision.rotate:
		error = DirAccess.rename_absolute(path, _backup(path))
		if error != OK:
			return error
		# A retry after a failed final rename must recognize our own rotation.
		revision.backup = revision.primary
		revision.primary = "-"
		revision.rotate = false
	error = DirAccess.rename_absolute(spare, path)
	if error == OK:
		revision.primary = digest
		revision.rotate = true
	return error


## Same-second autosaves may have identical timestamps and byte counts.
static func _revision(path: String) -> Dictionary:
	var backup := _backup(path)
	var primary := FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "-"
	var older := FileAccess.get_sha256(backup) if FileAccess.file_exists(backup) else "-"
	if primary.is_empty() or older.is_empty():
		return {}
	return {"primary": primary, "backup": older, "rotate": false}


## Returns "garden", "day", "hour", "weather", "place", "others" and whether any garden
## "caught_up" with the date of another, or an empty dictionary if nothing readable is there.
static func open(path := DEFAULT_PATH) -> Dictionary:
	return load_slot(path).saved


## A preview and a real visit must agree. An older game must never silently
## roll back newer progress or start a fresh garden over an unreadable one.
static func load_slot(path := DEFAULT_PATH) -> Dictionary:
	var revision := _revision(path)
	var result := {"status": SlotStatus.EMPTY, "saved": {}, "revision": revision}
	if revision.is_empty():
		result.status = SlotStatus.UNREADABLE
		return result
	for candidate: String in [path, _backup(path)]:
		if not FileAccess.file_exists(candidate):
			continue
		var raw := _read(candidate)
		if raw.get("version") is int and raw.version > VERSION:
			result.status = SlotStatus.NEWER
			result.saved = {}
			return result
		if result.status == SlotStatus.READY:
			break
		var found := _decode(raw)
		if found.is_empty():
			result.status = SlotStatus.UNREADABLE
			continue
		revision.rotate = candidate == path
		result.status = SlotStatus.READY if revision.rotate else SlotStatus.RECOVERED
		result.saved = found
	return result


static func _backup(path: String) -> String:
	return path + ".old"


static func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	# store_var starts with the payload size. Reject torn files before get_var.
	if file == null or file.get_length() < 8 or file.get_32() != file.get_length() - 4:
		return {}
	file.seek(0)
	var raw: Variant = file.get_var()
	return raw if raw is Dictionary else {}


static func _decode(raw: Dictionary) -> Dictionary:
	if not raw.get("version") is int or raw["version"] < OLDEST_VERSION or raw["version"] > VERSION:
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
