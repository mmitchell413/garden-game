class_name GnomeProfile
extends RefCounted
## What a player looks like. Sent over the network as a plain dictionary, so everything
## that arrives from another computer goes through sanitize().
##
## Besides the keys below, each slot of data/clothes.json has two: the piece worn there, such as
## "top", and its dye, such as "top_dye". The hat is a number in the list of hats there, so that
## friends can be told apart by its shape, and "hat_dye" is its color.
##
## Skin tones, hair colors and hairstyles are in data/looks.json. A new hairstyle needs an entry
## there and its models from tools/models/hair.py. Its "parts" show below a hat, and those of its "crown" when
## the hat leaves the top of the head open. Crowns are low enough for a wreath and stretch to a round
## head without one, unless there is a "bare_crown" for that. A part is hair unless it has a "finish", and takes the
## color of the hair, or of the skin for that finish, unless it has a "color".

const MAX_NAME_LENGTH := 16
const DEFAULT_NAME := "Gnome"
const LOOKS := preload("res://data/looks.json")
const USUAL_SKIN := "rosy"
const USUAL_HAIR_DYE := "cream"
const GENDERS := {"woman": "Woman", "man": "Man", "nonbinary": "Nonbinary"}
## What a gender starts with. Anyone may wear any hair, beard and clothes afterward.
const STARTING_HAIR := {
	"woman": {"hair": "braids", "beard": false},
	"man": {"hair": "short", "beard": true},
	"nonbinary": {"hair": "bun", "beard": false},
}

## Skin tone -> its name and color.
static var skins: Dictionary = LOOKS.data["skins"]
## Hair color -> its name and color. Brows and beards share it.
static var hair_dyes: Dictionary = LOOKS.data["hair_dyes"]
## Hairstyle -> its name, parts and crown.
static var hairs: Dictionary = LOOKS.data["hairs"]


## The look holds anything besides the name and hat, and the rest is as everyone starts.
static func create(gnome_name: String, hat: int, look := {}) -> Dictionary:
	return sanitize({"name": gnome_name, "hat": hat}.merged(look))


static func sanitize(raw: Dictionary) -> Dictionary:
	var clean_name := ""
	if raw.get("name") is String:
		# Cut before stripping so a huge string costs nothing.
		var raw_name: String = raw["name"]
		clean_name = raw_name.left(MAX_NAME_LENGTH * 4).strip_escapes().strip_edges()
		clean_name = clean_name.left(MAX_NAME_LENGTH).strip_edges()
	var hat: Variant = raw.get("hat")
	var profile := {
		"name": clean_name if clean_name != "" else DEFAULT_NAME,
		"hat": clampi(hat, 0, Garment.hats.size() - 1) if hat is int else 0,
		"hat_dye": _one_of(Garment.hat_dyes(0), raw.get("hat_dye"), Garment.OWN),
		"gender": _one_of(GENDERS, raw.get("gender"), "man"),
		"hair": _one_of(hairs, raw.get("hair"), "short"),
		"hair_dye": _one_of(hair_dyes, raw.get("hair_dye"), USUAL_HAIR_DYE),
		"skin": _one_of(skins, raw.get("skin"), USUAL_SKIN),
		"beard": raw["beard"] if raw.get("beard") is bool else true,
	}
	for slot: String in Garment.slots:
		var usual: Dictionary = Garment.slots[slot]
		var piece := Garment.find(raw[slot]) if raw.get(slot) is String else null
		profile[slot] = piece.id if piece and piece.slot == slot else usual["piece"]
		profile[slot + "_dye"] = _one_of(Garment.dyes(slot), raw.get(slot + "_dye"), usual["dye"])
	return profile


## The same gnome with another gender. Hair follows only while it is still what the old gender
## started with, so nobody loses a style they picked.
static func with_gender(profile: Dictionary, gender: String) -> Dictionary:
	var changed := profile.duplicate()
	changed["gender"] = gender
	var usual: Dictionary = STARTING_HAIR[profile["gender"]]
	if usual.keys().all(func(key: String) -> bool: return profile[key] == usual[key]):
		changed.merge(STARTING_HAIR[gender], true)
	return changed


## What to multiply the painted skin with, which is in the usual tone. More than one is lighter.
static func skin_tint(look: Dictionary) -> Color:
	var usual := Color(skins[USUAL_SKIN][1])
	var tone := Color(skins[look.get("skin", USUAL_SKIN)][1])
	return Color(tone.r / usual.r, tone.g / usual.g, tone.b / usual.b)


## Neighbors bring a "hair_color" of their own.
static func hair_color(look: Dictionary) -> Color:
	return Color(look["hair_color"] if look.has("hair_color") else hair_dyes[look.get("hair_dye", USUAL_HAIR_DYE)][1])


static func _one_of(choices: Dictionary, value: Variant, usual: String) -> String:
	return value if value is String and choices.has(value) else usual
