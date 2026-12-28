extends RefCounted
## Personal photographs stay on this device, separate from shared garden saves. There is no limit
## to how many: each is a file of its own, and only the list of them is kept in memory.
const ANIMALS := ["Clover", "Robin", "Bee", "Butterfly", "Ladybug", "Frog", "Snail", "Zen", "Junior", "Pebble", "Hazel", "Puddle"]
const SIZE := Vector2i(960, 640)
const THUMBNAIL := Vector2i(384, 256)
const LIST := "album.dat"

## Newest first. "file" is the name of the picture, without its ending.
var pictures: Array[Dictionary] = []
var favorite := -1
## The single file that held a whole album of at most 24. The pictures now go in a folder of the
## same name. The old file is copied once and left alone, so an older version still finds it.
var path := "user://garden_photos.dat"
var readable := true
## The old album is intact, but its pictures found no room in the new folder.
var needs_room := false


func folder() -> String:
	return path.get_basename()


func read() -> void:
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
	if not file:
		return
	var raw: Variant = file.get_var(false)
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
		readable = _move_in(found, chosen)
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
	var name := _store(image.save_jpg_to_buffer(0.9), image)
	if name == "":
		return false
	photo["file"] = name
	var next := pictures.duplicate()
	next.push_front(photo)
	if _save(next, favorite + 1 if favorite >= 0 else -1):
		return true
	_discard(name)
	return false


## Writes a picture and its small print. Returns its name, or "" if there was no room for it.
func _store(jpeg: PackedByteArray, image: Image) -> String:
	if jpeg.is_empty() or DirAccess.make_dir_recursive_absolute(folder()) != OK:
		return ""
	var stamp_time := int(Time.get_unix_time_from_system() * 1000.0)
	while FileAccess.file_exists(_file(str(stamp_time))):
		stamp_time += 1
	var name := str(stamp_time)
	if not _write(_file(name), func(file: FileAccess) -> void: file.store_buffer(jpeg)):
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
	fill.call(file)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok


func frame(index: int) -> bool:
	if index < -1 or index >= pictures.size():
		return false
	return _save(pictures, index)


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
	if index < 0 or index >= pictures.size():
		return false
	var next := pictures.duplicate()
	next.remove_at(index)
	var chosen := -1 if favorite == index else favorite - int(favorite > index)
	var name: String = pictures[index].file
	if not _save(next, chosen):
		return false
	_discard(name)
	return true


func _save(next: Array[Dictionary], chosen: int) -> bool:
	if not readable or DirAccess.make_dir_recursive_absolute(folder()) != OK:
		return false
	var list := folder().path_join(LIST)
	if not _write(list + ".tmp", func(file: FileAccess) -> void: file.store_var({"pictures": next, "favorite": chosen})):
		return false
	if DirAccess.rename_absolute(list + ".tmp", list) != OK:
		return false
	pictures = next
	favorite = chosen
	return true
