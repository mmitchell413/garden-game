class_name ToolIcons
extends RefCounted
## Painted sprites for the garden UI.


const SHADOW := Color("7d6a5e")
const NEEDS := {
	"water": CozyTheme.Art.DROP, "warmth": CozyTheme.Art.THERMOMETER,
	"light": CozyTheme.Art.SUN, "nutrients": CozyTheme.Art.SOIL,
}
const BUILDING := {
	"beds": CozyTheme.Art.BED, "paths": CozyTheme.Art.PATH, "water": CozyTheme.Art.SPRINKLER,
	"supports": CozyTheme.Art.TRELLIS, "covers": CozyTheme.Art.COVER, "wildlife": CozyTheme.Art.ROBIN,
}
const PIECES := {
	"basic_bed": CozyTheme.Art.BED, "stones": CozyTheme.Art.PATH,
	"sprinkler": CozyTheme.Art.SPRINKLER, "trellis": CozyTheme.Art.TRELLIS,
	"frost_cloth": CozyTheme.Art.COVER,
}
## Field guide order within each group. Keep the offsets fixed when adding species.
const PAPER_ROLL := preload("res://assets/ui/wallpaper_roll.png")
const WILDLIFE := preload("res://assets/ui/wildlife.png")
const BIRD_START := 0
const INSECT_START := 30
const FISH_START := 66
static var _wildlife: Image
## See tools/icons/bake_clothes.gd.
const CLOTHES := preload("res://assets/ui/clothes.png")
static var _clothes: Image
const FAUNA := preload("res://assets/ui/fauna.png")
static var _fauna: Image

const DETAILS := preload("res://assets/ui/details.png")
## Seven columns, in sheet order. Weather after CLOUD follows DayWeather.Kind.
enum Detail {
	RADISH, LETTUCE, PEA, TOMATO, MARIGOLD, FOG, DRIZZLE,
	RAIN, STORM, WIND, HAIL, SNOW, HEAT, ROOM,
	LANTERN, LOCK, FROST, MYSTERY, LENS, FOUND, COIN,
	BRONZE, SILVER, GOLD, EMPTY, RIBBON, HONEY, BEE,
	DRAGONFLY, BUTTERFLY, SONGBIRD, FISH, CLOVER, ZEN, FROG,
	LADYBUG, SOLITARY_BEE, TALL, FLOPPY, WIDE, CURLED, JUNIOR,
	PEBBLE, HAZEL, PUDDLE, WARDROBE,
}
static var _details: Image

const PLANTS := preload("res://assets/ui/plants.png")
## One row per sheet row, independent of the order in plants.json.
const PLANT_IDS := [
	"pea", "spinach", "turnip", "calendula", "marigold", "carrot", "tomato",
	"beet", "green_onion", "chard", "zinnia", "bush_bean", "kale", "dill",
	"alyssum", "cucumber", "basil", "nasturtium", "potato", "broccoli", "sunflower",
	"corn", "parsley", "cosmos", "cilantro", "zucchini", "pansy", "bachelors_button",
	"onion", "pole_bean", "tulip", "daffodil", "crocus", "garlic", "chives",
	"strawberry", "mint", "snapdragon", "cabbage", "thyme", "bell_pepper", "cauliflower",
	"pumpkin", "leek", "chamomile", "eggplant", "okra", "sweet_pea", "parsnip",
	"fennel", "ranunculus", "cantaloupe", "dahlia", "butternut", "brussels", "hot_chili",
	"lisianthus", "watermelon", "sweet_potato", "rose", "artichoke", "echinacea", "lavender",
	"rosemary", "foxglove", "hollyhock", "larkspur", "oriental_lily", "hydrangea", "raspberry",
	"rhubarb", "asparagus", "grape", "blueberry", "peony", "lemongrass", "saffron",
	"lotus", "venus_flytrap", "wasabi", "blue_poppy", "ginger", "turmeric", "black_bat_flower",
	"moth_orchid", "bird_of_paradise", "pineapple", "papaya", "passionfruit", "banana", "fig",
	"dragon_fruit", "meyer_lemon", "coffee", "vanilla", "olive", "cacao", "titan_arum",
]
## The main color of the painted flowers that stand in for those bred by the players.
const PETALS := {"marigold": "f29b1c", "dahlia": "c8324f", "cosmos": "ec7fae", "zinnia": "ee5f8c", "rose": "c8283a", "blue_poppy": "66b0e6", "ranunculus": "f6a47f"}
const VARIETIES := preload("res://assets/ui/varieties.png")
## In the order of assets/ui/varieties.png, which tools/icons/recolor_varieties.py paints.
const VARIETY_IDS := [
	"red_velvet", "snow_dragon", "midnight_ear", "violet_taper", "milk_moon", "rusty_crown", "candle_flame",
	"amber_thimble", "cocoa_bell", "white_ribbon", "dragon_blush", "starlit_ear", "harlequin_squash", "warm_ember",
	"halo_crown", "lilac_ribbon",
	"sun_beet", "rosy_globe", "blue_nugget", "ruby_lamp", "stained_glass", "purple_plume",
	"garnet_globe", "violet_cloud", "plum_bud", "purple_velvet", "gold_bar", "purple_quill",
	"ivory_egg", "scarlet_spire", "little_sun", "night_sky", "snowberry", "green_glass",
	"pink_pearl", "red_moon", "apricot_cream", "black_cherry", "midnight_face", "burgundy_button",
	"peach_trumpet", "pinstripe", "snow_cone", "white_mist", "apricot_tower", "midnight_tower",
	"rainbow_ear", "moonstripe", "two_tone", "zebra_egg", "blushberry", "peach_thimble",
	"rose_glass", "painted_face", "mulberry_tower",
	"frilly_buttons", "lime_cloud", "storm_cloud", "walking_onion", "curly_globe",
]
static var _plants: Image
static var _varieties: Image
static var _cache: Dictionary[String, Texture2D] = {}


static func tool(which: Garden.Tool, size := 44) -> Texture2D:
	if which == Garden.Tool.ROD:
		var key := "rod:%d" % size
		if not _cache.has(key):
			_cache[key] = CozyTheme.icon_texture(preload("res://assets/ui/items/fishing_rod.svg").get_image(), size)
		return _cache[key]
	if which >= Garden.Tool.HATCHET:
		return item(Garden.TOOL_NAMES[which], size)
	return CozyTheme.art((CozyTheme.Art.SHOVEL + which) as CozyTheme.Art, size)


## Painted pieces, materials, gathering tools and market goods.
static func item(id: String, size := 72, trim := false) -> Texture2D:
	if id in PIECES:
		return CozyTheme.art(PIECES[id], size)
	var key := "item:%s:%d:%s" % [id, size, trim]
	if not _cache.has(key):
		var image: Image = (load("res://assets/ui/items/%s.png" % id.get_slice("/", 0)) as Texture2D).get_image().duplicate()
		if id.contains("/"):
			# A variant wears its flower in the corner.
			var badge_size := roundi(image.get_width() * 92.0 / 192.0)
			var badge: Image = plant(Species.find(id.get_slice("/", 1)), badge_size).get_image().duplicate()
			badge.clear_mipmaps()
			badge.resize(badge_size, badge_size, Image.INTERPOLATE_LANCZOS)
			image.convert(Image.FORMAT_RGBA8)
			badge.convert(Image.FORMAT_RGBA8)
			image.blend_rect(badge, Rect2i(Vector2i.ZERO, badge.get_size()), image.get_size() - badge.get_size())
		if trim:
			# The tray can use the full card width for long, low pieces.
			var used := image.get_used_rect()
			if used.has_area():
				image = image.get_region(used)
		_cache[key] = CozyTheme.icon_texture(image, size)
	return _cache[key]


static func building(group: String, size := 44) -> Texture2D:
	if group == "decor":
		return _detail(Detail.LANTERN, size)
	if group == Builder.WALLS:
		return CozyTheme.icon_texture(PAPER_ROLL.get_image(), size)
	if group == Builder.PAINT:
		return item("paint_red", size)
	return CozyTheme.art(BUILDING[group], size)


static func wardrobe(size := 30) -> Texture2D:
	return _detail(Detail.WARDROBE, size)


## Null for a bare head.
static func hat(index: int, size := 84) -> Texture2D:
	return null if Garment.is_bare(index) else _worn(range(index).filter(func(other: int) -> bool: return not Garment.is_bare(other)).size(), size)


static func _worn(index: int, size: int) -> Texture2D:
	if _clothes == null:
		_clothes = CLOTHES.get_image()
	return _cell("clothes:%d" % index, _clothes, index, size)


## Null for no glasses and a bare neck, which have nothing to show.
static func garment(piece: Garment, size := 84) -> Texture2D:
	if piece.parts.is_empty():
		return null
	var shown := Garment.all().filter(func(other: Garment) -> bool: return not other.parts.is_empty())
	return _worn(Garment.hats.filter(func(entry: Dictionary) -> bool: return not entry["parts"].is_empty()).size() + shown.find(piece), size)


static func hair(style: String, size := 84) -> Texture2D:
	var shown := Garment.all().filter(func(piece: Garment) -> bool: return not piece.parts.is_empty())
	return _worn(Garment.hats.filter(func(entry: Dictionary) -> bool: return not entry["parts"].is_empty()).size() + shown.size() + GnomeProfile.hairs.keys().find(style), size)


static func ribbon(color: String, size := 48) -> Texture2D:
	return _detail(Detail.RIBBON, size, color)


static func medal(tier: CropSize.Tier, size := 48) -> Texture2D:
	return _detail([Detail.EMPTY, Detail.BRONZE, Detail.SILVER, Detail.GOLD][tier], size)


static func honey(cloth: String) -> Texture2D:
	return _detail(Detail.HONEY, 40, cloth)


static func _species(index: int) -> Texture2D:
	if _wildlife == null:
		_wildlife = WILDLIFE.get_image()
	return _cell("wildlife:%d" % index, _wildlife, index, 42)


static func insect(index: int) -> Texture2D:
	return _species(INSECT_START + index)


## The painted portraits follow Fauna.KINDS, like the reference sheet from bake_fauna.gd.
static func fauna(id: String) -> Texture2D:
	if _fauna == null:
		_fauna = FAUNA.get_image()
	return _cell("fauna:" + id, _fauna, Fauna.KINDS.keys().find(id), 42)


static func lens(found: bool) -> Texture2D:
	return _detail(Detail.FOUND if found else Detail.LENS, 42)


static func songbird(index: int) -> Texture2D:
	return _species(BIRD_START + index)


static func fish(index: int) -> Texture2D:
	return _species(FISH_START + index)


static func companion(id: String, size: int, met: bool) -> Texture2D:
	var icon := visitor(id, size)
	return icon if met else silhouette(icon, SHADOW)


static func visitor(habitat: String, size := 44) -> Texture2D:
	const VISITORS := {
		"clover": Detail.CLOVER, "zen": Detail.ZEN, "junior": Detail.JUNIOR, "pebble": Detail.PEBBLE, "hazel": Detail.HAZEL, "puddle": Detail.PUDDLE, "pond": Detail.FROG,
		"ladybug_logs": Detail.LADYBUG, "bee_hotel": Detail.SOLITARY_BEE,
	}
	if habitat == "birdhouse":
		return CozyTheme.art(CozyTheme.Art.ROBIN, size)
	if habitat in VISITORS:
		return _detail(VISITORS[habitat], size)
	return butterfly("ed8537", size)


static func butterfly(color: String, size := 46) -> Texture2D:
	return _detail(Detail.BUTTERFLY, size, color)


## Keep the drawing on the toolbelt and in the seed box identical.
static func packet(id: String, size: int) -> Texture2D:
	var saved := Variety.in_packet(id)
	if saved:
		return variety(saved.id, size)
	return mystery(size) if Cross.in_packet(id) else plant(Species.packet(id), size)


static func mystery(size := 54) -> Texture2D:
	return _detail(Detail.MYSTERY, size)


static func variety(id: String, size := 54) -> Texture2D:
	const FIRST := {
		"radish": Detail.RADISH, "lettuce": Detail.LETTUCE, "pea": Detail.PEA,
		"tomato": Detail.TOMATO, "marigold": Detail.MARIGOLD,
	}
	if OwnBloom.is_own(id):
		return _own_bloom(id, size)
	if id in FIRST:
		return _detail(FIRST[id], size)
	if _varieties == null:
		_varieties = VARIETIES.get_image()
	var index := VARIETY_IDS.find(id)
	assert(index >= 0, "Missing variety icon for " + id)
	return _cell("variety:" + id, _varieties, index, size)


static func _own_bloom(id: String, size: int) -> Texture2D:
	const LIKE := {"pompom": "marigold", "cactus": "dahlia", "single": "cosmos", "dinner-plate": "zinnia", "full": "rose", "wild": "blue_poppy", "open": "ranunculus"}
	var key := "own:%s:%d" % [id, size]
	if not _cache.has(key):
		var genes := OwnBloom.read(id)
		var like := Species.find(LIKE[genes["shape"]])
		var image: Image = plant(like, size).get_image().duplicate()
		var usual := Color(PETALS[like.id])
		var width := image.get_width()
		for y in image.get_height():
			for x in image.get_width():
				var pixel := image.get_pixel(x, y)
				# Leaves and golden middles keep their own color.
				var away := absf(wrapf(pixel.h - usual.h, -0.5, 0.5))
				var from_middle := Vector2(x - width * 0.5, y - width * 0.44).length() / width
				# Only single flowers show their golden middle.
				var is_gold: bool = genes["shape"] in ["cactus", "dinner-plate"] and from_middle < 0.24 and pixel.h < 0.18
				if pixel.a == 0.0 or (away > 0.09 and not is_gold):
					continue
				var paint: Color = genes["heart"].lerp(genes["outer"], smoothstep(0.12, 0.3, from_middle))
				var light := pixel.get_luminance() / usual.get_luminance()
				var made := paint * light if light < 1.0 else paint.lerp(Color.WHITE, minf(light - 1.0, 1.0) * 0.5)
				image.set_pixel(x, y, Color(made, pixel.a))
		_cache[key] = CozyTheme.icon_texture(image, size)
	return _cache[key]


static func need(which: String, size := 26) -> Texture2D:
	return _detail(Detail.ROOM, size) if which == "room" else CozyTheme.art(NEEDS[which], size)


static func weather(kind: DayWeather.Kind, size := 34) -> Texture2D:
	if kind == DayWeather.Kind.SUN:
		return CozyTheme.art(CozyTheme.Art.SUN, size)
	if kind == DayWeather.Kind.CLOUD:
		return CozyTheme.art(CozyTheme.Art.CLOUD, size)
	return _detail(Detail.FOG + kind - DayWeather.Kind.FOG, size)


## Radish and lettuce are on the original journal sheet.
static func plant(species: Species, size := 44) -> Texture2D:
	if species.id == "radish":
		return CozyTheme.art(CozyTheme.Art.RADISH, size)
	if species.id == "lettuce":
		return CozyTheme.art(CozyTheme.Art.LETTUCE, size)
	if _plants == null:
		_plants = PLANTS.get_image()
	var index := PLANT_IDS.find(species.id)
	assert(index >= 0, "Missing plant icon for " + species.id)
	return _cell("plant:" + species.id, _plants, index, size)


## Only the outline of a variety, for one that has not been found.
static func shadow(id: String, color: Color, size := 54) -> Texture2D:
	var key := "shadow:%s:%s:%d" % [id, color.to_html(), size]
	if not _cache.has(key):
		_cache[key] = _outline(variety(id, size), color, size)
	return _cache[key]


## Reuse the outline of a cached portrait without tinting the original.
static func silhouette(icon: Texture2D, color: Color) -> Texture2D:
	var key := "silhouette:%d:%s" % [icon.get_instance_id(), color.to_html()]
	if not _cache.has(key):
		_cache[key] = _outline(icon, color, icon.get_width())
	return _cache[key]


static func _outline(icon: Texture2D, color: Color, size: int) -> Texture2D:
	var image: Image = icon.get_image().duplicate()
	for y in image.get_height():
		for x in image.get_width():
			image.set_pixel(x, y, Color(color, image.get_pixel(x, y).a))
	return CozyTheme.icon_texture(image, size)


## All icon sheets use 128-pixel square cells.
static func _cell(name: String, sheet: Image, index: int, size: int) -> Texture2D:
	var key := "%s:%d" % [name, size]
	if not _cache.has(key):
		var columns := sheet.get_width() / 128
		var image := sheet.get_region(Rect2i(Vector2i(index % columns, index / columns) * 128, Vector2i(128, 128)))
		_cache[key] = CozyTheme.icon_texture(image, size)
	return _cache[key]


static func coin(size := 26) -> Texture2D:
	return _detail(Detail.COIN, size)


static func lock(size := 20) -> Texture2D:
	return _detail(Detail.LOCK, size)


static func frost(size := 18) -> Texture2D:
	return _detail(Detail.FROST, size)


static func _detail(index: int, size: int, dye := "") -> Texture2D:
	if _details == null:
		_details = DETAILS.get_image()
	var id := "detail:%d" % index
	if dye.is_empty():
		return _cell(id, _details, index, size)
	var key := "%s:%d:%s" % [id, size, dye]
	if not _cache.has(key):
		# The headless renderer can return the cached image itself.
		var image: Image = _cell(id, _details, index, size).get_image().duplicate()
		var paint := Color(dye)
		# Dye the blue paint, keeping stripes, eyes and highlights.
		for y in image.get_height():
			for x in image.get_width():
				var pixel := image.get_pixel(x, y)
				if pixel.a == 0 or absf(pixel.h - 0.60) > 0.095 or pixel.s < 0.12:
					continue
				var shade := pixel.v / 0.80
				var tinted := Color.from_hsv(paint.h, paint.s, minf(paint.v * shade, 1.0), pixel.a)
				image.set_pixel(x, y, pixel.lerp(tinted, smoothstep(0.12, 0.42, pixel.s)))
		_cache[key] = CozyTheme.icon_texture(image, size)
	return _cache[key]
