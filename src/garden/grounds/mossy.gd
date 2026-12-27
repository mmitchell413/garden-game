extends "res://src/garden/grounds/ground_work.gd"
## The fern gully, the mushroom glade and the fallen giant of Mossy Wood. In the glade there is
## room for six logs. Mushroom spawn takes about three weeks to grow through a new log, and then
## the log bears mushrooms again and again until the wood is used up.

const GARDEN := "mossy"
const REACH := 2.8
const SPOTS := {
	"gully/0": ["gully", Vector2(41.6, 41.0), REACH], "gully/1": ["gully", Vector2(55.5, 24.5), REACH],
	"gully/2": ["gully", Vector2(28.0, 52.5), REACH], "gully/3": ["gully", Vector2(51.2, 44.0), REACH],
	"litter": ["gully", Vector2(27.4, 46.6), REACH],
	"log/0": ["glade", Vector2(-52.5, 10.9), 2.3], "log/1": ["glade", Vector2(-56.0, 13.3), 2.3],
	"log/2": ["glade", Vector2(-60.4, 12.2), 2.3], "log/3": ["glade", Vector2(-62.4, 8.0), 2.3],
	"log/4": ["glade", Vector2(-60.4, 3.8), 2.3], "log/5": ["glade", Vector2(-56.0, 2.6), 2.3],
	"wild/0": ["glade", Vector2(-43.4, 37.0), REACH], "wild/1": ["glade", Vector2(-57.5, -15.0), 3.8],
	"branches": ["glade", Vector2(-31.0, 49.6), 4.0],
	"giant/0": ["giant", Vector2(5.3, -54.5), REACH], "giant/1": ["giant", Vector2(15.3, -57.0), REACH],
	"giant/2": ["giant", Vector2(22.7, -49.9), REACH], "cones": ["giant", Vector2(14.4, -51.6), REACH],
}
const LOGS := 6
const GULLY := 4
const NOOKS := 3
const WILD := 2
## Each log: the night the spawn went in, the night of the last picking and how many there were.
## "started" is the last night anyone started a log.
const RECORDS: Array[String] = ["started",
	"begun/0", "begun/1", "begun/2", "begun/3", "begun/4", "begun/5",
	"picked/0", "picked/1", "picked/2", "picked/3", "picked/4", "picked/5",
	"flushes/0", "flushes/1", "flushes/2", "flushes/3", "flushes/4", "flushes/5"]
const KINDS: Array[String] = ["oyster_mushroom", "shiitake", "lions_mane"]
enum Log { NONE, GROWING, RIPE, WAITING, SPENT }
## Nights until a new log bears its first mushrooms, and between one picking and the next.
const SPAWN_RUN := 20
const REST := 8
const FLUSHES := 6
const LOG_WOOD := 2
const PRICE := 30
const LITTER := 2
const CRUMBS := 4
const CONES := 2
## Places in the gully with something to look at on any day.
const AT_HOME := 3
const IN_GULLY: Array[String] = ["trillium", "fiddleheads", "maidenhair", "hair_ice"]
const WILD_ONES: Array[String] = ["morel", "fairy_ring", "amethyst_deceiver", "puffball", "velvet_shank", "jelly_ear"]
const IN_GIANT: Array[String] = ["slime_mold"]


## Two logs in the glade are already at work when the gate opens.
static func prepare(ground: String, market: Market) -> void:
	if ground == "glade":
		put_mark(GARDEN, "begun/0", market, market.nights - SPAWN_RUN)
		put_mark(GARDEN, "begun/1", market, market.nights - SPAWN_RUN + 3)


static func opened(ground: String, _hour: float, _market: Market) -> String:
	return "Two logs are already at work here, and there is room for four more." if ground == "glade" else "One tree fell long ago, and a whole neighborhood moved in."


static func _number(what: String) -> int:
	return int(what.get_slice("/", 1))


static func kind(log: int) -> String:
	return KINDS[log % KINDS.size()]


## The first night on which a log may bear again.
static func due(log: int, market: Market) -> int:
	return maxi(mark(GARDEN, "begun/%d" % log, market) + SPAWN_RUN, mark(GARDEN, "picked/%d" % log, market) + REST if market.jobs.has("%s/picked/%d" % [GARDEN, log]) else 0)


static func log_state(log: int, day: int, market: Market) -> Log:
	if not market.jobs.has("%s/begun/%d" % [GARDEN, log]):
		return Log.NONE
	if mark(GARDEN, "flushes/%d" % log, market) >= FLUSHES:
		return Log.SPENT
	if market.nights < mark(GARDEN, "begun/%d" % log, market) + SPAWN_RUN:
		return Log.GROWING
	return Log.RIPE if market.nights >= due(log, market) and not in_season([kind(log)], day).is_empty() else Log.WAITING


## What grows at a spot today, or "". The animals come and go by themselves, see fauna.gd.
static func visitor(what: String, day: int, market: Market) -> String:
	var group := what.get_slice("/", 0)
	var pool: Array[String] = {"gully": IN_GULLY, "wild": WILD_ONES, "giant": IN_GIANT}[group]
	var places: int = {"gully": GULLY, "wild": WILD, "giant": NOOKS}[group]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [group, market.nights])
	var about := shuffled(in_season(pool, day), rng)
	about.resize(mini(about.size(), AT_HOME))
	while about.size() < places:
		about.insert(rng.randi() % (about.size() + 1), "")
	return about[_number(what)]


static func _is_seen(what: String, market: Market) -> bool:
	return mark(GARDEN, what, market) == market.nights


static func _has_wood(market: Market) -> bool:
	return market.materials.get("wood", 0) >= LOG_WOOD


static func _may_start(market: Market) -> bool:
	return mark(GARDEN, "started", market) != market.nights


static func is_offered(what: String, day: int, _hour: float, market: Market) -> bool:
	if what.begins_with("log/"):
		match log_state(_number(what), day, market):
			Log.NONE:
				return _may_start(market) and _has_wood(market)
			Log.RIPE, Log.SPENT:
				return true
		return false
	if "/" in what:
		return visitor(what, day, market) != ""
	return not _is_seen(what, market)


static func is_done(what: String, _day: int, _hour: float, market: Market) -> bool:
	return not what.begins_with("log/") and _is_seen(what, market)


static func prompt(what: String, day: int, _hour: float, market: Market) -> String:
	if what.begins_with("log/"):
		var log := _number(what)
		match log_state(log, day, market):
			Log.NONE:
				return "Start %s   ·   %d wood" % [{"oyster_mushroom": "an oyster log", "shiitake": "a shiitake log", "lions_mane": "a lion's mane log"}[kind(log)], LOG_WOOD]
			Log.SPENT:
				return "Crumble the old log"
		return "Pick the mushrooms"
	match what:
		"litter":
			return "Rake up fallen leaves"
		"branches":
			return "Gather fallen branches"
		"cones":
			return "Gather hemlock cones"
	return "Look again" if _is_seen(what, market) else "Take a look"


static func hint(what: String, day: int, _hour: float, market: Market) -> String:
	if not what.begins_with("log/"):
		return ""
	var log := _number(what)
	match log_state(log, day, market):
		Log.NONE:
			return "Room for a mushroom log. It takes %d wood." % LOG_WOOD if not _has_wood(market) else "One new log a day is enough."
		Log.GROWING:
			return "White threads are growing through the wood.\n%s to go." % _nights(due(log, market) - market.nights)
	var wait := due(log, market) - market.nights
	# The season may have turned by the time that the log is rested.
	var then := (day + maxi(wait, 0) - 1) % (4 * GardenCalendar.DAYS_PER_SEASON) + 1
	if in_season([kind(log)], then).is_empty():
		return "Resting. This kind bears again in %s." % ("spring" if kind(log) == "shiitake" else "summer")
	return "Resting. More mushrooms in %s." % _nights(wait)


static func _nights(count: int) -> String:
	return "%d night%s" % [count, "" if count == 1 else "s"]


static func act(what: String, day: int, _hour: float, market: Market) -> Dictionary:
	if what.begins_with("log/"):
		return _on_log(_number(what), day, market)
	if "/" in what:
		var id := visitor(what, day, market)
		if id == "":
			return {}
		if _is_seen(what, market):
			return meet_again(id, market)
		put_mark(GARDEN, what, market, market.nights)
		return meet(id, market)
	if _is_seen(what, market):
		return {}
	put_mark(GARDEN, what, market, market.nights)
	match what:
		"litter":
			market.compost += LITTER
			return worked(market, "Leaves for %d scoops of compost.\nFungi and tiny animals turn fallen leaves back into soil." % LITTER)
		"branches":
			var wood := 3 if GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER else 2
			add_material(market, "wood", wood)
			return worked(market, "%d wood, enough for a mushroom log.\nThe wind trims old trees for free." % wood)
	add_material(market, "pinecone", CONES)
	return worked(market, "%d cones for crafting.\nA hemlock cone is no longer than a thumb, but the tree can live for 500 years." % CONES)


static func _on_log(log: int, day: int, market: Market) -> Dictionary:
	match log_state(log, day, market):
		Log.NONE:
			if not _has_wood(market) or not _may_start(market):
				return {}
			market.materials["wood"] -= LOG_WOOD
			put_mark(GARDEN, "started", market, market.nights)
			put_mark(GARDEN, "begun/%d" % log, market, market.nights)
			return worked(market, "Log started and sealed with wax.\nThe spawn will grow through the wood for about %d nights." % SPAWN_RUN)
		Log.RIPE:
			put_mark(GARDEN, "picked/%d" % log, market, market.nights)
			put_mark(GARDEN, "flushes/%d" % log, market, maxi(mark(GARDEN, "flushes/%d" % log, market), 0) + 1)
			market.coins += PRICE
			return meet(kind(log), market, "Sold at the market for %d coins." % PRICE)
		Log.SPENT:
			for record: String in ["begun", "picked", "flushes"]:
				market.jobs.erase("%s/%s/%d" % [GARDEN, record, log])
			market.compost += CRUMBS
			return worked(market, "Soft, crumbly wood for %d scoops of compost.\nThe mushrooms have eaten what held it together." % CRUMBS)
	return {}


static func news(open: Array, day: int, market: Market, weather: Weather) -> PackedStringArray:
	var lines := PackedStringArray()
	for spot in GULLY:
		var id := visitor("gully/%d" % spot, day, market)
		if id != "":
			lines.append("In the fern gully: %s." % _lower(Market.LOCAL.FINDS[id]["clue"]))
			break
	if "glade" in open:
		var ripe := range(LOGS).filter(func(log: int) -> bool: return log_state(log, day, market) == Log.RIPE).size()
		if ripe > 0:
			lines.append("Mushrooms are ready on %s." % ("one log" if ripe == 1 else ["", "", "two", "three", "four", "five", "six"][ripe] + " logs"))
	var clue := Fauna.news(GARDEN, day, market.grounds, weather.on(day).kind == DayWeather.Kind.STORM if weather else false, lines.is_empty(), market.finds)
	if clue != "":
		# First, because the card is short and the animal is gone tomorrow.
		lines.insert(0, clue)
	return lines


static func _lower(words: String) -> String:
	return words[0].to_lower() + words.substr(1)
