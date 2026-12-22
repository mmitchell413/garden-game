class_name GnomeProfile
extends RefCounted
## What a player looks like. Sent over the network as a plain dictionary, so everything
## that arrives from another computer goes through sanitize().

const MAX_NAME_LENGTH := 16
const DEFAULT_NAME := "Gnome"
## Each hat has its own color and its own shape, so players can be told apart without color.
const HAT_COLORS: Array[Color] = [
	Palette.BRICK_RED, Palette.MUSTARD, Palette.SLATE_BLUE, Palette.MULBERRY,
]
const HAT_NAMES: Array[String] = ["Tall red hat", "Floppy mustard hat", "Wide blue hat", "Curled mulberry hat"]
const COAT_COLORS: Array[Color] = [
	Color("5f6b45"), Color("7a5a46"), Color("4f6877"), Color("80566a"), Color("a37a3f"), Color("54756b"),
]
const COAT_NAMES: Array[String] = ["Olive coat", "Brown coat", "Blue coat", "Berry coat", "Ochre coat", "Teal coat"]


static func create(gnome_name: String, hat: int, coat: int) -> Dictionary:
	return sanitize({"name": gnome_name, "hat": hat, "coat": coat})


static func sanitize(raw: Dictionary) -> Dictionary:
	var clean_name := ""
	if raw.get("name") is String:
		# Cut before stripping so a huge string costs nothing.
		var raw_name: String = raw["name"]
		clean_name = raw_name.left(MAX_NAME_LENGTH * 4).strip_escapes().strip_edges()
		clean_name = clean_name.left(MAX_NAME_LENGTH).strip_edges()
	return {
		"name": clean_name if clean_name != "" else DEFAULT_NAME,
		"hat": _palette_index(raw.get("hat"), HAT_COLORS.size()),
		"coat": _palette_index(raw.get("coat"), COAT_COLORS.size()),
	}


static func _palette_index(value: Variant, size: int) -> int:
	return clampi(value, 0, size - 1) if value is int else 0
