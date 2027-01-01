extends RefCounted
## A short, local read-modify-write transaction shared by copies of the game.
## The owner marker goes into place WITH the directory. A competing rename
## cannot replace a nonempty directory, even if both writers got here at once.

const WAIT_MSEC := 250
const STALE_SECONDS := 60

var _directory := ""
var _owner := ""


func acquire(path: String) -> bool:
	if path.is_empty() or not _directory.is_empty():
		return false
	var target := path + ".writing"
	var owner := "owner-%d-%d-%d" % [int(Time.get_unix_time_from_system()), OS.get_process_id(), get_instance_id()]
	var pending := target + "-" + owner
	if DirAccess.make_dir_absolute(pending) != OK:
		return false
	if DirAccess.make_dir_absolute(pending.path_join(owner)) != OK:
		DirAccess.remove_absolute(pending)
		return false
	var until := Time.get_ticks_msec() + WAIT_MSEC
	while true:
		if DirAccess.dir_exists_absolute(target):
			_clear_abandoned(target)
		if not DirAccess.dir_exists_absolute(target):
			if DirAccess.rename_absolute(pending, target) == OK:
				_directory = target
				_owner = owner
				return true
			if not DirAccess.dir_exists_absolute(target):
				break
		if Time.get_ticks_msec() >= until:
			break
		OS.delay_msec(5)
	_remove(pending, owner)
	return false


func held() -> bool:
	return _directory != "" and DirAccess.dir_exists_absolute(_directory.path_join(_owner))


func release() -> void:
	if _directory != "":
		_remove(_directory, _owner)
		_directory = ""
		_owner = ""


## Only remove the marker we saw. If a new writer got there first, its own
## marker prevents the directory being removed. Never remove anyone's files.
static func _remove(directory: String, owner: String) -> void:
	if DirAccess.remove_absolute(directory.path_join(owner)) == OK:
		DirAccess.remove_absolute(directory)


static func _clear_abandoned(directory: String) -> void:
	var owners := DirAccess.get_directories_at(directory)
	if owners.is_empty():
		# Interrupted between removing the marker and removing its directory.
		DirAccess.remove_absolute(directory)
	elif owners.size() == 1 and owners[0].begins_with("owner-"):
		var started := owners[0].get_slice("-", 1)
		if started.is_valid_int() and Time.get_unix_time_from_system() - started.to_int() > STALE_SECONDS:
			_remove(directory, owners[0])
