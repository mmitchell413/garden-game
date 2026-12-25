class_name OwnBloom
extends RefCounted
## Dahlias and roses that nobody has grown before. Crossing any two of either gives seedlings
## with a mix of their parents, as in life, where only a tuber or a cutting copies a plant.
##
## Everything about a flower is in its id: "own.dahlia.c8385a.f4e0a0.cactus" is a dahlia with
## its outer color, the color of its heart and its shape. So there is nothing more to save or
## send than that, and the name it was given, which Market.names keeps.

const MARK := "own."
const MOST_LETTERS := 20
## As many as the book has room for.
const MOST_NAMES := 200
## What there is to start from as soon as a flower has a name.
const STARTS := 2
## How often a seedling has a color or a shape that neither parent shows.
const NEW_COLOR := 0.35
const NEW_SHAPE := 0.3
## Parents that look alike hide more, so the first seedlings are already a surprise.
const HIDES_MORE := 0.2
const TWO_COLORS := 0.5
## Greens and blues, which neither flower has. In turns of the color wheel of Color.ok_hsl_h.
const NEVER := [0.32, 0.79]
## Shape -> what changes in the look of the plant. The first of each is the ordinary one.
const SHAPES := {
	"dahlia": {
		"pompom": {},
		"cactus": {"head": "", "size": 0.58, "wide": 0.3, "bend": -0.12},
		"single": {"form": "daisy", "petals": 8, "size": 0.5, "disc": 0.3, "center": "e9b93c"},
		"dinner-plate": {"head": "", "size": 0.8, "wide": 0.5, "bend": 0.12},
	},
	"rose": {
		"full": {},
		"wild": {"form": "star", "petals": 5, "size": 0.34, "wide": 0.98, "tilt": 0.3, "center": "eec04a"},
		"open": {"head": "", "size": 0.38, "wide": 0.95, "bend": -0.5},
	},
}
## Colors that lie hidden in the family of each.
const HIDDEN := {
	"dahlia": ["f6ead2", "f4c93e", "ee8038", "f0a184", "e35f9c", "8f3fa0", "701c3a", "c08ad0", "d0302f"],
	"rose": ["f8eedb", "f4d163", "f3a86c", "f0a3b4", "c81f3a", "a63d7e", "7d1733", "c79ad0"],
}
const COLOR_NAMES := {
	"white": "f8efe0", "cream": "f3dfae", "yellow": "f4c93e", "gold": "e0a030", "apricot": "f3ac74", "orange": "ee7c34", "coral": "ee7460",
	"red": "cf2f38", "wine-red": "7a1c36", "pink": "e8649a", "light pink": "f2aebd", "purple": "8f3fa0", "lilac": "c293d2", "plum": "7c2a5e", "deep pink": "cf4a78",
}
const FIRST_NAMES := ["Evening", "Velvet", "Clover’s", "Morning", "Gnome’s", "Quiet", "Harvest", "Midsummer", "Honey", "Lantern", "Market", "Cottage", "Little", "Pip’s", "Garden", "Rainy Day"]
const LAST_NAMES := {
	"pale": ["Moon", "Cream", "Lace", "Cloud", "Swan", "Candle"],
	"warm": ["Ember", "Sunrise", "Marmalade", "Glow", "Lantern", "Fox"],
	"red": ["Waltz", "Heart", "Cherry", "Mitten", "Blush", "Robin"],
	"dark": ["Plum", "Dusk", "Berry", "Wine", "Secret", "Twilight"],
}


static func can_cross(species: Species) -> bool:
	return species != null and SHAPES.has(species.id)


static func is_own(variety_id: String) -> bool:
	return variety_id.begins_with(MARK)


## The parts of an id as "species", "outer", "heart" and "shape", or empty if it is not one.
static func read(variety_id: String) -> Dictionary:
	var parts := variety_id.split(".")
	if parts.size() != 5 or parts[0] + "." != MARK or not SHAPES.has(parts[1]) or not SHAPES[parts[1]].has(parts[4]):
		return {}
	for color in [parts[2], parts[3]]:
		if color.length() != 6 or not color.is_valid_hex_number() or color != Color(color).to_html(false):
			return {}
	return {"species": parts[1], "outer": Color(parts[2]), "heart": Color(parts[3]), "shape": parts[4]}


static func write(species: String, outer: Color, heart: Color, shape: String) -> String:
	return "%s%s.%s.%s.%s" % [MARK, species, outer.to_html(false), heart.to_html(false), shape]


## The entry that Variety makes a flower from, like those in data/varieties.json.
static func entry(variety_id: String) -> Dictionary:
	var genes := read(variety_id)
	if genes.is_empty():
		return {}
	var outer := variety_id.get_slice(".", 2)
	var heart := variety_id.get_slice(".", 3)
	var bloom: Dictionary = {"color": outer, "colors": [outer], "heart": heart}.merged(SHAPES[genes["species"]][genes["shape"]])
	return {"name": "New %s %s" % [color_name(genes["outer"]), genes["species"]], "plant": genes["species"], "marks": _describe(genes), "looks": {"bloom": bloom}}


static func _describe(genes: Dictionary) -> String:
	const KINDS := {
		"pompom": "A round %s pompom dahlia", "cactus": "A spiky %s cactus dahlia", "single": "A single %s dahlia with an open face", "dinner-plate": "A huge %s dahlia, as wide as a dinner plate",
		"full": "A full, ruffled %s rose", "wild": "A wild %s rose with five petals", "open": "A wide open %s rose",
	}
	var outer := color_name(genes["outer"])
	var heart := color_name(genes["heart"])
	return "%s%s." % [KINDS[genes["shape"]] % outer, "" if outer == heart else ", %s at the heart" % heart]


static func color_name(color: Color) -> String:
	var closest := ""
	var least := INF
	for name: String in COLOR_NAMES:
		var other := Color(COLOR_NAMES[name])
		var away := Vector3(color.r - other.r, color.g - other.g, color.b - other.b).length()
		if away < least:
			least = away
			closest = name
	return closest


# --- Breeding ------------------------------------------------------------------------------

## The seedling of two parents, by their packets. "roll" runs from 0 to 1.
static func seedling(species: Species, parents: Array[String], roll: float) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([parents, roll])
	var one := _genes_of(parents[0], species, rng)
	var other := _genes_of(parents[1], species, rng)
	var is_plain := not parents.any(func(parent: String) -> bool: return parent.begins_with(Species.SAVED))
	var outer := _hidden(species, rng) if rng.randf() < NEW_COLOR + (HIDES_MORE if is_plain else 0.0) else mix(one["outer"], other["outer"], rng.randf_range(0.2, 0.8))
	var heart := outer
	if rng.randf() < TWO_COLORS:
		heart = [one["heart"], other["heart"], one["outer"], other["outer"], _hidden(species, rng), _hidden(species, rng)][rng.randi() % 6]
	var shapes: Array = SHAPES[species.id].keys()
	var shape: String = [one, other][rng.randi() % 2]["shape"]
	if rng.randf() < NEW_SHAPE + (HIDES_MORE if one["shape"] == other["shape"] else 0.0):
		shapes = shapes.filter(func(each: String) -> bool: return each != one["shape"] and each != other["shape"])
		shape = shapes[rng.randi() % shapes.size()]
	return write(species.id, outer, heart, shape)


## An ordinary plant has flowers in several colors, and passes on one of them.
static func _genes_of(packet: String, species: Species, rng: RandomNumberGenerator) -> Dictionary:
	var genes := read(packet.trim_prefix(Species.SAVED))
	if not genes.is_empty():
		return genes
	var colors: Array = PlantForms.look_for(species.id)["bloom"]["colors"]
	var color := Color(colors[rng.randi() % colors.size()])
	return {"outer": color, "heart": color, "shape": SHAPES[species.id].keys()[0]}


static func _hidden(species: Species, rng: RandomNumberGenerator) -> Color:
	return Color(HIDDEN[species.id][rng.randi() % HIDDEN[species.id].size()])


## A color between two others. It stays as clear as they are, and never turns green or blue.
static func mix(one: Color, other: Color, share: float) -> Color:
	var mixed := one.lerp(other, share)
	var clear := lerpf(one.ok_hsl_s, other.ok_hsl_s, share)
	mixed = Color.from_ok_hsl(mixed.ok_hsl_h, maxf(mixed.ok_hsl_s, clear * 0.85), mixed.ok_hsl_l)
	if mixed.ok_hsl_h > NEVER[0] and mixed.ok_hsl_h < NEVER[1] and mixed.ok_hsl_s > 0.1:
		return one if share < 0.5 else other
	return mixed


# --- Names ---------------------------------------------------------------------------------

## Characters that look like nothing at all.
const BLANKS := [0xad, 0x115f, 0x1160, 0x17b4, 0x17b5, 0x180e, 0x2800, 0x3000, 0x3164, 0xfeff, 0xffa0]


## A name with nothing in it that could upset a label or a line of chat.
static func tidy(text: String) -> String:
	var clean := ""
	for letter in text.left(MOST_LETTERS * 4):
		var code := letter.unicode_at(0)
		# Letters of any language, but no marks that turn the writing around or hide.
		if code < 32 or (code >= 127 and code < 161) or (code >= 0x200b and code <= 0x200f) or (code >= 0x2028 and code <= 0x202e) \
				or (code >= 0x2060 and code <= 0x206f) or (code >= 0xfe00 and code <= 0xfe0f) or (code >= 0xfff0 and code <= 0xffff) or code in BLANKS or letter in "{}[]<>%\\\"":
			continue
		if letter != " " or not clean.ends_with(" "):
			clean += letter
	return clean.strip_edges().left(MOST_LETTERS).strip_edges()


## A name to start from, for anyone without a keyboard or an idea.
static func suggest(variety_id: String, turn: int) -> String:
	var genes := read(variety_id)
	var color: Color = genes["outer"]
	var mood := "pale" if color.ok_hsl_l > 0.85 else "dark" if color.ok_hsl_l < 0.45 or (color.ok_hsl_h > 0.75 and color.ok_hsl_h < 0.95) else "warm" if color.ok_hsl_h > 0.1 and color.ok_hsl_h < 0.35 else "red"
	var start := absi(hash(variety_id)) + turn
	return tidy("%s %s" % [FIRST_NAMES[start % FIRST_NAMES.size()], LAST_NAMES[mood][(start / 3 + turn) % LAST_NAMES[mood].size()]])
