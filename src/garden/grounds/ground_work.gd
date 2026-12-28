extends RefCounted
## What every garden's grounds have in common. Each garden beyond this file says where there is
## something to do, when, and what comes of it. "what" names one spot, such as "pool/2". The
## market book keeps the night on which something was last done there, and everything else
## follows from that, so every player's computer agrees.

## Every garden's file also has these constants:
##   GARDEN   the garden this is about
##   SPOTS    spot -> [the ground it lies in, where it is, how near to stand]
##   RECORDS  other things the market book keeps, which are not spots


static func mark(garden: String, what: String, market: Market) -> int:
	return market.jobs.get("%s/%s" % [garden, what], -1)


static func put_mark(garden: String, what: String, market: Market, value: int) -> void:
	market.jobs["%s/%s" % [garden, what]] = value


## The names in a mixed order that is the same for everyone who uses this seed.
static func shuffled(names: Array, rng: RandomNumberGenerator) -> Array[String]:
	var left := names.duplicate()
	var mixed: Array[String] = []
	while not left.is_empty():
		mixed.append(left.pop_at(rng.randi() % left.size()))
	return mixed


## The finds of a list that are about at this time of year.
static func in_season(ids: Array, day: int) -> Array:
	var season := GardenCalendar.season_of(day)
	return ids.filter(func(id: String) -> bool:
		var seasons: Array = Market.LOCAL.FINDS[id]["seasons"]
		return seasons.is_empty() or season in seasons)


## Writes a find in the journal. "extra" is said after it, such as a small gift.
static func meet(id: String, market: Market, extra := "") -> Dictionary:
	var is_new := not market.finds.has(id)
	market.finds[id] = market.finds.get(id, 0) + 1
	var find: Dictionary = Market.LOCAL.FINDS[id]
	var after := "New in your journal." if is_new else "Seen %d times now." % market.finds[id]
	return {"market": market.to_dictionary(), "find": "look", "seen": id,
		"discovery": "%s!\n%s\n%s" % [find["name"], Market.LOCAL.MORE[id] if market.finds[id] % 2 == 0 else find["fact"], after + (" " + extra if extra else "")]}


## A friend may have looked first. Anyone can still look, and reads the other fact.
static func meet_again(id: String, market: Market) -> Dictionary:
	return {"say": "%s!\n%s" % [Market.LOCAL.FINDS[id]["name"], Market.LOCAL.FINDS[id]["fact"] if market.finds.get(id, 1) % 2 == 0 else Market.LOCAL.MORE[id]]}


static func worked(market: Market, words: String) -> Dictionary:
	return {"market": market.to_dictionary(), "find": "job", "discovery": words}


static func add_material(market: Market, id: String, count: int) -> void:
	if id == "pinecone":
		market.note_pinecones()
	market.materials[id] = market.materials.get(id, 0) + count


## The rarest animal of the day comes first, because the card is short and it is gone tomorrow.
static func with_clue(garden: String, lines: PackedStringArray, day: int, market: Market, weather: Weather) -> PackedStringArray:
	var is_stormy := weather.on(day).kind == DayWeather.Kind.STORM if weather else false
	var clue := Fauna.news(garden, day, market.grounds, is_stormy, lines.is_empty(), market.finds, Fauna.guests(garden, day, market))
	if clue != "":
		lines.insert(0, clue)
	return lines


# --- What each garden answers for itself ----------------------------------------------------------

## Sets up a ground when its gate opens.
static func prepare(_ground: String, _market: Market) -> void:
	pass


## What to say when a gate opens.
static func opened(_ground: String, _hour: float, _market: Market) -> String:
	return ""


## Whether there is something to do or to see at a spot now, done or not.
static func is_offered(_what: String, _day: int, _hour: float, _market: Market) -> bool:
	return false


## Whether it has been done already, so that it needs no motes.
static func is_done(_what: String, _day: int, _hour: float, _market: Market) -> bool:
	return false


static func prompt(_what: String, _day: int, _hour: float, _market: Market) -> String:
	return ""


## What comes of it, as a patch for everyone, or {"say": words} for the one who asked.
static func act(_what: String, _day: int, _hour: float, _market: Market) -> Dictionary:
	return {}


## What to say near a spot where there is nothing to do right now, or "".
static func hint(_what: String, _day: int, _hour: float, _market: Market) -> String:
	return ""


## The animals that are sure to come today, for src/garden/fauna.gd.
static func guests(_day: int, _market: Market) -> Array[String]:
	return []


## The morning's news about the grounds that are open.
static func news(_open: Array, _day: int, _market: Market, _weather: Weather) -> PackedStringArray:
	return PackedStringArray()
