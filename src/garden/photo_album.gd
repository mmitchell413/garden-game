extends RefCounted
## Personal photographs stay on this device, separate from shared garden saves. There is no limit
## to how many: each is a file of its own, and only the list of them is kept in memory.
const ANIMALS := ["Clover", "Robin", "Bee", "Butterfly", "Ladybug", "Frog", "Snail", "Zen", "Junior", "Pebble", "Hazel", "Puddle"]
const SIZE := Vector2i(960, 640)
const THUMBNAIL := Vector2i(384, 256)
const LIST := "album.dat"
const SAVE_LOCK := preload("res://src/core/save_lock.gd")

## Newest first. "file" is the name of the picture, without its ending.
var pictures: Array[Dictionary] = []
var favorite := -1
## The single file that held a whole album of at most 24. The pictures now go in a folder of the
## same name. The old file is copied once and left alone, so an older version still finds it.
var path := "user://garden_photos.dat"
var readable := true
## The old album is intact, but its pictures found no room in the new folder.
var needs_room := false
var _writer := SAVE_LOCK.new()


func folder() -> String:
	return path.get_basename()


func read() -> void:
	# Two copies may both see the old album at startup. Migrate once under
	# the same lock as an edit, checking for the new index again inside it.
	if not FileAccess.file_exists(folder().path_join(LIST)) and FileAccess.file_exists(path):
		if _begin_edit():
			_writer.release()
		else:
			readable = false
		return
	_read_index()


## Always edit the latest list, including edits made since the menu opened.
func _begin_edit() -> bool:
	if DirAccess.make_dir_recursive_absolute(folder()) != OK and not DirAccess.dir_exists_absolute(folder()):
		return false
	if not _writer.acquire(folder().path_join(LIST)):
		return false
	_read_index()
	if not readable:
		_writer.release()
	return readable


func _read_index() -> void:
	pictures.clear()
	favorite = -1
	readable = true
	needs_room = false
	var list := folder().path_join(LIST)
	var is_old := not FileAccess.file_exists(list)
	if is_old and not FileAccess.file_exists(path):
		return
	readable = false
	var file := FileAccess.open(path if is_old else list, FileAccess.READ)
	# A truncated list must never be treated as a new empty album.
	if not file or file.get_length() < 8 or file.get_32() != file.get_length() - 4:
		return
	file.seek(0)
	var raw: Variant = file.get_var(false)
	file.close()
	if not raw is Dictionary or not raw.get("pictures") is Array:
		return
	var found: Array[Dictionary] = []
	for entry: Variant in raw.pictures:
		if not _valid(entry) or not (entry.get("jpeg") is PackedByteArray if is_old else _is_name(entry.get("file"))):
			return
		found.append(entry)
	var chosen := -1
	if raw.get("favorite") is int and raw.favorite >= 0 and raw.favorite < found.size():
		chosen = raw.favorite
	readable = true
	if is_old:
		readable = _writer.held() and _move_in(found, chosen)
		needs_room = not readable
		return
	pictures = found
	favorite = chosen


## Gives every picture of an old album a file of its own.
func _move_in(old: Array[Dictionary], chosen: int) -> bool:
	var moved: Array[Dictionary] = []
	for entry in old:
		var image := Image.new()
		if image.load_jpg_from_buffer(entry.jpeg) != OK:
			image = null
		var name := _store(entry.jpeg, image)
		if name == "":
			break
		moved.append({"file": name, "day": entry.day, "place": entry.place, "animal": entry.animal})
	if moved.size() == old.size() and _save(moved, chosen):
		return true
	for entry in moved:
		_discard(entry.file)
	return false


static func _is_name(name: Variant) -> bool:
	return name is String and name != "" and name.is_valid_filename()


func _valid(entry: Variant) -> bool:
	if not entry is Dictionary:
		return false
	if not entry.get("day") is int or entry.day <= 0 or not entry.get("place") is String or not Place.find(entry.place):
		return false
	var animal: Variant = entry.get("animal")
	return animal is String and (animal == "" or animal in ANIMALS or animal in Market.WINGS.NAMES or animal in Market.WINGS.GUIDE.BIRD_NAMES or Fauna.named(animal) != "")


func texture(index: int) -> ImageTexture:
	return _texture(_picture(index))


## A small print for the pages of the album. One that has gone missing is made again.
func thumbnail(index: int) -> ImageTexture:
	if index < 0 or index >= pictures.size():
		return null
	var small := _small_file(pictures[index].file)
	var image := _load(small)
	if not image:
		image = _picture(index)
		if image:
			image.resize(THUMBNAIL.x, THUMBNAIL.y, Image.INTERPOLATE_LANCZOS)
			image.save_jpg(small, 0.85)
	return _texture(image)


func _picture(index: int) -> Image:
	return _load(_file(pictures[index].file)) if index >= 0 and index < pictures.size() else null


static func _load(file: String) -> Image:
	if not FileAccess.file_exists(file):
		return null
	var image := Image.new()
	return image if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(file)) == OK else null


static func _texture(image: Image) -> ImageTexture:
	return ImageTexture.create_from_image(image) if image else null


func _file(name: String) -> String:
	return folder().path_join(name + ".jpg")


func _small_file(name: String) -> String:
	return folder().path_join(name + "_small.jpg")


func keep(image: Image, day: int, place: String, animal: String) -> bool:
	if not readable or image.is_empty():
		return false
	var photo := {"day": day, "place": place, "animal": animal}
	if not _valid(photo):
		return false
	var jpeg := image.save_jpg_to_buffer(0.9)
	if jpeg.is_empty() or not _begin_edit():
		return false
	var name := _store(jpeg, image)
	var saved := false
	if name != "":
		photo["file"] = name
		var next := pictures.duplicate()
		next.push_front(photo)
		saved = _save(next, favorite + 1 if favorite >= 0 else -1)
		if not saved:
			_discard(name)
	_writer.release()
	return saved


## Writes a picture and its small print. Returns its name, or "" if there was no room for it.
func _store(jpeg: PackedByteArray, image: Image) -> String:
	if jpeg.is_empty():
		return ""
	# File names double as identities, even when two shutters fire together.
	var name := "%d-%d-%d" % [int(Time.get_unix_time_from_system() * 1000.0), OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(_file(name)):
		return ""
	if not _write(_file(name), func(file: FileAccess) -> bool: return file.store_buffer(jpeg)):
		_discard(name)
		return ""
	if image:
		var small: Image = image.duplicate()
		small.resize(THUMBNAIL.x, THUMBNAIL.y, Image.INTERPOLATE_LANCZOS)
		small.save_jpg(_small_file(name), 0.85)
	return name


func _discard(name: String) -> void:
	for file in [_file(name), _small_file(name)]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


static func _write(to: String, fill: Callable) -> bool:
	var file := FileAccess.open(to, FileAccess.WRITE)
	if not file:
		return false
	var written: bool = fill.call(file)
	file.flush()
	var ok := written and file.get_error() == OK
	file.close()
	return ok


func frame(index: int) -> bool:
	if not readable or index < -1 or index >= pictures.size():
		return false
	var file := name_at(favorite if index < 0 else index)
	if not _begin_edit():
		return false
	var at := index_of(file)
	# An old "Unframe" must not undo somebody else's newer choice.
	var eligible := name_at(favorite) == file if index < 0 else at >= 0
	var saved := eligible and _save(pictures, -1 if index < 0 else at)
	_writer.release()
	return saved


func name_at(index: int) -> String:
	return pictures[index].file if index >= 0 and index < pictures.size() else ""


func index_of(file: String) -> int:
	return pictures.find_custom(func(photo: Dictionary) -> bool: return photo.file == file)


## The wandering animals that fill one too.
const STAMPS := {"seven_spot_ladybug": "Ladybug", "mason_bee": "Bee", "red_admiral": "Butterfly"}


## A named portrait still fills the corresponding original album stamp.
static func stamp(animal: String) -> String:
	if animal in ANIMALS:
		return animal
	if STAMPS.has(Fauna.named(animal)):
		return STAMPS[Fauna.named(animal)]
	var insect := Market.WINGS.NAMES.find(animal)
	if Market.WINGS.is_bee(insect):
		return "Bee"
	if insect >= 0 and insect < Market.WINGS.ORIGINAL:
		return "Butterfly"
	return ""


func lost_stamps(index: int) -> Array[String]:
	var entry := pictures[index]
	var lost: Array[String] = [GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(entry.day)]]
	var portrait := stamp(entry.animal)
	if portrait != "":
		lost.append(portrait)
	for i in pictures.size():
		if i != index:
			lost.erase(GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(pictures[i].day)])
			lost.erase(stamp(pictures[i].animal))
	return lost


func remove(index: int) -> bool:
	var name := name_at(index)
	if not readable or name == "" or not _begin_edit():
		return false
	var at := index_of(name)
	var saved := false
	if at >= 0:
		var next := pictures.duplicate()
		next.remove_at(at)
		var chosen := -1 if favorite == at else favorite - int(favorite > at)
		saved = _save(next, chosen)
		if saved:
			_discard(name)
	_writer.release()
	return saved


func _save(next: Array[Dictionary], chosen: int) -> bool:
	if not readable or not _writer.held():
		return false
	var list := folder().path_join(LIST)
	var spare := list + ".%d.tmp" % OS.get_process_id()
	var written := _write(spare, func(file: FileAccess) -> bool: return file.store_var({"pictures": next, "favorite": chosen}))
	if not written or not _writer.held() or DirAccess.rename_absolute(spare, list) != OK:
		if FileAccess.file_exists(spare):
			DirAccess.remove_absolute(spare)
		return false
	pictures = next
	favorite = chosen
	return true
