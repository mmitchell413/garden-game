class_name GnomeProfile
extends RefCounted
## What a player looks like. Sent over the network as a plain dictionary, so everything
## that arrives from another computer goes through sanitize().
##
## Besides the keys below, each slot of data/clothes.json has two: the piece worn there, such as
## "top", and its dye, such as "top_dye".

const MAX_NAME_LENGTH := 16
const DEFAULT_NAME := "Gnome"
## Each hat has its own color and its own shape, so players can be told apart without color.
const HAT_COLORS: Array[Color] = [
	Palette.BRICK_RED, Palette.MUSTARD, Palette.SLATE_BLUE, Palette.MULBERRY,
]
const HAT_NAMES: Array[String] = ["Tall red hat", "Floppy mustard hat", "Wide blue hat", "Curled mulberry hat"]
const GENDERS := {"woman": "Woman", "man": "Man", "nonbinary": "Nonbinary"}
const HAIRS := {"short": "Short", "braids": "Braids", "bun": "Bun"}
## What a gender starts with. Anyone may wear any hair, beard and clothes afterward.
const STARTING_HAIR := {
	"woman": {"hair": "braids", "beard": false},
	"man": {"hair": "short", "beard": true},
	"nonbinary": {"hair": "bun", "beard": false},
}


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
		"hat": clampi(hat, 0, HAT_COLORS.size() - 1) if hat is int else 0,
		"gender": _one_of(GENDERS, raw.get("gender"), "man"),
		"hair": _one_of(HAIRS, raw.get("hair"), "short"),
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


static func _one_of(choices: Dictionary, value: Variant, usual: String) -> String:
	return value if value is String and choices.has(value) else usual
