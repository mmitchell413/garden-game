class_name ToolIcons
extends RefCounted
## Painted sprites and small vector drawings for the garden UI.


const NEEDS := {
	"water": CozyTheme.Art.DROP, "warmth": CozyTheme.Art.THERMOMETER,
	"light": CozyTheme.Art.SUN, "nutrients": CozyTheme.Art.SOIL,
}
const BUILDING := {
	"beds": CozyTheme.Art.BED, "paths": CozyTheme.Art.PATH, "water": CozyTheme.Art.SPRINKLER,
	"supports": CozyTheme.Art.TRELLIS, "covers": CozyTheme.Art.COVER, "wildlife": CozyTheme.Art.ROBIN,
}
## Two sprouts with a gap measured between them.
const ROOM := '<path d="M6 21V12M26 21V12" stroke="#5f7a3a" stroke-width="2.6" stroke-linecap="round"/><path d="M6 13C1 13 1 7 2 6c4 0 5 3 4 7zM6 13c5 0 5-6 4-7-4 0-5 3-4 7zM26 13c-5 0-5-6-4-7 4 0 5 3 4 7zM26 13c5 0 5-6 4-7-4 0-5 3-4 7z" fill="#7f9a4c"/><path d="M5 27h22M9 23.500l-4 3.500 4 3.500M23 23.500l4 3.500-4 3.500" fill="none" stroke="#8a6a9c" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'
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
	if which >= Garden.Tool.HATCHET:
		return item(Garden.TOOL_NAMES[which], size)
	return CozyTheme.art((CozyTheme.Art.SHOVEL + which) as CozyTheme.Art, size)


## A material, a decoration or one of the gathering tools, from tools/icons/bake_icons.gd.
static func item(id: String, size := 72) -> Texture2D:
	var key := "item:%s:%d" % [id, size]
	if not _cache.has(key):
		var image: Image = (load("res://assets/ui/items/%s.png" % id.get_slice("/", 0)) as Texture2D).get_image()
		if id.contains("/"):
			# A variant wears its flower in the corner.
			var badge := plant(Species.find(id.get_slice("/", 1)), 92).get_image()
			image = image.duplicate()
			image.convert(Image.FORMAT_RGBA8)
			badge.convert(Image.FORMAT_RGBA8)
			image.blend_rect(badge, Rect2i(Vector2i.ZERO, badge.get_size()), image.get_size() - badge.get_size())
		image.fix_alpha_edges()
		image.resize(size, size, Image.INTERPOLATE_LANCZOS)
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


static func building(group: String, size := 44) -> Texture2D:
	if group == "decor":
		return _draw("""
			<path d="M14 5Q16 1 19 4L17 8" fill="#df9c37"/>
			<path d="M12 23H20V31H12Z" fill="#a96b43"/>
			<path d="M7 11L9 24H23L25 11Z" fill="#ffc656" stroke="#75432d" stroke-width="2"/>
			<path d="M13 12L14 23M19 12L18 23" stroke="#a5673e" stroke-width="1.6"/>
			<path d="M3 11Q10 9 13 5H19Q22 9 29 11V13H3ZM7 24H25L23 27H9Z" fill="#397568"/>
			<path d="M5 12H27M10 24H22" stroke="#efbd65" stroke-width="1.3"/>
			<path d="M17 5Q19 1 25 2Q23 6 17 5" fill="#8ca751"/>""", size)
	return CozyTheme.art(BUILDING[group], size)


## The flower is a gift, so the invitation cards show the guests themselves.
static func ribbon(color: String, size := 48) -> Texture2D:
	return _draw("""
		<path d="M10 14L6 31L12 27L15 31L17 15M15 15L18 31L21 27L27 30L22 14" fill="#%s"/>
		<path d="M10 26L12 19M23 26L21 19" stroke="#ffd475" stroke-width="1.3"/>
		<path d="M16 1L19 3L23 3L24 6L27 9L26 12L27 16L24 18L22 22L18 21L15 23L12 21L8 21L7 18L4 15L5 12L4 9L7 7L8 4L12 4Z" fill="#%s"/>
		<circle cx="16" cy="12" r="7" fill="#ffefc6" stroke="#e6a333" stroke-width="1.6"/>
		<path d="M16 7V17M11 12H21M12 8L20 16M12 16L20 8" stroke="#%s" stroke-width="2"/>
		<circle cx="16" cy="12" r="2" fill="#fcb333"/>""" % [color, color, color], size)


## A bronze, silver or gold medal. The stars count the tier, so it does not rest on color alone.
static func medal(tier: CropSize.Tier, size := 48) -> Texture2D:
	const METALS := {
		CropSize.Tier.BRONZE: ["b9713c", "e0a06a", "7a4524"],
		CropSize.Tier.SILVER: ["a9b4bd", "e6ecef", "5f6d78"],
		CropSize.Tier.GOLD: ["e9a92b", "ffdf7c", "94611c"],
	}
	const STAR := "M0 -4L1.2 -1.4L4 -1.1L1.900 .8L2.500 3.600L0 2.100L-2.500 3.600L-1.900 .8L-4 -1.1L-1.2 -1.4Z"
	const PLACES := {
		CropSize.Tier.BRONZE: [[16, 20, 1.35]],
		CropSize.Tier.SILVER: [[11.7, 20, 1.0], [20.3, 20, 1.0]],
		CropSize.Tier.GOLD: [[16, 15.8, 0.95], [11.6, 22.6, 0.95], [20.4, 22.6, 0.95]],
	}
	if tier == CropSize.Tier.NONE:
		return _draw('<circle cx="16" cy="20" r="10.500" stroke="#a08865" stroke-width="1.600" stroke-dasharray="3 2.500"/>', size)
	var metal: Array = METALS[tier]
	var stars := ""
	for place: Array in PLACES[tier]:
		stars += '<path transform="translate(%s %s) scale(%s)" d="%s" fill="#%s"/>' % (place + [STAR, metal[2]])
	return _draw("""
		<path d="M7 1H14L18 11L12 13Z" fill="#5d763e"/><path d="M25 1H18L14 11L20 13Z" fill="#7f9a4c"/>
		<circle cx="16" cy="20" r="11" fill="#%s" stroke="#%s" stroke-width="1.4"/>
		<circle cx="16" cy="20" r="8.600" fill="#%s"/>%s""" % [metal[0], metal[2], metal[1], stars], size)


static func honey(cloth: String) -> Texture2D:
	return _draw("""
		<rect x="6" y="6" width="20" height="24" rx="5" fill="#e28d26" stroke="#97572c"/>
		<path d="M5 10L7 3H25L27 10L23 9L20 11L16 9L12 11L9 9Z" fill="#%s"/>
		<path d="M7 6H25" stroke="#ffdf95" stroke-width="1.5"/>
		<circle cx="16" cy="20" r="6.5" fill="#fff2c6"/>
		<path d="M16 15L20 18V22L16 25L12 22V18Z" fill="#%s"/>""" % [cloth, cloth], 40)


static func insect(index: int) -> Texture2D:
	var color: String = Market.WINGS.COLORS[index]
	if Market.WINGS.is_bee(index):
		return _draw("""
			<path fill="#b9e2ed" d="M16 14C-2 12 5 0 11 4L16 10Q24 -3 27 7Q27 15 16 14"/>
			<ellipse fill="#%s" cx="16" cy="19" rx="12" ry="9"/>
			<path stroke="#55343a" stroke-width="4" d="M14 11V27M21 12V26"/>
			<circle fill="#392733" cx="7" cy="18" r="6"/>
			<circle fill="#fff5d4" cx="5" cy="17" r="1.6"/>""" % color, 42)
	if index >= Market.WINGS.ORIGINAL + 20:
		return _draw("""
			<path fill="#%s" d="M15 12Q0 -2 1 9Q2 13 13 14Q0 16 2 22Q6 25 14 17L15 31H17L18 17Q26 25 30 22Q32 16 19 14Q30 13 31 9Q32 -2 17 12Z"/>
			<circle fill="#392733" cx="16" cy="8" r="4"/>
			<path stroke="#55343a" stroke-width="3" d="M16 10V19"/>""" % color, 42)
	return butterfly(color, 42)


## A magnifying glass for the finds in the journal, with a leaf in it once found.
static func lens(found: bool) -> Texture2D:
	return _draw("""
		<path stroke="#8a5a38" stroke-width="5" stroke-linecap="round" d="M20 20L28 28"/>
		<circle fill="#d8eef0" stroke="#d99a34" stroke-width="3" cx="13" cy="13" r="9.500"/>%s""" % (
			'<path fill="#6fa04a" d="M7 17Q7 7 18 8Q19 18 9 18Z"/><path stroke="#fff3d6" stroke-width="1.400" d="M9 17L15 11"/>' if found else ""), 42)


static func songbird(color: String) -> Texture2D:
	return _draw("""
		<path fill="#814e37" d="M13 25V30H10L11 28V24M19 25V30H16L17 28V24"/>
		<path fill="#e39536" d="M9 7L1 11L10 13Z"/>
		<path fill="#%s" d="M7 13C3 1 21 0 21 11L24 17L31 14L26 23Q10 34 6 20Z"/>
		<path fill="#fff0cc" d="M7 13Q14 13 20 25Q3 29 7 13"/>
		<circle fill="#362938" cx="11" cy="9" r="2"/>
		<path fill="#58353b" opacity=".5" d="M15 15Q19 10 26 21Q14 23 15 15"/>""" % color, 42)


static func fish(index: int) -> Texture2D:
	return _draw("""
		<path fill="#%s" d="M23 16Q28 10 31 11L30 16L31 22Q27 22 23 17Q13 30 2 16Q8 7 15 9L18 6L20 11Z"/>
		<path fill="#ffedbc" d="M3 17Q11 22 23 17Q13 29 3 17"/>
		<circle cx="8" cy="14" r="2" fill="#392a35"/>
		<path fill="#fff6cf" d="M13 15L18 14L17 18Z"/>""" % Market.FISH.COLORS[index], 42)


static func visitor(habitat: String, size := 44) -> Texture2D:
	if habitat == "clover":
		return _draw("""
			<path fill="#c84b30" d="M7 22Q15 20 24 22L27 31L21 28Q9 30 7 22"/>
			<path fill="#59aac3" d="M13 6Q12 2 15 1L17 5L21 2L20 7"/>
			<ellipse cx="16" cy="15" rx="13" ry="11" fill="#4487b2"/>
			<path d="M4 16Q5 11 10 13Q16 16 22 13Q27 11 28 16C28 29 4 29 4 16" fill="#ffeac0"/>
			<g fill="#37273a"><circle cx="10" cy="17" r="2.5"/><circle cx="22" cy="17" r="2.5"/></g>
			<path d="M12 20Q16 14 20 20L16 23Z" fill="#ef992a"/>
			<path d="M4 5L11 11M4 11L11 5M3 8H12" stroke="#fff5d8" stroke-width="2.3"/>
			<circle cx="7.5" cy="8" r="1.8" fill="#ffbb36"/>""", size)
	if habitat == "zen":
		return _draw("""
			<path fill="#2b2632" d="M4 3Q10 5 13 9H19Q22 5 28 3Q30 11 29 17Q28 27 16 27Q4 27 3 17Q2 11 4 3"/>
			<path fill="#5d4653" d="M6.5 6.5Q10 8 11 10L7 13ZM25.5 6.5Q22 8 21 10L25 13Z"/>
			<path fill="#f3ebdc" d="M9 26Q16 29 23 26Q21 31 16 31Q11 31 9 26"/>
			<g fill="#7fcf52"><ellipse cx="10" cy="17" rx="3.6" ry="4"/><ellipse cx="22" cy="17" rx="3.6" ry="4"/></g>
			<g fill="#1a161f"><ellipse cx="10.4" cy="17" rx="1.5" ry="3"/><ellipse cx="21.6" cy="17" rx="1.5" ry="3"/></g>
			<g fill="#fff6dc"><circle cx="9.3" cy="15.4" r="1.1"/><circle cx="20.7" cy="15.4" r="1.1"/></g>
			<path fill="#6b5260" d="M14.4 20.5H17.6L16 22.4Z"/>""", size)
	if habitat == "birdhouse":
		return CozyTheme.art(CozyTheme.Art.ROBIN, size)
	if habitat == "pond":
		return _draw("""
			<g fill="#8eb64e"><circle cx="9" cy="12" r="6"/><circle cx="23" cy="12" r="6"/>
			<ellipse cx="16" cy="19" rx="14" ry="9"/></g>
			<ellipse cx="16" cy="22" rx="10" ry="5" fill="#e6d688"/>
			<g fill="#422e32"><circle cx="9" cy="12" r="4"/><circle cx="23" cy="12" r="4"/></g>
			<g fill="#fff4d4"><circle cx="8" cy="11" r="1.3"/><circle cx="22" cy="11" r="1.3"/></g>
			<path d="M8 19Q16 24 24 19" stroke="#804932" stroke-width="1.4"/>""", size)
	if habitat == "ladybug_logs":
		return _draw("""
			<g transform="rotate(32 16 16)" fill="#432d33">
			<path d="M4 11L28 25M4 25L28 11M2 18H30M11 2L21 12M21 2L11 12" stroke="#432d33" stroke-width="1.7"/>
			<circle cx="16" cy="9" r="6"/><ellipse cx="16" cy="19" rx="11" ry="11" fill="#ed5236"/>
			<path d="M16 8V30" stroke="#592f2e" stroke-width="1.5"/>
			<circle cx="10" cy="16" r="2.4"/><circle cx="22" cy="16" r="2.4"/>
			<circle cx="12" cy="24" r="2"/><circle cx="20" cy="24" r="2"/>
			<circle cx="13" cy="6" r="1.2" fill="#fff4d4"/><circle cx="19" cy="6" r="1.2" fill="#fff4d4"/></g>""", size)
	if habitat == "bee_hotel":
		return _draw("""
			<g transform="rotate(-19 16 16)">
			<path d="M16 16C9 1 24 0 20 14C25 3 36 12 21 17" fill="#c3deda" stroke="#f7eacf" stroke-width="1"/>
			<ellipse cx="18" cy="19" rx="11" ry="7" fill="#e39537"/>
			<ellipse cx="18" cy="18" rx="10" ry="6" fill="#ffca4a"/>
			<path d="M16 12Q20 18 15 25L12 24Q16 18 13 13M23 13Q26 18 22 25L19 26Q24 19 20 12" fill="#663a32"/>
			<path d="M8 15Q7 9 4 9M10 15Q11 9 9 8" stroke="#482c32" stroke-width="1.3" stroke-linecap="round"/>
			<circle cx="9" cy="18" r="6.2" fill="#754335"/><circle cx="6.5" cy="17" r="2.4" fill="#402933"/>
			<circle cx="6" cy="16.3" r=".95" fill="#fff5dd"/>
			</g>""", size)
	return butterfly("ed8537", size)


static func butterfly(color: String, size := 46) -> Texture2D:
	var wings := ""
	for sign_x: int in [1, -1]:
		wings += """
			<g transform="translate(16 0) scale(%d 1)">
			<path d="M0 17C5 7 16 1 14 11Q13 17 9 19C15 28 3 32 0 20" fill="#63343a"/>
			<path d="M1 17C6 9 13 7 12 11Q11 18 1 18M1 19C13 16 8 32 1 22" fill="#ed8537"/>
			<path d="M2 17Q14 6 9 15M2 20Q10 18 6 24" fill="#ffc451"/>
			<circle cx="12" cy="8" r="1" fill="#ffefc4"/><circle cx="9" cy="10" r=".65" fill="#ffefc4"/>
			<circle cx="8" cy="25" r=".8" fill="#ffefc4"/>
			<path d="M0 16Q0 10 4 8" stroke="#422937" stroke-width="1" stroke-linecap="round"/>
			</g>""" % sign_x
	return _draw(wings.replace("ed8537", color) + '<ellipse cx="16" cy="19" rx="1.5" ry="6" fill="#573438"/>', size)


## A seed packet with a question mark, for seeds from a cross.
static func mystery(size := 54) -> Texture2D:
	return _draw("""
		<path d="M7 5L10 3L13 5L16 3L19 5L22 3L25 5V29H7Z" fill="#f4e6c6" stroke="#8a6240" stroke-width="1.400"/>
		<path d="M7 5L10 3L13 5L16 3L19 5L22 3L25 5V9H7Z" fill="#b48ad0"/>
		<path d="M12.500 15.500C12.500 12.500 19.500 12.200 19.500 16C19.500 18.500 16 18.600 16 21.500" stroke="#7a4f96" stroke-width="2.400" stroke-linecap="round"/>
		<circle cx="16" cy="25" r="1.600" fill="#7a4f96"/>""", size)


## The first five have small drawings, and the others a painted picture.
static func variety(id: String, size := 54) -> Texture2D:
	if OwnBloom.is_own(id):
		return _own_bloom(id, size)
	if id in VARIETY_IDS:
		if _varieties == null:
			_varieties = VARIETIES.get_image()
		return _cell("variety:" + id, _varieties, VARIETY_IDS.find(id), size)
	match id:
		"radish":
			return _draw("""
				<path d="M16 14Q3 13 4 4Q14 2 16 14Q10 3 18 1Q23 3 17 13Q21 3 29 6Q27 14 16 14" fill="#9eb950"/>
				<path d="M9 8L16 15L23 9M16 15L17 6" stroke="#df9c87" stroke-width="1.4"/>
				<path d="M6 20Q6 13 16 13Q28 13 26 22Q25 26 17 28L14 31L14 28Q6 27 6 20" fill="#ffe0cc"/>
				<path d="M6 20C6 9 27 9 26 21Q21 28 8 24Z" fill="#b25895"/>
				<ellipse cx="12" cy="17" rx="3.4" ry="1.9" fill="#e299bc"/>""", size)
		"lettuce":
			return _draw("""
				<path d="M3 21Q0 14 5 13Q2 6 10 8Q12 2 18 6Q25 2 26 10Q32 10 29 20Q17 34 3 21" fill="#bc5261"/>
				<path d="M9 19Q4 10 13 10Q15 5 20 9Q28 7 24 18L15 24Z" fill="#8fba60"/>
				<path d="M12 17Q10 8 21 12L17 20" fill="#d2d979"/>
				<path d="M17 26Q1 31 2 16Q13 13 17 24Q20 13 30 14Q32 28 17 26" fill="#963749"/>
				<path d="M5 18Q14 20 16 26Q21 21 28 18M16 26L15 17" stroke="#e58571" stroke-width="1.4"/>""", size)
		"tomato":
			return _draw("""
				<path d="M5 21Q6 9 13 10Q22 13 17 25Q10 33 5 21M16 17Q16 6 24 7Q33 13 27 22Q18 29 16 17" fill="#e99827"/>
				<ellipse cx="11" cy="18" rx="5" ry="7" fill="#ffd44f"/><ellipse cx="22" cy="14" rx="5" ry="7" fill="#ffca3f"/>
				<path d="M5 11L13 7L17 2L23 6L29 8L23 9L21 12L19 8L15 7L17 14L12 11L9 14L10 10" fill="#91ad4a"/>
				<path d="M8 17L9 15M19 15L20 13" stroke="#fff1a7" stroke-width="2" stroke-linecap="round"/>""", size)
		"pea":
			return _draw("""
				<path d="M12 6Q17 1 24 5Q31 5 29 11Q25 13 25 9" stroke="#b5cc62" stroke-width="1.6"/>
				<path d="M13 7Q7 7 4 2Q11 1 13 7M22 7Q18 10 17 4Q22 2 22 7" fill="#a2b94f"/>
				<path d="M13 6Q23 23 3 29Q10 23 8 16Q7 8 13 6M22 6Q34 21 14 30Q20 24 18 15Q17 8 22 6" fill="#92528e"/>
				<path d="M12 9Q16 19 8 25M22 9Q27 19 19 26" stroke="#d390bf" stroke-width="1.7"/>""", size)
	var petals := ""
	for ring in 2:
		for i in 10:
			petals += '<ellipse cx="16" cy="%d" rx="3.8" ry="%d" transform="rotate(%d 16 16)" fill="#%s"/>' % [
				8 + ring * 3, 7 - ring * 2, i * 36 + ring * 18, "ffe5a0" if ring == 0 else "ffc143"]
	return _draw(petals + '<circle cx="16" cy="16" r="5" fill="#e48c28"/>', size)


## The painted flower that is closest in shape, in the colors of one that was bred here.
static func _own_bloom(id: String, size: int) -> Texture2D:
	const LIKE := {"pompom": "marigold", "cactus": "dahlia", "single": "cosmos", "dinner-plate": "zinnia", "full": "rose", "wild": "blue_poppy", "open": "ranunculus"}
	var key := "own:%s:%d" % [id, size]
	if not _cache.has(key):
		var genes := OwnBloom.read(id)
		var like := Species.find(LIKE[genes["shape"]])
		var image := plant(like, size).get_image()
		var usual := Color(PETALS[like.id])
		for y in size:
			for x in size:
				var pixel := image.get_pixel(x, y)
				# Leaves and golden middles keep their own color.
				var away := absf(wrapf(pixel.h - usual.h, -0.5, 0.5))
				var from_middle := Vector2(x - size * 0.5, y - size * 0.44).length() / size
				# Only single flowers show their golden middle.
				var is_gold: bool = genes["shape"] in ["cactus", "dinner-plate"] and from_middle < 0.24 and pixel.h < 0.18
				if pixel.a == 0.0 or (away > 0.09 and not is_gold):
					continue
				var paint: Color = genes["heart"].lerp(genes["outer"], smoothstep(0.12, 0.3, from_middle))
				var light := pixel.get_luminance() / usual.get_luminance()
				var made := paint * light if light < 1.0 else paint.lerp(Color.WHITE, minf(light - 1.0, 1.0) * 0.5)
				image.set_pixel(x, y, Color(made, pixel.a))
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


static func need(which: String, size := 26) -> Texture2D:
	return _draw(ROOM, size) if which == "room" else CozyTheme.art(NEEDS[which], size)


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
	if _plants == null:
		_plants = PLANTS.get_image()
	var index := PLANT_IDS.find(species.id)
	assert(index >= 0, "Missing plant icon for " + species.id)
	return _cell("plant:" + species.id, _plants, index, size)


## Only the outline of a variety, for one that has not been found.
static func shadow(id: String, color: Color, size := 54) -> Texture2D:
	var key := "shadow:%s:%s:%d" % [id, color.to_html(), size]
	if not _cache.has(key):
		var image := variety(id, size).get_image()
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, Color(color, image.get_pixel(x, y).a))
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]


## One picture of a sheet with seven in a row.
static func _cell(name: String, sheet: Image, index: int, size: int) -> Texture2D:
	var key := "%s:%d" % [name, size]
	if not _cache.has(key):
		var image := sheet.get_region(Rect2i(Vector2i(index % 7, index / 7) * 128, Vector2i(128, 128)))
		if size != 128:
			image.fix_alpha_edges()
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
