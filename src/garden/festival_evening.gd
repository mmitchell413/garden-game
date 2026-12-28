class_name FestivalEvening
extends RefCounted
## The one evening of each festival when everybody comes together. Ring the garden bell on any evening
## of the festival to begin, so nobody can miss it. The words are in data/festivals.json.
##
## What happens is kept in Folk.evening: the day, the garden, the hour it began and what everyone
## brought. An entry has "by" (a player), "name" (theirs), "what", and for the harvest show the prize.

const FILE := preload("res://data/festivals.json")
const STARTS := 17.0
const LAST_BELL := 21.5
## When the neighbors light their lanterns and walk home.
const ENDS := 22.7
const REACH := 2.7
const NOBODY := "nothing"

static var ALL: Dictionary = FILE.data


static func about(day: int) -> Dictionary:
	return ALL[GardenCalendar.season_name(day)]


static func number_of(day: int) -> int:
	return floori((day - 1) / float(GardenCalendar.DAYS_PER_SEASON))


static func can_begin(folk: Folk, day: int, hour: float) -> bool:
	return is_ahead(folk, day) and hour >= STARTS and hour < LAST_BELL


## Whether this festival still has its evening to come.
static func is_ahead(folk: Folk, day: int) -> bool:
	return GardenCalendar.festival_open(day) and (folk.evening.is_empty() or number_of(folk.evening.day) != number_of(day))


## A line for the calendar and the morning, or "" when there is nothing to come.
static func invitation(folk: Folk, day: int) -> String:
	if not is_ahead(folk, day):
		return ""
	var is_last := GardenCalendar.day_of_season(day) == GardenCalendar.FESTIVAL_END
	return "%s: ring the garden bell by the market %s after 5 PM and everyone will come." % [about(day)["title"], "tonight" if is_last else "any evening"]


## Whether everybody is out together in this garden right now, until bedtime.
static func is_on(folk: Folk, place: Place, day: int) -> bool:
	return not folk.evening.is_empty() and folk.evening.day == day and folk.evening.place == place.id


## The middle of it all: the table or tree on the market green, or the bank of the pond.
static func middle(map: MapData, day: int) -> Vector2:
	return map.fishing_bank if about(day)["at"] == "pond" else map.market + Vector2(0.4, 0.0)


static func begin(market: Market, place: Place, day: int, hour: float) -> Dictionary:
	if not can_begin(market.folk, day, hour):
		return {}
	market.folk.evening = {"day": day, "place": place.id, "hour": hour, "entries": []}
	var season := GardenCalendar.season_name(day)
	market.folk.evenings[season] = market.folk.evenings.get(season, 0) + 1
	return {"folk": market.folk.to_dictionary(), "evening": day}


static func entries_of(folk: Folk, by: int) -> Array:
	return folk.evening.get("entries", []).filter(func(entry: Dictionary) -> bool: return entry["by"] == by)


static func may_add(folk: Folk, day: int, by: int) -> bool:
	return entries_of(folk, by).size() < int(about(day)["most"])


## Adds what a player brings. A dish for the supper is eaten. The harvest show only borrows.
static func add(market: Market, place: Place, day: int, by: int, called: String, what: String, feet: Vector2) -> Dictionary:
	var folk := market.folk
	if not is_on(folk, place, day) or not may_add(folk, day, by) or feet.distance_to(middle(place.map(), day)) > REACH + 1.5:
		return {}
	var kind := about(day)
	var entry := {"by": by, "name": called.left(24), "what": what}
	if kind["asks"] == "words":
		if not kind["choices"].any(func(choice: Array) -> bool: return choice[0] == what):
			return {}
	elif what == NOBODY:
		if kind["empty"] == "":
			return {}
	else:
		var species := Species.find(what)
		if species == null or market.count_of(what) < 1 or entries_of(folk, by).any(func(mine: Dictionary) -> bool: return mine["what"] == what):
			return {}
		if kind.has("awards"):
			entry["prize"] = _prize(folk, what)
		else:
			market._take_from_basket(what, 1)
	folk.evening.entries.append(entry)
	if what != NOBODY and kind["asks"] == "basket":
		folk.brought = what
	var patch := {"folk": folk.to_dictionary(), "brought": entry}
	if kind["asks"] == "basket" and not kind.has("awards") and what != NOBODY:
		patch["market"] = market.to_dictionary()
	return patch


## A prize that nothing else on the table has.
static func _prize(folk: Folk, what: String) -> int:
	var awards: Array = ALL["autumn"]["awards"]
	var taken: Array = folk.evening.entries.map(func(entry: Dictionary) -> int: return entry.get("prize", -1))
	var first := absi(hash([what, folk.evening.day])) % awards.size()
	for step in awards.size():
		if (first + step) % awards.size() not in taken:
			return (first + step) % awards.size()
	return first


## "Carrot", "The bees, asleep in the hive" or "good company".
static func name_of(day: int, what: String) -> String:
	if what == NOBODY:
		return "good company"
	for choice: Array in about(day).get("choices", []):
		if choice[0] == what:
			return choice[1]
	var species := Species.find(what)
	return species.item if species else what


static func fill(text: String, name: String) -> String:
	return text.format({"name": name, "lower": name.left(1).to_lower() + name.substr(1)})


## What a neighbor says there: about what you brought, once you have, and never the same thing twice in a row.
static func line(folk: Folk, who: String, day: int, by: int, count: int) -> String:
	var mine := entries_of(folk, by)
	var lines: Array = about(day)["talk"][who]["before" if mine.is_empty() else "after"]
	return fill(lines[count % lines.size()], name_of(day, mine[-1]["what"]) if not mine.is_empty() else "")


static func read(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not raw.get("day") is int or raw.day < 1 or not raw.get("place") is String or Place.find(raw.place) == null:
		return {}
	var clean := {"day": raw.day, "place": raw.place, "hour": float(raw.get("hour", STARTS)), "entries": []}
	if raw.get("entries") is Array:
		for entry: Variant in raw.entries:
			if not (entry is Dictionary and entry.get("by") is int and entry.get("what") is String and entry.get("name") is String):
				continue
			if Species.find(entry.what) == null and name_of(raw.day, entry.what) == entry.what:
				continue
			var kept := {"by": entry.by, "name": (entry.name as String).left(24), "what": entry.what}
			if entry.get("prize") is int:
				kept["prize"] = clampi(entry.prize, 0, ALL["autumn"]["awards"].size() - 1)
			clean.entries.append(kept)
	return clean
