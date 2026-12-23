class_name ToolIcons
extends RefCounted
## Painted sprites and small vector drawings for the garden UI.


const NEEDS := {
	"water": CozyTheme.Art.DROP, "warmth": CozyTheme.Art.THERMOMETER,
	"light": CozyTheme.Art.SUN, "nutrients": CozyTheme.Art.SOIL,
}
const BUILDING := {
	"beds": CozyTheme.Art.BED, "paths": CozyTheme.Art.PATH, "water": CozyTheme.Art.SPRINKLER,
	"supports": CozyTheme.Art.TRELLIS, "covers": CozyTheme.Art.COVER,
}
## In the order of DayWeather.Kind.
const WEATHER: Array[String] = [
	"", "", # Sun and cloud have painted icons.
	'<path d="M5 10h22M8 16h20M4 22h21" stroke="#8b99a3" stroke-width="3.4" stroke-linecap="round"/>',
	'<path d="M9 20 a5 5 0 0 1 1-10 7 7 0 0 1 13-1 5.500 5.500 0 0 1 1 11z" fill="#c9d3da" stroke="#6f7f8c" stroke-width="1.6"/><path d="M13 24l-2 5" stroke="#4f86ab" stroke-width="2.6" stroke-linecap="round"/><path d="M21 24l-2 5" stroke="#4f86ab" stroke-width="2.6" stroke-linecap="round"/>',
	'<path d="M9 19 a5 5 0 0 1 1-10 7 7 0 0 1 13-1 5.500 5.500 0 0 1 1 11z" fill="#a9b6c0" stroke="#6f7f8c" stroke-width="1.6"/><path d="M10 22l-2 5" stroke="#4f86ab" stroke-width="2.6" stroke-linecap="round"/><path d="M16 24l-2 5" stroke="#4f86ab" stroke-width="2.6" stroke-linecap="round"/><path d="M22 22l-2 5" stroke="#4f86ab" stroke-width="2.6" stroke-linecap="round"/>',
	'<path d="M9 18 a5 5 0 0 1 1-10 7 7 0 0 1 13-1 5.500 5.500 0 0 1 1 11z" fill="#8794a1" stroke="#6f7f8c" stroke-width="1.6"/><path d="M17 17l-5 7h4l-2 6 7-8h-4l2-5z" fill="#dea234" stroke="#94683b" stroke-width="1"/>',
	'<path d="M4 12h15a4 4 0 1 0-4-4M4 18h20a4 4 0 1 1-4 4" fill="none" stroke="#5f8fae" stroke-width="2.8" stroke-linecap="round"/>',
	'<path d="M9 19 a5 5 0 0 1 1-10 7 7 0 0 1 13-1 5.500 5.500 0 0 1 1 11z" fill="#a9b6c0" stroke="#6f7f8c" stroke-width="1.6"/><circle cx="10" cy="24" r="2.4" fill="#f2f8fc" stroke="#54707f" stroke-width="1.6"/><circle cx="17" cy="27" r="2.4" fill="#f2f8fc" stroke="#54707f" stroke-width="1.6"/><circle cx="23" cy="24" r="2.4" fill="#f2f8fc" stroke="#54707f" stroke-width="1.6"/>',
	'<path d="M9 19 a5 5 0 0 1 1-10 7 7 0 0 1 13-1 5.500 5.500 0 0 1 1 11z" fill="#c9d3da" stroke="#6f7f8c" stroke-width="1.6"/><path d="M11 21v6M8 22l5 3M8 25l5-3" stroke="#4f86ab" stroke-width="1.5" stroke-linecap="round"/><path d="M21 23v6M18 24l5 3M18 27l5-3" stroke="#4f86ab" stroke-width="1.5" stroke-linecap="round"/>',
	'<circle cx="16" cy="13" r="7" fill="#c96f4a"/><path d="M16 1v3M4 13h3M25 13h3M7 5l2 2M25 5l-2 2" stroke="#c96f4a" stroke-width="2.8" stroke-linecap="round"/><path d="M6 25c3-3 5 3 8 0s5 3 8 0 3 1 4 1" fill="none" stroke="#c96f4a" stroke-width="2.6" stroke-linecap="round"/>',
]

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
static var _plants: Image
static var _cache: Dictionary[String, Texture2D] = {}


static func tool(which: Garden.Tool, size := 44) -> Texture2D:
	return CozyTheme.art((CozyTheme.Art.SHOVEL + which) as CozyTheme.Art, size)


static func building(group: String, size := 44) -> Texture2D:
	return CozyTheme.art(BUILDING[group], size)


static func need(which: String, size := 26) -> Texture2D:
	return CozyTheme.art(NEEDS[which], size)


static func weather(kind: DayWeather.Kind, size := 34) -> Texture2D:
	if kind == DayWeather.Kind.SUN:
		return CozyTheme.art(CozyTheme.Art.SUN, size)
	if kind == DayWeather.Kind.CLOUD:
		return CozyTheme.art(CozyTheme.Art.CLOUD, size)
	return _draw(WEATHER[kind], size)


## Radish and lettuce are on the original journal sheet.
static func plant(species: Species, size := 44) -> Texture2D:
	if species.id == "radish":
		return CozyTheme.art(CozyTheme.Art.RADISH, size)
	if species.id == "lettuce":
		return CozyTheme.art(CozyTheme.Art.LETTUCE, size)
	var key := "plant:%s:%d" % [species.id, size]
	if not _cache.has(key):
		if _plants == null:
			_plants = PLANTS.get_image()
		var index := PLANT_IDS.find(species.id)
		assert(index >= 0, "Missing plant icon for " + species.id)
		var cell := Vector2i(index % 7, index / 7)
		var image := _plants.get_region(Rect2i(cell * 128, Vector2i(128, 128)))
		if size != 128:
			image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


static func coin(size := 26) -> Texture2D:
	return CozyTheme.art(CozyTheme.Art.PIN, size)


static func lock(size := 20) -> Texture2D:
	return _draw('<path d="M10 15v-4a6 6 0 0 1 12 0v4" stroke="#75615a" stroke-width="3.4"/><rect x="6" y="14" width="20" height="14" rx="3" fill="#75615a"/>', size)


static func frost(size := 18) -> Texture2D:
	return _draw('<path d="M16 3v26M5 9l22 14M27 9L5 23" stroke="#4f86ab" stroke-width="4" stroke-linecap="round"/>', size)


static func _draw(shape: String, size: int) -> Texture2D:
	var key := "%d%s" % [size, shape]
	if not _cache.has(key):
		_cache[key] = CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 32 32" fill="none">%s</svg>'
			% [size, size, shape])
	return _cache[key]
