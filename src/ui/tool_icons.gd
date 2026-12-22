class_name ToolIcons
extends RefCounted
## Small drawings of the tools and plant needs, made from code so they stay sharp.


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

static var _cache: Dictionary[String, Texture2D] = {}


static func tool(which: Garden.Tool, size := 44) -> Texture2D:
	return _draw(TOOLS[which], size)


static func need(which: String, size := 26) -> Texture2D:
	return _draw(NEEDS[which], size)


static func _draw(shape: String, size: int) -> Texture2D:
	var key := "%d%s" % [size, shape]
	if not _cache.has(key):
		_cache[key] = CozyTheme.svg('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 32 32" fill="none">%s</svg>'
			% [size, size, shape])
	return _cache[key]
