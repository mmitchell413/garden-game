class_name GardenStore
extends RefCounted
## Keeps the garden on the host's computer. Writes to a spare file first and keeps the last
## good copy, so a power cut never costs more than the most recent changes.

const DEFAULT_PATH := "user://garden.save"
const VERSION := 1


static func exists(path := DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(_backup(path))


static func save(path: String, garden: Garden, clock: DayClock, weather: Weather) -> Error:
	var spare := path + ".new"
	var file := FileAccess.open(spare, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var({
		"version": VERSION, "day": clock.day, "hour": clock.hour, "weather": weather.garden_seed,
		"garden": garden.to_dictionary(),
	})
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, _backup(path))
	return DirAccess.rename_absolute(spare, path)


## Returns "garden", "day", "hour" and "weather", or an empty dictionary if nothing readable is there.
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
	if not raw is Dictionary or raw.get("version") != VERSION or not raw.get("garden") is Dictionary:
		return {}
	var day: Variant = raw.get("day")
	var hour: Variant = raw.get("hour")
	var garden := Garden.from_dictionary(raw["garden"])
	if garden == null or not day is int or day < 1 or not hour is float:
		return {}
	return {
		"garden": garden, "day": day,
		"hour": clampf(hour, DayClock.DAY_START_HOUR, DayClock.DAY_END_HOUR - 0.1),
		# Gardens from before there was weather get some now.
		"weather": Weather.new(raw["weather"] if raw.get("weather") is int else Weather.new_seed()),
	}
