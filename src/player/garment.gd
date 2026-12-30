class_name Garment
extends RefCounted
## Something a gnome can wear, read from data/clothes.json.
##
## A new one needs an entry there and its models in assets/models/clothes. Each part says what
## it hangs on: "body" bends with the arms like a coat, "torso" leans with the back, "head" sits
## in the frame of the head, and "arms" and "legs" are modeled for the right side and mirrored
## for the left. A part takes the dye unless it has a "color" or is not "dyed" at all. A "sock"
## stays off with pants that are "stockings", and a "frill" unless the legs are bare. A piece
## "hides" parts with a mark: flared pants the "cuff" of a boot, a hood what lies on the "nape", and
## a dress the "skirt" below it. Skirts gather on the lap when their owner sits.
##
## Hats are a list of their own, because friends are told apart by the number of their hat.

const DATA := preload("res://data/clothes.json")
const MODELS := "res://assets/models/%s.glb"
## Slot -> its name, the dyes it takes, and the piece and dye everyone starts with.
static var slots: Dictionary = DATA.data["slots"]
## Every hat by its number: its name, its own color, its parts, and whether it is "open" and
## shows the hair on top. Add new ones at the end. One has no parts and is a bare head.
static var hats: Array = DATA.data["hats"]
## The dye of a hat in the color it came in.
const OWN := "own"

static var _all: Dictionary[String, Garment] = {}

var id := ""
var title := ""
## "top", "bottom", "shoes", "glasses" or "neck".
var slot := ""
## The color it comes in, which its picture in the wardrobe shows.
var dye := ""
## The skin it leaves uncovered: "arms", "legs" or "feet".
var bares: Array = []
var parts: Array = []
## The color of its sleeves in first person, when that is not the dye.
var sleeve := ""
## Pants that reach into the shoes like stockings, so nobody sees a sock or a calf.
var is_stocking := false
## Marks of parts that other pieces leave off beside this one.
var hides: Array = []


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


## Dye id -> its name and color, for a hat. The first is the hat's own.
static func hat_dyes(hat: int) -> Dictionary:
	return {OWN: ["Original", hats[hat]["color"]]}.merged(DATA.data["dyes"]["cloth"])


## Several friends may go without a hat, but not wear the same one.
static func is_bare(hat: int) -> bool:
	return hats[hat]["parts"].is_empty()


## The number that stands for no hat.
static func bare_head() -> int:
	return range(hats.size()).filter(is_bare)[0]


## Neighbors bring a "hat_color" of their own. The map marks friends with it, so without a hat it is
## the color of the top.
static func hat_color(look: Dictionary) -> Color:
	if is_bare(int(look.get("hat", 0))):
		return color_of(look, "top")
	return Color(look["hat_color"] if look.has("hat_color") else hat_dyes(int(look.get("hat", 0)))[look.get("hat_dye", OWN)][1])


## Whether a dye shows on it. There is nothing to color on no glasses.
func takes_dye() -> bool:
	return parts.any(func(part: Dictionary) -> bool: return part.get("dyed", true) and not part.has("color"))


static func _load() -> void:
	if not _all.is_empty():
		return
	for piece_id: String in DATA.data["pieces"]:
		var entry: Dictionary = DATA.data["pieces"][piece_id]
		var piece := Garment.new()
		piece.id = piece_id
		piece.title = entry["name"]
		piece.slot = entry["slot"]
		piece.dye = entry.get("dye", slots[piece.slot]["dye"])
		piece.bares = entry["bares"]
		piece.parts = entry["parts"]
		piece.sleeve = entry.get("sleeve", "")
		piece.is_stocking = entry.get("stockings", false)
		piece.hides = entry.get("hides", [])
		_all[piece_id] = piece


static func model_of(part: Dictionary) -> PackedScene:
	return load(MODELS % part["model"])


## The paint for one part in a color. Trim that would vanish against a pale dye goes dark.
static func paint(part: Dictionary, color: Color) -> ShaderMaterial:
	var finish: GardenKit.Finish = GardenKit.Finish[String(part["finish"]).to_upper()]
	if not part.get("dyed", true):
		return GardenKit.painted(finish, Color.WHITE)
	if part.has("color"):
		return GardenKit.painted(finish, Color(part["color"]))
	var tint := color.lightened(0.045) if finish == GardenKit.Finish.WOOL else color
	if not part.has("trim"):
		return GardenKit.painted(finish, tint)
	var trim := Color(part["trim"])
	if not part.has("keeps_trim") and absf(trim.get_luminance() - color.get_luminance()) < 0.2:
		trim = Palette.BRICK_RED
	return GardenKit.painted(finish, tint, trim)
