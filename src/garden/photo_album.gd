extends RefCounted
## Personal photographs stay on this device, separate from shared garden saves.
const LIMIT := 24
const ANIMALS := ["Clover", "Robin", "Bee", "Butterfly", "Ladybug", "Frog", "Snail", "Zen"]
const SIZE := Vector2i(960, 640)

var pictures: Array[Dictionary] = []
var favorite := -1
var path := "user://garden_photos.dat"
var readable := true


func read() -> void:
	pictures.clear()
	favorite = -1
	readable = true
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > 64000000:
		readable = false
		return
	var raw: Variant = file.get_var(false)
	if not raw is Dictionary or not raw.get("pictures") is Array or raw.pictures.size() > LIMIT:
		readable = false
		return
	for entry in raw.pictures:
		if not _valid(entry):
			readable = false
			return
		pictures.append(entry)
	if raw.get("favorite") is int and raw.favorite >= 0 and raw.favorite < pictures.size():
		favorite = raw.favorite


func _valid(entry: Variant) -> bool:
	return entry is Dictionary and entry.get("jpeg") is PackedByteArray and entry.get("day") is int and entry.day > 0 and entry.get("place") is String and Place.find(entry.place) != null and entry.get("animal") is String and (entry.animal == "" or entry.animal in ANIMALS)


func texture(index: int) -> ImageTexture:
	if index < 0 or index >= pictures.size():
		return null
	var image := Image.new()
	if image.load_jpg_from_buffer(pictures[index].jpeg) != OK:
		return null
	return ImageTexture.create_from_image(image)


func keep(image: Image, day: int, place: String, animal: String) -> bool:
	if pictures.size() >= LIMIT or not readable or image.is_empty():
		return false
	var photo := {"jpeg": image.save_jpg_to_buffer(0.9), "day": day, "place": place, "animal": animal}
	if not _valid(photo) or photo.jpeg.is_empty():
		return false
	var next := pictures.duplicate()
	next.push_front(photo)
	return _save(next, favorite + 1 if favorite >= 0 else -1)


func frame(index: int) -> bool:
	if index < -1 or index >= pictures.size():
		return false
	return _save(pictures, index)


func lost_stamps(index: int) -> Array[String]:
	var entry := pictures[index]
	var lost: Array[String] = [GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(entry.day)]]
	if entry.animal != "":
		lost.append(entry.animal)
	for i in pictures.size():
		if i != index:
			lost.erase(GardenCalendar.SEASON_NAMES[GardenCalendar.season_of(pictures[i].day)])
			lost.erase(pictures[i].animal)
	return lost


func remove(index: int) -> bool:
	if index < 0 or index >= pictures.size():
		return false
	var next := pictures.duplicate()
	next.remove_at(index)
	var chosen := -1 if favorite == index else favorite - int(favorite > index)
	return _save(next, chosen)


func _save(next: Array[Dictionary], chosen: int) -> bool:
	if not readable:
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_var({"pictures": next, "favorite": chosen})
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return false
	pictures = next
	favorite = chosen
	return true
