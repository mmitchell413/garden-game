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


## A plant's fruit, root, leaf or flower, in its own color.
static func plant(species: Species, size := 44) -> Texture2D:
	if species.id == "radish" or species.id == "lettuce":
		return CozyTheme.art(CozyTheme.Art.RADISH if species.id == "radish" else CozyTheme.Art.LETTUCE, size)
	var color := species.color.to_html(false)
	var dark := species.color.darkened(0.22).to_html(false)
	var leaf := "5f8650"
	var shapes := {
		"root": '<path d="M16 11c-3-6-7-7-10-7 1 5 4 8 10 8zM16 11c3-6 7-7 10-7-1 5-4 8-10 8z" fill="#%s"/><path d="M7 16c0-7 18-7 18 0 0 6-6 8-9 14-3-6-9-8-9-14z" fill="#%s" stroke="#%s" stroke-width="1.6"/>' % [leaf, color, dark],
		"leaf": '<path d="M16 29C6 27 3 17 7 8c5 2 8 6 9 12 1-6 4-10 9-12 4 9 1 19-9 21z" fill="#%s" stroke="#%s" stroke-width="1.6"/><path d="M16 29C11 21 11 10 16 3c5 7 5 18 0 26z" fill="#%s" stroke="#%s" stroke-width="1.6"/>' % [color, dark, species.color.lightened(0.14).to_html(false), dark],
		"pod": '<path d="M25 4l-3 4" stroke="#%s" stroke-width="2.6" stroke-linecap="round"/><path d="M23 7c4 8-6 21-18 21C4 17 13 6 23 7z" fill="#%s" stroke="#%s" stroke-width="1.6"/><path d="M9 24C12 17 16 13 21 11" stroke="#%s" stroke-width="2" stroke-linecap="round"/>' % [leaf, color, dark, species.color.lightened(0.3).to_html(false)],
		"fruit": '<circle cx="16" cy="19" r="10.500" fill="#%s" stroke="#%s" stroke-width="1.6"/><path d="M16 11C14 6 10 5 6 6c2 4 5 6 10 5zM16 11V4M16 11c2-4 6-5 9-4-2 4-5 5-9 4z" fill="#%s" stroke="#%s" stroke-width="1.6"/>' % [color, dark, leaf, leaf],
	}
	if species.picture != "flower":
		return _draw(shapes[species.picture], size)
	var petals := ""
	for i in 6:
		petals += '<ellipse cx="16" cy="8" rx="4.800" ry="6.500" fill="#%s" stroke="#%s" stroke-width="1.4" transform="rotate(%d 16 16)"/>' % [color, dark, i * 60]
	var is_yellow := species.color.g > 0.6 and species.color.b < 0.45
	return _draw(petals + '<circle cx="16" cy="16" r="4.200" fill="#%s"/>' % ("a5613a" if is_yellow else "e9b93c"), size)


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
