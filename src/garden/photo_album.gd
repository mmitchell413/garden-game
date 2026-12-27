extends RefCounted
## Personal photographs stay on this device, separate from shared garden saves.
const LIMIT := 24
const ANIMALS := ["Clover", "Robin", "Bee", "Butterfly", "Ladybug", "Frog", "Snail", "Zen", "Junior"]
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
	if not entry is Dictionary or not entry.get("jpeg") is PackedByteArray:
		return false
	if not entry.get("day") is int or entry.day <= 0 or not entry.get("place") is String or not Place.find(entry.place):
		return false
	var animal: Variant = entry.get("animal")
	return animal is String and (animal == "" or animal in ANIMALS or animal in Market.WINGS.NAMES or animal in Market.WINGS.GUIDE.BIRD_NAMES or Fauna.named(animal) != "")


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
