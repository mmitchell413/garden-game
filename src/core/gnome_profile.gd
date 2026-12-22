class_name GnomeProfile
extends RefCounted
## What a player looks like. Sent over the network as a plain dictionary, so everything
## that arrives from another computer goes through sanitize().

const MAX_NAME_LENGTH := 16
const DEFAULT_NAME := "Gnome"
const HAT_COLORS: Array[Color] = [
	Color("c8473f"), Color("4a7fb5"), Color("6a9a4e"), Color("e0a03c"),
	Color("8d64a8"), Color("d97c94"),
]
const COAT_COLORS: Array[Color] = [
	Color("4f6f8f"), Color("7a8f4a"), Color("a8623f"), Color("6d5a86"),
	Color("b98a3e"), Color("4d8078"),
]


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
