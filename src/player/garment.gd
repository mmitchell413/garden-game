class_name Garment
extends RefCounted
## Something a gnome can wear, read from data/clothes.json.
##
## A new one needs an entry there and its models in assets/models/clothes. Each part says what
## it hangs on: "body" bends with the arms like a coat, "torso" leans with the back, and "arms"
## and "legs" are modeled for the right side and mirrored for the left.

const DATA := preload("res://data/clothes.json")
const MODELS := "res://assets/models/%s.glb"
## Slot -> its name, the dyes it takes, and the piece and dye everyone starts with.
static var slots: Dictionary = DATA.data["slots"]

static var _all: Dictionary[String, Garment] = {}

var id := ""
var title := ""
## "top", "bottom" or "shoes".
var slot := ""
## The skin it leaves uncovered: "arms", "legs" or "feet".
var bares: Array = []
var parts: Array = []


static func all(in_slot := "") -> Array[Garment]:
	_load()
	return _all.values().filter(func(piece: Garment) -> bool: return in_slot == "" or piece.slot == in_slot)


## Null when there is no such piece.
static func find(piece_id: String) -> Garment:
	_load()
	return _all.get(piece_id)


## What a look wears in a slot, or the usual piece when it names none.
static func worn(look: Dictionary, in_slot: String) -> Garment:
	return find(look.get(in_slot, slots[in_slot]["piece"]))


## Dye id -> its name and color, for a slot.
static func dyes(in_slot: String) -> Dictionary:
	return DATA.data["dyes"][slots[in_slot]["dyes"]]


static func color_of(look: Dictionary, in_slot: String) -> Color:
	return Color(dyes(in_slot)[look.get(in_slot + "_dye", slots[in_slot]["dye"])][1])


static func _load() -> void:
	if not _all.is_empty():
		return
	for piece_id: String in DATA.data["pieces"]:
		var entry: Dictionary = DATA.data["pieces"][piece_id]
		var piece := Garment.new()
		piece.id = piece_id
		piece.title = entry["name"]
		piece.slot = entry["slot"]
		piece.bares = entry["bares"]
		piece.parts = entry["parts"]
		_all[piece_id] = piece


static func model_of(part: Dictionary) -> PackedScene:
	return load(MODELS % part["model"])


## The paint for one part in a color. Trim that would vanish against a pale dye goes dark.
static func paint(part: Dictionary, color: Color) -> ShaderMaterial:
	var finish: GardenKit.Finish = GardenKit.Finish[String(part["finish"]).to_upper()]
	if not part.get("dyed", true):
		return GardenKit.painted(finish, Color.WHITE)
	var tint := color.lightened(0.045) if finish == GardenKit.Finish.WOOL else color
	if not part.has("trim"):
		return GardenKit.painted(finish, tint)
	var trim := Color(part["trim"])
	if absf(trim.get_luminance() - color.get_luminance()) < 0.2:
		trim = Palette.BRICK_RED
	return GardenKit.painted(finish, tint, trim)
