class_name ToolIcons
extends RefCounted
## Small drawings of the tools, plant needs and weather, made from code so they stay sharp.


const TOOLS: Array[String] = [
	'<path d="M21 5l6 6M24 8L14 18" stroke="#b07f4c" stroke-width="3.4" stroke-linecap="round"/><path d="M15 13l5 5c0 5-5 10-13 10C7 20 10 15 15 13z" fill="#8d9496"/>',
	'<path d="M27 5L9 23" stroke="#b07f4c" stroke-width="3.4" stroke-linecap="round"/><path d="M4 18l8 8-3 3-8-6z" fill="#8d9496" transform="translate(2,-1)"/>',
	'<path d="M20 12l7-7" stroke="#b07f4c" stroke-width="5.5" stroke-linecap="round"/><path d="M19 13l-3 3" stroke="#8d9496" stroke-width="2.4"/><path d="M12 13l7 7c-3 5-8 8-14 8 0-6 3-12 7-15z" fill="#8d9496"/>',
	'<path d="M12 13h13v13H12z" fill="#8d9496" stroke="#8d9496" stroke-width="2" stroke-linejoin="round"/><path d="M13 23L4 12" stroke="#8d9496" stroke-width="3"/><path d="M1 13l6-5" stroke="#737a7c" stroke-width="3.4" stroke-linecap="round"/><path d="M14 12c0-7 9-7 10 0" fill="none" stroke="#737a7c" stroke-width="2.6"/>',
	'<path d="M18 16L7 4M14 16L25 4" stroke="#8d9496" stroke-width="3.6" stroke-linecap="round"/><circle cx="10.5" cy="23" r="4.6" fill="none" stroke="#b3483c" stroke-width="3.2"/><circle cx="21.5" cy="23" r="4.6" fill="none" stroke="#b3483c" stroke-width="3.2"/>',
	'<path d="M4 15h24l-4 13H8z" fill="#c08e5a" stroke="#c08e5a" stroke-width="2" stroke-linejoin="round"/><path d="M8 15c0-13 16-13 16 0" fill="none" stroke="#94683b" stroke-width="2.8"/><path d="M6 20h20M7 24.500h18" stroke="#94683b" stroke-width="1.8"/>',
]
const NEEDS := {
	"water": '<path d="M16 4c6 8 9 12 9 16a9 9 0 0 1-18 0c0-4 3-8 9-16z" fill="#5f8fae"/>',
	"warmth": '<path d="M13 6a3 3 0 0 1 6 0v12a6 6 0 1 1-6 0z" fill="#f7ebd3" stroke="#3e3230" stroke-width="2.4"/><circle cx="16" cy="23" r="3.6" fill="#c96f4a"/><path d="M16 22V11" stroke="#c96f4a" stroke-width="2.6"/>',
	"light": '<circle cx="16" cy="16" r="6.500" fill="#dea234"/><path d="M16 3v4M16 25v4M3 16h4M25 16h4M7 7l3 3M22 22l3 3M7 25l3-3M22 10l3-3" stroke="#dea234" stroke-width="2.800" stroke-linecap="round"/>',
	"nutrients": '<path d="M4 20c4-3 8-3 12 0s8 3 12 0v8H4z" fill="#7a5340"/><path d="M16 19c0-6-1-9-7-11 0 6 2 9 7 9 0-5 2-8 7-10 0 7-3 10-7 10" fill="#5f8650"/>',
}
## The groups of things to build.
const BUILDING := {
	"beds": '<path d="M4 14h24v5H4z" fill="#7a5340"/><path d="M3 18h26v9H3z" fill="#c08e5a" stroke="#8a6242" stroke-width="1.6"/><path d="M3 22.500h26" stroke="#8a6242" stroke-width="1.6"/><path d="M10 14V8M22 14V8" stroke="#5f8650" stroke-width="2.6" stroke-linecap="round"/><path d="M10 9c-4 0-5-2-5-4 3 0 5 1 5 4zM22 9c4 0 5-2 5-4-3 0-5 1-5 4z" fill="#5f8650"/>',
	"paths": '<path d="M12 3h8l7 26H5z" fill="#dcc59b"/><ellipse cx="16" cy="7.500" rx="3.200" ry="1.800" fill="#94866c"/><ellipse cx="14" cy="13.500" rx="4" ry="2.300" fill="#94866c"/><ellipse cx="18" cy="19.500" rx="4.800" ry="2.600" fill="#94866c"/><ellipse cx="13.500" cy="25.800" rx="5.400" ry="2.600" fill="#94866c"/>',
	"water": '<path d="M16 28V15" stroke="#5f7f9e" stroke-width="3.400" stroke-linecap="round"/><path d="M9 28h14" stroke="#5f7f9e" stroke-width="3.400" stroke-linecap="round"/><path d="M14 12C11 7 7 6 4 9M18 12c3-5 7-6 10-3M16 11V4" fill="none" stroke="#4f86ab" stroke-width="2.600" stroke-linecap="round" stroke-dasharray="3 3.600"/>',
	"supports": '<path d="M7 29V5M25 29V5M5 8h22M7 15h18M7 22h18M16 29V8" fill="none" stroke="#8a6242" stroke-width="2.600" stroke-linecap="round"/><path d="M16 26c-6-3 6-7 0-11s4-5 1-8" fill="none" stroke="#5f8650" stroke-width="2.800" stroke-linecap="round"/>',
	"covers": '<path d="M3 27c0-26 26-26 26 0z" fill="#e6e2d6" stroke="#8b99a3" stroke-width="2"/><path d="M8 27C9 12 13 8 16 7.500 19 8 23 12 24 27M5 18h22M16 8v19" fill="none" stroke="#8b99a3" stroke-width="1.500"/>',
}
## In the order of DayWeather.Kind.
const WEATHER: Array[String] = [
	'<circle cx="16" cy="16" r="6.5" fill="#dea234"/><path d="M16 3v4M16 25v4M3 16h4M25 16h4M7 7l3 3M22 22l3 3M7 25l3-3M22 10l3-3" stroke="#dea234" stroke-width="2.8" stroke-linecap="round"/>',
	'<path d="M9 23 a5 5 0 0 1 1-10 7 7 0 0 1 13-1 5.500 5.500 0 0 1 1 11z" fill="#c9d3da" stroke="#6f7f8c" stroke-width="1.6"/>',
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
	return _draw(TOOLS[which], size)


static func building(group: String, size := 44) -> Texture2D:
	return _draw(BUILDING[group], size)


static func need(which: String, size := 26) -> Texture2D:
	return _draw(NEEDS[which], size)


static func weather(kind: DayWeather.Kind, size := 34) -> Texture2D:
	return _draw(WEATHER[kind], size)


## A plant's fruit, root, leaf or flower, in its own color.
static func plant(species: Species, size := 44) -> Texture2D:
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
	return _draw('<circle cx="16" cy="16" r="12.5" fill="#dea234" stroke="#94683b" stroke-width="2.4"/><path d="M16 23c0-5-1-8-6-9 0 5 1 7 6 9zM16 23c0-6 2-10 7-12 0 7-2 10-7 12z" fill="#94683b"/>', size)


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
